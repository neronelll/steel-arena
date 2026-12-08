import { ArenaMap } from './ArenaMap';
import { Camera, Vector3 } from 'three';
import type { AIDebugger } from '../ai/AIDebugger';
import type { Difficulty } from '../ai/BotController';
import type { InputManager } from '../core/InputManager';
import type { Battle } from '../combat/Battle';
import { cssColor, KILL_LIMIT, names, score } from '../combat/FreeForAll';
import { districtAt } from '../world/Layout';
import type { Loadout } from '../builds/Loadout';
import { LoadoutSelect } from './LoadoutSelect';

const $ = <T extends HTMLElement>(id: string) => document.getElementById(id) as T;

export class HUD {
  readonly canvas = $<HTMLCanvasElement>('controls');
  readonly jump = $<HTMLButtonElement>('jump');
  readonly dash = $<HTMLButtonElement>('dash');
  readonly attack = $<HTMLButtonElement>('attack');
  readonly skill = $<HTMLButtonElement>('skill');
  private skillValue = $('skill-value');
  private skillKey = $('skill-key');
  private skillLabel = $('skill-label');
  readonly ultimate = $<HTMLButtonElement>('ultimate');
  private ctx = this.canvas.getContext('2d')!;
  private width = 0;
  private height = 0;
  private anchor = new Vector3();
  get difficulty() { return $<HTMLSelectElement>('difficulty').value as Difficulty; }
  private touch = matchMedia('(pointer: coarse)');
  private match = $('match');
  private selection = $('selection');
  private result = $('result');
  private charge = $('charge');
  private timer = $('clock');
  private minimap = new ArenaMap();
  private field = $('field-event');
  private fieldName = $('field-name');
  private fieldDetail = $('field-detail');
  private fieldTimer = $('field-timer');
  private district = $('district-name');
  private place = $('my-place');
  private leader = $('leader-score');
  private kills = $('my-kills');
  private respawn = $('respawn');
  private picker: LoadoutSelect;

