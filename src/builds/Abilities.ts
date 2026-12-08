import type { BuildId } from '../combat/Roster';

export type AbilitySlot = 'technique' | 'ultimate';
export type AbilityId =
  | 'kunai' | 'whirlwind' | 'fan' | 'slam' | 'phantom'
  | 'shkval' | 'threeMoons' | 'jadeRift' | 'ashPillar' | 'crossCut';
export type AbilityDef = {
  name: string; slot: AbilitySlot; weapon: BuildId; cooldown: number; reach: number; cost: number;
};

export const abilities: Record<AbilityId, AbilityDef> = {
  kunai: { name: 'Двойной кунай', slot: 'technique', weapon: 'shadow', cooldown: 5.2, reach: 8.15, cost: 1 },
  whirlwind: { name: 'Режущий вихрь', slot: 'technique', weapon: 'crescent', cooldown: 5.6, reach: 3.8, cost: 1 },
  fan: { name: 'Возвратный веер', slot: 'technique', weapon: 'jade', cooldown: 5.0, reach: 9.05, cost: 1 },
  slam: { name: 'Падающий клинок', slot: 'technique', weapon: 'ember', cooldown: 6.2, reach: 3.2, cost: 1 },
  phantom: { name: 'Фантомный шаг', slot: 'technique', weapon: 'specter', cooldown: 5.8, reach: 4.56, cost: 1 },
  shkval: { name: 'Шквал из тени', slot: 'ultimate', weapon: 'shadow', cooldown: 0, reach: 7.8, cost: 1 },
  threeMoons: { name: 'Три луны', slot: 'ultimate', weapon: 'crescent', cooldown: 0, reach: 3.2, cost: 1 },
  jadeRift: { name: 'Нефритовый разлом', slot: 'ultimate', weapon: 'jade', cooldown: 0, reach: 26, cost: 1 },
  ashPillar: { name: 'Столп пепла', slot: 'ultimate', weapon: 'ember', cooldown: 0, reach: 6.35, cost: 1 },
  crossCut: { name: 'Перекрёстный разрез', slot: 'ultimate', weapon: 'specter', cooldown: 0, reach: 7.0, cost: 1 },
};
export const abilityIds = Object.keys(abilities) as AbilityId[];
export const techniqueIds = abilityIds.filter(id => abilities[id].slot === 'technique');
export const ultimateIds = abilityIds.filter(id => abilities[id].slot === 'ultimate');
