import { Vector2 } from 'three';
import { shotThroughFire } from '../world/FireZones';
import { districts } from '../world/Layout';
import { ATTACK_COST } from '../combat/TacticalState';
import { BotTactics } from './BotTactics';
import type { Battle } from '../combat/Battle';
import type { Command, Fighter } from '../combat/Fighter';

type State = 'Patrol' | 'Engage' | 'Flank' | 'Retreat';
export type Difficulty = 'easy' | 'normal' | 'hard';
const settings = { easy: { delay: 1.55, dodge: .48, retreat: .36, parry: .22 }, normal: { delay: 1, dodge: .19, retreat: .24, parry: .43 }, hard: { delay: .68, dodge: .07, retreat: .15, parry: .68 } };

export class BotController {
  state: State = 'Patrol';
  target?: Fighter;
  readonly destination = new Vector2();
  get fighter() { return this.actor; }
  private think = 0;
  private delay = .25;
  private readonly side: number;
  private readonly tactics: BotTactics;
  private readonly command: Command = { aim: new Vector2(), move: new Vector2() };
  private readonly lateral = new Vector2();
  private readonly waypoint = new Vector2();
  private readonly goal = new Vector2();
  private readonly scratch = new Vector2();
  private routeClock = 0;
  private patrol = 0;
  private patrolTime = 0;

  constructor(private actor: Fighter, private difficulty: Difficulty = 'normal') {
    this.tactics = new BotTactics(actor);
    this.side = actor.id % 2 === 0 ? 1 : -1;
    this.patrol = actor.id % districts.length;
  }

  update(dt: number, battle: Battle): Command {
    const me = this.actor;
    const c = this.command;
    const level = settings[this.difficulty];
    c.attack = c.super = c.skill = undefined;
    c.dash = c.jump = false;
    c.move.set(0, 0);
    if (!me.alive) {
      this.target = undefined;
      this.routeClock = 0;
      return c;
    }
    const ranged = me.build === 'jade';
    this.think -= dt;
    this.delay -= dt;
    if (this.think <= 0 || (this.target && !battle.canSee(me, this.target))) {
      this.think = (.17 + Math.random() * .12) * level.delay;
      let best = Infinity;
      this.target = undefined;
      for (const foe of battle.fighters) {
        if (foe === me || foe.protection > 0 || !battle.canSee(me, foe)) continue;
        const distance = foe.position.distanceTo(me.position);
        if (distance > 30) continue;
        const fire = ranged && shotThroughFire(me.position, foe.position) && battle.lineClear(me.position, foe.position);
        const rank = distance - (fire ? 2 : 0) - (1 - foe.hp / foe.maxHp) * 2.3 - foe.kills * .18;
        if (rank < best) { best = rank; this.target = foe; }
      }
    }
    const foe = this.target;
    const distance = foe ? me.position.distanceTo(foe.position) : Infinity;
    const clear = !!foe && battle.lineClear(me.position, foe.position, !ranged);
    const retreat = distance < me.definition.spacing + .9 && me.hp < me.maxHp * level.retreat;
    this.state = retreat ? 'Retreat' : foe ? 'Engage' : 'Patrol';
    if (!foe) {
      this.patrolTime -= dt;
      if (this.patrolTime <= 0 || me.position.distanceToSquared(districts[this.patrol].at) < 3.2) {
        this.patrolTime = 14 + me.id;
        this.patrol = (this.patrol + 1 + me.id % 2) % districts.length;
        this.routeClock = 0;
      }
    }
    this.goal.copy(foe?.position ?? districts[this.patrol].at);
    c.aim.copy(this.goal).sub(me.position).normalize();
    if (c.aim.lengthSq() < .001) c.aim.copy(me.facing);
    if (retreat) {
      c.move.copy(c.aim).negate().rotateAround(this.scratch.set(0, 0), this.side * .63);
    } else if (!foe || !clear) {
      this.routeClock -= dt;
      if (this.routeClock <= 0 || me.position.distanceToSquared(this.waypoint) < .24) {
        this.routeClock = .38;
        battle.routes.next(me.position, this.goal, this.waypoint);
      }
      c.move.subVectors(this.waypoint, me.position).multiplyScalar(.85).clampLength(0, 1);
    } else {
      this.routeClock = 0;
      const lateral = this.lateral.set(c.aim.y * this.side, -c.aim.x * this.side);
      const spacing = me.definition.spacing;
      if (ranged) {
        c.move.copy(c.aim).multiplyScalar(distance < spacing - .6 ? -.86 : distance > spacing + .8 ? .83 : .08)
          .addScaledVector(lateral, .32);
      } else {
        const flank = (me.build === 'shadow' || me.build === 'specter') && foe.facing.dot(c.aim) < .24 && distance < 5;
        if (flank) this.state = 'Flank';
        c.move.copy(c.aim).multiplyScalar(distance > spacing ? .96 : .10).addScaledVector(lateral, flank ? .76 : .24);
      }
    }
    this.tactics.separate(c.move, battle);
    battle.field?.avoid(me, c.move);
    const parry = this.tactics.timedParry(battle, level.parry);
    const dodge = parry ?? this.tactics.dodgeVector(battle, this.side);
    if (dodge && (parry || this.think <= .28 - level.dodge * .55)) {
      c.dash = true;
      c.move.copy(dodge);
      this.delay = Math.max(this.delay, .17);
    } else {
      c.jump = me.canJump && c.move.lengthSq() > .36 && battle.physics.lowWallAhead(me, this.scratch.copy(c.move).normalize());
      if (!c.jump) battle.physics.steer(me, c.move, this.side, this.scratch);
      c.super = this.tactics.ultimate(battle);
      if (!c.super && !me.busy && distance < me.definition.technique.reach - .25 && clear && this.delay <= 0) {
        const useSkill = me.canSkill && (distance > me.definition.attack.reach + .14 || Math.random() < .32);
        if (useSkill) c.skill = c.aim;
        else if (me.tactics.stamina >= ATTACK_COST && distance < me.definition.attack.reach + .15) c.attack = c.aim;
        if (useSkill || c.attack) this.delay = (.38 + Math.random() * .25) * level.delay;
      } else if (!c.super && !c.jump && me.canDash && clear && distance > 9 && distance < 15 &&
          c.move.dot(c.aim) > .69 && !ranged && me.tactics.stamina >= 2.65) c.dash = true;
    }
    c.move.clampLength(0, 1);
    this.destination.copy(me.position).addScaledVector(c.move, c.dash ? 3.9 : 2.6);
    return c;
  }
}
