import {
  AdditiveBlending, CanvasTexture, Color, DoubleSide, DodecahedronGeometry, DynamicDrawUsage,
  InstancedMesh, MeshBasicMaterial, Object3D, PlaneGeometry, Scene, SRGBColorSpace, Vector2,
} from 'three';
import { cherryTrees, grassBeds, ponds } from './Layout';
import { seeded } from './SurfaceTextures';

type Flake = { x: number; y: number; z: number; fall: number; drift: number; phase: number; size: number; petal: boolean };
type Mote = { x: number; z: number; height: number; phase: number; speed: number; reach: number };

function hazeTexture() {
  const canvas = document.createElement('canvas');
  canvas.width = canvas.height = 128;
  const ctx = canvas.getContext('2d')!;
  const gradient = ctx.createRadialGradient(64, 64, 2, 64, 64, 62);
  gradient.addColorStop(0, '#ffffff66');
  gradient.addColorStop(.43, '#ffffff2e');
  gradient.addColorStop(1, '#ffffff00');
  ctx.fillStyle = gradient;
  ctx.fillRect(0, 0, 128, 128);
  const texture = new CanvasTexture(canvas);
  texture.colorSpace = SRGBColorSpace;
  return texture;
}

export class Weather {
  private readonly flakes: Flake[] = [];
  private readonly motes: Mote[] = [];
  private readonly ash: InstancedMesh;
  private readonly fireflies: InstancedMesh;
  private readonly mist: InstancedMesh;
  private readonly dummy = new Object3D();
  private readonly color = new Color();
  private readonly ashBase = new Color(0xffffff);
  private readonly ashMood = new Color(0xb87456);
  private readonly mistBase = new Color(0x66787c);
  private readonly mistMood = new Color(0x4d2f33);
  private readonly wind = new Vector2();
  private time = 0;
  private gust = 0;

