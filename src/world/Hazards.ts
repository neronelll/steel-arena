import {
  AdditiveBlending, BoxGeometry, ConeGeometry, CylinderGeometry, DoubleSide, Group, Mesh,
  MeshBasicMaterial, MeshStandardMaterial, PlaneGeometry, RingGeometry, Scene, Vector2,
} from 'three';
import type { Battle } from '../combat/Battle';
import type { Fighter } from '../combat/Fighter';
import { batchStonework } from './BatchStonework';
import { gates, ventPositions } from './Layout';
import { box, group, mat, part } from './Models';

const dark = mat(0x171a1e, .62, .44);
const steel = mat(0x3d444b, .52, .38);
const ember = mat(0xc9601f, .1, .44);
ember.emissive.setHex(0x9c320a);
ember.emissiveIntensity = .9;

const ventPhases = [0, 2.1, 4.2, 6.3];
const ventRadius = 1.48;

type Vent = {
  root: Group;
  ring: Mesh<RingGeometry, MeshBasicMaterial>;
  outer: Mesh<ConeGeometry, MeshBasicMaterial>;
  inner: Mesh<ConeGeometry, MeshBasicMaterial>;
  position: Vector2;
  phase: number;
  wasActive: boolean;
  wasWarning: boolean;
  struck: Set<number>;
};

type Swing = {
  root: Group;
  arm: Group;
  warning: Mesh<PlaneGeometry, MeshBasicMaterial>;
  position: Vector2;
  phase: number;
  yaw: number;
  struck: Set<number>;
  wasNear: boolean;
};

function basic(color: number, opacity: number) {
  return new MeshBasicMaterial({ color, transparent: true, opacity,
    blending: AdditiveBlending, depthWrite: false, side: DoubleSide });
}

function addDecal(parent: Group, geometry: RingGeometry | PlaneGeometry | ConeGeometry,
  material: MeshBasicMaterial, x: number, y: number, z: number) {
  const mesh = new Mesh(geometry, material);
  mesh.position.set(x, y, z);
  mesh.castShadow = false;
  mesh.receiveShadow = false;
  parent.add(mesh);
  return mesh;
}

export class Hazards {
  private readonly vents: Vent[] = [];
  private readonly swings: Swing[] = [];
  private time = 0;
  private readonly direction = new Vector2();
  private readonly away = new Vector2();

  constructor(scene: Scene) {
    const fixtures = new Group();
    scene.add(fixtures);
    ventPositions.forEach(([x, z], index) => {
      const base = group(fixtures, x, 0, z);
      part(base, new CylinderGeometry(1.34, 1.48, .14, 14), dark, 0, .07, 0).castShadow = false;
      part(base, new CylinderGeometry(1.16, 1.22, .05, 14), steel, 0, .15, 0).castShadow = false;
      for (let slat = -2; slat <= 2; slat++) {
        box(base, steel, .13, .035, 2.05, slat * .39, .18, 0);
        box(base, steel, 2.05, .035, .13, 0, .18, slat * .39);
      }
      const root = group(scene, x, 0, z);
      const ring = addDecal(root, new RingGeometry(1.18, 1.46, 32), basic(0xd9772f, .12), 0, .20, 0) as Mesh<RingGeometry, MeshBasicMaterial>;
      ring.rotation.x = -Math.PI / 2;
      const outer = addDecal(root, new ConeGeometry(1.02, 3.6, 10, 1, true), basic(0xc4461a, .42), 0, 1.93, 0) as Mesh<ConeGeometry, MeshBasicMaterial>;
      outer.visible = false;
      const inner = addDecal(root, new ConeGeometry(.51, 2.55, 8, 1, true), basic(0xf0a94e, .58), 0, 1.34, 0) as Mesh<ConeGeometry, MeshBasicMaterial>;
      inner.visible = false;
      this.vents.push({ root, ring, outer, inner, position: new Vector2(x, z),
        phase: ventPhases[index], wasActive: false, wasWarning: false, struck: new Set() });
    });

    for (const [x, z, yaw] of [gates[2], gates[3]]) {
      const frame = group(fixtures, x, 0, z);
      frame.rotation.y = yaw;
      for (const side of [-1, 1]) {
        box(frame, dark, .28, 3.25, .28, side * 2.25, 1.62, 0);
        box(frame, steel, .42, .16, .42, side * 2.25, .16, 0);
      }
      box(frame, dark, 4.9, .24, .30, 0, 3.28, 0);
      for (const side of [-1, 1]) box(frame, steel, .18, .18, .18, side * 2.25, 3.12, 0);
      const root = group(scene, x, 0, z);
      root.rotation.y = yaw;
      const arm = group(root, 0, 3.15, 0);
      part(arm, new CylinderGeometry(.035, .035, 2.32, 5), steel, 0, -1.16, 0);
      const blade = part(arm, new BoxGeometry(1.54, .34, .30), steel, 0, -2.33, 0);
      blade.castShadow = true;
      for (const side of [-1, 1]) {
        const tip = part(arm, new ConeGeometry(.17, .46, 5), steel, side * .81, -2.33, 0);
        tip.rotation.z = side * Math.PI / 2;
      }
      const glow = new Mesh(new CylinderGeometry(.08, .08, 1.56, 5), ember);
      glow.rotation.z = Math.PI / 2;
      glow.position.set(0, -2.12, 0);
      glow.castShadow = false;
      arm.add(glow);
      const warning = addDecal(root, new PlaneGeometry(.44, 4.6), basic(0xd27a30, .16), 0, .035, 0) as Mesh<PlaneGeometry, MeshBasicMaterial>;
      warning.rotation.x = -Math.PI / 2;
      this.swings.push({ root, arm, warning, position: new Vector2(x, z),
        phase: z > 0 ? Math.PI : 0, yaw, struck: new Set(), wasNear: false });
    }
    batchStonework(fixtures, 15);
  }

