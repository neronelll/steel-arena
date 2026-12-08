import { abilities } from '../builds/Abilities';
import { armorIds, armors, type ArmorId } from '../builds/Armor';
import { kitFor, presetLoadout, type Loadout } from '../builds/Loadout';
import { LOADOUT_BUDGET, loadoutCost, validateLoadout } from '../builds/LoadoutValidator';
import { passiveIds, passives, type PassiveId } from '../builds/Passives';
import { builds, buildIds, type BuildId } from '../combat/Roster';

const $ = <T extends HTMLElement>(id: string) => document.getElementById(id) as T;

export class LoadoutSelect {
  private selected: BuildId = 'shadow';
  private readonly armor = $<HTMLSelectElement>('armor');
  private readonly passive = $<HTMLSelectElement>('talent');
  private readonly deploy = $<HTMLButtonElement>('deploy');
  private readonly resume = $<HTMLButtonElement>('resume');
  private readonly title = $('selection-title');
  private readonly note = $('selection-note');
  private readonly passiveNote = $('talent-note');
  private readonly armorNote = $('armor-note');
  private readonly abilityNote = $('ability-note');
  private readonly budget = $('budget');
  private current: Loadout = presetLoadout('shadow');

  constructor(onDeploy: (loadout: Loadout) => void, onChange: () => void, onResume: () => void) {
    for (const id of armorIds) this.armor.add(new Option(armors[id].name, id));
    this.armor.value = 'medium';
    for (const id of passiveIds) this.passive.add(new Option(passives[id].name, id));
    this.passive.value = 'pulse';
    this.cards();
    this.armor.addEventListener('change', () => this.refresh());
    this.passive.addEventListener('change', () => this.refresh());
    this.deploy.addEventListener('click', () => {
      const errors = validateLoadout(this.current);
      if (errors.length) {
        this.note.textContent = errors[0];
        return;
      }
      onDeploy(this.current);
    });
    $('change').addEventListener('click', onChange);
    this.resume.addEventListener('click', onResume);
    this.refresh();
  }

  show(mode: 'start' | 'change') {
    this.resume.hidden = mode !== 'change';
    this.title.textContent = mode === 'start' ? 'Собери ассасина' : 'Смена сборки';
    this.note.textContent = mode === 'start'
      ? 'Каждый за себя · 8 бойцов · До 10 устранений'
      : 'Новая сборка вступит в бой в новом матче';
    this.refresh();
  }

  private cards() {
    const cards = new Map<BuildId, HTMLButtonElement>();
    for (const id of buildIds) {
      const build = builds[id];
      const card = document.createElement('button');
      card.type = 'button';
      card.className = 'hero-card';
      card.dataset.build = id;
      card.style.setProperty('--hero', '#' + build.color.toString(16).padStart(6, '0'));
      const name = document.createElement('strong');
      const role = document.createElement('small');
      const skill = document.createElement('small');
      const ultimate = document.createElement('small');
      ultimate.className = 'super-name';
      name.textContent = build.name;
      role.textContent = build.role;
      skill.textContent = 'Q · ' + build.skill;
      ultimate.textContent = 'E · ' + build.super;
      card.append(name, role, skill, ultimate);
      card.setAttribute('aria-pressed', String(id === this.selected));
      cards.set(id, card);
      card.addEventListener('click', () => {
        cards.get(this.selected)!.setAttribute('aria-pressed', 'false');
        this.selected = id;
        card.setAttribute('aria-pressed', 'true');
        this.refresh();
      });
      $('roster').append(card);
    }
  }

  private refresh() {
    const loadout: Loadout = {
      armor: this.armor.value as ArmorId,
      weapon: this.selected,
      abilities: kitFor(this.selected),
      passive: this.passive.value as PassiveId,
    };
    this.current = loadout;
    const armor = armors[loadout.armor];
    const passive = passives[loadout.passive];
    this.passiveNote.textContent = passive.description;
    this.armorNote.textContent = `${armor.name} броня · ${armor.note.toLowerCase()}`;
    this.abilityNote.textContent = 'Q · ' + abilities[loadout.abilities[0]].name + '   E · ' + abilities[loadout.abilities[1]].name;
    const errors = validateLoadout(loadout);
    this.deploy.disabled = errors.length > 0;
    this.budget.toggleAttribute('data-error', errors.length > 0);
    this.budget.textContent = errors[0] ?? `Снаряжение ${loadoutCost(loadout)} / ${LOADOUT_BUDGET}`;
  }
}
