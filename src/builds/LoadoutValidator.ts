import { abilities, abilityIds } from './Abilities';
import { armorIds, armors } from './Armor';
import { kitFor, type Loadout } from './Loadout';
import { passiveIds, passives } from './Passives';

export const LOADOUT_BUDGET = 8;

export function loadoutCost(l: Loadout): number {
  const gear = armors[l.armor]?.cost ?? 0;
  const passive = passives[l.passive]?.cost ?? 0;
  const arts = l.abilities.reduce((sum, id) => sum + (abilities[id]?.cost ?? 0), 0);
  return gear + passive + arts;
}

export function validateLoadout(l: Loadout): string[] {
  const errors: string[] = [];
  if (!armorIds.includes(l.armor)) errors.push('Неизвестная броня');
  if (!passiveIds.includes(l.passive)) errors.push('Неизвестный пассивный талант');
  if (l.abilities.length !== 2) errors.push('Нужно два активных приёма');
  const [technique, ultimate] = l.abilities;
  if (!abilityIds.includes(technique) || !abilityIds.includes(ultimate)) errors.push('Неизвестный приём');
  else {
    if (technique === ultimate) errors.push('Приёмы должны отличаться');
    if (abilities[technique].slot !== 'technique' || abilities[ultimate].slot !== 'ultimate') errors.push('Слоты приёмов нарушены');
    if (abilities[technique].weapon !== l.weapon || abilities[ultimate].weapon !== l.weapon) errors.push('Приёмы не соответствуют оружию');
    const kit = kitFor(l.weapon);
    if (technique !== kit[0] || ultimate !== kit[1]) errors.push('Комплект оружия изменён');
  }
  const cost = loadoutCost(l);
  if (cost > LOADOUT_BUDGET) errors.push('Бюджет снаряжения ' + cost + '/' + LOADOUT_BUDGET);
  return errors;
}
