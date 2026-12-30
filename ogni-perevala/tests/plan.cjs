const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const bytes = fs.readFileSync(path.join(__dirname, '../../archive/alpha/TASKS.md'));
const plan = new TextDecoder('utf-8', { fatal: true }).decode(bytes);
assert(!plan.includes('\uFFFD'), 'TASKS.md contains a replacement character');
const stages = [...plan.matchAll(/^## (\d+)\. (.+)$/gm)];
assert.deepEqual(stages.map(stage => Number(stage[1])), Array.from({ length: 28 }, (_, i) => i + 1));
assert.equal(stages.slice(0, 8).length, 8, 'Expected eight original plan stages');
assert.equal(stages.slice(8).length, 20, 'Expected twenty additional plan stages');
assert.deepEqual(stages.slice(0, 8).map(stage => stage[2]), [
  'Движение и подтверждение действий',
  'Жители, портреты и диалоги',
  'Анимация боевого хода',
  'Сквозная приёмка',
  'Производительность и закрытие плана',
  'Стабильность подсказки клетки и чёткость карты',
  'Палитра и читаемость интерфейса',
  'Расширение навыков и уровней'
], 'Original stage titles must remain intact');

const items = [...plan.matchAll(/^- \[([ x])\] (.+)$/gm)];
assert.equal(items.length, 60, 'Expected the planned task checklist');
for (const [i, item] of items.entries()) {
  const following = plan.slice(item.index + item[0].length, items[i + 1]?.index);
  const steps = [...following.matchAll(/^  (\d+)\. (\S.*)$/gm)];
  assert.deepEqual(steps.map(step => Number(step[1])), [1, 2, 3], item[2]);
}

const auditBytes = fs.readFileSync(path.join(__dirname, '../ALPHA_ACCEPTANCE.md'));
const audit = new TextDecoder('utf-8', { fatal: true }).decode(auditBytes);
const auditRows = [...audit.matchAll(/^\| (\d{1,2}) \|(.*)$/gm)];
assert.deepEqual(auditRows.map(row => Number(row[1])), Array.from({ length: 76 }, (_, i) => i + 1), 'Expected one ordered Alpha status for every audited system');
for (const row of auditRows) assert.match(row[2], /\| (?:Проверено|Частично|Не проверено) \|/, `Alpha system ${row[1]} needs a real status`);

console.log('Plan and Alpha audit OK', { stages: stages.length, original: 8, additional: 20, items: items.length, auditedSystems: auditRows.length, open: items.filter(item => item[1] === ' ').length });
