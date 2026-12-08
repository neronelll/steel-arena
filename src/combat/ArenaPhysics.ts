import { Vector2 } from 'three';
import { containsBox, crossesBox, resolveBox, resolveCircle, type Box } from '../core/Physics';
import { columns, HALF_X, HALF_Z, spawns } from '../world/Layout';
import type { Barrel } from './Barrels';
import type { Fighter } from './Fighter';
import type { Target } from '../entities/Target';

export class ArenaPhysics {
  private work = new Vector2();
  private zero = new Vector2();
  constructor(readonly walls: readonly Box[], private targets: readonly Target[], private barrels: readonly Barrel[]) {}

  move(f: Fighter, delta: Vector2, fighters: readonly Fighter[]) {
    const p = f.position.add(delta);
    for (let i = 0; i < 2; i++) {
      for (const w of this.walls) if (!w.vault || f.height < w.vault + .055) resolveBox(p, f.radius, w);
      for (const c of columns) resolveCircle(p, f.radius, c);
      for (const t of this.targets) if (t.alive && f.height < .96) resolveCircle(p, f.radius, { x: t.position.x, z: t.position.y, radius: t.radius });
      for (const b of this.barrels) if (b.alive && b.velocity.lengthSq() < .045 && f.height < .89) resolveCircle(p, f.radius, { x: b.position.x, z: b.position.y, radius: b.radius });
      for (const foe of fighters) if (foe !== f && foe.alive && Math.abs(foe.height - f.height) < .78) {
        resolveCircle(p, f.radius, { x: foe.position.x, z: foe.position.y, radius: foe.radius });
      }
      p.x = Math.max(-HALF_X + f.radius, Math.min(HALF_X - f.radius, p.x));
      p.y = Math.max(-HALF_Z + f.radius, Math.min(HALF_Z - f.radius, p.y));
    }
  }

  obstacle(p: Vector2, heavy: boolean, height = .28) {
    return Math.abs(p.x) >= HALF_X || Math.abs(p.y) >= HALF_Z ||
      this.walls.some(w => (!w.vault || height <= w.vault + .18) && containsBox(p, w)) ||
      !heavy && columns.some(c => (p.x - c.x) ** 2 + (p.y - c.z) ** 2 < c.radius ** 2);
  }

  lineClear(a: Vector2, b: Vector2, piercing: boolean) {
    if (this.walls.some(w => crossesBox(a, b, w))) return false;
    if (piercing) return true;
    const steps = Math.ceil(a.distanceTo(b) / .48);
    for (let i = 1; i < steps; i++) {
      this.work.lerpVectors(a, b, i / steps);
      if (this.obstacle(this.work, false) || this.targets.some(t => t.alive && t.position.distanceToSquared(this.work) < t.radius ** 2)) return false;
    }
    return true;
  }

  lowWallAhead(f: Fighter, direction: Vector2) {
    this.work.copy(f.position).addScaledVector(direction, 1.65);
    return this.walls.some(w => w.vault && crossesBox(f.position, this.work, w));
  }

  steer(actor: Fighter, move: Vector2, side: number, out: Vector2) {
    if (move.lengthSq() < .02) return;
    out.copy(move).normalize().multiplyScalar(.92).add(actor.position);
    const blocked = (p: Vector2) => this.walls.some(w => (!w.vault || actor.height < w.vault + .06) && containsBox(p, w, actor.radius)) ||
      columns.some(c => (p.x - c.x) ** 2 + (p.y - c.z) ** 2 < (c.radius + .50) ** 2) ||
      this.targets.some(t => t.alive && t.position.distanceToSquared(p) < (t.radius + .50) ** 2);
    if (!blocked(out)) return;
    out.copy(move).rotateAround(this.zero, side * .99);
    this.work.copy(out).normalize().multiplyScalar(.94).add(actor.position);
    if (blocked(this.work)) out.copy(move).rotateAround(this.zero, -side * 1.12);
    move.copy(out);
  }

  spawn(f: Fighter, fighters: readonly Fighter[]) {
    let choice = f.spawn, best = -Infinity;
    for (const p of spawns) {
      if (this.obstacle(p, false) || this.targets.some(t => t.alive && t.position.distanceToSquared(p) < 1.1) ||
          this.barrels.some(b => b.alive && b.position.distanceToSquared(p) < 1.1)) continue;
      let distance = 25;
      for (const other of fighters) if (other !== f && other.alive) distance = Math.min(distance, other.position.distanceTo(p));
      const score = 14 - Math.abs(14 - distance) * (distance < 14 ? 1.45 : .62) - p.length() * .07;
      if (score > best) { best = score; choice = p; }
    }
    return choice;
  }
}
