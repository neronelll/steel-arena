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
      this.ctx.fillStyle = '#13232ee8';
      this.ctx.fillRect(x - 21, y - 4, 42, 8);
      this.ctx.fillStyle = cssColor(f);
      this.ctx.fillRect(x - 19, y - 2, 38 * f.hp / f.maxHp, 4);
      for (let segment = 0; segment < 3; segment++) {
        const left = x - 19 + segment * 13;
        this.ctx.fillStyle = '#111824de';
        this.ctx.fillRect(left, y + 5, 12, 3);
        this.ctx.fillStyle = f.tactics.parry > 0 ? '#ffe19c' : '#5bddc7';
        this.ctx.fillRect(left, y + 5, 12 * Math.max(0, Math.min(1, f.tactics.stamina - segment)), 3);
      }
      if (f.tactics.posture > 0 || f.tactics.vulnerable > 0) {
        this.ctx.fillStyle = f.tactics.vulnerable > 0 ? '#ff7539' : '#e5a159';
        this.ctx.fillRect(x - 19, y + 10, 38 * (f.tactics.vulnerable || f.tactics.posture), 2);
      }
      if (!debuggerUI.enabled) {
        this.ctx.font = '700 10px system-ui';
        this.ctx.textAlign = 'center';
        this.ctx.lineWidth = 3;
        this.ctx.strokeStyle = '#16131d';
        this.ctx.fillStyle = cssColor(f);
        const label = (f === hero ? 'Ты' : names(f)) + ' · ' + f.definition.name;
        this.ctx.strokeText(label, x, y - 8);
        this.ctx.fillText(label, x, y - 8);
      }
      debuggerUI.callout(this.ctx, f, x, y);
      if (f === hero) {
        this.ctx.strokeStyle = '#efce9e';
        this.ctx.lineWidth = 1;
        this.ctx.strokeRect(x - 21, y - 4, 42, 8);
      }
    }
    this.minimap.draw(this.ctx, battle, camera, this.width, this.height);
    if (hero.tactics.combo > 1) {
      const text = '×' + hero.tactics.combo + ' комбо';
      this.ctx.textAlign = 'center';
      this.ctx.font = '900 19px system-ui';
      this.ctx.lineWidth = 3;
      this.ctx.strokeStyle = '#151018';
      this.ctx.fillStyle = '#ffd28a';
      this.ctx.strokeText(text, this.width / 2, this.height * .32);
      this.ctx.fillText(text, this.width / 2, this.height * .32);
    }
    debuggerUI.draw(this.ctx, camera, this.width, this.height, battle.activeBots);
    battle.damageNumbers.draw(this.ctx, camera, this.width, this.height, dt);
    if (!battle.auto && (this.touch.matches || input.left || input.right)) {
      const edge = Math.max(49, this.width * .072);
      const baseline = this.height - Math.max(86, this.height * .18);
      const rightX = Math.min(this.width - 100, Math.max(this.width * .60, this.width - 177));
      this.stick(input.left ?? { x: edge, y: baseline, dx: 0, dy: 0 }, 'ХОДЬБА', !!input.left);
      this.stick(input.right ?? { x: rightX, y: baseline - 16, dx: 0, dy: 0 }, 'УДАР', !!input.right);
    }
    if (!battle.auto && input.superStick) this.stick(input.superStick, 'УЛЬТА', true, true);
    this.skillKey.hidden = this.skill.hidden = battle.auto;
    this.skill.setAttribute('aria-disabled', String(!hero.canSkill));
    this.skillValue.textContent = hero.tactics.skill > 0 ? Math.ceil(hero.tactics.skill) + 'с' : '◇';
    if (!battle.auto && input.skillStick) this.stick(input.skillStick, hero.definition.short, true, true);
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
  private stick(s: { x: number; y: number; dx: number; dy: number }, label: string, active: boolean, superStick = false) {
    const c = this.ctx;
    c.lineWidth = 1.5;
    c.fillStyle = '#12141ec4';
    c.strokeStyle = superStick ? '#eec0ff' : active ? '#e4be8b' : '#b88f5caa';
    c.beginPath();
    c.arc(s.x, s.y, 36, 0, Math.PI * 2);
    c.fill();
    c.stroke();
    c.fillStyle = superStick ? '#ce83fff0' : active ? '#dfb178e8' : '#bd9c7599';
    c.beginPath();
    c.arc(s.x + s.dx * .70, s.y + s.dy * .70, active ? 16 : 9, 0, Math.PI * 2);
    c.fill();
    if (!active) {
      c.textAlign = 'center';
      c.font = 'bold 9px system-ui';
      c.fillStyle = '#fff6db';
      c.fillText(label, s.x, s.y + 24);
    }
  }
}
