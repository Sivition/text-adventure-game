const { spawn } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { pathToFileURL } = require('node:url');
const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'ogni-fullscreen-'));
const chrome = spawn(process.env.CHROME_PATH || 'C:/Program Files/Google/Chrome/Application/chrome.exe',
  ['--remote-debugging-port=0', '--no-first-run', '--disable-renderer-backgrounding', '--disable-background-timer-throttling', '--disable-backgrounding-occluded-windows', '--user-data-dir=' + dir, 'about:blank']);
const pause = ms => new Promise(resolve => setTimeout(resolve, ms));
(async () => {
  let port;
  for (let i = 0; i < 100 && !port; i++) {
    try { port = fs.readFileSync(path.join(dir, 'DevToolsActivePort'), 'utf8').split(/\r?\n/)[0]; } catch {}
    if (!port) await pause(100);
  }
  const [page] = await (await fetch('http://127.0.0.1:' + port + '/json/list')).json();
  const ws = new WebSocket(page.webSocketDebuggerUrl);
  await new Promise(resolve => ws.onopen = resolve);
  let id = 0;
  const pending = new Map();
  ws.onmessage = ({ data }) => {
    const reply = JSON.parse(data);
    pending.get(reply.id)?.(reply);
    pending.delete(reply.id);
  };
  const call = (method, params = {}) => new Promise((resolve, reject) => {
    pending.set(++id, reply => reply.error ? reject(Error(reply.error.message)) : resolve(reply.result));
    ws.send(JSON.stringify({ id, method, params }));
  });
  const run = async expression => {
    const { result, exceptionDetails } = await call('Runtime.evaluate', { expression, returnByValue: true });
    if (exceptionDetails) throw Error(exceptionDetails.exception?.description || exceptionDetails.text);
    return result.value;
  };
  const click = async selector => {
    const [x, y] = await run(`(()=>{const button=document.querySelector(${JSON.stringify(selector)});button.scrollIntoView({block:'center',behavior:'instant'});const r=button.getBoundingClientRect();return [r.x+r.width/2,r.y+r.height/2]})()`);
    for (const type of ['mousePressed', 'mouseReleased']) await call('Input.dispatchMouseEvent', { type, x, y, button: 'left', clickCount: 1 });
  };
  await call('Page.navigate', { url: pathToFileURL(path.resolve(__dirname, '../index.html')).href });
  await call('Page.bringToFront');
  for (let i = 0; i < 80 && await run('typeof fresh') !== 'function'; i++) await pause(100);
  const assert = require('node:assert/strict');
  await run("window.fsEvents=[];document.addEventListener('fullscreenchange',()=>fsEvents.push(Boolean(document.fullscreenElement)));fresh(42086);s.hero.ready=true;titleShow()");
  const snapshot = async label => {
    const metrics = await run('(()=>{const r=board.getBoundingClientRect();return {seed:s.seed,active:!!document.fullscreenElement,events:fsEvents,dpr:devicePixelRatio,css:[r.width,r.height],buffer:[board.width,board.height],local:s.local}})()');
    const { data } = await call('Page.captureScreenshot', { format: 'png' });
    const file = path.join(dir, label + '.png');
    fs.writeFileSync(file, Buffer.from(data, 'base64'));
    console.log(label, JSON.stringify(metrics), file);
    return metrics;
  };
  for (const [label, active] of [['windowed', false], ['fullscreen', true]]) {
    if (active) {
      await run('titleShow()');
      await click('#title-fullscreen');
      await pause(1000);
    }
    await run('fresh(42086);s.hero.ready=true;titleShow();titleContinue();');
    await pause(250);
    assert.equal((await snapshot(label + '-world')).active, active);
    await run('s.p=s.places[0].p;condition().stamina=100;enter()');
    await click('.town-building[onclick="visitTownBuilding(1)"]');
    for (let i=0;i<100 && await run('route.length || Boolean(anim)');i++) await pause(50);
    console.log(await run('({local:s.local,target:rooms(current()).find(r=>r.id===1).loc,open:modal.open,route:route.length,anim:!!anim,focus:document.hasFocus()})'));
    assert.equal(await run('s.local === rooms(current()).find(r=>r.id===1).loc && modal.open'), true);
    await snapshot(label + '-building');
    await run('modal.close()');
    if (active) {
      await click('#quick-fullscreen');
      await pause(1000);
    }
  }
  ws.close();
})().catch(error => { console.error(error); process.exitCode = 1; }).finally(() => chrome.kill());
