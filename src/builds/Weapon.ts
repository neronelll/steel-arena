import type { BuildId } from '../combat/Roster';
export type WeaponId = BuildId;
export type WeaponDef = { build: BuildId; reachMul: number; arcMul: number };
export const weapons: Record<WeaponId, WeaponDef> = {
  shadow: { build: 'shadow', reachMul: 1, arcMul: 1 },
  crescent: { build: 'crescent', reachMul: 1, arcMul: 1 },
  jade: { build: 'jade', reachMul: 1, arcMul: 1 },
  ember: { build: 'ember', reachMul: 1, arcMul: 1 },
  specter: { build: 'specter', reachMul: 1, arcMul: 1 },
};
export const weaponIds = Object.keys(weapons) as WeaponId[];
