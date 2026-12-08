import {
  AdditiveBlending, CylinderGeometry, Group, InstancedMesh, Mesh, MeshBasicMaterial,
  Object3D, PlaneGeometry, RingGeometry, ShaderMaterial,
  type MeshStandardMaterial,
} from 'three';
import type { Box } from '../core/Physics';
import { bastions, channels, courtLanterns, courtyardGates, firePositions, parapets, perimeter } from './Layout';
import { box, group, mat, part } from './Models';
import { seeded } from './SurfaceTextures';

const basalt = mat(0x333d46, .06, .82);
const blocks = [0x49535a, 0x3e474e, 0x525b60, 0x39464e].map(color => mat(color, .06, .8));
const caps = mat(0x626666, .15, .66);
const iron = mat(0x2a3239, .42, .61);
const bronze = mat(0x846650, .34, .6);
const weatheredRed = mat(0x563028, .14, .74);
const glow = mat(0xaf6b32, .1, .6);
glow.emissive.setHex(0xf19a48);
glow.emissiveIntensity = 1.65;
const goldLine = mat(0x9a714c, .35, .63);

export function buildFortifications(root: Group) {
  const rand = seeded(77235);
  for (const b of [...perimeter, ...bastions]) {
    const height = 'height' in b ? b.height : 2.45;
    masonry(root, b, height, rand);
  }
  for (const b of parapets) masonry(root, b, b.vault, rand);
  for (const [x, z] of courtyardGates) buildGate(root, x, z);
  for (const [x, z] of firePositions) buildEmberGrate(root, x, z);
  for (const [x, z] of courtLanterns) lantern(root, x, .35, z, 1);
  buildLightPools(root);
  buildCourtSeal(root);

  for (const channel of channels) {
    for (const side of [-1, 1]) {
      lantern(root, channel.x + side * (channel.hx - .27), .22, channel.z, .60);
    }
  }
}

function masonry(root: Group, b: Box, height: number, rand: () => number) {
  const major = b.hx >= b.hz;
  const span = (major ? b.hx : b.hz) * 2;
  const depth = (major ? b.hz : b.hx) * 2;
  const wall = group(root, b.x, 0, b.z);
  if (!major) wall.rotation.y = Math.PI / 2;
  box(wall, basalt, span, height - .07, depth * .94, 0, (height - .07) / 2, 0);
  box(wall, caps, span, .105, depth, 0, height - .0525, 0);

  const plinth = Math.min(.18, height * .28);
  box(wall, blocks[1], span, plinth, depth, 0, plinth * .5, 0);
  const rows = height < 1 ? 1 : Math.ceil((height - plinth) / .56);
  const row = (height - plinth - .11) / rows;
  const count = Math.ceil(span / (height < 1 ? 1.14 : 1.7));
  const unit = span / count;
  for (let r = 0; r < rows; r++) {
    for (let i = 0; i <= count; i++) {
      const shift = r % 2 ? unit * .5 : 0;
      const start = Math.max(-span / 2, i * unit - span / 2 - shift);
      const end = Math.min(span / 2, (i + 1) * unit - span / 2 - shift);
      if (end - start < .04) continue;
      const tone = blocks[Math.floor(rand() * blocks.length)];
      const y = plinth + (r + .5) * row;
      for (const side of [-1, 1]) {
        box(wall, tone, end - start - .04, row - .036, .07, (start + end) / 2, y, side * (depth / 2 - .036));
      }
    }
  }
  if (height < 1) return;
  for (const x of [-span / 2 + .24, span / 2 - .24]) {
    box(wall, caps, .48, height - .12, depth, x, (height - .12) / 2, 0);
  }
  const slots = Math.max(2, Math.floor(span / 4.1));
  for (let i = 0; i < slots; i++) {
    const x = ((i + .5) / slots - .5) * span;
    box(wall, basalt, Math.min(1.38, span / slots * .75), .41, depth * .86, x, height + .205, 0);
  }

  if (b.vault === undefined && span < 14) {
    for (const x of [-span * .25, span * .25]) lantern(wall, x, height + .19, depth * .32, .76);
  }
}

