import { Scene, Vector2 } from 'three';
import type { Assassin } from '../classes/Assassin';
import type { Cue } from '../core/SoundManager';
import { ShadowFX } from '../vfx/ShadowFX';
import type { Battle } from './Battle';
import type { BeatHandler } from './CombatEffects';
import type { Action, Fighter } from './Fighter';
import { TwinKunai } from './TwinKunai';

const OPEN = .37, MARK = OPEN + 1, COUNT = 14, STEP = .034;
const clamp = (x: number) => Math.max(0, Math.min(1, x));
const pose = (t: number, when: number, hold = .12) => clamp((t - when) / .062) * (1 - clamp((t - when - hold) / .17));

export function shadowHidden(a?: Action) {
  return !!a?.super && (a.elapsed < .315 || !!a.mark && a.elapsed >= .49 && a.elapsed < MARK);
}
export function shadowWindup(a: Action) {
  const t = a.elapsed;
  return Math.max(0, (a.super ? OPEN : a.tech ? .235 : t >= .285 ? .376 : .151) - t);
}

export class ShadowDuel {
  readonly fx: ShadowFX;
  private kunai: TwinKunai;
  private d = new Vector2();
  private destination = new Vector2();
  private offset = new Vector2();
  constructor(scene: Scene, private sound?: (cue: Cue, p: Vector2) => void, private beat?: BeatHandler) {
    this.fx = new ShadowFX(scene);
    this.kunai = new TwinKunai(scene, this.fx);
  }
  launch(f: Fighter) { this.kunai.launch(f); }
  clear() { this.kunai.clear(); this.fx.clear(); }
  update(dt: number, battle: Battle) { this.kunai.update(dt, battle); }
  target(actor: Fighter, aim: Vector2, battle: Battle) {
    let best: Fighter | undefined, rank = Infinity;
    for (const f of battle.fighters) {
      if (f === actor || !battle.canSee(actor, f) || f.protection > 0) continue;
      this.d.subVectors(f.position, actor.position);
      const distance = this.d.length();
      if (distance > actor.definition.ultimate.reach || distance < .001 || !battle.lineClear(actor.position, f.position, true)) continue;
      const alignment = this.d.multiplyScalar(1 / distance).dot(aim);
      const score = distance + (1 - alignment) * 7.5;
      if (alignment > .57 && score < rank) { best = f; rank = score; }
    }
    return best;
  }
  advance(f: Fighter, a: Action, old: number, b: Battle) {
    const model = f.model;
    const t = a.elapsed;
    const at = (beat: number) => old < beat && t >= beat;
    if (a.super) return this.ultimate(f, a, old, b, model);
    if (a.tech) {
      model.perform('throw', t < .235 ? clamp(t / .235) : 0, pose(t, .235, .29));
      if (at(.235)) {
        this.kunai.launch(f);
        this.fx.spawn('rift', f.position, f.yaw + Math.PI / 2, 1.07, .27, .88);
        this.sound?.('kunai', f.position);
      }
      return t >= .65;
    }
    const second = t >= .285, hit = second ? .376 : .151;
    if (at(.285)) f.hitSet.clear();
    const wind = second ? .285 : 0;
    if (t >= wind && t < hit && (t - wind) / (hit - wind) > .58) b.focus(f);
    model.perform(second ? 'kick' : 'slash', t < hit ? clamp((t - wind) / (hit - wind)) : 0, pose(t, hit));
    if (at(hit)) {
      this.offset.copy(f.position).addScaledVector(f.facing, second ? .60 : .48);
      this.fx.spawn('blade', this.offset, -f.yaw + (second ? -.78 : .53), second ? 1.92 : 1.37, .27, second ? .77 : 1.24);
      b.effects.bursts.spawn('crescent', f.position, f.yaw, f.definition.color, second ? 2.03 : 1.77, .23, .04, second ? -1 : 1);
      this.sound?.(second ? 'shadowKick' : 'shadowCut', f.position);
    }
    if (t >= hit && t < hit + .057) {
      b.strike(f, second ? 1.86 : 1.59, second ? -.87 : -.58, second ? .87 : .58, second ? 19 : 14,
        { push: second ? 4.65 : 1.10, flank: true, posture: second ? .19 : 0 });
      if (!second) b.trace(f, 0);
    }
    return t >= .69;
  }
  private jumpBehind(f: Fighter, target: Fighter, b: Battle) {
    for (const angle of [0, .45, -.45, .90, -.90]) {
      this.d.copy(target.facing).rotateAround(origin, angle);
      this.destination.copy(target.position).addScaledVector(this.d, -1.02);
      const free = [-.34, .34].every(n => {
        this.offset.set(this.destination.x + n, this.destination.y);
        return !b.projectileObstacle(this.offset, false) && !b.projectileObstacle(this.offset.set(this.destination.x, this.destination.y + n), false);
      });
      if (!free || !b.lineClear(target.position, this.destination, false)) continue;
      this.offset.subVectors(this.destination, f.position);
      b.move(f, this.offset);
      f.face(this.d.subVectors(target.position, f.position).normalize());
      f.model.poseBody(0, origin, 0, f.yaw);
      return true;
    }
    return false;
  }
  private ultimate(f: Fighter, a: Action, old: number, b: Battle, model: Assassin) {
    const t = a.elapsed, target = a.target;
    const at = (beat: number) => old < beat && t >= beat;
    if (old === 0) {
      this.fx.spawn('rift', f.position, .52, 1.8, .37, .92);
      this.fx.spawn('burst', f.position, f.yaw, 1.24, .38);
      this.sound?.('shadowVanish', f.position);
      if (f === b.player || target === b.player) this.beat?.('shadowStart', f.position, f);
    }
    if (!target?.alive || target.protection > 0) return true;
    if (at(.315)) {
      if (f.position.distanceToSquared(target.position) > (f.definition.ultimate.reach + 1.8) ** 2 || !this.jumpBehind(f, target, b)) {
        f.charge += 60;
        return true;
      }
      this.fx.spawn('rift', f.position, -.55, 1.57, .35, 1.05);
    }
    if (t >= .315 && t < .49) model.perform('stab', t < OPEN ? .86 : 0, pose(t, OPEN));
    if (at(OPEN)) {
      if (f.position.distanceToSquared(target.position) > 2.45 ** 2) return true;
      this.d.subVectors(target.position, f.position).normalize();
      const hp = target.hp;
      b.hits.apply({ owner: f, foe: target, amount: 21, direction: this.d, critical: true, ultimate: true,
        windup: false, quiet: true });
      if (target.hp >= hp) return true;
      a.mark = true;
      target.tactics.signal('МЕТКА ТЕНИ');
      this.fx.spawn('blade', target.position, -f.yaw + .48, 1.91, .30, 1.16);
      this.sound?.('shadowCut', target.position);
      if (!target.alive) return true;
      b.damageNumbers.add(target.position, hp - target.hp, true, 2.46, 'shadow');
      this.fx.spawn('seal', target.position, .1, 1.45, 1.08, .11, target.position);
    }
    if (at(MARK) && a.mark) {
      if (f.position.distanceToSquared(target.position) <= 9.5 ** 2) this.jumpBehind(f, target, b);
      this.fx.spawn('burst', target.position, .31, 2.70, .48, .10);
      this.fx.spawn('seal', target.position, .52, 2.3, .50, .26);
      b.effects.bursts.spawn('pillar', target.position, f.yaw, f.definition.color, 1.57, .41, 1);
      b.effects.bursts.spawn('cross', target.position, f.yaw, f.definition.color, 1.98, .30, 1);
      this.sound?.('shadowFlurry', target.position);
      if (f === b.player || target === b.player) this.beat?.('shadowHit', target.position);
    }
    if (a.mark && t >= MARK && t < MARK + COUNT * STEP + .20) {
      const cut = Math.floor((t - MARK) / STEP);
      const slice = (t - MARK) / STEP - cut;
      model.perform('flurry', .32 * (1 - slice), .25 + .75 * Math.sin(slice * Math.PI), cut % 2 ? -1 : 1);
      if (cut < COUNT) b.trace(f);
      if (cut < COUNT && old < MARK + cut * STEP) {
        const angle = cut * 2.399963;
        const final = cut === COUNT - 1;
        this.offset.set(target.position.x + Math.cos(angle) * .28, target.position.y + Math.sin(angle) * .28);
        this.fx.spawn('blade', this.offset, angle, final ? 3.14 : 1.57 + (cut % 3) * .23,
          final ? .42 : .22, .58 + (cut % 4) * .29);
        if (cut % 3 === 0) {
          this.fx.spawn('wake', target.position, angle - .30, 2.25, .20, 1.36);
          b.effects.bursts.spawn('cross', this.offset, angle, f.definition.color, 1.1 + (cut % 4) * .28, .23, .4);
        }
        this.d.set(Math.cos(angle), Math.sin(angle));
        if (final) this.d.subVectors(target.position, f.position).normalize();
        const hp = target.hp;
        const serial = f.tactics.serial;
        b.hits.apply({ owner: f, foe: target, amount: final ? 17 : 3.35, direction: this.d,
          push: final ? 8.2 : 0, ultimate: true, windup: false, quiet: true });
        if (f.tactics.serial !== serial) return true;
        a.damage = (a.damage ?? 0) + hp - target.hp;
        if (final || !target.alive) {
          this.fx.spawn('burst', target.position, angle, 3.15, .55, .28);
          this.sound?.('shadowEnd', target.position);
          b.damageNumbers.add(target.position, a.damage, true, 2.55, 'shadow');
          if (f === b.player || target === b.player) b.shake(.29);
          if (f === b.player || target === b.player) this.beat?.('shadowHit', target.position);
        }
      }
    }
    return t >= MARK + COUNT * STEP + .27;
  }
}
const origin = new Vector2();
