import {
  AdditiveBlending, BufferAttribute, BufferGeometry, CircleGeometry, Color, CylinderGeometry,
  DoubleSide, Group, InstancedMesh, Mesh, MeshBasicMaterial, MeshStandardMaterial, Object3D,
  PlaneGeometry, SphereGeometry, Vector3,
} from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { gates, towers } from './Layout';
import { box, mat, part } from './Models';
import { seeded } from './SurfaceTextures';

type Anchor = { x: number; z: number; y: number };

const pole = mat(0x1e1817, .10, .82);
const rope = mat(0x171412, .06, .86);
const paper = mat(0xa56f3e, .02, .58);
paper.emissive.setHex(0xc25f20);
paper.emissiveIntensity = .40;
const puddleInk = new MeshStandardMaterial({ color: 0x101d24, roughness: .05, metalness: .82,
  transparent: true, opacity: .82, depthWrite: false });

function paint(geometry: BufferGeometry, color: Color) {
  const count = geometry.attributes.position.count;
  const colors = new Float32Array(count * 3);
  for (let i = 0; i < count; i++) { colors[i * 3] = color.r; colors[i * 3 + 1] = color.g; colors[i * 3 + 2] = color.b; }
  geometry.setAttribute('color', new BufferAttribute(colors, 3));
}

function ropeBetween(root: Group, a: Vector3, b: Vector3) {
  const direction = b.clone().sub(a);
  const length = direction.length();
  if (length < .001) return;
  const midpoint = a.clone().add(b).multiplyScalar(.5);
  const mesh = part(root, new CylinderGeometry(.017, .017, length, 4), rope, midpoint.x, midpoint.y, midpoint.z);
  mesh.quaternion.setFromUnitVectors(new Vector3(0, 1, 0), direction.normalize());
}

export class Decor {
  private readonly wave = { value: 0 };
  private readonly glowMaterial = new MeshBasicMaterial({ color: 0xd07a38, transparent: true,
    opacity: .30, blending: AdditiveBlending, depthWrite: false });
  private readonly glows: Vector3[] = [];
  private time = 0;

  constructor(root: Group) {
    this.flags(root);
    this.garlands(root);
    this.puddles(root);
    this.leaves(root);
    const glowMesh = new InstancedMesh(new SphereGeometry(.27, 7, 5), this.glowMaterial, this.glows.length);
    const dummy = new Object3D();
    this.glows.forEach((point, index) => {
      dummy.position.copy(point);
      dummy.scale.setScalar(.78 + (index % 4) * .08);
      dummy.updateMatrix();
      glowMesh.setMatrixAt(index, dummy.matrix);
    });
    glowMesh.frustumCulled = false;
    root.add(glowMesh);
  }

  update(dt: number, mood: number) {
    this.time += dt;
    this.wave.value = this.time;
    this.glowMaterial.opacity = .22 + .08 * Math.sin(this.time * 1.7) ** 2 + mood * .06;
    this.glowMaterial.color.setHex(0xc56f34);
  }

  private flags(root: Group) {
    const geometries: BufferGeometry[] = [];
    const cloth = new MeshStandardMaterial({ color: 0xffffff, vertexColors: true, roughness: .85,
      metalness: 0, side: DoubleSide });
    cloth.onBeforeCompile = shader => {
      shader.uniforms.uWave = this.wave;
      shader.vertexShader = 'uniform float uWave;\n' + shader.vertexShader.replace(
        '#include <begin_vertex>',
        `#include <begin_vertex>
        float hang = clamp((4.15 - transformed.y) / 2.35, 0.0, 1.0);
        float flutter = hang * hang;
        transformed.x += sin(uWave * 2.1 + position.z * .73 + position.x * .31) * .22 * flutter;
        transformed.z += cos(uWave * 1.55 + position.x * .61 + hang * 1.4) * .09 * flutter;
        transformed.y += sin(uWave * 1.2 + position.x * .7) * .025 * flutter;`,
      );
    };
    const cloths = [new Color(0x501b1e), new Color(0x6f6047), new Color(0x1b2c36), new Color(0x3a172a)];
    const spots: (Anchor & { yaw: number; color: number })[] = [];
    for (const [x, z, yaw] of [gates[0], gates[2], gates[3], gates[5]]) {
      for (const side of [-1, 1]) spots.push({
        x: x + Math.cos(yaw + Math.PI / 2) * 3.35 * side,
        z: z - Math.sin(yaw + Math.PI / 2) * 3.35 * side,
        y: 0, yaw, color: spots.length % cloths.length,
      });
    }
    for (const tower of towers) spots.push({ x: tower.x + 1.25, z: tower.z + 1.25, y: 0,
      yaw: Math.atan2(-tower.x, -tower.z), color: spots.length % cloths.length });
    for (const spot of spots) {
      const width = .94, height = 2.35, top = 4.15;
      const geometry = new PlaneGeometry(width, height, 7, 11);
      geometry.translate(width * .5 + .055, -height * .5, 0);
      const emblem = new CircleGeometry(.27, 18);
      emblem.translate(width * .45, -height * .47, .022);
      const color = cloths[spot.color];
      paint(geometry, color);
      paint(emblem, color.clone().lerp(new Color(0xe9d4ad), .72));
      geometry.rotateY(spot.yaw);
      emblem.rotateY(spot.yaw);
      geometry.translate(spot.x, top, spot.z);
      emblem.translate(spot.x, top, spot.z);
      geometries.push(geometry, emblem);
      part(root, new CylinderGeometry(.042, .052, top + .22, 6), pole, spot.x, (top + .22) / 2, spot.z);
      const bar = box(root, pole, width + .16, .055, .055, spot.x, top + .02, spot.z);
      bar.rotation.y = spot.yaw;
    }
    const merged = mergeGeometries(geometries);
    geometries.forEach(g => g.dispose());
    if (!merged) return;
    const mesh = new Mesh(merged, cloth);
    mesh.castShadow = false;
    mesh.receiveShadow = false;
    root.add(mesh);
  }

