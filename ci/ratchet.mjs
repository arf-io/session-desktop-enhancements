// Fail when line or branch coverage is below the figure kept in the baseline file.
//   node ci/ratchet.mjs coverage/coverage-summary.json ci/coverage-baseline.json
// The baseline only goes up: raise it when a run prints a higher figure.
import { readFileSync } from 'node:fs';

const [report, baseline] = process.argv.slice(2);
const total = JSON.parse(readFileSync(report, 'utf8')).total;
const floor = JSON.parse(readFileSync(baseline, 'utf8'));
let low = false;
for (const kind of ['lines', 'branches']) {
  const now = total[kind].pct;
  const ok = now >= floor[kind];
  low ||= !ok;
  console.log(`${kind}: ${now}% (floor ${floor[kind]}%, goal 70%) ${ok ? 'ok' : 'BELOW THE FLOOR'}`);
}
process.exit(low ? 1 : 0);
