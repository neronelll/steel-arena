import { Mesh, MeshBasicMaterial, Scene, Vector2, Vector3 } from 'three';
import { Barrel } from './Barrels';
import { HitResolution } from './HitResolution';
import { Clash } from './Clash';
import { CombatEffects, tintTrails, traceWeapon, type BeatHandler } from './CombatEffects';
import { DamageNumbers } from '../ui/DamageNumbers';
import type { Cue } from '../core/SoundManager';
import { DroppedGear } from './DroppedGear';
import { BotController, type Difficulty } from '../ai/BotController';
import { crossesBox, type Box } from '../core/Physics';
import { Target } from '../entities/Target';
import { ParticleSystem } from '../vfx/ParticleSystem';
import { WeaponTrail } from '../vfx/WeaponTrail';
import { inGrass } from '../world/Cover';
import { nearFire } from '../world/FireZones';
import { Fighter, type Command } from './Fighter';
import { buildIds } from './Roster';
import { kitFor, type Loadout } from '../builds/Loadout';
import { armorIds } from '../builds/Armor';
import { passiveIds } from '../builds/Passives';
import type { Cut } from './BuildMoves';
import { Projectiles } from './Projectiles';
import { barrelPositions, cratePositions, spawns } from '../world/Layout';
import { ArenaRoute } from '../ai/ArenaRoute';
import { ShadowDuel } from './ShadowDuel';
import { ArenaPhysics } from './ArenaPhysics';
import { callsigns, FreeForAll } from './FreeForAll';
import type { Battlefield } from '../world/Battlefield';
type Hit = { used?: Set<number>; push?: number; flank?: boolean; tip?: boolean; near?: number; slow?: number; pad?: number; wave?: boolean; posture?: number; origin?: Vector2 };
const TAU = Math.PI * 2;
const wrap = (a: number) => Math.atan2(Math.sin(a), Math.cos(a));
export class Battle {
  player?: Fighter;
  fighters: Fighter[] = [];
  readonly routes: ArenaRoute;
  readonly shadow: ShadowDuel; readonly barrels: Barrel[]; readonly targets: Target[];
  readonly particles: ParticleSystem;
  readonly match = new FreeForAll();
  readonly physics: ArenaPhysics;
  readonly projectiles: Projectiles;
  private readonly clash = new Clash();
  readonly hits: HitResolution;
  readonly effects: CombatEffects;
  private trails: WeaponTrail[] = [];
  readonly damageNumbers = new DamageNumbers();
  readonly gear: DroppedGear;
  field?: Battlefield;
  auto = false;
  private bots: BotController[] = [];
  get activeBots() { return this.auto ? this.bots : this.bots.slice(1); }
  private sample = new Vector2(); private v = new Vector2(); private hitDir = new Vector2();
  private a = new Vector3(); private b = new Vector3();
  private impact = 0;
  elapsed = 0;
  constructor(private scene: Scene, private walls: readonly Box[], private onImpact: (strength: number) => void, private sound?: (cue: Cue, p: Vector2) => void, private beat?: BeatHandler) {
    this.hits = new HitResolution(this, sound, beat); this.shadow = new ShadowDuel(scene, sound, beat);
    this.gear = new DroppedGear(scene); this.particles = new ParticleSystem(scene);
    this.effects = new CombatEffects(scene, this.particles);
    this.projectiles = new Projectiles(scene);
    this.targets = cratePositions.map((p, i) => new Target(scene, i + 32, p.x, p.y, 'wood'));
    this.routes = new ArenaRoute(walls);
    this.barrels = barrelPositions.map(([x, z], i) => new Barrel(scene, 80 + i, x, z));
    this.physics = new ArenaPhysics(walls, this.targets, this.barrels);
    this.trails = Array.from({ length: callsigns.length * 2 }, () => new WeaponTrail(scene));
  }
  start(loadout: Loadout, difficulty: Difficulty = 'normal') {
    this.clash.clear(); this.effects.clear(); this.shadow.clear(); this.gear.clear();
    this.damageNumbers.clear(); this.projectiles.clear(); this.particles.clear();
    for (const trail of this.trails) trail.clear();
    for (const f of this.fighters) {
      f.flash.dispose();
      f.model.root.removeFromParent();
      f.model.root.traverse(o => {
        if (!(o instanceof Mesh)) return;
        if (!o.geometry.userData.shared) o.geometry.dispose();
        if (o.material instanceof MeshBasicMaterial) o.material.dispose();
      });
    }
    this.elapsed = this.impact = 0;
    this.field?.reset();
    for (const target of this.targets) target.reset(); for (const b of this.barrels) b.reset();
    const pool = buildIds.filter(id => id !== loadout.weapon);
    const picked = [...pool, loadout.weapon];
    for (let i = picked.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      [picked[i], picked[j]] = [picked[j], picked[i]];
    }
    this.fighters = callsigns.map((_, id) => {
      const p = spawns[id];
      const weapon = id === 0 ? loadout.weapon : picked[(id - 1) % picked.length];
      const gear: Loadout = id === 0 ? loadout : {
        armor: armorIds[(id + 2) % armorIds.length], weapon,
        abilities: kitFor(weapon), passive: passiveIds[(id + 1) % passiveIds.length],
      };
      return new Fighter(this.scene, id, gear, p.x, p.y);
    });
    this.match.reset(this.fighters);
    this.player = this.fighters[0];
    for (const f of this.fighters) {
      f.trail = this.trails[f.id * 2];
      f.secondaryTrail = this.trails[f.id * 2 + 1]; tintTrails(f);
    }
    this.bots = this.fighters.map(f => new BotController(f, difficulty));
  }
  tick(dt: number, command: Command) {
    if (!this.player || this.match.ended) return;
    this.elapsed += dt;
    for (const trail of this.trails) trail.update(dt);
    if (!this.auto) this.player.tick(dt, command, this);
    for (let i = this.auto ? 0 : 1; i < this.bots.length; i++) this.fighters[i].tick(dt, this.bots[i].update(dt, this), this);
    this.clash.resolve(this.elapsed, (a, b) => {
      const d = this.hitDir.subVectors(b.position, a.position).normalize();
      if (d.lengthSq() === 0) d.copy(a.facing);
      b.clash(d); a.clash(this.v.copy(d).negate());
      const center = this.sample.copy(a.position).lerp(b.position, .5);
      this.effects.clash(center, d); this.sound?.('clash', center);
      this.beat?.('clash', center);
    }, h => this.hits.apply(h));
    for (const actor of this.fighters) this.effects.tick(actor, this.elapsed, this.visibleToPlayer(actor));
    this.gear.update(dt); for (const b of this.barrels) b.update(dt, this, this.walls);
    this.projectiles.update(dt, this); this.shadow.update(dt, this);
    for (const f of this.fighters) if (f.alive && f.height < .2 && nearFire(f.position)) f.tactics.ignite();
    for (const t of this.targets) t.update(dt);
    this.field?.tick(dt, this);
    this.match.update(dt);
    if (this.impact > 0) this.onImpact(this.impact);
    this.impact = 0;
  }
  flash(dt: number) {
    this.particles.update(dt);
    this.effects.anime.update(dt); this.effects.bursts.update(dt); this.shadow.fx.update(dt);
    for (const f of this.fighters) f.flash.update(dt);
    for (const t of this.targets) t.flash.update(dt);
  }
  play(cue: Cue, p: Vector2) { this.sound?.(cue, p); }
  power(actor: Fighter) { this.air(actor, 1.65); if (this.visibleToPlayer(actor)) this.beat?.('ultimate', actor.position, actor); }
  air(actor: Fighter, size: number) { if (this.visibleToPlayer(actor)) this.effects.anime.ring(actor.position, actor.definition.color, size); }
  focus(actor: Fighter) { if (this.visibleToPlayer(actor)) this.effects.focus(actor, this.elapsed); }
  releaseFx(owner: Fighter, cut: Cut, anchor?: Vector2) { if (this.visibleToPlayer(owner)) this.effects.release(owner, cut, anchor); }
  move(f: Fighter, delta: Vector2) { this.physics.move(f, delta, this.fighters); }
  aimPoint(origin: Vector2, direction: Vector2, reach: number, out: Vector2) {
    out.copy(origin);
    for (let distance = .24; distance <= reach; distance += .24) {
      this.sample.copy(origin).addScaledVector(direction, distance);
      if (this.projectileObstacle(this.sample, false)) break;
      out.copy(this.sample);
    }
    return out;
  }
  projectileObstacle(p: Vector2, heavy: boolean, height?: number) { return this.physics.obstacle(p, heavy, height); }
  canSee(viewer: Fighter, target: Fighter) {
    return target.alive && (viewer === target || !target.concealed && (target.height > .7 || target.revealed > 0 ||
      !inGrass(target.position) || viewer.position.distanceToSquared(target.position) <= 1.65 ** 2));
  }
  visibleToPlayer(f: Fighter) { return !!this.player && this.player.position.distanceToSquared(f.position) < 38 ** 2 && this.canSee(this.player, f); }
  present(dt: number) {
    for (const f of this.fighters) {
      const concealed = inGrass(f.position) && f.revealed <= 0;
      const visible = this.visibleToPlayer(f);
      const blink = f.protection > 0 && Math.floor(f.protection * 11) % 2 === 0;
      f.model.root.visible = visible && !blink;
      if (f.model.root.visible && this.player!.position.distanceToSquared(f.position) < 23 ** 2) {
        f.appearance.update(dt, f.velocity, f.yaw, f.busy, f.height, f.dashLeft);
      }
      f.flash.fade(visible && f === this.player ? f.concealed ? .15 : concealed ? .43 : 1 : 1);
    }
  }
  lineClear(a: Vector2, b: Vector2, piercing = false) { return this.physics.lineClear(a, b, piercing); }
  strike(owner: Fighter, reach: number, low: number, high: number, damage: number, hit: Hit) {
    if (!hit.wave) this.clash.mark(owner, this.elapsed);
    const used = hit.used ?? owner.hitSet;
    const origin = hit.origin ?? owner.position, arc = high - low;
    const center = owner.yaw + (low + high) / 2;
    for (const target of [...this.fighters, ...this.targets, ...this.barrels]) {
      if (!target.alive || used.has(target.id) || target === owner) continue;
      this.hitDir.subVectors(target.position, origin);
      const distance = this.hitDir.length();
      const pad = Math.asin(Math.min(.67, target.radius * .72 / Math.max(distance, .1))) + (hit.pad ?? 0);
      if (distance > reach + target.radius * .72 || distance < (hit.near ?? 0) - target.radius) continue;
      if (arc < TAU - .01 && Math.abs(wrap(Math.atan2(this.hitDir.x, this.hitDir.y) - center)) > arc / 2 + pad) continue;
      if (this.walls.some(w => (!w.vault || !hit.origin && owner.height < w.vault) && crossesBox(origin, target.position, w))) continue;
      if (target instanceof Fighter && (target.protection > 0 || !hit.origin && Math.abs(owner.height - target.height) > 1)) continue;
      used.add(target.id);
      if (distance > .01) this.hitDir.multiplyScalar(1 / distance);
      else this.hitDir.copy(owner.facing);
      const tip = Boolean(hit.tip && distance >= 2.30);
      const flank = Boolean(hit.flank && target instanceof Fighter && target.facing.dot(this.hitDir) >= -.35);
      const amount = damage * (tip ? 1.55 : 1) * (flank ? 1.4 : 1);
      const push = tip ? 8.5 : hit.push ?? 1.2;
      if (target instanceof Barrel) { target.hit(owner, this.hitDir, this); continue; }
      if (!(target instanceof Fighter)) {
        this.hitTarget(owner, target, amount, this.hitDir, tip, owner.ultimateActive);
        continue;
      }
      if (this.hits.parry(owner, target)) return;
      const contact = { owner, foe: target, amount, direction: this.hitDir.clone(), push, slow: hit.slow ?? 0,
        critical: tip || flank, ultimate: owner.ultimateActive, posture: tip ? .48 : hit.posture,
        windup: target.windupLeft > 0, victimSerial: target.tactics.serial, sourceSerial: owner.tactics.serial, contactTime: true };
      if (hit.wave) this.hits.apply(contact);
      else this.clash.submit(contact, this.elapsed);
    }
  }
  barrelBlast(p: Vector2) {
    this.effects.anime.ring(p, 0xffc777, 3.04);
    this.effects.bursts.spawn('smoke', p, 0, 0xbd9788, 2.35, .59, .66);
    this.effects.bursts.impact(p, 0, 0xffae55, true);
    this.particles.burst(p.x, .62, p.y, 'break', 0, 0);
    this.particles.burst(p.x, .62, p.y, 'steel', 0, 0);
    this.sound?.('thump', p); this.sound?.('wood', p);
    if (this.player && this.player.position.distanceToSquared(p) <= 49) this.shake(.48);
  }
  shake(strength: number) { this.impact = Math.max(this.impact, strength); }
  /** Environmental damage: no fighter owns the hit, so it cannot award kills or charge. */
  fieldHit(foe: Fighter, amount: number, direction: Vector2, push = 0, slow = 0, ignite = false) {
    if (!foe.alive || foe.protection > 0) return;
    const seen = this.visibleToPlayer(foe);
    const damage = foe.take(amount, direction, push, slow);
    if (damage <= 0) return;
    if (ignite) foe.tactics.ignite();
    if (seen) this.damageNumbers.add(foe.position, damage, false, 2.32, 'fire');
    this.particles.burst(foe.position.x - direction.x * .2, .95, foe.position.y - direction.y * .2,
      'ember', direction.x, direction.y);
    if (seen) this.effects.bursts.impact(foe.position, Math.atan2(direction.x, direction.y), 0xffa550, false);
    this.sound?.('ember', foe.position);
    if (!foe.alive) this.gear.spawn(foe);
    if (foe === this.player) this.shake(.22);
  }
  scorch(owner: Fighter | null, foe: Fighter) {
    if (!owner) {
      this.fieldHit(foe, 3, this.v.set(0, 0), 0, 0, false);
      return;
    }
    this.particles.burst(foe.position.x, .92, foe.position.y, 'ember', 0, 0);
    this.hits.apply({ owner, foe, amount: 3, direction: this.v.set(0, 0), dot: true });
  }
  hitTarget(owner: Fighter, target: Target, amount: number, d: Vector2, critical = false, ultimate = false) {
    const dealt = target.hit(amount, d);
    this.damageNumbers.add(target.position, dealt, critical, 1.30);
    if (!target.alive) this.sound?.('wood', target.position);
    if (ultimate) { this.sound?.('thump', target.position); this.beat?.('powerHit', target.position); }
    if (!ultimate) owner.charge = Math.min(100, owner.charge + dealt * .72);
    const type = target.kind === 'armor' ? 'steel' : target.alive ? 'wood' : 'break';
    this.particles.burst(target.position.x - d.x * .26, target.kind === 'armor' ? 1.2 : .67,
      target.position.y - d.y * .26, type, d.x, d.y);
    if (owner === this.player) this.impact = Math.max(this.impact, type === 'break' ? .33 : .20);
  }
  trace(actor: Fighter, blade?: number) {
    if (this.visibleToPlayer(actor)) traceWeapon(actor, this.a, this.b, blade);
  }
}