  reset() {
    this.time = 0;
    for (const vent of this.vents) {
      vent.struck.clear(); vent.wasActive = vent.wasWarning = false;
      vent.outer.visible = vent.inner.visible = false;
      vent.ring.material.opacity = .10;
    }
    for (const swing of this.swings) {
      swing.struck.clear(); swing.wasNear = false;
      swing.arm.rotation.x = 0;
      swing.warning.material.opacity = .13;
    }
  }

  tick(dt: number, battle: Battle, mood: number) {
    this.time += dt;
    const period = 7.6 - mood * 2.15;
    const activeFor = 1.25 + mood * .24;
    const warnFor = 1.05;

    for (const vent of this.vents) {
      const phase = (this.time + vent.phase) % period;
      const active = phase > period - activeFor;
      const warning = !active && phase > period - activeFor - warnFor;
      if (active && !vent.wasActive) {
        vent.struck.clear();
        battle.play('vent', vent.position);
      }
      if (warning && !vent.wasWarning) battle.play('creak', vent.position);
      vent.wasActive = active;
      vent.wasWarning = warning;

      vent.ring.material.opacity = active ? .54 : warning
        ? .18 + .30 * (.5 + .5 * Math.sin(this.time * 13 + vent.phase)) : .10;
      vent.      ring.material.color.setHex(active ? 0xe9a458 : warning ? 0xc9772f : 0x574433);
      const pulse = active ? 1.22 + Math.sin(this.time * 22 + vent.phase) * .08 : 1;
      vent.ring.scale.setScalar(pulse);
      vent.outer.visible = vent.inner.visible = active;
      if (active) {
        const flicker = .82 + Math.sin(this.time * 27 + vent.phase) * .14;
        vent.outer.scale.set(1.04, flicker + mood * .16, 1.04);
        vent.outer.rotation.y += dt * 1.4;
        vent.inner.scale.set(.94, flicker * 1.08, .94);
        vent.inner.rotation.y -= dt * 2.2;
        vent.outer.material.opacity = .34 + flicker * .14;
        vent.inner.material.opacity = .48 + flicker * .12;
      }
      if (!active) continue;
      for (const foe of battle.fighters) {
        if (!foe.alive || vent.struck.has(foe.id) || foe.height > 2.4) continue;
        const distance = foe.position.distanceTo(vent.position);
        if (distance > ventRadius + foe.radius) continue;
        vent.struck.add(foe.id);
        this.away.subVectors(foe.position, vent.position);
        if (this.away.lengthSq() < .001) this.away.set(0, 1);
        this.away.normalize();
        battle.fieldHit(foe, 7 + mood * 3, this.away, 4.6, .18, true);
      }
    }

    for (const swing of this.swings) {
      const angle = Math.sin(this.time * 1.36 + swing.phase) * .96;
      swing.arm.rotation.x = angle;
      const velocity = Math.cos(this.time * 1.36 + swing.phase);
      const near = Math.abs(angle) < .63 && Math.abs(velocity) > .38;
      // The arm hangs at local -y, so its world offset is the negative sine.
      // Keeping the warning and the hit test on that side stops invisible hits.
      const bob = -Math.sin(angle) * 2.33;
      const worldX = swing.position.x + Math.sin(swing.yaw) * bob;
      const worldZ = swing.position.y + Math.cos(swing.yaw) * bob;
      swing.warning.material.opacity = near ? .34 : .13;
      swing.warning.scale.x = near ? 1.18 : .74;
      swing.warning.position.z = bob;
      if (!near && swing.struck.size) swing.struck.clear();
      if (near && !swing.wasNear) battle.play('swing', swing.position);
      swing.wasNear = near;
      if (!near) continue;
      for (const foe of battle.fighters) {
        if (!foe.alive || swing.struck.has(foe.id) || foe.height > 1.8) continue;
        const dz = foe.position.y - worldZ;
        const dx = foe.position.x - worldX;
        if (dx * dx + dz * dz > (0.92 + foe.radius) ** 2) continue;
        swing.struck.add(foe.id);
        this.direction.set(Math.sin(swing.yaw), Math.cos(swing.yaw))
          .multiplyScalar(-(Math.sign(velocity) || 1));
        this.away.set(dx, dz);
        if (this.away.lengthSq() > .001) this.direction.addScaledVector(this.away.normalize(), .8).normalize();
        battle.fieldHit(foe, 15, this.direction, 9.2, .46, false);
        battle.play('metal', swing.position);
      }
    }
  }

  avoid(actor: Fighter, move: Vector2) {
    if (!actor.alive) return;
    for (const vent of this.vents) {
      const distance = actor.position.distanceTo(vent.position);
      if (distance > 3.2 || distance < .001) continue;
      const pref = distance > 2.0 ? .35 : .72;
      this.away.subVectors(actor.position, vent.position).multiplyScalar(1 / distance);
      move.addScaledVector(this.away, pref * Math.max(0, 1 - distance / 3.4));
    }
    for (const swing of this.swings) {
      const dx = actor.position.x - swing.position.x, dz = actor.position.y - swing.position.y;
      const distance = Math.hypot(dx, dz);
      if (distance > 2.9 || distance < .001) continue;
      this.away.set(dx / distance, dz / distance);
      move.addScaledVector(this.away, .58 * (1 - distance / 3.4));
    }
  }
}
