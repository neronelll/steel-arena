import type { BuildId } from '../combat/Roster';
import type { AbilityId } from './Abilities';
import type { ArmorId } from './Armor';
import type { PassiveId } from './Passives';

export type Loadout = {
  armor: ArmorId;
  weapon: BuildId;
  abilities: [AbilityId, AbilityId];
  passive: PassiveId;
};

export const kitFor = (weapon: BuildId): [AbilityId, AbilityId] => {
  switch (weapon) {
    case 'shadow': return ['kunai', 'shkval'];
    case 'crescent': return ['whirlwind', 'threeMoons'];
    case 'jade': return ['fan', 'jadeRift'];
    case 'ember': return ['slam', 'ashPillar'];
    case 'specter': return ['phantom', 'crossCut'];
  }
};

export function presetLoadout(weapon: BuildId, passive: PassiveId = 'pulse', armor: ArmorId = 'medium'): Loadout {
  return { armor, weapon, abilities: kitFor(weapon), passive };
}

export function defaultLoadout(): Loadout {
  return presetLoadout('shadow');
}
