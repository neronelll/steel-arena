import { CanvasTexture, DynamicDrawUsage, InstancedMesh, MeshBasicMaterial, Object3D, PlaneGeometry, Scene } from 'three';
import type { Fighter } from '../combat/Fighter';
import { fighterColors } from '../combat/FreeForAll';

export class ContactShadows {
  private mesh;
  private pose = new Object3D();
  constructor(scene: Scene) {
    const canvas = document.createElement('canvas');
    canvas.width = canvas.height = 32;
    const c = canvas.getContext('2d')!;
    const ink = c.createRadialGradient(16, 16, 1, 16, 16, 15);
    ink.addColorStop(0, '#000b');
    ink.addColorStop(.46, '#0007');
    ink.addColorStop(1, '#0000');
    c.fillStyle = ink;
    c.fillRect(0, 0, 32, 32);
    this.mesh = new InstancedMesh(new PlaneGeometry(1, 1), new MeshBasicMaterial({
      map: new CanvasTexture(canvas), transparent: true, opacity: .73, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -1,
    }), fighterColors.length);
    this.mesh.instanceMatrix.setUsage(DynamicDrawUsage);
    this.mesh.frustumCulled = false;
    this.mesh.count = 0;
    this.pose.rotation.x = -Math.PI / 2;
    scene.add(this.mesh);
  }

  update(fighters: readonly Fighter[]) {
    let count = 0;
    for (const f of fighters) {
      if (!f.model.root.visible) continue;
      const span = 1.4 + f.height * .45;
      this.pose.position.set(f.position.x + f.height * .15, .023, f.position.y + f.height * .10);
      this.pose.scale.set(span, span * .86, 1);
      this.pose.updateMatrix();
      this.mesh.setMatrixAt(count++, this.pose.matrix);
    }
    this.mesh.count = count;
    if (count) this.mesh.instanceMatrix.needsUpdate = true;
  }
}
