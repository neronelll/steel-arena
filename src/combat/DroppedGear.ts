import { Group, Mesh, MeshStandardMaterial, Quaternion, Scene, Vector3 } from 'three';
import type { Fighter } from './Fighter';

type Drop = { owner: Fighter; mesh: Group; position: Vector3; spin: number; time: number; sign: number; lift: number };
export class DroppedGear {
  private drops: Drop[] = [];
  constructor(private scene: Scene) {}
  spawn(owner: Fighter) {
    owner.model.heldGear().forEach((gear, i) => {
      const position = gear.getWorldPosition(new Vector3());
      const rotation = gear.getWorldQuaternion(new Quaternion());
      const mesh = gear.clone();
      mesh.traverse(child => {
        if (!(child instanceof Mesh) || !(child.material instanceof MeshStandardMaterial)) return;
        child.material = child.material.clone();
        child.material.opacity = 1;
        child.material.transparent = false;
        child.material.depthWrite = true;
      });
      mesh.position.copy(position);
      mesh.quaternion.copy(rotation);
      this.scene.add(mesh);
      this.drops.push({ owner, mesh, position, time: 0, spin: rotation.y, sign: i % 2 ? -1 : 1,
        lift: .09 });
    });
  }
  update(dt: number) {
    for (let i = this.drops.length - 1; i >= 0; i--) {
      const d = this.drops[i];
      if (d.owner.alive) {
        this.remove(d);
        this.drops.splice(i, 1);
        continue;
      }
      if (d.time >= .67) continue;
      d.time = Math.min(.67, d.time + dt);
      const t = d.time;
      const y = t < .37 ? d.position.y * (1 - (t / .37) ** 2) : .22 * Math.sin(Math.PI * (t - .37) / .30);
      d.mesh.position.set(d.position.x + d.sign * .42 * (1 - (1 - t / .67) ** 2), d.lift + y,
        d.position.z + .34 * t / .67);
      d.mesh.rotation.set(Math.sin(t / .67 * Math.PI) * .64,
        d.spin + d.sign * t * 1.8, Math.sin(Math.PI * t / .67) * .44);
    }
  }
  clear() { for (const d of this.drops) this.remove(d); this.drops.length = 0; }
  private remove(d: Drop) {
    d.mesh.removeFromParent();
    d.mesh.traverse(child => { if (child instanceof Mesh && child.material instanceof MeshStandardMaterial) child.material.dispose(); });
  }
}