  constructor(onDeploy: (loadout: Loadout) => void, onChange: () => void, onResume: () => void, onReplay: () => void) {
    this.picker = new LoadoutSelect(onDeploy, onChange, onResume);
    $('replay').addEventListener('click', onReplay);
    $('result-change').addEventListener('click', () => this.showSelection('start'));
  }
  showSelection(mode: 'start' | 'change') {
    this.result.hidden = true;
    this.selection.hidden = false;
    this.match.hidden = true;
    this.picker.show(mode);
  }
  showResult(battle: Battle) {
    const hero = battle.player;
    if (!hero) return;
    this.match.hidden = this.selection.hidden = true;
    this.result.hidden = false;
    const place = battle.match.place(hero);
    $('result-title').textContent = place === 1 ? 'Победа' : 'Место ' + place + ' из ' + battle.fighters.length;
    this.result.dataset.outcome = place === 1 ? 'win' : 'loss';
    const leader = battle.match.leader;
    $('result-score').textContent = leader === hero ? 'Первое место · ' + hero.kills + ' устранений' :
      'Лидер · ' + (leader ? names(leader) + ' · ' + leader.kills : '—');
    $('result-kills').textContent = String(hero.kills);
    $('result-assists').textContent = String(hero.tactics.assists);
    $('result-damage').textContent = String(Math.round(hero.damageDealt));
    $('result-points').textContent = String(score(hero));
    $('replay').focus({ preventScroll: true });
  }
  showMatch(battle: Battle) {
    const player = battle.player!;
    const build = player.definition;
    this.skillLabel.textContent = build.short;
    this.skill.style.setProperty('--accent', '#' + build.color.toString(16).padStart(6, '0'));
    this.skill.setAttribute('aria-label', build.skill + ' (Q)');
    this.ultimate.setAttribute('aria-label', build.super + ' (E)');
    $('build-name').textContent = build.name;
    $('build-name').title = player.passive.name + ' · ' + player.armor.name + ' броня';
    this.result.hidden = true;
    this.selection.hidden = true;
    this.match.hidden = false;
    if (document.activeElement instanceof HTMLElement) document.activeElement.blur();
  }
  controls(onSound: () => boolean, onDebug: () => boolean, onAuto: () => boolean) {
    for (const [id, toggle] of [['sound', onSound], ['debug', onDebug], ['auto', onAuto]] as const) {
      const button = $('' + id);
      button.addEventListener('click', () => {
        const active = toggle();
        button.setAttribute('aria-pressed', String(active));
        if (id === 'sound') button.textContent = active ? 'Звук: вкл' : 'Звук: выкл';
        if (id === 'auto') button.textContent = active ? 'ИИ за игрока' : 'Авто-бой';
      });
    }
  }
  resize() {
    const scale = Math.min(devicePixelRatio, 1.65);
    this.width = innerWidth;
    this.height = innerHeight;
    this.canvas.width = Math.round(this.width * scale);
    this.canvas.height = Math.round(this.height * scale);
    this.ctx.setTransform(scale, 0, 0, scale, 0, 0);
  }
  draw(input: InputManager, battle: Battle, camera: Camera, debuggerUI: AIDebugger, dt: number) {
    const hero = battle.player;
    if (!hero || this.match.hidden) return;
    this.ctx.clearRect(0, 0, this.width, this.height);
    for (const f of battle.fighters) {
      if (!battle.visibleToPlayer(f)) continue;
      this.anchor.set(f.position.x, 2.25 + f.height, f.position.y).project(camera);
      const x = (this.anchor.x + 1) * this.width / 2;
      const y = (1 - this.anchor.y) * this.height / 2;
      if (x < 0 || x > this.width || y < 0 || y > this.height) continue;
      const ratio = Math.max(0, f.hp / f.maxHp);
      this.ctx.fillStyle = '#05070be8';
      this.ctx.fillRect(x - 26, y - 6, 52, 12);
      this.ctx.fillStyle = '#2b3242';
      this.ctx.fillRect(x - 24, y - 4, 48, 8);
      this.ctx.fillStyle = cssColor(f);
      this.ctx.fillRect(x - 24, y - 4, 48 * ratio, 8);
      this.ctx.strokeStyle = f === hero ? '#f4e2bd' : '#000000c4';
      this.ctx.lineWidth = 1;
      this.ctx.strokeRect(x - 26, y - 6, 52, 12);
      for (let segment = 0; segment < 3; segment++) {
        const left = x - 24 + segment * 16;
        this.ctx.fillStyle = '#05070bc4';
        this.ctx.fillRect(left, y + 8, 15, 4);
        this.ctx.fillStyle = f.tactics.parry > 0 ? '#ffe9b8' : '#57e0cb';
        this.ctx.fillRect(left, y + 8, 15 * Math.max(0, Math.min(1, f.tactics.stamina - segment)), 4);
      }
      if (f.tactics.posture > 0 || f.tactics.vulnerable > 0) {
        this.ctx.fillStyle = f.tactics.vulnerable > 0 ? '#ff6a2e' : '#eaa45a';
        this.ctx.fillRect(x - 24, y + 14, 48 * (f.tactics.vulnerable || f.tactics.posture), 3);
      }
      if (!debuggerUI.enabled) {
        this.ctx.font = '800 11px system-ui';
        this.ctx.textAlign = 'center';
        this.ctx.lineWidth = 4;
        this.ctx.strokeStyle = '#04060a';
        this.ctx.fillStyle = cssColor(f);
        const label = (f === hero ? 'Ты' : names(f)) + '  ' + f.definition.name.toUpperCase();
        this.ctx.strokeText(label, x, y - 12);
        this.ctx.fillText(label, x, y - 12);
      }
      debuggerUI.callout(this.ctx, f, x, y);
    }
    this.lockMarker(battle, hero, camera);
    this.minimap.draw(this.ctx, battle, camera, this.width, this.height);
    if (hero.tactics.combo > 1) {
      const text = '×' + hero.tactics.combo + ' комбо';
      this.ctx.textAlign = 'center';
      this.ctx.font = '900 21px system-ui';
      this.ctx.lineWidth = 4;
      this.ctx.strokeStyle = '#05070b';
      this.ctx.fillStyle = '#ffd28a';
      this.ctx.strokeText(text, this.width / 2, this.height * .30);
      this.ctx.fillText(text, this.width / 2, this.height * .30);
    }
    debuggerUI.draw(this.ctx, camera, this.width, this.height, battle.activeBots);
    battle.damageNumbers.draw(this.ctx, camera, this.width, this.height, dt);
    if (!battle.auto && (this.touch.matches || input.left)) {
      const edge = Math.max(49, this.width * .072);
      const baseline = this.height - Math.max(86, this.height * .18);
      this.stick(input.left ?? { x: edge, y: baseline, dx: 0, dy: 0 }, 'ХОДЬБА', !!input.left);
    }
    this.skillKey.hidden = this.skill.hidden = this.attack.hidden = battle.auto;
    this.skill.setAttribute('aria-disabled', String(!hero.canSkill));
    this.skillValue.textContent = hero.tactics.skill > 0 ? Math.ceil(hero.tactics.skill) + 'с' : 'ГОТОВ';
    this.attack.setAttribute('aria-disabled', String(!hero.canAttack));
    this.jump.hidden = this.dash.hidden = this.ultimate.hidden = battle.auto;
    this.jump.toggleAttribute('data-cooling', !hero.canJump);
    this.dash.toggleAttribute('data-cooling', !hero.canDash);
    this.ultimate.setAttribute('aria-disabled', String(!hero.canSuper));
    this.ultimate.toggleAttribute('data-ready', hero.charge >= 100);
    this.charge.textContent = Math.floor(hero.charge) + '%';
    const left = Math.ceil(battle.match.remaining);
    this.timer.textContent = String(Math.floor(left / 60)).padStart(2, '0') + ':' + String(left % 60).padStart(2, '0');
    this.district.textContent = districtAt(hero.position).title.toUpperCase();
    const field = battle.field?.status();
    this.field.hidden = !field?.active;
    if (field?.active) {
      this.field.dataset.tone = field.tone;
      this.field.style.setProperty('--field-progress', (field.progress * 100).toFixed(1) + '%');
      this.fieldName.textContent = field.name;
      this.fieldDetail.textContent = field.detail;
      this.fieldTimer.textContent = Math.ceil(field.seconds) + ' с';
    }
    this.kills.textContent = hero.kills + ' / ' + KILL_LIMIT;
    this.place.textContent = 'МЕСТО ' + battle.match.place(hero) + '/' + battle.fighters.length;
    const leader = battle.match.leader;
    this.leader.textContent = leader ? names(leader) + ' · ' + leader.kills : '—';
    this.respawn.hidden = hero.alive;
    if (!hero.alive) this.respawn.textContent = 'Возрождение через ' + Math.ceil(hero.respawn) + ' с';
    else if (hero.protection > 0) {
      this.respawn.hidden = false;
      this.respawn.textContent = 'Защита после возрождения · ' + Math.ceil(hero.protection) + ' с';
    }
  }
  /** Thin brackets around the enemy that an ability will strike. */
  private lockMarker(battle: Battle, hero: Battle['player'], camera: Camera) {
    if (!hero) return;
    let best = Infinity, target: Battle['fighters'][number] | undefined;
    for (const f of battle.fighters) {
      if (f === hero || !f.alive || !battle.visibleToPlayer(f)) continue;
      const distance = f.position.distanceToSquared(hero.position);
      if (distance < best) { best = distance; target = f; }
    }
    if (!target) return;
    this.anchor.set(target.position.x, 1.55 + target.height, target.position.y).project(camera);
    const x = (this.anchor.x + 1) * this.width / 2;
    const y = (1 - this.anchor.y) * this.height / 2;
    if (x < 0 || x > this.width || y < 0 || y > this.height) return;
    const inReach = best <= (hero.definition.attack.reach + 1.9) ** 2;
    const size = 15;
    const c = this.ctx;
    c.save();
    c.strokeStyle = inReach ? cssColor(hero) : '#ffffff5c';
    c.lineWidth = inReach ? 2 : 1.4;
    c.beginPath();
    for (const [sx, sy] of [[-1, -1], [1, -1], [1, 1], [-1, 1]] as const) {
      c.moveTo(x + sx * size, y + sy * size - sy * 7);
      c.lineTo(x + sx * size, y + sy * size);
      c.lineTo(x + sx * size - sx * 7, y + sy * size);
    }
    c.stroke();
    c.restore();
  }
  private stick(s: { x: number; y: number; dx: number; dy: number }, label: string, active: boolean) {
    const c = this.ctx;
    c.lineWidth = 2;
    c.fillStyle = '#070a10b8';
    c.strokeStyle = active ? '#e4be8b' : '#b88f5c99';
    c.beginPath();
    c.arc(s.x, s.y, 40, 0, Math.PI * 2);
    c.fill();
    c.stroke();
    c.fillStyle = active ? '#dfb178e8' : '#bd9c7588';
    c.beginPath();
    c.arc(s.x + s.dx * .70, s.y + s.dy * .70, active ? 18 : 10, 0, Math.PI * 2);
    c.fill();
    if (!active) {
      c.textAlign = 'center';
      c.font = '800 10px system-ui';
      c.fillStyle = '#fff6db';
      c.fillText(label, s.x, s.y + 27);
    }
  }
}
