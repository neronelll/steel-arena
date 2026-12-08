import { Scene, Vector2, Vector3 } from 'three';
import type { Fighter } from './Fighter';
import { callsigns } from './FreeForAll';
import type { Cut } from './BuildMoves';
import { StrikeBursts } from '../vfx/StrikeBursts';
import { AnimeEffects } from '../vfx/AnimeEffects';
import type { ParticleSystem } from '../vfx/ParticleSystem';

export type Beat = 'ultimate' | 'powerHit' | 'clash' | 'parry' | 'breakGuard' | 'shadowStart' | 'shadowHit';
export type BeatHandler = (cue: Beat, position: Vector2, actor?: Fighter) => void;

export class CombatEffects {
  readonly bursts: StrikeBursts;
  readonly anime: AnimeEffects;
  private echoAt = new Float64Array(callsigns.length).fill(-1);
  private echoCount = new Uint8Array(callsigns.length);
  private focusAt = new Float64Array(callsigns.length).fill(-1);
  private point = new Vector3();
  constructor(scene: Scene, private particles: ParticleSystem) { this.anime = new AnimeEffects(scene); this.bursts = new StrikeBursts(scene); }
  clear() { this.anime.clear(); this.bursts.clear(); this.echoAt.fill(-1); this.echoCount.fill(0); this.focusAt.fill(-1); }
  focus(actor: Fighter, t: number) {
    if (t - this.focusAt[actor.id] < .065) return;
    this.focusAt[actor.id] = t;
    const p = actor.model.blades[0].tip.getWorldPosition(this.point);
    this.particles.burst(p.x, p.y, p.z, 'focus', -actor.facing.x, -actor.facing.y);
  }
  tick(actor: Fighter, t: number, visible: boolean) {
    if (!actor.alive || !actor.echoing) { this.echoCount[actor.id] = 0; return; }
    if (!visible || !actor.echoReady || this.echoCount[actor.id] >= 4 || t - this.echoAt[actor.id] < .042) return;
    this.echoAt[actor.id] = t;
    this.echoCount[actor.id]++;
    this.anime.echo(actor);
    if (actor.dashLeft > .053 && actor.dashLeft < .096) this.anime.ring(actor.position, actor.definition.color, .74);
  }
  dash(actor: Fighter) {
    this.bursts.spawn('wake', actor.position, actor.yaw, actor.definition.color, 2.28, .26, .63, 1, actor.height);
    if (!actor.height) this.bursts.spawn('smoke', actor.position, actor.yaw, 0x9186a7, .97, .35);
    this.anime.ring(actor.position, actor.definition.color, .95);
  }
  leap(actor: Fighter, landing: boolean) {
    this.bursts.spawn('smoke', actor.position, actor.yaw, 0x9a8fa8, landing ? 1.17 : .78, landing ? .42 : .28);
    this.bursts.spawn('ring', actor.position, 0, actor.definition.color, landing ? 1.16 : .73, .22);
    if (landing) this.particles.burst(actor.position.x, .09, actor.position.y, 'dust', -actor.facing.x, -actor.facing.y);
  }
  release(actor: Fighter, cut: Cut, anchor = actor.position) {
    const { color } = actor.definition;
    const angle = actor.yaw + (cut.angle ?? 0);
    const size = cut.size ?? cut.reach * 1.16;
    this.bursts.spawn(cut.shape, anchor, angle, color, size, actor.ultimateActive ? .46 : .28,
      actor.ultimateActive ? 1 : .15, cut.side, actor.height);
    if (cut.shape === 'crescent' && actor.build === 'crescent' && !actor.ultimateActive) {
      this.bursts.spawn('crescent', anchor, angle + .13, 0x65b6ff, size * 1.08, .30, .11, cut.side, actor.height - .65);
    }
    if (cut.shape === 'fissure') this.bursts.spawn('drop', anchor, angle, 0x68dcd6, 2.14, .30, .30, -1, actor.height);
    if (actor.build === 'specter' && cut.shape === 'cross') {
      this.bursts.spawn('wake', anchor, angle, 0x587fff, 2.26, .24, .80, 1, actor.height);
      this.bursts.spawn('cross', anchor, angle + 1.5, 0x98caff, 1.47, .24, .54, 1, actor.height);
    }
    if (actor.build === 'crescent' && actor.ultimateActive && cut.at > .55) {
      this.bursts.spawn('orbit', anchor, angle, color, 3.79, .52, 1, 1, actor.height);
    }
  }
  clash(p: Vector2, d: Vector2) {
    const yaw = Math.atan2(d.x, d.y);
    this.bursts.impact(p, yaw, 0xd5e9ff, true);
    this.bursts.spawn('ring', p, yaw, 0x86b9ff, 3.28, .49, 1);
    for (const sign of [-1, 1]) this.particles.burst(p.x, 1.18, p.y, 'steel', d.x * sign, d.y * sign);
  }
}

export function traceWeapon(actor: Fighter, a: Vector3, b: Vector3, blade?: number) {
  actor.model.blades.forEach((part, i) => {
    if (blade === undefined || blade === i) (i === 0 ? actor.trail : actor.secondaryTrail)
      ?.sample(part.base.getWorldPosition(a), part.tip.getWorldPosition(b));
  });
}

export function tintTrails(actor: Fighter) {
  actor.trail?.edgeTint.setHex(actor.definition.color);
  actor.secondaryTrail?.edgeTint.setHex(actor.definition.color);
}
