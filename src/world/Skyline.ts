import {
  BackSide, BoxGeometry, BufferAttribute, BufferGeometry, Color, ConeGeometry, DoubleSide, Mesh,
  MeshBasicMaterial, Scene, ShaderMaterial, SphereGeometry, Vector2,
} from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { seeded } from './SurfaceTextures';

const skyVertex = `
varying vec3 vDirection;
void main() {
  vDirection = position;
  gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
}`;

const skyFragment = `
uniform float uTime;
uniform float uMood;
uniform vec3 uTop;
uniform vec3 uHorizon;
uniform vec3 uCloud;
uniform vec3 uMoon;
uniform vec3 uStar;
varying vec3 vDirection;

float hash(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * .1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}
float noise(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
             mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
  float v = 0.0, a = 0.5;
  for (int i = 0; i < 3; i++) { v += noise(p) * a; p = p * 2.07 + 11.3; a *= 0.52; }
  return v;
}
void main() {
  vec3 d = normalize(vDirection);
  float h = clamp(d.y, 0.0, 1.0);
  vec3 col = mix(uHorizon, uTop, pow(h, 0.58));
  col += uHorizon * 0.23 * exp(-h * 11.0);

  vec2 starCell = floor(d.xz / (d.y + 0.16) * 31.0);
  float star = step(0.9972, hash(starCell)) * smoothstep(0.03, 0.24, h);
  float twinkle = 0.52 + 0.48 * sin(uTime * 1.9 + hash(starCell) * 6.283);
  col += uStar * star * twinkle;

  float cloud = fbm(d.xz / (d.y + 0.28) * 2.15 + vec2(uTime * 0.0035, uTime * 0.001));
  cloud = smoothstep(0.50, 0.78, cloud) * smoothstep(0.02, 0.22, h);
  col = mix(col, uCloud, cloud * 0.43);

  vec3 moonDir = normalize(vec3(-0.57, 0.34, -0.75));
  float facing = dot(d, moonDir);
  float disc = smoothstep(0.99855, 0.99915, facing);
  float halo = pow(max(facing, 0.0), 190.0);
  col += uMoon * disc * 2.35;
  col += uMoon * halo * 0.24;

  col = mix(col, col * vec3(1.22, 0.63, 0.55) + vec3(0.045, 0.002, 0.004), uMood * 0.58);
  gl_FragColor = vec4(col, 1.0);
  #include <colorspace_fragment>
}`;

function ridge(radius: number, height: number, segments: number, seed: number, y = -3) {
  const random = seeded(seed);
  const heights = Array.from({ length: segments + 1 }, () => height * (.34 + random() * .66));
  heights[segments] = heights[0];
  const positions: number[] = [];
  const push = (x: number, yy: number, z: number) => positions.push(x, yy, z);
  for (let i = 0; i < segments; i++) {
    const a = i / segments * Math.PI * 2, b = (i + 1) / segments * Math.PI * 2;
    const x0 = Math.cos(a) * radius, z0 = Math.sin(a) * radius;
    const x1 = Math.cos(b) * radius, z1 = Math.sin(b) * radius;
    const h0 = heights[i], h1 = heights[i + 1];
    push(x0, y, z0); push(x1, y, z1); push(x1, y + h1, z1);
    push(x0, y, z0); push(x1, y + h1, z1); push(x0, y + h0, z0);
  }
  const geometry = new BufferGeometry();
  geometry.setAttribute('position', new BufferAttribute(new Float32Array(positions), 3));
  geometry.computeVertexNormals();
  geometry.computeBoundingSphere();
  return geometry;
}

type Layer = { material: MeshBasicMaterial; base: Color; blood: Color };

export class Skyline {
  private readonly uniforms = {
    uTime: { value: 0 }, uMood: { value: 0 },
    uTop: { value: new Color(0x090d18) },
    uHorizon: { value: new Color(0x27363c) },
    uCloud: { value: new Color(0x48535b) },
    uMoon: { value: new Color(0xffedc2) },
    uStar: { value: new Color(0xdce7ff) },
  };
  private readonly layers: Layer[] = [];
  private readonly dome: Mesh<SphereGeometry, ShaderMaterial>;
  private time = 0;

