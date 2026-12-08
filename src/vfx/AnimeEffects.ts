import { AdditiveBlending, BufferGeometry, Group, Mesh, MeshBasicMaterial, RingGeometry, Scene, Vector2, Vector3 } from 'three';
import type { Fighter } from '../combat/Fighter';

type Echo = { pose: Group; ink: MeshBasicMaterial; age: number };
export class AnimeEffects {
  private rings: { mesh: Mesh<RingGeometry, MeshBasicMaterial>; age: number; size: number }[] = [];
  private echoes = new Map<Fighter, Echo[]>();
  private ringShape = new RingGeometry(.91, 1, 44);
  private point = new Vector3();
  private scale = new Vector3();

  constructor(private scene: Scene) {}
  ring(p: Vector2, color: number, size: number) {
    const mesh = new Mesh(this.ringShape, new MeshBasicMaterial({ color, transparent: true,
      blending: AdditiveBlending, depthWrite: false, opacity: .55 }));
    mesh.rotation.x = -Math.PI / 2;
    mesh.position.set(p.x, .052, p.y);
    mesh.scale.setScalar(.24);
    this.scene.add(mesh);
    this.rings.push({ mesh, size, age: 0 });
  }
  echo(f: Fighter) {
    let echoes = this.echoes.get(f);
    if (!echoes) { echoes = []; this.echoes.set(f, echoes); }
    if (echoes.length >= 4) this.remove(echoes.shift()!);
    const pose = new Group();
    const ink = new MeshBasicMaterial({ color: f.definition.color, transparent: true, opacity: .18, depthWrite: false });
    f.model.root.updateWorldMatrix(true, true);
    f.model.root.traverseVisible(node => {
      if (!(node instanceof Mesh) || !node.userData.echo || !(node.geometry instanceof BufferGeometry)) return;
      const copy = new Mesh(node.geometry, ink);
      node.matrixWorld.decompose(this.point, copy.quaternion, this.scale);
      copy.position.set(this.point.x - f.facing.x * .12, this.point.y, this.point.z - f.facing.y * .12);
      copy.scale.copy(this.scale);
      pose.add(copy);
    });
    this.scene.add(pose);
    echoes.push({ pose, ink, age: 0 });
  }
  update(dt: number) {
    this.rings = this.rings.filter(r => {
      r.age += dt;
      const f = r.age / .36;
      r.mesh.scale.setScalar(.24 + r.size * (1 - (1 - Math.min(1, f)) ** 2));
      r.mesh.material.opacity = .58 * (1 - Math.min(1, f));
      if (f < 1) return true;
      r.mesh.removeFromParent(); r.mesh.material.dispose();
      return false;
    });
    for (const [fighter, echoes] of this.echoes) {
      this.echoes.set(fighter, echoes.filter(e => {
        e.age += dt;
        e.ink.opacity = .24 * Math.max(0, 1 - e.age / .32);
        if (e.age < .32) return true;
        this.remove(e);
        return false;
      }));
      if (!this.echoes.get(fighter)?.length) this.echoes.delete(fighter);
    }
  }
  clear() {
    this.update(1);
    this.echoes.clear();
  }
  private remove(e: Echo) { e.pose.removeFromParent(); e.ink.dispose(); }
}
