import { MathUtils, Scene, Vector2 } from 'three';
import { Assassin } from '../classes/Assassin';
import { HeroAppearance } from '../entities/HeroAppearance';
import { HitFlash } from '../vfx/HitFlash';
import { builds } from './Roster';
import type { Loadout } from '../builds/Loadout';
import { abilities } from '../builds/Abilities';
import { armors, type ArmorDef } from '../builds/Armor';
import { passives } from '../builds/Passives';
import type { Battle } from './Battle';
import { TacticalState, ATTACK_COST, DASH_COST } from './TacticalState';
import { shadowHidden } from './ShadowDuel';
import { Agility, DASH_TIME } from './Agility';
import { buildMove } from './BuildMoves';
import { animateAttack, windupLeft } from './AttackMotion';
export type Command = { move: Vector2; aim: Vector2; attack?: Vector2; dash?: boolean; jump?: boolean; super?: Vector2; skill?: Vector2 };
export type Action = { super: boolean; elapsed: number; anchor?: Vector2; tech?: boolean; target?: Fighter; mark?: boolean; damage?: number };
export class Fighter {
  readonly definition;
  readonly model;
  readonly flash;
  readonly appearance;
  readonly armor: ArmorDef; readonly maxHp: number; readonly speed: number;
  trail?: import('../vfx/WeaponTrail').WeaponTrail; secondaryTrail?: import('../vfx/WeaponTrail').WeaponTrail;
  readonly spawn: Vector2;
  readonly velocity = new Vector2();
  readonly knock = new Vector2();
  readonly facing = new Vector2();
  readonly tactics = new TacticalState();
  readonly hitSet = new Set<number>();
  hp: number;
  yaw: number;
  charge = 0;
  slow = 0;
  respawn = 0;
  protection = 0;
  revealed = 0;
  kills = 0;
  deaths = 0;
  private stepTravel = 0;
  readonly agility = new Agility();
  get height() { return this.agility.height; }
  get canJump() { return this.alive && !this.busy && !this.height && this.agility.leapDelay <= 0; }
  damageDealt = 0;
  dashLeft = 0;
  dashCooldown = 0;
  private dashDir = new Vector2();
  private action?: Action;
  private recoil = new Vector2(); private recoilLeft = 0;
  private reaction = new Vector2(); private reactionTime = 0; private reactionForce = 0;
  get concealed() { return this.build === 'shadow' && shadowHidden(this.action); }
  get canSkill() { return this.alive && !this.busy && this.dashLeft <= 0 && this.tactics.skill <= 0 && this.tactics.stamina >= ATTACK_COST; }
  get canAttack() { return this.alive && !this.busy && this.dashLeft <= 0 && this.tactics.stamina >= ATTACK_COST; }
  get ultimateActive() { return this.action?.super === true; }
  get echoing() { return this.dashLeft > 0 || !!this.action && this.build !== 'shadow' && (this.action.super || !!this.action.tech); }
  get echoReady() { return this.dashLeft > 0 || (this.action?.elapsed ?? 0) >= .16; }
  get build() { return this.loadout.weapon; }
  get passive() { return passives[this.loadout.passive]; }
  private move = new Vector2();
  constructor(scene: Scene, readonly id: number, readonly loadout: Loadout, x: number, z: number) {
    this.definition = builds[loadout.weapon];
    this.armor = armors[loadout.armor];
    this.maxHp = Math.round(this.definition.hp * this.armor.defense);
    this.speed = this.definition.speed * this.armor.mobility;
    this.model = new Assassin(loadout.weapon);
    this.spawn = new Vector2(x, z);
    this.model.position.copy(this.spawn);
    this.hp = this.maxHp;
    this.yaw = Math.atan2(-x, -z);
    this.updateFacing();
    this.model.poseBody(0, this.move, 0, this.yaw);
    this.model.animate(0, .45, 0, 0);
    scene.add(this.model.root);
    this.appearance = new HeroAppearance(this.model, loadout.weapon, id);
    this.model.root.scale.multiplyScalar(this.armor.silhouette);
    this.tactics.guard = this.passive.guard;
    this.flash = new HitFlash(this.model.root, true);
  }
  get alive() { return this.hp > 0; }
  get position() { return this.model.position; }
  get radius() { return this.model.radius * this.armor.silhouette; }
  get threatening() {
    const a = this.action;
    if (!a) return false;
    const move = buildMove(this.build, a);
    return move ? move.cuts.some(c => !c.shot && a.elapsed < c.at + .052 && a.elapsed >= c.at - .16)
      : !a.super && !a.tech && (a.elapsed < .207 || a.elapsed >= .285 && a.elapsed < .433);
  }
  get windupLeft() { return this.action ? windupLeft(this, this.action) : 0; }
  get canDash() { return this.alive && !this.action?.super && this.dashCooldown <= 0 && this.recoilLeft <= 0 && this.tactics.stun <= 0 && this.tactics.stamina >= DASH_COST; }
  interrupt(stun = 0) {
    this.action = undefined; this.tactics.parry = 0; this.dashLeft = 0;
    this.tactics.stun = Math.max(this.tactics.stun, stun); this.tactics.serial++;
    if (stun > 0) this.velocity.set(0, 0);
  }
  private payAttack = () => this.tactics.spend(ATTACK_COST);
  get busy() { return this.tactics.stun > 0 || this.recoilLeft > 0 || Boolean(this.action); }
  get canSuper() { return this.charge >= 100 && this.alive && !this.busy && this.dashLeft <= 0; }
  private updateFacing() { this.facing.set(Math.sin(this.yaw), Math.cos(this.yaw)); }
  face(dir: Vector2) {
    if (dir.lengthSq() > .001) this.yaw = Math.atan2(dir.x, dir.y);
    this.updateFacing();
  }
  take(amount: number, direction: Vector2, push: number, slow: number) {
    if (!this.alive || this.protection > 0) return 0;
    const damage = Math.min(this.hp, amount);
    this.hp -= damage;
    this.reaction.copy(direction);
    this.reactionTime = .28;
    this.reactionForce = MathUtils.clamp(.64 + push * .09, .64, 1.65);
    this.flash.hit();
    this.knock.addScaledVector(direction, push);
    this.slow = Math.max(this.slow, slow);
    if (!this.alive) {
      this.deaths++;
      this.respawn = 3.25;
      this.model.root.visible = false;
      this.interrupt();
    }
    return damage;
  }
  clash(direction: Vector2) {
    this.interrupt();
    this.knock.set(0, 0);
    this.velocity.set(0, 0);
    this.recoil.copy(direction);
    this.recoilLeft = .15;
  }
  tick(dt: number, c: Command, battle: Battle) {
    if (!this.alive) {
      this.respawn -= dt;
      if (this.respawn <= .000001) this.revive(battle);
      return;
    }
    const fire = this.tactics.step(dt, !this.busy && this.dashLeft <= 0, this.passive.staminaMul);
    if (fire !== undefined) battle.scorch(fire, this);
    if (!this.alive) return;
    this.slow = Math.max(0, this.slow - dt);
    this.protection = Math.max(0, this.protection - dt);
    this.revealed = Math.max(0, this.revealed - dt);
    this.dashCooldown = Math.max(0, this.dashCooldown - dt);
    const landed = this.agility.update(dt);
    if (this.recoilLeft > 0) {
      const travel = Math.min(dt, this.recoilLeft);
      this.recoilLeft -= travel;
      battle.move(this, this.move.copy(this.recoil).multiplyScalar(travel * 10));
      this.model.poseBody(dt, this.recoil, 4, this.yaw);
      this.model.combatPose(.4, -.16);
      this.model.root.position.y = this.height + Math.sin(Math.PI * this.recoilLeft / .15) * .32;
      this.model.root.rotation.set(this.recoil.y * .21, 0, -this.recoil.x * .21);
      return;
    }
    if (!this.busy && this.dashLeft <= 0) this.face(c.aim);
    if (c.super && this.canSuper) {
      const target = this.build === 'shadow' ? battle.shadow.target(this, c.super, battle) : undefined;
      if (target || this.build !== 'shadow') {
        this.charge = 0;
        this.begin(c.super, true, target);
        if (!target) battle.power(this);
      }
    }
    if (c.skill && this.canSkill && this.payAttack()) {
      this.begin(c.skill, false);
      this.action!.tech = true;
      this.tactics.skill = abilities[this.loadout.abilities[0]].cooldown * this.passive.cooldownMul;
    }
    if (c.jump && this.canJump) {
      this.agility.leap(c.move.lengthSq() > .02 ? c.move : this.facing);
      this.velocity.addScaledVector(this.agility.heading, 2.45);
      if (battle.visibleToPlayer(this)) battle.effects.leap(this, false);
    }
    if (c.dash && this.canDash && this.tactics.spend(DASH_COST)) {
      this.interrupt();
      this.tactics.openParry();
      this.dashDir.copy(c.move.lengthSq() > .01 ? c.move : this.facing).normalize();
      this.face(this.dashDir);
      this.dashLeft = DASH_TIME;
      if (battle.visibleToPlayer(this)) battle.effects.dash(this);
      battle.play('dash', this.position);
      this.dashCooldown = .84 * this.passive.dashMul;
      battle.particles.burst(this.position.x, .04, this.position.y, 'dust', -this.facing.x, -this.facing.y);
    }
    if (c.attack && !this.busy && this.dashLeft <= 0 && this.payAttack()) this.begin(c.attack, false);
    const tracking = this.action;
    const previous = tracking?.elapsed ?? 0;
    if (tracking) tracking.elapsed += dt;
    const speed = this.tactics.stun > 0 || this.concealed ? 0 : this.speed * (this.slow > 0 ? .50 : 1) * (this.busy ? .64 : 1);
    const moving = this.move.copy(c.move).multiplyScalar(speed);
    if (this.height > 0 && this.tactics.stun <= 0 && !this.concealed) moving.addScaledVector(this.agility.heading, 2.05);
    this.velocity.lerp(moving, 1 - Math.exp(-(this.height > 0 ? 13 : 26) * dt));
    const delta = this.move.copy(this.velocity).multiplyScalar(dt).addScaledVector(this.knock, dt);
    if (this.dashLeft > 0) delta.copy(this.dashDir).multiplyScalar(this.definition.dash * (.79 + .42 * this.dashLeft / DASH_TIME) * Math.min(this.dashLeft, dt));
    const x = this.position.x, z = this.position.y;
    battle.move(this, delta);
    if (!this.height && !this.dashLeft && !this.concealed && c.move.lengthSq() > .04) {
      this.stepTravel += Math.hypot(this.position.x - x, this.position.y - z);
      if (this.stepTravel >= 1.48) { this.stepTravel %= 1.48; battle.play('step', this.position); }
    }
    this.knock.multiplyScalar(Math.exp(-8 * dt));
    const landing = this.dashLeft > 0 && this.dashLeft <= dt;
    this.dashLeft = Math.max(0, this.dashLeft - dt);
    if (landing) {
      this.velocity.addScaledVector(this.dashDir, 3.1);
      if (!this.height) battle.air(this, 1.26);
    }
    if (landed) {
      this.stepTravel = 0;
      if (battle.visibleToPlayer(this)) battle.effects.leap(this, true);
      battle.play('land', this.position);
    }
    this.model.poseBody(dt, this.velocity, this.velocity.length(), this.yaw, !!tracking || this.dashLeft > 0);
    this.model.animate(0, .45, 0, 0);
    this.model.root.position.y = this.height;
    if (this.height > 0 && !tracking) this.model.airPose(this.dashLeft > 0);
    if (tracking && animateAttack(this, tracking, previous, battle) && this.action === tracking) this.action = undefined;
    const hit = this.reactionTime / .28;
    if (hit > 0) {
      this.reactionTime = Math.max(0, this.reactionTime - dt);
      const pop = Math.sin(Math.PI * hit ** .58) * this.reactionForce;
      this.model.root.position.y += pop * (this.reactionForce > 1 ? .24 : .095);
      this.model.root.rotation.set(this.reaction.y * pop * .31, 0, -this.reaction.x * pop * .31);
    }
    if (this.dashLeft > 0) this.model.combatPose(.58, .41);
    if (this.tactics.stun > 0) this.model.combatPose(.65, -.28);
  }
  private begin(direction: Vector2, superAttack: boolean, target?: Fighter) {
    if (this.action) return;
    this.face(direction);
    this.revealed = 1.15;
    this.action = { super: superAttack, elapsed: 0, target };
    this.hitSet.clear();
  }
  private revive(battle: Battle) {
    this.hp = this.maxHp;
    this.protection = 2; this.tactics.reset();
    this.recoilLeft = this.reactionTime = this.stepTravel = 0;
    this.revealed = 0;
    this.position.copy(battle.physics.spawn(this, battle.fighters));
    this.agility.reset();
    this.velocity.set(0, 0);
    this.knock.set(0, 0);
    this.slow = 0;
    this.dashLeft = 0;
    this.dashCooldown = 0;
    this.face(this.move.copy(this.position).negate());
    this.model.poseBody(0, this.move.set(0, 0), 0, this.yaw);
    this.model.root.visible = true;
  }
}