  private garlands(root: Group) {
    const strings: { a: Anchor; b: Anchor; sag: number; spacing: number }[] = [
      { a: { x: -22, z: .1, y: 4.35 }, b: { x: 21, z: .1, y: 4.35 }, sag: 1.55, spacing: 2.55 },
      { a: { x: 0, z: 7.8, y: 4.0 }, b: { x: 0, z: 21, y: 4.0 }, sag: .82, spacing: 2.6 },
      { a: { x: 0, z: -8, y: 4.0 }, b: { x: 0, z: -19, y: 4.0 }, sag: .68, spacing: 2.45 },
      { a: { x: -26, z: 43, y: 3.75 }, b: { x: 26, z: 43, y: 3.75 }, sag: 1.25, spacing: 3.1 },
    ];
    for (const string of strings) {
      const steps = 14;
      const points: Vector3[] = [];
      for (let i = 0; i <= steps; i++) {
        const t = i / steps;
        points.push(new Vector3(
          string.a.x + (string.b.x - string.a.x) * t,
          string.a.y + (string.b.y - string.a.y) * t - Math.sin(Math.PI * t) * string.sag,
          string.a.z + (string.b.z - string.a.z) * t,
        ));
      }
      for (let i = 0; i < steps; i++) ropeBetween(root, points[i], points[i + 1]);
      const length = Math.hypot(string.b.x - string.a.x, string.b.z - string.a.z);
      const count = Math.max(3, Math.floor(length / string.spacing));
      for (let i = 1; i < count; i++) {
        const t = i / count;
        const y = string.a.y + (string.b.y - string.a.y) * t - Math.sin(Math.PI * t) * string.sag;
        const x = string.a.x + (string.b.x - string.a.x) * t;
        const z = string.a.z + (string.b.z - string.a.z) * t;
        part(root, new CylinderGeometry(.145, .175, .37, 8), paper, x, y - .31, z);
        for (const offset of [-.205, .205]) part(root, new CylinderGeometry(.16, .16, .045, 8), pole, x, y - .31 + offset, z);
        this.glows.push(new Vector3(x, y - .31, z));
      }
    }
  }

  private puddles(root: Group) {
    const random = seeded(7723);
    const spots = [[-13, 6.5], [7, -8], [26, 14], [-34, 17], [3, 30], [-44, 2], [37, -14], [-19, -17]];
    for (const [x, z] of spots) {
      const mesh = new Mesh(new CircleGeometry(1, 14), puddleInk);
      mesh.rotation.x = -Math.PI / 2;
      mesh.rotation.z = random() * Math.PI;
      mesh.position.set(x, .028, z);
      mesh.scale.set(1.9 + random() * 2.4, .75 + random() * 2.3, 1);
      mesh.receiveShadow = true;
      mesh.castShadow = false;
      root.add(mesh);
    }
  }

  private leaves(root: Group) {
    const random = seeded(1187);
    const leaves = new InstancedMesh(new PlaneGeometry(.15, .062), new MeshStandardMaterial({
      color: 0xffffff, roughness: .93, side: DoubleSide,
    }), 210);
    const dummy = new Object3D();
    const palette = [0x3d2620, 0x4b3127, 0x2e2419, 0x54402b, 0x37242a].map(c => new Color(c));
    for (let i = 0; i < 210; i++) {
      dummy.position.set((random() - .5) * 105, .031, (random() - .5) * 84);
      dummy.rotation.set(-Math.PI / 2, 0, random() * Math.PI);
      dummy.scale.set(.55 + random() * 1.2, .55 + random() * 1.2, 1);
      dummy.updateMatrix();
      leaves.setMatrixAt(i, dummy.matrix);
      leaves.setColorAt(i, palette[Math.floor(random() * palette.length)]);
    }
    leaves.receiveShadow = true;
    leaves.castShadow = false;
    leaves.frustumCulled = false;
    root.add(leaves);
  }
}
