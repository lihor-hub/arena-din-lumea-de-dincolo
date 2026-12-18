// Exercise the actual seed, collision rules and quest destinations without a browser.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');
const context = vm.createContext({
  window: { addEventListener() {} },
  player: {},
  repeat: (n, f) => Array.from({ length: n }, (_, i) => f(i)).join(''),
});
for (const file of ['art.js', 'valley.js', 'story.js'])
  vm.runInContext(fs.readFileSync(path.join(__dirname, '..', file), 'utf8'), context);
const { tasks, task, clues, areaFor, sites, ground, goal, canStand } = vm.runInContext(
  '({tasks,task,clues,areaFor,sites,ground,goal,canStand})',
  context,
);
for (let q = 0; q < tasks.length; q++) {
  for (const clue of clues[q] ? [null, q] : [null])
    for (let region = 0; region <= (q < 6 ? 0 : q < 10 ? 1 : q === 16 || q === 17 ? 3 : 2); region++) {
      Object.assign(context.player, { q, region, clue });
      const nodes = sites(),
        trees = [];
      assert.equal(ground(nodes, trees), ground(nodes, []));
      context.map = { nodes, trees };
      vm.runInContext('field=map', context);
      const [id, x, y] = nodes.find((n) => n[0] === goal());
      if (region === areaFor(q)) assert.equal(id, task().at);
      if (region === 3) assert.equal(canStand(625, 430), q !== 16 || clue === 16);
      const queue = [[365, 430]],
        seen = new Set();
      let reached = false;
      for (const [a, b] of queue) {
        if (Math.hypot(a - x, b - y) < 80) {
          reached = true;
          break;
        }
        for (const [u, v] of [
          [a + 15, b],
          [a - 15, b],
          [a, b + 15],
          [a, b - 15],
        ]) {
          const key = u + ',' + v;
          if (!seen.has(key) && canStand(u, v)) {
            seen.add(key);
            queue.push([u, v]);
          }
        }
      }
      assert(reached, `No route to ${id} from region ${region} at step ${q}`);
    }
}
console.log('All quest destinations reachable from every unlocked region.');
