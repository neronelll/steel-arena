import { Group, Mesh, Scene, Vector2 } from 'three';
import { nearFire } from '../world/FireZones';
import { HALF_X, HALF_Z } from '../world/Layout';
import { makeKunai } from '../classes/ShadowSteel';
import { mat } from '../world/Models';
import type { Battle } from './Battle';
import type { Fighter } from './Fighter';

type ThrownBlade = {
  root: Group; position: Vector2; direction: Vector2; speed: number; damage: number;
  heavy: boolean; flying: boolean; life: number; owner: Fighter; struck: Set<number>; reflections: number; burning: boolean; sparkAt: number; wake: number; height: number;
};
const hot = mat(0xff9a32, .25, .31); hot.emissive.setHex(0xf66a18); hot.emissiveIntensity = 1.24;

export class Projectiles {
  private blades: ThrownBlade[] = [];
  constructor(private scene: Scene) {}

  fire(owner: Fighter, reach: number, damage: number, heavy: boolean) {
    const direction = owner.facing.clone();
    const position = owner.position.clone().addScaledVector(direction, .48);
    const { grip: root } = makeKunai(this.scene, heavy ? 2.7 : 1, heavy ? 2.45 : .95, owner.definition.color);
    root.position.set(position.x, 1.12, position.y);
    root.rotation.y = Math.atan2(direction.x, direction.y);
    const speed = heavy ? 41 : 23;
    const life = (reach - .48) / speed;
    this.blades.push({ root, position, direction, speed, damage, heavy, owner, flying: true, life,
      struck: new Set(), reflections: 0, burning: false, sparkAt: 0, wake: 0, height: 1.12 + owner.height });
  }

  incoming(actor: Fighter, out: Vector2, battle: Battle) {
    if (actor.protection > 0) return false;
    let closest = Infinity;
    for (const a of this.blades) {
      if (!a.flying || a.owner === actor || a.struck.has(actor.id)) continue;
      const x = actor.position.x - a.position.x, z = actor.position.y - a.position.y;
      const along = x * a.direction.x + z * a.direction.y;
      const side = x * a.direction.y - z * a.direction.x;
      const time = along / a.speed;
      if (time < .045 || time > .43 || time >= closest || Math.abs(side) > actor.radius + .21) continue;
      if (!battle.lineClear(a.position, actor.position, a.heavy)) continue;
      closest = time;
      const sign = side > .02 ? 1 : side < -.02 ? -1 : actor.id % 2 === 0 ? 1 : -1;
      out.set(a.direction.y * sign, -a.direction.x * sign);
    }
    return closest < Infinity;
  }

  clear() { for (const a of this.blades) this.remove(a); this.blades.length = 0; }
  private remove(a: ThrownBlade) {
    a.root.removeFromParent();
    a.root.traverse(o => { if (o instanceof Mesh) o.geometry.dispose(); });
  }

  update(dt: number, battle: Battle) {
    for (let i = this.blades.length - 1; i >= 0; i--) {
      const a = this.blades[i];
      a.life -= dt;
      if (a.life <= 0) {
        this.remove(a);
        this.blades.splice(i, 1);
        continue;
      }
      if (!a.flying) continue;
      a.sparkAt -= dt;
      a.wake -= dt;
      if (a.wake <= 0) {
        a.wake = a.heavy ? .042 : .055;
        battle.effects.bursts.spawn('wake', a.position, Math.atan2(a.direction.x, a.direction.y),
          a.burning ? 0xffa149 : a.owner.definition.color, a.heavy ? 1.85 : .83, a.heavy ? .22 : .14, a.heavy ? .8 : .18);
      }
      const travel = a.speed * dt;
      const steps = Math.ceil(travel / .13);
      for (let step = 0; step < steps && a.flying; step++) {
        a.position.addScaledVector(a.direction, travel / steps);
        const x = a.position.x, z = a.position.y;
        a.root.position.set(x, a.height, z);
        if (battle.projectileObstacle(a.position, a.heavy, a.height)) {
          if (Math.abs(x) >= HALF_X || Math.abs(z) >= HALF_Z) a.root.position.y = .37;
          this.stick(a);
          break;
        }
        if (!a.burning && nearFire(a.position)) {
          a.burning = true;
          a.root.traverse(m => { if (m instanceof Mesh) m.material = hot; });
        }
        if (a.burning && a.sparkAt <= 0) {
          a.sparkAt = .032;
          battle.particles.burst(x - a.direction.x * .34, 1.12, z - a.direction.y * .34, 'ember', a.direction.x, a.direction.y);
        }
        const barrel = battle.barrels.find(b => b.alive && b.position.distanceToSquared(a.position) <= b.radius ** 2);
        if (barrel) { barrel.hit(a.owner, a.direction, battle, true); a.flying = false; a.life = .08; break; }
        for (const target of battle.targets) {
          if (!target.alive || a.struck.has(target.id) || target.position.distanceToSquared(a.position) > target.radius ** 2) continue;
          a.struck.add(target.id);
          battle.hitTarget(a.owner, target, a.heavy && target.kind === 'wood' ? 100 : a.damage * (a.burning ? 1.25 : 1), a.direction, false, a.heavy);
          if (!a.heavy) {
            if (target.alive && target.kind === 'wood') {
              a.root.position.y = .79;
              target.body.attach(a.root);
            }
            this.stick(a);
            break;
          }
        }
        if (!a.flying) break;
        for (const foe of battle.fighters) {
          if (!foe.alive || Math.abs(foe.height + 1.05 - a.height) > .97 || foe.protection > 0 || a.struck.has(foe.id) || foe === a.owner ||
              foe.position.distanceToSquared(a.position) > (foe.radius + .08) ** 2) continue;
          a.struck.add(foe.id);
          const reflected = battle.hits.apply({ owner: a.owner, foe, amount: a.damage * (a.burning ? 1.25 : 1),
            direction: a.direction, push: a.heavy ? 6 : 1.7, projectile: true, ultimate: a.heavy, burning: a.burning });
          if (reflected) {
            if (++a.reflections > 4) { a.flying = false; a.life = .06; break; }
            const shooter = a.owner;
            a.owner = foe;
            a.direction.negate();
            if (reflected === 'parry' && shooter.alive && a.position.distanceToSquared(shooter.position) > .001) {
              a.direction.subVectors(shooter.position, a.position).normalize();
            }
            a.struck.clear();
            a.struck.add(foe.id);
            a.root.rotation.y = Math.atan2(a.direction.x, a.direction.y);
            a.speed = Math.max(19, a.speed * .94);
            a.life = 2.2;
            break;
          }
          if (!a.heavy) { a.flying = false; a.life = .10; break; }
        }
      }
    }
  }
  private stick(a: ThrownBlade) { a.flying = false; a.life = 2; }
}