function buildGate(root: Group, x: number, z: number) {
  const gate = group(root, x, 0, z);
  for (const side of [-1, 1]) {
    const x = side * 3.1;
    box(gate, caps, 1.14, .23, 1.3, x, .115, 0);
    box(gate, basalt, .98, 1.19, 1.1, x, .78, 0);
    box(gate, weatheredRed, .74, 2.75, .68, x, 2.65, 0);
    for (const y of [1.45, 2.1, 3.46]) box(gate, iron, .84, .19, .79, x, y, 0);
    lantern(gate, x, 2.43, .5, .82);
    const roofTip = box(gate, basalt, 1.58, .24, 1.5, side * 3.67, 4.35, 0);
    roofTip.rotation.z = side * .17;
  }
  box(gate, weatheredRed, 7.5, .31, .75, 0, 3.66, 0);
  box(gate, basalt, 7.65, .34, 1.37, 0, 4.13, 0);
  box(gate, caps, 7.86, .10, 1.48, 0, 4.33, 0);
  for (let i = -10; i <= 10; i++) box(gate, iron, .13, .15, 1.40, i * .35, 4.32, 0);
  const bell = part(gate, new CylinderGeometry(.29, .45, .57, 12), bronze, 0, 3.21, 0);
  bell.castShadow = false;
  part(gate, new CylinderGeometry(.46, .46, .065, 12), caps, 0, 2.93, 0).castShadow = false;
}

function lantern(root: Object3D, x: number, y: number, z: number, scale: number) {
  const fixture = group(root, x, y, z);
  fixture.scale.setScalar(scale);
  box(fixture, basalt, .77, .35, .77, 0, -.18, 0);
  box(fixture, iron, .62, .08, .62);
  box(fixture, glow, .40, .52, .40, 0, .30, 0).castShadow = false;
  for (const dx of [-.24, .24]) for (const dz of [-.24, .24]) {
    box(fixture, iron, .07, .58, .07, dx, .30, dz);
  }
  const hood = part(fixture, new CylinderGeometry(.20, .52, .27, 4, 1, false, Math.PI / 4), basalt, 0, .69, 0);
  hood.scale.set(1.14, 1, 1.14);
}

function buildEmberGrate(root: Group, x: number, z: number) {
  const grate = group(root, x, 0, z);
  disk(grate, 1.2, .17, basalt);
  disk(grate, .97, .20, glow);
  for (let i = -3; i <= 3; i++) {
    const offset = i * .25;
    box(grate, iron, .10, .105, 2 * Math.sqrt(.98 ** 2 - offset ** 2), offset, .18, 0).castShadow = false;
  }
}

function disk(root: Group, radius: number, height: number, material: MeshStandardMaterial) {
  part(root, new CylinderGeometry(radius, radius, height, 16), material, 0, height / 2, 0).castShadow = false;
}

function buildCourtSeal(root: Group) {
  const seal = new MeshBasicMaterial({ color: 0x71624d });
  for (const [inner, outer] of [[4.05, 4.12], [3.77, 3.82], [2.94, 2.98]]) {
    const ring = new Mesh(new RingGeometry(inner, outer, 72), seal);
    ring.rotation.x = -Math.PI / 2;
    ring.position.y = .008;
    root.add(ring);
  }
  for (let i = 0; i < 4; i++) {
    const spoke = group(root);
    spoke.rotation.y = Math.PI / 2 * i;
    const point = box(spoke, goldLine, 2.98, .008, .085, 1.05, .012, 1.05);
    point.rotation.y = Math.PI / 4;
    point.castShadow = false;
    box(spoke, goldLine, .125, .008, .8, 0, .012, 4.55).castShadow = false;
  }
}

function buildLightPools(root: Group) {
  const sources = [...courtLanterns, ...firePositions, ...courtyardGates.flatMap(([x, z]) =>
    [[x - 3.1, z + .7], [x + 3.1, z + .7]]),
  ...channels.map(canal => [canal.x + Math.sign(canal.x) * (canal.hx + .4), canal.z])];
  const material = new ShaderMaterial({
    transparent: true,
    blending: AdditiveBlending,
    depthWrite: false,
    vertexShader: `
      varying vec2 offset;
      void main() {
        offset = 2.0 * uv - 1.0;
        gl_Position = projectionMatrix * modelViewMatrix * instanceMatrix * vec4(position, 1.0);
      }`,
    fragmentShader: `
      varying vec2 offset;
      void main() {
        float fade = 1.0 - smoothstep(0.0, 1.0, length(offset));
        gl_FragColor = vec4(1.0, 0.53, 0.21, 0.22 * fade * fade);
      }`,
  });
  const pools = new InstancedMesh(new PlaneGeometry(4.6, 4.6), material, sources.length);
  const pose = new Object3D();
  pose.rotation.x = -Math.PI / 2;
  for (const [index, [x, z]] of sources.entries()) {
    pose.position.set(x, .031, z);
    pose.updateMatrix();
    pools.setMatrixAt(index, pose.matrix);
  }
  root.add(pools);
}
