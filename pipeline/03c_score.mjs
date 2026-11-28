// Step 03c: score each account out of 100 and give it a tier.
// Usage: node pipeline/03c_score.mjs   (run steps 03b and 02g first)
//        ACCOUNTS_CSV=path node pipeline/03c_score.mjs   score another account file
//
// Points:
//   30          at least 1 plant with a mechanical integrity citation
//   20, 35, 45  1, 2, or 3 and more plants with a machine-related citation
//   25          an EPA equipment violation at a plant that has a machine-related citation
//   10          or: an EPA equipment violation only at other plants
// EPA equipment violation = water_limit, water_bypass or leak_tank from step 02g.
// Tiers: A is 60 or more, B is 35 to 55, C is under 35.
// The score does not select the 250. Step 03b does. The weights are judgment, written after
// the first ranking, and no sales result has tested them. Keep in step with web/lib/score.ts.
// The step uses local files only and costs nothing.

import fs from 'node:fs';
import path from 'node:path';

const OUT = 'data/processed';
const CACHE = 'data/raw/osha_machine_viol_since_2023-11.json';

function readCsv(file) {
  const text = fs.readFileSync(file, 'utf8');
  const rows = []; let row = []; let f = ''; let q = false;
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if (q) {
      if (c === '"') { if (text[i + 1] === '"') { f += '"'; i++; } else q = false; } else f += c;
    } else if (c === '"') q = true;
    else if (c === ',') { row.push(f); f = ''; }
    else if (c === '\n') { row.push(f); rows.push(row); row = []; f = ''; }
    else if (c !== '\r') f += c;
  }
  if (f || row.length) { row.push(f); rows.push(row); }
  const head = rows.shift();
  return rows.filter((r) => r.length > 1).map((r) => Object.fromEntries(head.map((k, i) => [k, r[i] ?? ''])));
}
const esc = (v) => `"${String(v ?? '').replace(/"/g, '""')}"`;
const processed = (file) => readCsv(path.join(OUT, file));

const accounts = readCsv(process.env.ACCOUNTS_CSV || path.join(OUT, 'accounts_250.csv'));
const rules = JSON.parse(fs.readFileSync('pipeline/owner_splits.json', 'utf8'));
const machine = new Set(JSON.parse(fs.readFileSync(CACHE, 'utf8')).map((r) => String(r.activity_nr)));
const osha = new Map(processed('osha_plants.csv').map((r) => [r.trifd, r]));
const equipment = new Set(processed('epa_equipment_plants.csv')
  .filter((p) => p.water_limit || p.water_bypass || p.leak_tank).map((p) => p.trifd));
const facilities = processed('tri_shortlist_facilities.csv');

const scored = accounts.map((a) => {
  const split = rules.splits[a.legal_parent_name];
  // Sold plants do not count.
  const plants = facilities.filter((f) => f.parent_name === a.legal_parent_name
    && !split?.exclude?.some((x) => (x.trifd ? x.trifd === f.trifd : new RegExp(x.pattern).test(f.facility_name))));
  const withEpa = plants.filter((p) => equipment.has(p.trifd));
  const samePlant = withEpa.some((p) => String(osha.get(p.trifd)?.activity_nrs || '').split(' ').some((n) => machine.has(n)));
  const score = (Number(a.integrity_plants) > 0 ? 30 : 0)
    + [0, 20, 35, 45][Math.min(Number(a.machine_plants), 3)]
    + (samePlant ? 25 : withEpa.length ? 10 : 0);
  return {
    rank: a.rank, account_name: a.account_name, score, tier: score >= 60 ? 'A' : score >= 35 ? 'B' : 'C',
    machine_plants: a.machine_plants, integrity_plants: a.integrity_plants,
    epa: samePlant ? 'same plant' : withEpa.length ? 'another plant' : 'none',
  };
}).sort((a, b) => b.score - a.score || Number(a.rank) - Number(b.rank));

const cols = Object.keys(scored[0]);
fs.writeFileSync(path.join(OUT, 'accounts_scored.csv'),
  [cols.join(','), ...scored.map((r) => cols.map((c) => esc(r[c])).join(','))].join('\n'));
const tiers = { A: 0, B: 0, C: 0 };
for (const r of scored) tiers[r.tier]++;
console.log(JSON.stringify({ scored: scored.length, tiers }));
