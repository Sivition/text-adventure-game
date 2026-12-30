const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const bytes = fs.readFileSync(path.join(__dirname, '../../TASKS.md'));
const plan = new TextDecoder('utf-8', { fatal: true }).decode(bytes);
assert(!plan.includes('\uFFFD'), 'TASKS.md contains a replacement character');
const stages = [...plan.matchAll(/^## (\d+)\. (.+)$/gm)];
assert.deepEqual(stages.map(stage => Number(stage[1])), Array.from({ length: 28 }, (_, i) => i + 1));

const items = [...plan.matchAll(/^- \[([ x])\] (.+)$/gm)];
assert(items.length > stages.length, 'Expected detailed stage checklists');
for (const [i, item] of items.entries()) {
  const following = plan.slice(item.index + item[0].length, items[i + 1]?.index);
  const steps = [...following.matchAll(/^  (\d+)\. (\S.*)$/gm)];
  assert.deepEqual(steps.map(step => Number(step[1])), [1, 2, 3], item[2]);
}
console.log('Plan structure OK', { stages: stages.length, items: items.length, open: items.filter(item => item[1] === ' ').length });
