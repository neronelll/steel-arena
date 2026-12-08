import { AdditiveBlending, Color, DoubleSide, Mesh, NormalBlending, PlaneGeometry, Scene, ShaderMaterial, Vector2 } from 'three';
import { strikeVertex, strikeFragment } from './StrikeShader';

const motifs = { crescent: 0, thrust: 1, cross: 2, ring: 3, pillar: 4, wake: 5, seal: 6, fissure: 7, smoke: 8, orbit: 9, drop: 10 };
export type Motif = keyof typeof motifs;
export class StrikeBursts {
  private cursor = 0;
  private items;
  constructor(scene: Scene) {
    const geometry = new PlaneGeometry(2, 2);
    this.items = Array.from({ length: 58 }, () => {
      const material = new ShaderMaterial({ vertexShader: strikeVertex, fragmentShader: strikeFragment,
        transparent: true, depthWrite: false, side: DoubleSide, blending: AdditiveBlending,
        uniforms: { tint: { value: new Color() }, age: { value: 0 }, style: { value: 0 }, power: { value: 0 } } });
      const mesh = new Mesh(geometry, material);
      mesh.rotation.order = 'YXZ';
      mesh.renderOrder = 2;
      mesh.visible = false;
      scene.add(mesh);
      return { mesh, time: 0, life: 1, shape: 'ring' as Motif, height: 0, size: 1 };
    });
  }

  spawn(shape: Motif, p: Vector2, yaw: number, color: number, size: number, life: number, power = 0, side = 1, lift = 0) {
    const f = this.items[this.cursor++ % this.items.length];
    const m = f.mesh;
    const u = m.material.uniforms;
    u.tint.value.setHex(color);
    u.style.value = motifs[shape];
    u.power.value = power;
    u.age.value = 0;
    f.time = 0;
    f.life = life;
    f.shape = shape;
    f.size = size;
    m.material.blending = shape === 'smoke' ? NormalBlending : AdditiveBlending;
    m.visible = true;
    const height = shape === 'pillar' ? size * .87 : shape === 'cross' ? 1.06 :
      shape === 'wake' ? .68 : shape === 'ring' || shape === 'seal' || shape === 'fissure' ? .085 : .84;
    f.height = height + lift;
    m.position.set(p.x, f.height, p.y);
    m.rotation.set(-Math.PI / 2, yaw + Math.PI, 0);
    m.scale.set(size * side, size, 1);
    if (shape === 'pillar') {
      m.rotation.set(-.37, 0, -.10);
      m.scale.set(size * .59, size * 1.47, 1);
    } else if (shape === 'drop') {
      m.rotation.set(-.42, yaw + .32, -.43 * side);
      m.scale.set(size * .79 * side, size, 1);
    } else if (shape === 'smoke') {
      m.rotation.set(-.93, 0, yaw * .14);
      m.position.y = .32 + lift;
      f.height = m.position.y;
    } else if (shape === 'orbit') {
      m.rotation.x += .13;
      m.position.y = .46 + lift;
    } else if (shape === 'cross') {
      m.rotation.set(-.82, 0, yaw * .39);
      m.scale.setScalar(size);
    } else if (shape === 'wake' || shape === 'thrust') {
      m.scale.x = size * (shape === 'wake' ? .28 : .42) * side;
      m.position.x += Math.sin(yaw) * size * (shape === 'thrust' ? .82 : -.64);
      m.position.z += Math.cos(yaw) * size * (shape === 'thrust' ? .82 : -.64);
    } else if (shape === 'crescent') {
      m.scale.y *= .89;
      m.rotation.x += .20 * side;
    }
  }

  impact(p: Vector2, yaw: number, color: number, heavy: boolean) {
    this.spawn('cross', p, yaw, color, heavy ? 1.48 : .76, heavy ? .29 : .17, Number(heavy));
    if (heavy) this.spawn('ring', p, yaw, color, 1.66, .34, .58);
  }

  update(dt: number) {
    for (const f of this.items) {
      if (!f.mesh.visible) continue;
      f.time += dt;
      const age = Math.min(1, f.time / f.life);
      f.mesh.material.uniforms.age.value = age;
      if (f.shape === 'smoke') {
        f.mesh.position.y = f.height + age * .43;
        f.mesh.scale.set(f.size * (.65 + age * .57), f.size * (.37 + age * .38), 1);
      }
      if (f.time >= f.life) f.mesh.visible = false;
    }
  }
  clear() { for (const f of this.items) f.mesh.visible = false; }
}