  constructor(scene: Scene) {
    const random = seeded(31573);
    const ashMaterial = new MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: .72 });
    this.ash = new InstancedMesh(new DodecahedronGeometry(1, 0), ashMaterial, 280);
    this.ash.instanceMatrix.setUsage(DynamicDrawUsage);
    this.ash.frustumCulled = false;
    scene.add(this.ash);
    for (let i = 0; i < 280; i++) {
      this.flakes.push({
        x: (random() - .5) * 104, y: random() * 12, z: (random() - .5) * 82,
        fall: .55 + random() * 1.15, drift: .32 + random() * .85,
        phase: random() * Math.PI * 2, size: .014 + random() * .027, petal: random() > .64,
      });
      this.ash.setColorAt(i, new Color(i % 5 === 0 ? 0x96736f : i % 3 === 0 ? 0x7c6156 : 0x64615c));
    }

    const glow = new MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: .8,
      blending: AdditiveBlending, depthWrite: false, fog: true });
    this.fireflies = new InstancedMesh(new DodecahedronGeometry(.052, 0), glow, 54);
    this.fireflies.instanceMatrix.setUsage(DynamicDrawUsage);
    this.fireflies.frustumCulled = false;
    scene.add(this.fireflies);
    const anchors: [number, number][] = [
      ...grassBeds.map(bed => [bed.x, bed.z] as [number, number]),
      ...ponds.map(p => [p.x, p.z] as [number, number]),
      ...cherryTrees.map(([x, z]) => [x, z] as [number, number]),
    ];
    for (let i = 0; i < 54; i++) {
      const [x, z] = anchors[Math.floor(random() * anchors.length)];
      this.motes.push({ x: x + (random() - .5) * 3.6, z: z + (random() - .5) * 3.2,
        height: .35 + random() * 2.1, phase: random() * Math.PI * 2, speed: .45 + random() * .9,
        reach: .35 + random() * .9 });
      this.fireflies.setColorAt(i, new Color(i % 3 === 0 ? 0x6fa76b : i % 3 === 1 ? 0xb88b4b : 0xcbb37d));
    }

    const mistMaterial = new MeshBasicMaterial({ map: hazeTexture(), color: 0x9fb3b5,
      transparent: true, opacity: .105, depthWrite: false, side: DoubleSide });
    this.mist = new InstancedMesh(new PlaneGeometry(12, 12), mistMaterial, 10);
    this.mist.instanceMatrix.setUsage(DynamicDrawUsage);
    this.mist.frustumCulled = false;
    this.mist.renderOrder = 1;
    scene.add(this.mist);
    this.mistData = Array.from({ length: 10 }, () => ({
      x: (random() - .5) * 92, z: (random() - .5) * 76, scale: 1.1 + random() * 1.9,
      phase: random() * Math.PI * 2, speed: .11 + random() * .18,
    }));
  }

  private mistData: { x: number; z: number; scale: number; phase: number; speed: number }[] = [];

  update(dt: number, focus: Vector2, mood: number) {
    this.time += dt;
    const t = this.time;
    const gust = Math.max(0, Math.sin(t * .23 + 1.2) ** 3 + Math.sin(t * .071) * .35);
    this.gust = gust;
    this.wind.set(.46 + gust * 1.35 + mood * .38, .10 + Math.sin(t * .19) * .22);

    let count = 0;
    for (const f of this.flakes) {
      f.y -= (f.fall + gust * .55) * dt;
      f.x += (this.wind.x + Math.sin(t * .8 + f.phase) * .28) * dt;
      f.z += (this.wind.y + Math.cos(t * .63 + f.phase) * .19) * dt;
      if (f.y < .03) {
        f.y = 9.5 + (f.phase % 1) * 5;
        f.x = focus.x + (f.phase * 7919 % 1 - .5) * 66;
        f.z = focus.y + (f.phase * 104729 % 1 - .5) * 54;
      }
      if (f.x < focus.x - 34) f.x += 68;
      else if (f.x > focus.x + 34) f.x -= 68;
      if (f.z < focus.y - 30) f.z += 60;
      else if (f.z > focus.y + 30) f.z -= 60;
      const size = f.petal ? f.size * 1.55 : f.size;
      this.dummy.position.set(f.x, f.y, f.z);
      this.dummy.rotation.set(t * (f.petal ? 1.8 : .7) + f.phase, f.phase + t * .6, t * .9 + f.phase);
      this.dummy.scale.set(size, size * (f.petal ? .24 : 1.6), size * (f.petal ? .72 : 1));
      this.dummy.updateMatrix();
      this.ash.setMatrixAt(count++, this.dummy.matrix);
    }
    this.ash.count = count;
    this.ash.instanceMatrix.needsUpdate = true;
    (this.ash.material as MeshBasicMaterial).color.copy(this.color.copy(this.ashBase).lerp(this.ashMood, mood * .72));

    count = 0;
    for (let i = 0; i < this.motes.length; i++) {
      const m = this.motes[i];
      const dx = m.x - focus.x, dz = m.z - focus.y;
      if (dx * dx + dz * dz > 27 * 27) continue;
      const pulse = .5 + .5 * Math.sin(t * m.speed * 2.1 + m.phase);
      this.dummy.position.set(
        m.x + Math.sin(t * m.speed + m.phase) * m.reach,
        m.height + Math.sin(t * m.speed * 1.7 + m.phase * 2.1) * .32,
        m.z + Math.cos(t * m.speed * .83 + m.phase) * m.reach,
      );
      const size = .55 + pulse * .85;
      this.dummy.scale.setScalar(size);
      this.dummy.rotation.set(t * .8, t * .6, 0);
      this.dummy.updateMatrix();
      this.fireflies.setMatrixAt(count++, this.dummy.matrix);
    }
    this.fireflies.count = count;
    this.fireflies.instanceMatrix.needsUpdate = true;
    (this.fireflies.material as MeshBasicMaterial).opacity = .34 + .24 * Math.sin(t * 1.7) ** 2 + mood * .08;

    for (let i = 0; i < this.mistData.length; i++) {
      const m = this.mistData[i];
      const drift = t * m.speed + m.phase;
      const x = m.x + Math.sin(drift * .7) * 5 + focus.x * .08;
      const z = m.z + Math.cos(drift * .53) * 4 + focus.y * .08;
      this.dummy.position.set(x, .38 + Math.sin(drift) * .08, z);
      this.dummy.rotation.set(-Math.PI / 2, 0, drift * .14);
      this.dummy.scale.setScalar(m.scale);
      this.dummy.updateMatrix();
      this.mist.setMatrixAt(i, this.dummy.matrix);
    }
    this.mist.instanceMatrix.needsUpdate = true;
    const mist = this.mist.material as MeshBasicMaterial;
    mist.color.copy(this.color.copy(this.mistBase).lerp(this.mistMood, mood * .6));
    mist.opacity = .075 + gust * .035 + mood * .025;
  }
}
