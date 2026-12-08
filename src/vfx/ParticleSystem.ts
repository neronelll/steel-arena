import { BoxGeometry, Color, DynamicDrawUsage, InstancedMesh, MeshBasicMaterial, Object3D, Scene, Vector3 } from 'three';

type Particle = { pos: Vector3; velocity: Vector3; life: number; total: number; rotation: number; scale: number; style: string; tone: number };

export class ParticleSystem {
  private pool: Particle[] = Array.from({ length: 260 }, () => ({
    pos: new Vector3(), velocity: new Vector3(), life: 0, total: 0, rotation: 0, scale: 0, style: 'steel', tone: 0,
  }));
  private mesh = new InstancedMesh(new BoxGeometry(1, 1, 1), new MeshBasicMaterial(), this.pool.length);
  private dummy = new Object3D();
  private color = new Color();
  private cursor = 0;

  constructor(scene: Scene) {
    this.mesh.instanceMatrix.setUsage(DynamicDrawUsage);
    this.mesh.count = 0;
    this.mesh.frustumCulled = false;
    scene.add(this.mesh);
  }
  clear() {
    for (const particle of this.pool) particle.life = 0;
    this.mesh.count = 0;
  }
  burst(x: number, y: number, z: number, type: 'steel' | 'wood' | 'break' | 'dust' | 'stone' | 'focus' | 'ember', dx: number, dz: number) {
    const count = (type === 'focus' || type === 'ember') ? 5 : type === 'break' ? 33 : type === 'dust' ? 6 : type === 'steel' ? 17 : 16;
    for (let i = 0; i < count; i++) {
      const p = this.pool[this.cursor++ % this.pool.length];
      const angle = Math.random() * Math.PI * 2;
      const speed = 1.4 + Math.random() * 4;
      p.pos.set(x + (Math.random() - .5) * .19, y + Math.random() * .13, z + (Math.random() - .5) * .19);
      p.velocity.set(Math.cos(angle) * speed + dx * 1.6, .9 + Math.random() * 4.1, Math.sin(angle) * speed + dz * 1.6);
      if (type === 'focus') {
        p.pos.x += Math.cos(angle) * .26; p.pos.z += Math.sin(angle) * .26;
        p.velocity.set(-Math.cos(angle) * 2.1, 1.05, -Math.sin(angle) * 2.1);
      }
      if (type === 'ember') { p.velocity.set(-dx * 2 + (Math.random() - .5), 1.6 + Math.random() * 1.7, -dz * 2 + (Math.random() - .5)); }
      if (type === 'dust') p.velocity.multiplyScalar(.45);
      p.style = type;
      p.tone = Math.random();
      const wood = type === 'wood' || type === 'break';
      p.scale = wood || type === 'stone' ? .054 + Math.random() * .105 : .027 + Math.random() * .048;
      p.total = p.life = (wood || type === 'stone' ? .50 : .23) + Math.random() * .36;
      if (type === 'ember') p.life = p.total = .17 + Math.random() * .14;
      if (type === 'focus') { p.life = p.total = .125; p.scale *= .66; }
      p.rotation = angle;
    }
  }
  update(dt: number) {
    let count = 0;
    for (const p of this.pool) {
      if (p.life <= 0) continue;
      p.life -= dt;
      if (p.life <= 0) continue;
      p.velocity.y -= dt * (p.style === 'focus' ? 10 : 13);
      p.pos.addScaledVector(p.velocity, dt);
      if (p.pos.y < .03) {
        p.pos.y = .03;
        p.velocity.y = Math.abs(p.velocity.y) * .28;
        p.velocity.x *= .75;
        p.velocity.z *= .75;
      }
      p.rotation += dt * 12;
      const scale = p.scale * Math.min(1, p.life / .12);
      this.dummy.position.copy(p.pos);
      this.dummy.rotation.set(p.rotation, p.rotation * .62, p.rotation * .43);
      const wood = p.style === 'wood' || p.style === 'break';
      this.dummy.scale.set(scale, scale * (wood ? 3.6 : p.style === 'steel' ? 3 : 1.4), scale * .73);
      this.dummy.updateMatrix();
      this.mesh.setMatrixAt(count, this.dummy.matrix);
      const pigment = wood ? (p.tone > .44 ? 0x4a2410 : 0x7d5a3d) : p.style === 'steel'
        ? (p.tone > .65 ? 0xf0dfbb : p.tone > .25 ? 0xc58543 : 0xa2602e) : p.style === 'ember' ? (p.tone > .53 ? 0xe88a1c : 0xc43d0d) : p.style === 'focus' ? 0xe8c78c : 0x6b5a49;
      this.color.setHex(pigment);
      this.mesh.setColorAt(count++, this.color);
    }
    this.mesh.count = count;
    if (count > 0) {
      this.mesh.instanceMatrix.needsUpdate = true;
      if (this.mesh.instanceColor) this.mesh.instanceColor.needsUpdate = true;
    }
  }
}
