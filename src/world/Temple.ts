import { BufferGeometry, CylinderGeometry, DoubleSide, Float32BufferAttribute, CircleGeometry, Group, RingGeometry } from 'three';
import type { Box } from '../core/Physics';
import { box, group, mat, part } from './Models';

const lacquer = mat(0x4a251e, .28, .46);
const crimson = mat(0x5d3026, .24, .44);
const tile = mat(0x2b333b, .14, .64);
tile.emissive.setHex(0x0c1015);
tile.emissiveIntensity = .5;
tile.side = DoubleSide;
const gateLacquer = mat(0x63352c, .26, .44);
const gateCrimson = mat(0x7a4232, .22, .42);
const gateTile = mat(0x323a42, .12, .62);
gateTile.emissive.setHex(0x10151a);
gateTile.emissiveIntensity = .5;
const ridge = mat(0x323a42, .18, .58);
const stone = mat(0x272b34, .16, .86);
const brass = mat(0x8a6a3c, .50, .40);
const bamboo = mat(0x39463a, .22, .64);
const paper = mat(0xb87b44, 0, .66);
paper.emissive.setHex(0xd06a24);
paper.emissiveIntensity = .38;
const screen = mat(0x6d6157, .05, .82);
const soot = mat(0x0f1014, .18, .76);

function lantern(root: Group, x: number, y: number, z: number) {
  part(root, new CylinderGeometry(.17, .245, .44, 8), paper, x, y, z);
  for (const shift of [-.21, .21]) part(root, new CylinderGeometry(.18, .18, .069, 8), soot, x, y + shift, z);
}
export function lanternGate(root: Group, x: number, z: number, yaw: number) {
  const gate = group(root, x, 0, z);
  gate.rotation.y = yaw;
  for (const side of [-1, 1]) {
    const post = side * 2.25;
    part(gate, new CylinderGeometry(.25, .31, 3.32, 9), lacquer, post, 1.66, 0);
    part(gate, new CylinderGeometry(.36, .44, .42, 8), stone, post, .21, 0);
    for (const y of [.44, 2.31, 3.04]) part(gate, new CylinderGeometry(.33, .34, .091, 8), brass, post, y, 0);
    box(gate, soot, .055, .38, .049, side * 1.31, 2.56, 0);
    lantern(gate, side * 1.31, 2.19, 0);
    box(gate, tile, .87, .21, .89, side * 2.96, 3.32, 0).rotation.z = side * .24;
  }
  box(gate, gateCrimson, 5.86, .21, .32, 0, 2.74, 0);
  box(gate, gateLacquer, 5.82, .33, .47, 0, 3.14, 0);
  box(gate, gateTile, 5.4, .22, .82, 0, 3.40, 0);
  box(gate, brass, .38, .38, .17, 0, 2.96, .25);
  for (let i = -4; i <= 4; i++) {
    box(gate, brass, .44, .047, .053, i * .38, 2.53 + (i / 4) ** 2 * .12, .15).rotation.z = i * .040;
    if (i % 2 === 1) box(gate, screen, .096, .29, .047, i * .38, 2.38 + (i / 4) ** 2 * .12, .155).rotation.z = i * .09;
  }
}

