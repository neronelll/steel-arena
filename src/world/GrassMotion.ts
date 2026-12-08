import { DynamicDrawUsage, InstancedMesh, Object3D, Vector3 } from 'three';
import type { Fighter } from '../combat/Fighter';

type Stem = { rest: Object3D; index: number; x: number; z: number; pushX: number; pushZ: number };
const size = 2;
const key = (x: number, z: number) => x * 1000 + z;
const axisX = new Vector3(1, 0, 0), axisZ = new Vector3(0, 0, 1);

export class GrassMotion {
  private cells = new Map<number, Stem[]>();
  private bending = new Set<Stem>();
  private dummy = new Object3D();
  private count = 0;
  private elapsed = 0;
  constructor(private mesh: InstancedMesh) {
    this.mesh.instanceMatrix.setUsage(DynamicDrawUsage);
  }

  add(rest: Object3D) {
    const id = key(Math.floor(rest.position.x / size), Math.floor(rest.position.z / size));
    const cell = this.cells.get(id) ?? [];
    cell.push({ rest: rest.clone(), x: 0, z: 0, pushX: 0, pushZ: 0, index: this.count++ });
    this.cells.set(id, cell);
  }

  update(dt: number, fighters: readonly Fighter[]) {
    this.elapsed += dt;
    if (this.elapsed < .031) return;
    const blend = 1 - Math.exp(-13 * this.elapsed), recovery = Math.exp(-5.6 * this.elapsed);
    this.elapsed = 0;
    for (const f of fighters) {
      if (!f.model.root.visible || f.height > .8) continue;
      const cx = Math.floor(f.position.x / size), cz = Math.floor(f.position.y / size);
      for (let x = cx - 1; x <= cx + 1; x++) for (let z = cz - 1; z <= cz + 1; z++) {
        const cell = this.cells.get(key(x, z));
        if (!cell) continue;
        for (const s of cell) {
          const dx = s.rest.position.x - f.position.x, dz = s.rest.position.z - f.position.y;
          const d2 = dx ** 2 + dz ** 2;
          if (d2 >= 1.04) continue;
          const distance = Math.max(.14, Math.sqrt(d2));
          const strength = (1 - distance / 1.02) / distance;
          s.pushX += dx * strength;
          s.pushZ += dz * strength;
          this.bending.add(s);
        }
      }
    }
    if (!this.bending.size) return;
    for (const s of this.bending) {
      const pushed = s.pushX !== 0 || s.pushZ !== 0;
      s.x = pushed ? s.x + (s.pushX - s.x) * blend : s.x * recovery;
      s.z = pushed ? s.z + (s.pushZ - s.z) * blend : s.z * recovery;
      s.pushX = s.pushZ = 0;
      if (!pushed && Math.abs(s.x) + Math.abs(s.z) < .008) {
        this.mesh.setMatrixAt(s.index, s.rest.matrix);
        this.bending.delete(s);
      } else {
        this.dummy.position.copy(s.rest.position);
        this.dummy.position.x += s.x * s.rest.scale.y * .38;
        this.dummy.position.z += s.z * s.rest.scale.y * .38;
        this.dummy.scale.copy(s.rest.scale);
        this.dummy.rotation.copy(s.rest.rotation);
        this.dummy.rotateOnWorldAxis(axisX, s.z);
        this.dummy.rotateOnWorldAxis(axisZ, -s.x);
        this.dummy.updateMatrix();
        this.mesh.setMatrixAt(s.index, this.dummy.matrix);
      }
      this.mesh.instanceMatrix.addUpdateRange(s.index * 16, 16);
    }
    this.mesh.instanceMatrix.needsUpdate = true;
  }
}
