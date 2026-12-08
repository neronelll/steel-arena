import { Vector2 } from 'three';
import type { Battle } from '../combat/Battle';
import type { Fighter } from '../combat/Fighter';

const scratch = new Vector2();

export class BotTactics {
  private push = new Vector2();
  private offset = new Vector2();
  private aim = new Vector2();
  private candidate = new Vector2();
  private parryTried = -1;
  private dodge = new Vector2();

  constructor(private actor: Fighter) {}

  separate(move: Vector2, battle: Battle) {
    const actor = this.actor;
    this.push.set(0, 0);
    for (const ally of battle.fighters) {
      if (ally === actor || !ally.alive) continue;
      this.offset.subVectors(actor.position, ally.position);
      const distance = this.offset.length();
      if (distance > 1.13) continue;
      if (distance < .001) this.offset.set(actor.id < ally.id ? -1 : 1, 0);
      else this.offset.multiplyScalar(1 / distance);
      this.push.addScaledVector(this.offset, (1 - distance / 1.13) * .81);
    }
    move.add(this.push.clampLength(0, 1.15));
  }

  dodgeVector(battle: Battle, side: number) {
    const actor = this.actor;
    if (!actor.canDash || actor.protection > 0 || actor.tactics.stamina < (actor.hp > 32 ? 1.65 : 1)) return;
    if (!battle.projectiles.incoming(actor, this.dodge, battle)) {
      let closest = Infinity;
      for (const foe of battle.fighters) {
        if (foe === actor || !foe.threatening || !battle.canSee(actor, foe)) continue;
        this.offset.subVectors(actor.position, foe.position);
        const length = this.offset.length();
        if (length < .001 || length > foe.definition.attack.reach + .55 || length >= closest) continue;
        if (foe.facing.dot(this.offset.multiplyScalar(1 / length)) < .57 || !battle.lineClear(foe.position, actor.position, true)) continue;
        closest = length;
        this.dodge.set(this.offset.x * .60 + this.offset.y * side * .8, this.offset.y * .60 - this.offset.x * side * .8);
      }
      if (closest === Infinity) return;
    }
    battle.physics.steer(actor, this.dodge, side, this.offset);
    return this.dodge.normalize();
  }

  timedParry(battle: Battle, chance: number) {
    const me = this.actor;
    if (!me.canDash || me.protection > 0 || battle.elapsed < this.parryTried) return;
    for (const foe of battle.fighters) {
      const wind = foe.windupLeft;
      if (foe === me || wind < .035 || wind > .15 || !battle.canSee(me, foe)) continue;
      this.offset.subVectors(me.position, foe.position);
      const distance = this.offset.length();
      if (distance < .5 || distance > foe.definition.attack.reach + .55) continue;
      if (foe.facing.dot(this.offset.multiplyScalar(1 / distance)) < .61 || !battle.lineClear(foe.position, me.position)) continue;
      this.parryTried = battle.elapsed + wind + .24;
      if (Math.random() < chance) return this.dodge.copy(this.offset).negate();
      return;
    }
  }

  ultimate(battle: Battle) {
    const actor = this.actor;
    if (!actor.canSuper) return;
    const range = Math.min(actor.definition.ultimate.reach, 17);
    const radial = actor.build === 'crescent';
    const minDot = actor.build === 'jade' ? .992 : .84;
    const foes = battle.fighters.filter(f => f !== actor && f.protection <= 0 &&
      battle.canSee(actor, f) && actor.position.distanceToSquared(f.position) <= range ** 2 &&
      battle.lineClear(actor.position, f.position, true));
    let best = 0;
    for (const foe of foes) {
      this.candidate.subVectors(foe.position, actor.position).normalize();
      if (actor.build === 'ember' && (foe.position.distanceToSquared(actor.position) < 2.1 ** 2 ||
          !battle.lineClear(actor.position, foe.position))) continue;
      const together = radial ? foes.length : foes.filter(other => actor.build === 'ember' ?
        other.position.distanceToSquared(foe.position) < 2.15 ** 2 :
        scratch.subVectors(other.position, actor.position).normalize().dot(this.candidate) >= minDot).length;
      const low = foe.hp <= Math.max(25, foe.maxHp * .28);
      if (actor.build === 'shadow') {
        if (foe.hp > 81 || foe.tactics.parry > 0) continue;
        const score = 2 + (81 - foe.hp) / 81;
        if (score > best) { best = score; this.aim.copy(this.candidate); }
        continue;
      }
      if (together < 2 && !low) continue;
      const score = together + Number(low) * .5;
      if (score > best) {
        best = score;
        this.aim.copy(this.candidate);
      }
    }
    return best > 0 ? this.aim : undefined;
  }
}
