import {
  AdditiveBlending, BoxGeometry, CanvasTexture, Color, CylinderGeometry, DynamicDrawUsage, Group,
  InstancedMesh, MeshBasicMaterial, Object3D, PointLight, PlaneGeometry, Mesh, Scene, Sprite, SpriteMaterial, SRGBColorSpace, Vector2,
} from 'three';
import { batchStonework } from './BatchStonework';
import { fires as firePositions } from './FireZones';
import { box, group, mat, part } from './Models';
import { seeded } from './SurfaceTextures';

function fireMap() {
  const canvas = document.createElement('canvas');
  canvas.width = canvas.height = 128;
  const c = canvas.getContext('2d')!;
  const g = c.createLinearGradient(0, 18, 0, 120);
  g.addColorStop(0, '#b8400800'); g.addColorStop(.24, '#b03d0c1d');
  g.addColorStop(.59, '#cf6714a8'); g.addColorStop(.82, '#eda43ad4');
  g.addColorStop(1, '#f2cf8500');
  c.fillStyle = g;
  c.beginPath();
  c.moveTo(63, 8);
  c.bezierCurveTo(64, 34, 126, 67, 93, 105);
  c.bezierCurveTo(76, 126, 37, 120, 27, 105);
  c.bezierCurveTo(4, 80, 52, 48, 63, 8);
  c.fill();
  const texture = new CanvasTexture(canvas);
  texture.colorSpace = SRGBColorSpace;
  return texture;
}

type Brazier = { root: Group; flames: Sprite[] };
export class Braziers {
  private fires: Brazier[] = [];
  private ember = new InstancedMesh(new BoxGeometry(1, 1, 1), new MeshBasicMaterial(), 72);
  private dummy = new Object3D();
  private color = new Color();
  private time = 0;
  private elapsed = 0;
  private light = new PointLight(0xd0823f, 13, 7.5, 2);
  private sparks: { phase: number; x: number; z: number; rate: number; y: number; size: number }[] = [];

  constructor(scene: Scene) {
    const steel = mat(0x1e2126, .84, .34);
    const rim = mat(0x573b2b, .78, .36);
    const coals = mat(0x2e1b14, .10, .94);
    coals.emissive.setHex(0x7a2106);
    coals.emissiveIntensity = .60;
    const fixtures = new Group();
    scene.add(fixtures, this.light);
    const map = fireMap();
    const random = seeded(4739);
    const pool = document.createElement('canvas');
    pool.width = pool.height = 64;
    const c = pool.getContext('2d')!;
    const falloff = c.createRadialGradient(32, 32, 1, 32, 32, 31);
    falloff.addColorStop(0, '#db783b77'); falloff.addColorStop(.38, '#cc6a293c'); falloff.addColorStop(1, '#cc6a2900');
    c.fillStyle = falloff;
    c.fillRect(0, 0, 64, 64);
    const haloInk = new MeshBasicMaterial({ map: new CanvasTexture(pool), blending: AdditiveBlending, transparent: true, depthWrite: false });
    const haloShape = new PlaneGeometry(5.5, 5.5);
    for (const { x, y: z } of firePositions) {
      const root = group(fixtures, x, .46, z);
      part(root, new CylinderGeometry(.30, .39, .46, 8), steel, 0, -.23, 0);
      part(root, new CylinderGeometry(.29, .41, .15, 8), steel, 0, .075, 0);
      part(root, new CylinderGeometry(.53, .28, .30, 10), steel, 0, .28, 0);
      part(root, new CylinderGeometry(.56, .52, .073, 10), rim, 0, .433, 0);
      part(root, new CylinderGeometry(.494, .48, .062, 10), coals, 0, .479, 0);
      for (let i = 0; i < 8; i++) {
        const a = i * Math.PI / 4;
        const prong = box(root, steel, .07, .27, .075, Math.cos(a) * .515, .50, Math.sin(a) * .515);
        prong.rotation.z = Math.cos(a) * .21;
        prong.rotation.x = -Math.sin(a) * .21;
      }
      const flames = [-1, 0, 1].map((side, i) => {
        const flame = new Sprite(new SpriteMaterial({ map, color: i === 1 ? 0xf2bd7c : 0xd4742b,
          blending: AdditiveBlending, transparent: true, depthWrite: false, fog: false }));
        flame.position.set(side * .18, .85, side * .06);
        root.add(flame);
        return flame;
      });
      const halo = new Mesh(haloShape, haloInk);
      halo.rotation.x = -Math.PI / 2;
      halo.position.set(x, .024, z);
      scene.add(halo);
      this.fires.push({ root, flames });
      for (let i = 0; i < 18; i++) {
        this.sparks.push({ phase: random(), x: random() - .5, z: random() - .5, rate: .42 + random() * .43,
          y: .9 + random() * 1.2, size: .017 + random() * .034 });

      }
    }
    batchStonework(fixtures);
    this.ember.instanceMatrix.setUsage(DynamicDrawUsage);
    this.ember.frustumCulled = false;
    scene.add(this.ember);
    this.ember.count = 0;
  }
  update(dt: number, focus: Vector2) {
    this.time += dt;
    this.elapsed += dt;
    if (this.elapsed < .031) return;
    this.elapsed = 0;
    const t = this.time;
    let closest = Infinity;
    this.fires.forEach(({ root, flames }, j) => {
      const distance = (root.position.x - focus.x) ** 2 + (root.position.z - focus.y) ** 2;
      if (distance < closest) {
        closest = distance;
        this.light.position.set(root.position.x, 1.45, root.position.z);
        this.light.intensity = 15 + Math.sin(t * 11 + j * 2) * 2.6;
      }
      flames.forEach((f, i) => {
        f.visible = distance < 25 ** 2;
        if (!f.visible) return;
        const p = t * (8.4 + i * 2.6) + i * 2 + j;
        f.scale.set(.44 + Math.sin(p) * .07, .82 + Math.sin(p + 1.4) * .16, 1);
        f.position.y = .79 + (f.scale.y - .82) * .42;
        f.material.rotation = Math.sin(p * .51) * .14;
        f.material.opacity = .40 + .09 * Math.sin(p);
      });
    });
    this.light.intensity *= Math.max(0, 1 - closest / (23 * 23));
    let count = 0;
    this.sparks.forEach((e, i) => {
      const root = this.fires[Math.floor(i / 18)].root;
      if ((root.position.x - focus.x) ** 2 + (root.position.z - focus.y) ** 2 > 21 ** 2) return;
      const f = (e.phase + e.rate * t) % 1;
      this.dummy.position.set(root.position.x + e.x * (.48 + f * 1.2) + Math.sin(t * 1.5 + i) * f * .16,
        root.position.y + .54 + f * e.y, root.position.z + e.z * (.48 + f * 1.2));
      this.dummy.scale.set(e.size * (1 - f), e.size * (1 - f) * 2.1, e.size * (1 - f));
      this.dummy.rotation.z = Math.sin(t * 2 + i) * .38;
      this.dummy.updateMatrix();
      this.ember.setMatrixAt(count, this.dummy.matrix);
      this.ember.setColorAt(count++, this.color.setHex(i % 3 === 0 ? 0xdfa05c : 0x8c4a27));
    });
    this.ember.count = count;
    if (count) {
      this.ember.instanceMatrix.needsUpdate = true;
      if (this.ember.instanceColor) this.ember.instanceColor.needsUpdate = true;
    }
  }
}
