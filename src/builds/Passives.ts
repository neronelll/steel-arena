export type PassiveId = 'pulse' | 'step' | 'breath' | 'focus' | 'iron';
export type PassiveDef = {
  name: string; description: string; cooldownMul: number; dashMul: number; staminaMul: number;
  reachMul: number; guard: number; cost: number;
};
export const passives: Record<PassiveId, PassiveDef> = {
  pulse: { name: 'Темп', description: 'Время перезарядки приёма −18%', cooldownMul: 0.82, dashMul: 1, staminaMul: 1, reachMul: 1, guard: 1, cost: 1 },
  step: { name: 'Скольжение', description: 'Время перезарядки рывка −24%', cooldownMul: 1, dashMul: 0.76, staminaMul: 1, reachMul: 1, guard: 1, cost: 1 },
  breath: { name: 'Второе дыхание', description: 'Выносливость восстанавливается на 25% быстрее', cooldownMul: 1, dashMul: 1, staminaMul: 1.25, reachMul: 1, guard: 1, cost: 1 },
  focus: { name: 'Фокус', description: 'Дальность приёма +12%', cooldownMul: 1, dashMul: 1, staminaMul: 1, reachMul: 1.12, guard: 1, cost: 1 },
  iron: { name: 'Железо', description: 'Порог сбивания стойки +20%', cooldownMul: 1, dashMul: 1, staminaMul: 1, reachMul: 1, guard: 1.2, cost: 2 },
};
export const passiveIds = Object.keys(passives) as PassiveId[];