  constructor(scene: Scene) {
    this.dome = new Mesh(
      new SphereGeometry(190, 36, 22),
      new ShaderMaterial({
        uniforms: this.uniforms, vertexShader: skyVertex, fragmentShader: skyFragment,
        side: BackSide, depthWrite: false, fog: false,
      }),
    );
    this.dome.frustumCulled = false;
    this.dome.renderOrder = -20;
    scene.add(this.dome);

    this.ring(scene, ridge(115, 29, 96, 8101, -5), 0x151d24, 0x2b1a20, -12);
    this.ring(scene, ridge(89, 23, 84, 1777, -4), 0x111820, 0x25151b, -11);
    this.ring(scene, ridge(68, 15, 72, 449, -3), 0x0d1218, 0x1d1015, -10);

    this.pagodas(scene);
  }

  private ring(scene: Scene, geometry: BufferGeometry, base: number, blood: number, order: number) {
    const material = new MeshBasicMaterial({ color: base, fog: false, side: DoubleSide, depthWrite: false });
    const mesh = new Mesh(geometry, material);
    mesh.renderOrder = order;
    mesh.frustumCulled = false;
    scene.add(mesh);
    this.layers.push({ material, base: new Color(base), blood: new Color(blood) });
  }

  private pagodas(scene: Scene) {
    const dark: BufferGeometry[] = [];
    const windows: BufferGeometry[] = [];
    const pages = [[-2.45, 87, 0], [-0.28, 93, 1], [1.72, 84, 0], [2.86, 96, 1]];
    for (const [angle, radius, lit] of pages) {
      const x = Math.cos(angle) * radius, z = Math.sin(angle) * radius;
      const base = new BoxGeometry(7.4, 1.8, 7.4).toNonIndexed();
      base.translate(x, 0.9, z);
      dark.push(base);
      let width = 5.9;
      for (let tier = 0; tier < 4; tier++) {
        const y = 2.4 + tier * 3.15;
        const body = new BoxGeometry(width, 3.0, width).toNonIndexed();
        body.translate(x, y + 1.5, z);
        dark.push(body);
        const roof = new ConeGeometry(width * .83, 1.15, 4, 1).toNonIndexed();
        roof.rotateY(Math.PI / 4);
        roof.translate(x, y + 3.25, z);
        dark.push(roof);
        if (lit && tier % 2 === 0) {
          for (const side of [-1, 1]) {
            const pane = new BoxGeometry(.36, .34, .04).toNonIndexed();
            pane.translate(x + side * width * .24, y + 1.15, z + width * .5 + .03);
            windows.push(pane);
          }
        }
        width *= .76;
      }
    }
    const merged = mergeGeometries(dark);
    dark.forEach(g => g.dispose());
    if (merged) {
      const material = new MeshBasicMaterial({ color: 0x0b1016, fog: false, depthWrite: false });
      const mesh = new Mesh(merged, material);
      mesh.renderOrder = -9;
      mesh.frustumCulled = false;
      scene.add(mesh);
      this.layers.push({ material, base: new Color(0x0b1016), blood: new Color(0x1a0d12) });
    }
    const panes = mergeGeometries(windows);
    windows.forEach(g => g.dispose());
    if (panes) {
      const material = new MeshBasicMaterial({ color: 0xffb570, fog: false, depthWrite: false, transparent: true, opacity: .9 });
      const mesh = new Mesh(panes, material);
      mesh.renderOrder = -8;
      mesh.frustumCulled = false;
      scene.add(mesh);
      this.layers.push({ material, base: new Color(0xffb570), blood: new Color(0xff774e) });
    }
  }

  update(dt: number, focus: Vector2, mood: number) {
    this.time += dt;
    this.uniforms.uTime.value = this.time;
    this.uniforms.uMood.value = mood;
    this.dome.position.set(focus.x, 0, focus.y);
    for (const layer of this.layers) layer.material.color.copy(layer.base).lerp(layer.blood, mood);
  }
}
