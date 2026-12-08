import { MathUtils, Vector2 } from 'three';
import { shadowWindup } from './ShadowDuel';
import { buildMove, type Cut } from './BuildMoves';
import type { Action, Fighter } from './Fighter';
import type { Battle } from './Battle';

const duration = .052;
const unit = (v: number) => MathUtils.clamp(v, 0, 1);
const movement = new Vector2();

export function windupLeft(f: Fighter, a: Action) {
  const move = buildMove(f.build, a);
  if (!move) return shadowWindup(a);
  const next = move.cuts.find(c => a.elapsed < c.at + duration);
  return Math.max(0, (next?.at ?? 0) - a.elapsed);
}

export function animateAttack(f: Fighter, a: Action, old: number, battle: Battle) {
  const move = buildMove(f.build, a);
  if (!move) return battle.shadow.advance(f, a, old, battle);
  const t = a.elapsed;
  let last: Cut | undefined;
  for (const cut of move.cuts) if (t >= cut.at) last = cut;
  const next = move.cuts.find(c => t < c.at);
  const pulse = last && (!next || t - last.at < .095) ? last : next;
  if (move.field && !a.anchor) {
    a.anchor = battle.aimPoint(f.position, f.facing, move.field, new Vector2());
    battle.effects.bursts.spawn('seal', a.anchor, f.yaw, f.definition.color, 2.62, move.cuts[0].at + .03);
  }
  if (move.surge) {
    const [from, to, speed] = move.surge;
    const delta = Math.min(t, to) - Math.max(old, from);
    if (delta > 0) {
      battle.move(f, movement.copy(f.facing).multiplyScalar(speed * delta));
      f.model.root.position.x = f.position.x;
      f.model.root.position.z = f.position.y;
    }
  }
  if (pulse) {
    const lead = move.pose === 'cleave' ? .025 : .019;
    const wind = pulse === move.cuts[0] ? pulse.at : .085;
    const raised = unit(1 - (pulse.at - lead - t) / Math.max(.03, wind - lead));
    const release = unit((t - pulse.at + lead) / (duration + lead));
    const charge = raised ** 2 * (1 - release);
    const age = Math.max(0, t - pulse.at);
    const recovery = next ? Math.max(.032, next.at - pulse.at - .045) : Math.max(.13, move.end - pulse.at);
    const follow = Math.cos(unit(age / recovery) * Math.PI * .5);
    const snap = release * follow;
    const spin = unit((t - pulse.at + lead) / (.088 + lead));
    f.model.perform(move.pose, charge, snap, pulse.side, spin * spin * (3 - 2 * spin));
    if (charge > .52) battle.focus(f);
  }
  const reached = (cut: Cut) => cut.reach * (a.tech ? f.passive.reachMul : 1);
  for (const cut of move.cuts) {
    const triggered = old < cut.at && t >= cut.at;
    if (triggered) {
      f.hitSet.clear();
      battle.releaseFx(f, cut, a.anchor);
      battle.play(move.cue, f.position);
      if (cut.shot === 'fan') battle.shadow.launch(f);
      else if (cut.shot) battle.projectiles.fire(f, reached(cut), cut.damage, cut.shot === 'pierce');
      if (cut.shape === 'pillar') {
        battle.effects.bursts.spawn('ring', a.anchor!, f.yaw, f.definition.color, 2.68, .47, 1);
        battle.particles.burst(a.anchor!.x, .24, a.anchor!.y, 'stone', f.facing.x, f.facing.y);
      }
    }
    if (cut.shot || t < cut.at || t >= cut.at + duration) continue;
    strike(f, cut, reached(cut), a.anchor, battle);
    if (!cut.wave) battle.trace(f);
  }
  return t >= move.end;
}

function strike(f: Fighter, c: Cut, reach: number, anchor: Vector2 | undefined, battle: Battle) {
  const center = c.angle ?? 0;
  battle.strike(f, reach, center - c.arc / 2, center + c.arc / 2, c.damage, {
    push: c.push, posture: c.posture, wave: c.wave, tip: c.tip, slow: c.slow, origin: anchor,
  });
}
