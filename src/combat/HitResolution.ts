import { Vector2 } from 'three';
import type { Cue } from '../core/SoundManager';
import type { Battle } from './Battle';
import type { BeatHandler } from './CombatEffects';
import type { Fighter } from './Fighter';

export type Impact = {
  owner: Fighter; foe: Fighter; amount: number; direction: Vector2;
  push?: number; slow?: number; critical?: boolean; ultimate?: boolean; posture?: number;
  projectile?: boolean; burning?: boolean; dot?: boolean; environment?: boolean;
  quiet?: boolean; contactTime?: boolean; windup?: boolean; victimSerial?: number;
};

export class HitResolution {
  constructor(private battle: Battle, private sound?: (cue: Cue, p: Vector2) => void, private beat?: BeatHandler) {}

  parry(owner: Fighter, foe: Fighter) {
    if (foe.tactics.parry <= 0 || !foe.alive || foe.protection > 0) return false;
    foe.tactics.perfect();
    if (owner.alive) {
      owner.interrupt(.6);
      owner.tactics.signal('ОГЛУШЁН');
    }
    const b = this.battle;
    b.effects.anime.ring(foe.position, 0xffd685, 1.99);
    b.effects.bursts.impact(foe.position, foe.yaw, 0xffd685, true);
    b.particles.burst(foe.position.x, 1.3, foe.position.y, 'steel', 0, 0);
    this.sound?.('parry', foe.position);
    if (b.visibleToPlayer(foe)) this.beat?.('parry', foe.position);
    return true;
  }

  apply(h: Impact) {
    const { owner, foe, direction: d } = h;
    if (!foe.alive || foe.protection > 0) return false;
    if (!h.contactTime && !h.dot && !h.environment && this.parry(owner, foe)) return h.projectile ? 'parry' as const : false;
    const counter = !h.dot && !h.environment && (h.windup ?? foe.windupLeft > 0);
    const force = h.push ?? 0;
    const exposed = foe.tactics.vulnerable > 0;
    const amount = h.amount * (counter ? 1.3 : 1) * (exposed ? 1.20 : 1) * (h.dot || h.environment ? 1 : owner.tactics.comboDamage);
    const seen = this.battle.visibleToPlayer(foe);
    const damage = foe.take(amount, d, force, h.slow ?? 0);
    if (damage <= 0) return false;
    const b = this.battle;
    if (owner !== foe) {
      const helper = foe.tactics.lastHitBy;
      if (!foe.alive && helper && helper !== owner && b.elapsed - foe.tactics.lastHitAt < 6) helper.tactics.assists++;
      foe.tactics.lastHitBy = owner;
      foe.tactics.lastHitAt = b.elapsed;
      if (!h.dot && !h.environment) owner.tactics.land();
      owner.damageDealt += damage;
      if (!h.ultimate) owner.charge = Math.min(100, owner.charge + damage * 1.04);
      if (!foe.alive) owner.kills++;
    }
    if (seen && !h.quiet) b.damageNumbers.add(foe.position, damage, !!h.critical, 2.32, counter ? 'counter' : h.dot ? 'fire' : undefined);
    if (!foe.alive) b.gear.spawn(foe);
    if (counter) {
      owner.tactics.counters++;
      owner.tactics.signal('КОНТР-УДАР!');
      if (foe.alive && (h.victimSerial === undefined || foe.tactics.serial === h.victimSerial)) foe.interrupt(.14);
    }
    if (foe.alive) {
      if (h.burning) foe.tactics.ignite(owner);
      if (foe.tactics.stagger(h.posture ?? 0)) {
        foe.interrupt(.22);
        foe.knock.addScaledVector(d, 9.5);
        b.effects.anime.ring(foe.position, 0xffd685, 1.7);
        if (seen) this.beat?.('breakGuard', foe.position);
      }
    }
    if (h.dot || h.quiet) return false;
    this.sound?.(h.critical || h.projectile || foe.build === 'ember' ? 'metal' : 'body', foe.position);
    if (seen) b.effects.bursts.impact(foe.position, Math.atan2(d.x, d.y), counter ? 0xffa550 : owner.definition.color, !!(h.ultimate || h.critical || counter));
    if (h.ultimate) this.sound?.('thump', foe.position);
    if (seen && (h.ultimate || h.critical && amount >= 23)) this.beat?.('powerHit', foe.position);
    b.particles.burst(foe.position.x - d.x * .2, 1.08, foe.position.y - d.y * .2, 'steel', d.x, d.y);
    if (owner === b.player || foe === b.player) b.shake(force > 5 ? .32 : .19);
    return false;
  }
}