function roof(root: Group, w: number, d: number, y: number) {
  const points: number[] = [];
  const n = Math.ceil(w / .49);
  const height = (x: number, v: number) => y + (1 - v) ** 2 * d * .24 + (x / w * 2) ** 8 * v * .42;
  for (const sign of [-1, 1]) for (let j = 0; j < 5; j++) for (let i = 0; i < n; i++) {
    const x = (i / n - .5) * w, xx = ((i + 1) / n - .5) * w;
    const t0 = j / 5, t1 = (j + 1) / 5;
    const a = [x, height(x, t0), t0 * d / 2 * sign], b = [xx, height(xx, t0), t0 * d / 2 * sign];
    const c = [x, height(x, t1), t1 * d / 2 * sign], e = [xx, height(xx, t1), t1 * d / 2 * sign];
    points.push(...a, ...c, ...b, ...b, ...c, ...e);
  }
  const geo = new BufferGeometry();
  geo.setAttribute('position', new Float32BufferAttribute(points, 3));
  geo.setAttribute('uv', new Float32BufferAttribute(new Float32Array(points.length / 3 * 2), 2));
  geo.computeVertexNormals();
  part(root, geo, tile, 0, 0, 0);
  box(root, ridge, w * 1.015, .18, .29, 0, y + d * .24 + .07, 0);
  for (const sign of [-1, 1]) for (let i = 0; i < n; i++) {
    const x0 = (i / n - .5) * w, x1 = ((i + 1) / n - .5) * w;
    const beam = box(root, ridge, x1 - x0 + .02, .10, .23, (x0 + x1) / 2, height((x0 + x1) / 2, 1), d * sign / 2);
    beam.rotation.z = Math.atan2(height(x1, 1) - height(x0, 1), x1 - x0);
  }
}
export function temple(scene: Group, b: Box) {
  const root = group(scene, b.x, 0, b.z);
  const w = 2 * b.hx, d = 2 * b.hz;
  box(root, stone, w, .4, d, 0, .16, 0);
  box(root, soot, w - .45, 2.84, d - .48, 0, 1.65, 0);
  for (const sign of [-1, 1]) {
    const count = Math.floor(w / 1.23);
    for (let i = 0; i < count; i++) {
      const x = (i / count - .5 + .5 / count) * (w - .28);
      box(root, lacquer, .16, 2.68, .15, x - .47, 1.72, sign * (d / 2 - .18));
      const z = sign * (d / 2 - .24);
      box(root, screen, .82, 1.6, .08, x, 1.84, z);
      for (const y of [1.32, 1.75, 2.19]) box(root, soot, .82, .034, .10, x, y, z);
      box(root, bamboo, .036, 1.59, .12, x, 1.84, z);
    }
    box(root, crimson, w, .18, .14, 0, 2.73, sign * (d / 2 - .13));
    for (const x of [-w * .38, w * .38]) lantern(root, x, 2.46, sign * (d / 2 + .14));
  }
  roof(root, w + 1.45, d + 1.30, 2.98);
  if (w >= 12) roof(root, w * .57, d * .53, 4.12);
}
export function boundary(root: Group, x: number, z: number, span: number, yaw: number) {
  const edge = group(root, x, 0, z);
  edge.rotation.y = yaw;
  for (let t = -span / 2; t < span / 2; t += 4) {
    box(edge, stone, 4.03, .61, .63, t + 2, .28, 0);
    box(edge, tile, 4.08, .15, .81, t + 2, .65, 0);
    box(edge, lacquer, .31, 1.30, .45, t + 2, .65, 0);
    if (Math.round((t + span / 2) / 4) % 3 === 0) lantern(edge, t + 2, 1.21, 0);
  }
}
export function courtyards(root: Group) {
  const inlay = mat(0x826b57, .25, .86);
  inlay.side = DoubleSide;
  const darkClay = mat(0x393433, .19, .9);
  darkClay.side = DoubleSide;
  const medallion = part(root, new CircleGeometry(6.88, 8), darkClay, 0, .012, 0);
  medallion.rotation.x = -Math.PI / 2;
  medallion.castShadow = false;
  const blade = mat(0x76504e, .26, .79);
  for (let i = 0; i < 8; i++) {
    const mark = group(root, 0, .014, 0);
    mark.rotation.y = i * Math.PI / 4;
    box(mark, blade, .037, .008, 1.98, 0, 0, 3.5).castShadow = false;
    box(mark, inlay, .26, .009, .26, 0, 0, 3.66).rotation.y = Math.PI / 4;
    for (const side of [-1, 1]) box(mark, blade, .035, .008, 1.39, .48 * side, 0, 3.86).rotation.y = side * -.57;
  }
  const floors = [[0, 0, 7.2], [-30, 0, 6.8], [0, -26, 6.15], [0, 27, 4.9], [29, 0, 4.6]];
  for (const [x, z, r] of floors) for (const [a, b] of [[.96, 1], [.84, .856], [.57, .583]]) {
    const ring = part(root, new RingGeometry(r * a, r * b, r > 6 ? 8 : 32), inlay, x, .019, z);
    ring.rotation.x = -Math.PI / 2;
    ring.castShadow = false;
  }
  for (const x of [-5.0, 5.0]) for (let z = -41; z <= 42; z += 1.65) {
    box(root, inlay, .065, .012, .74, x, .013, z).castShadow = false;
  }
  for (const z of [-2.5, 2.5]) for (let x = -47; x <= 47; x += 1.64) {
    box(root, inlay, .73, .012, .061, x, .013, z).castShadow = false;
  }
}
