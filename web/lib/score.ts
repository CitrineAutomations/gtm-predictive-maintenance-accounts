// The account score, out of 100. Keep in step with pipeline/03c_score.mjs and docs/approach.md.
// The weights are judgment. No sales result has tested them.

/** EPA findings that count as equipment findings. Rain runoff and air High Priority items do not. */
const EQUIPMENT_KINDS = ["water_limit", "water_bypass", "leak_tank"];

export type ScorePlant = { machine: boolean; epaFindings: unknown };

export function accountScore(account: { machinePlants: number; integrityPlants: number }, plants: ScorePlant[]) {
  const equipment = plants.filter((p) => {
    const found = (p.epaFindings ?? {}) as Record<string, unknown>;
    return EQUIPMENT_KINDS.some((kind) => found[kind]);
  });
  const samePlant = equipment.some((p) => p.machine);
  const parts = [
    { label: "A mechanical integrity citation", points: account.integrityPlants > 0 ? 30 : 0 },
    { label: `Plants with a machine-related citation: ${account.machinePlants}`, points: [0, 20, 35, 45][Math.min(account.machinePlants, 3)] },
    {
      label: samePlant ? "EPA equipment violation at a plant with a machine citation"
        : equipment.length ? "EPA equipment violation at another plant" : "No EPA equipment violation",
      points: samePlant ? 25 : equipment.length ? 10 : 0,
    },
  ];
  const points = parts.reduce((sum, part) => sum + part.points, 0);
  const tier = points >= 60 ? "A" : points >= 35 ? "B" : "C";
  return { points, tier, parts };
}
