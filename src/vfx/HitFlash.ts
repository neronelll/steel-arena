import { Group, Mesh, MeshStandardMaterial } from 'three';

type Finish = { original: MeshStandardMaterial; flash: MeshStandardMaterial; alpha: number; owned: boolean };

export class HitFlash {
  private pairs: { mesh: Mesh; finish: Finish; shadow: boolean }[] = [];
  private finishes = new Map<MeshStandardMaterial, Finish>();
  private remaining = 0;
  private opacity = 1;
  constructor(root: Group, privateFade = false) {
    root.traverse(mesh => {
      if (!(mesh instanceof Mesh) || !(mesh.material instanceof MeshStandardMaterial)) return;
      const source = mesh.material;
      let finish = this.finishes.get(source);
      if (!finish) {
        const original = privateFade ? source.clone() : source;
        const flash = original.clone();
        flash.emissive.setHex(0xffd29a);
        flash.emissiveIntensity = .34;
        finish = { original, flash, alpha: original.opacity, owned: privateFade };
        this.finishes.set(source, finish);
      }
      mesh.material = finish.original;
      this.pairs.push({ mesh, finish, shadow: mesh.castShadow });
    });
  }
  hit() {
    this.remaining = .05;
    for (const pair of this.pairs) pair.mesh.material = pair.finish.flash;
  }
  update(dt: number) {
    if (this.remaining <= 0) return;
    this.remaining -= dt;
    if (this.remaining <= 0) for (const pair of this.pairs) pair.mesh.material = pair.finish.original;
  }
  fade(opacity: number) {
    if (this.opacity === opacity) return;
    this.opacity = opacity;
    for (const finish of this.finishes.values()) {
      if (!finish.owned) continue;
      for (const material of [finish.original, finish.flash]) {
        const transparent = opacity < 1;
        if (material.transparent !== transparent) material.needsUpdate = true;
        material.transparent = transparent;
        material.depthWrite = opacity === 1;
        material.opacity = opacity * finish.alpha;
      }
    }
    for (const pair of this.pairs) pair.mesh.castShadow = opacity === 1 && pair.shadow;
  }
  dispose() {
    for (const finish of this.finishes.values()) {
      finish.flash.dispose();
      if (finish.owned) finish.original.dispose();
    }
  }
}
