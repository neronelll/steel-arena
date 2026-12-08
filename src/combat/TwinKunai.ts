import { Group, Scene, Vector2 } from 'three';
import { makeKunai } from '../classes/ShadowSteel';
import type { Battle } from './Battle';
import type { BuildId } from './Roster';
import type { Fighter } from './Fighter';
import type { ShadowFX } from '../vfx/ShadowFX';

const flight = .70, total = 1.40;
type Blade = {
  root: Group; finish: BuildId; position: Vector2; origin: Vector2; forward: Vector2; side: number;
  age: number; owner?: Fighter; hits: Set<number>; returning: boolean;
  turning: Vector2; wake: number;
};
export class TwinKunai {
  private blades: Blade[] = [];
  private aim = new Vector2();
  private previous = new Vector2();
  private segment = new Vector2();
  private offset = new Vector2();

  constructor(private scene: Scene, private fx: ShadowFX) {}
  launch(f: Fighter) {
    for (const side of f.build === 'jade' ? [-1, 0, 1] : [-1, 1]) {
      const b = this.blades.find(k => !k.owner && k.finish === f.build) ?? this.makeBlade(f);
      b.owner = f; b.age = 0; b.returning = false; b.wake = 0;
      b.hits.clear(); b.side = side;
      b.forward.copy(f.facing);
      b.origin.copy(f.position).addScaledVector(f.facing, .55);
      b.origin.x += f.facing.y * side * .25;
      b.origin.y -= f.facing.x * side * .25;
      b.position.copy(b.origin);
      b.root.position.set(b.origin.x, 1.02, b.origin.y);
      b.root.visible = true;
    }
  }
  private makeBlade(f: Fighter) {
    const { grip } = makeKunai(this.scene, 1.26, 1.48, f.definition.color);
    const b: Blade = { root: grip, finish: f.build, position: new Vector2(), origin: new Vector2(), forward: new Vector2(),
      turning: new Vector2(), side: 0, age: 0, hits: new Set<number>(), returning: false, wake: 0 };
    this.blades.push(b);
    return b;
  }
  clear() { for (const b of this.blades) { b.owner = undefined; b.root.visible = false; } }

  update(dt: number, battle: Battle) {
    for (const b of this.blades) {
      const owner = b.owner;
      if (!owner) continue;
      b.age += dt;
      if (!owner.alive || b.age >= total) { this.hide(b); continue; }
      this.previous.copy(b.position);
      if (!b.returning) {
        const t = Math.min(1, b.age / flight);
        const fan = b.side * Math.sin(Math.PI * t / .42) * (owner.build === 'jade' ? 1.46 : .97);
        b.position.copy(b.origin).addScaledVector(b.forward, (owner.definition.technique.reach - .55) * (1 - (1 - t) ** 1.26));
        b.position.x += b.forward.y * fan; b.position.y -= b.forward.x * fan;
        if (battle.projectileObstacle(b.position, false)) b.position.copy(this.previous);
        if (b.age >= flight || b.position.distanceToSquared(this.previous) < .00004) {
          this.turn(b);
        }
      } else {
        const t = Math.min(1, (b.age - flight) / (total - flight));
        const bow = -b.side * Math.sin(Math.PI * t * 2.0) * 1.06;
        b.position.lerpVectors(b.turning, owner.position, t).addScaledVector(b.forward, .15 * Math.sin(Math.PI * t));
        b.position.x += b.forward.y * bow; b.position.y -= b.forward.x * bow;
        if (battle.projectileObstacle(b.position, false)) { this.hide(b); continue; }
      }
      this.segment.subVectors(b.position, this.previous);
      this.aim.copy(this.segment).normalize();
      const direction = Math.atan2(this.aim.x, this.aim.y);
      b.root.position.set(b.position.x, .95 + Math.sin(b.age * 14) * .17, b.position.y);
      b.root.rotation.set(.19 * Math.sin(b.age * 28), direction + b.side * b.age * 25, .24 * b.side);
      b.wake -= dt;
      if (b.wake <= 0) {
        b.wake = .045;
        if (owner.build === 'jade') battle.effects.bursts.spawn('wake', b.position, direction, owner.definition.color, .72, .13);
        else this.fx.spawn('wake', b.position, direction + Math.PI / 2, .92, .16, .95);
      }
      for (const foe of battle.fighters) {
        if (!foe.alive || Math.abs(foe.height - owner.height) > 1.1 || foe === owner || foe.protection > 0 || b.hits.has(foe.id)) continue;
        this.offset.subVectors(foe.position, this.previous);
        const t = Math.max(0, Math.min(1, this.offset.dot(this.segment) / Math.max(.000001, this.segment.lengthSq())));
        if (this.offset.addScaledVector(this.segment, -t).lengthSq() > (foe.radius + .19) ** 2) continue;
        b.hits.add(foe.id);
        const serial = owner.tactics.serial;
        battle.hits.apply({ owner, foe, amount: (b.returning ? 6 : 8) * (b.side === 0 ? .83 : owner.build === 'jade' ? 1.20 : 1), direction: this.aim, push: 1.3,
          quiet: true, windup: false });
        if (serial !== owner.tactics.serial) { this.hide(b); break; }
        if (owner.build === 'jade') battle.effects.bursts.impact(foe.position, direction, owner.definition.color, false);
        else this.fx.spawn('blade', foe.position, direction + b.side * .65, .88, .22, 1.24);
      }
    }
  }
  private turn(b: Blade) { b.returning = true; b.age = flight; b.turning.copy(b.position); b.hits.clear(); }
  private hide(b: Blade) { b.root.visible = false; b.owner = undefined; }
}
