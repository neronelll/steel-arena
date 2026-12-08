import { CylinderGeometry, Group, Scene, Vector2 } from 'three';
import { HALF_X, HALF_Z, columns } from '../world/Layout';
import { box, group, mat, part } from '../world/Models';
import { resolveBox, resolveCircle, type Box } from '../core/Physics';
import type { Battle } from './Battle';
import type { Fighter } from './Fighter';

const dark = mat(0x443028), wood = mat(0x664a38), iron = mat(0x942f31, .54, .38);
const radius = .49;
export class Barrel {
  readonly position: Vector2;
  readonly radius = radius;
  readonly velocity = new Vector2();
  readonly root: Group;
  private body: Group;
  private angle = 0;
  alive = true;
  owner?: Fighter;

  constructor(scene: Scene, readonly id: number, readonly x: number, readonly z: number) {
    this.position = new Vector2(x, z);
    this.root = group(scene, x, .56, z);
    this.body = group(this.root);
    part(this.body, new CylinderGeometry(.37, .39, 1.01, 12), dark, 0, 0, 0);
    part(this.body, new CylinderGeometry(.43, .43, .47, 12), wood, 0, 0, 0);
    for (const y of [-.35, 0, .35]) part(this.body, new CylinderGeometry(.446,.446,.09,12), iron, 0, y, 0);
    for (const angle of [0, Math.PI / 2]) {
      box(this.body, iron, .32, .023, .056, 0, .518, 0).rotation.y = angle;
    }
  }
  reset() {
    this.alive = this.root.visible = true; this.owner = undefined;
    this.position.set(this.x, this.z); this.velocity.set(0, 0); this.angle = 0;
    this.root.position.set(this.x, .56, this.z);
    this.root.rotation.set(0, 0, 0); this.body.rotation.set(0, 0, 0);
  }
  hit(owner: Fighter, direction: Vector2, battle: Battle, projectile = false) {
    if (!this.alive) return;
    if (this.owner) { this.owner = owner; this.explode(battle); return; }
    this.owner = owner;
    this.velocity.copy(direction).normalize().multiplyScalar(projectile ? 5.5 : 10.4);
    this.root.rotation.y = Math.atan2(direction.x, direction.y);
    this.body.rotation.z = Math.PI / 2;
    this.root.position.y = .445;
    battle.particles.burst(this.position.x, .55, this.position.y, 'wood', direction.x, direction.y);
  }
  update(dt: number, battle: Battle, walls: readonly Box[]) {
    const owner = this.owner;
    if (!this.alive || !owner || this.velocity.lengthSq() < .045) return;
    const x = this.position.x, z = this.position.y;
    this.position.addScaledVector(this.velocity, dt);
    for (const wall of walls) resolveBox(this.position, radius, wall);
    for (const c of columns) resolveCircle(this.position, radius, c);
    for (const t of battle.targets) if (t.alive) resolveCircle(this.position, radius, { x: t.position.x, z: t.position.y, radius: t.radius });
    for (const b of battle.barrels) if (b !== this && b.alive) resolveCircle(this.position, radius, { x: b.position.x, z: b.position.y, radius });
    this.position.x = Math.max(-HALF_X + radius, Math.min(HALF_X - radius, this.position.x));
    this.position.y = Math.max(-HALF_Z + radius, Math.min(HALF_Z - radius, this.position.y));
    const distance = Math.hypot(this.position.x - x, this.position.y - z);
    if (distance + .018 < this.velocity.length() * dt) this.velocity.multiplyScalar(-.30);
    this.velocity.multiplyScalar(Math.exp(-1.3 * dt));
    this.angle -= distance / radius;
    this.body.rotation.x = this.angle;
    this.root.position.set(this.position.x, .447 + Math.sin(this.angle * 2) * .017, this.position.y);
    if (battle.fighters.some(f => f.alive && f !== owner &&
      f.position.distanceToSquared(this.position) <= (f.radius + radius) ** 2)) this.explode(battle);
  }
  private explode(battle: Battle) {
    if (!this.owner || !this.alive) return;
    const owner = this.owner, d = new Vector2();
    this.alive = this.root.visible = false;
    this.velocity.set(0, 0);
    const p = this.position;
    battle.barrelBlast(p);
    for (const f of battle.fighters) {
      if (!f.alive || f.height > 1.25 || f.position.distanceToSquared(p) > 9) continue;
      d.subVectors(f.position, p);
      if (d.lengthSq() < .001) d.copy(f.facing);
      d.normalize();
      if (f === owner) f.knock.addScaledVector(d, 12);
      else battle.hits.apply({ owner, foe: f, amount: 27, direction: d, push: 13, environment: true });
    }
  }
}
