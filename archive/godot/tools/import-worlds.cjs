/* Run from this directory's project with the trusted reference HTML. */
const fs = require('node:fs'), path = require('node:path'), vm = require('node:vm');
const root = path.resolve(__dirname, '..');
const html = fs.readFileSync(path.resolve(root, '../index.html'), 'utf8');
function section(first, end) {
  const start = html.indexOf(first), stop = html.indexOf(end, start);
  if (start < 0 || stop < 0) throw Error(first);
  return html.slice(start, stop);
}
const generator = [section('const W=35', '// Pointy-top'),section('const goods=', 'let s\n'),
  section('let s\nfunction rand', 'const free='),section('function create(seed)', 'function ambition'),
  'const motives=Array(3);function visit(){}'].join('\n');
const worlds = [73,1701,4207].map(seed => vm.runInNewContext(generator +
  '\ncreate('+seed+'); ({seed:s.seed,land:s.land,tile:s.tile,cities:s.cities.map(({p,name})=>({p,name})),start:s.p})'));
fs.writeFileSync(path.join(root,'assets/worlds.json'), JSON.stringify(worlds));
fs.writeFileSync(path.join(root,'assets/atlas.png'),Buffer.from(html.match(/art.src='data:image\/png;base64,([^']+)/)[1],'base64'));
const hero = JSON.parse(section('const backgrounds=', '\n,registry=').replace('const backgrounds=',''));
fs.writeFileSync(path.join(root,'assets/origins.json'), JSON.stringify(hero.presets.map(([name,...ids])=>({name,skills:ids.map(i=>hero.skills[i])}))));
