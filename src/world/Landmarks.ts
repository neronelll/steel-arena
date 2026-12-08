import { ConeGeometry, CylinderGeometry, DoubleSide, Group, SphereGeometry, TorusGeometry } from 'three';
import type { Box, Circle } from '../core/Physics';
import {
  bambooGrove, bellTower as bellTowerSpot, fences, pavilionPosts, ruins, stalls,
  statues, stoneLanterns, towers,
} from './Layout';
import { box, group, mat, part } from './Models';

const stone = mat(0x2a2d33, .16, .88);
const paleStone = mat(0x3b3b3c, .14, .84);
const darkStone = mat(0x14171c, .17, .89);
const timber = mat(0x2b1f1a, .06, .82);
const darkTimber = mat(0x1a1412, .05, .86);
const lacquer = mat(0x3c1b1c, .30, .50);
const roofTile = mat(0x2a323a, .14, .62);
roofTile.emissive.setHex(0x0b0f14);
roofTile.emissiveIntensity = .5;
roofTile.side = DoubleSide;
const brass = mat(0x8a6a3c, .52, .38);
const iron = mat(0x2f353c, .50, .42);
const jade = mat(0x2f4a3e, .24, .56);
const goodsMats = [jade, brass, lacquer, paleStone, darkStone];
const paper = mat(0xa86f3d, .0, .60);
paper.emissive.setHex(0xc76222);
paper.emissiveIntensity = .42;
const ember = mat(0xd15f24, .1, .44);
ember.emissive.setHex(0xb33c0c);
ember.emissiveIntensity = .85;
const awningRed = mat(0x4d1d20, .0, .90);
const awningBlue = mat(0x1d2e37, .0, .90);
const awningCream = mat(0x6b5c47, .0, .92);
const bamboo = mat(0x38452f, .20, .66);
const bambooDark = mat(0x232f25, .17, .72);
const bambooLeaf = mat(0x2f4232, .08, .8);

function lantern(root: Group, x: number, y: number, z: number) {
  part(root, new CylinderGeometry(.15, .19, .34, 8), paper, x, y, z);
  for (const offset of [-.19, .19]) part(root, new CylinderGeometry(.16, .16, .045, 8), darkStone, x, y + offset, z);
}

function stoneLantern(root: Group, spot: Circle) {
  const { x, z } = spot;
  box(root, darkStone, .76, .16, .76, x, .08, z);
  box(root, stone, .52, .16, .52, x, .22, z);
  part(root, new CylinderGeometry(.13, .18, 1.02, 7), stone, x, .82, z);
  box(root, darkStone, .48, .10, .48, x, 1.37, z);
  box(root, paper, .34, .36, .34, x, 1.60, z).castShadow = false;
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) box(root, darkStone, .055, .42, .055, x + sx * .20, 1.60, z + sz * .20);
  const cap = part(root, new ConeGeometry(.46, .24, 4, 1), darkStone, x, 1.90, z);
  cap.rotation.y = Math.PI / 4;
  part(root, new SphereGeometry(.075, 6, 4), brass, x, 2.04, z);
}

function bambooCluster(root: Group, spot: Circle, index: number) {
  const site = group(root, spot.x, 0, spot.z);
  site.rotation.y = index * 2.37;
  for (let i = 0; i < 6; i++) {
    const angle = i * 2.4 + index;
    const distance = .12 + (i % 3) * .17;
    const height = 3.6 + (i * 1.37 + index * .7) % 2.4;
    const x = Math.cos(angle) * distance, z = Math.sin(angle) * distance;
    const stalk = part(site, new CylinderGeometry(.045, .065, height, 5), i % 2 ? bamboo : bambooDark, x, height / 2, z);
    stalk.rotation.z = (i % 3 - 1) * .035;
    stalk.rotation.x = (i % 2 ? 1 : -1) * .03;
    for (let leaf = 0; leaf < 3; leaf++) {
      const y = height * (.52 + leaf * .15);
      const blade = box(site, bambooLeaf, .64 + (leaf % 2) * .22, .026, .10,
        x + Math.cos(angle + leaf) * .25, y, z + Math.sin(angle + leaf) * .25);
      blade.rotation.y = angle + leaf * 1.7;
      blade.rotation.z = .18 + leaf * .09;
    }
    for (let node = 1; node < 4; node++) {
      part(site, new CylinderGeometry(.067, .067, .018, 5), bambooDark, x, height * node / 4, z);
    }
  }
  part(site, new CylinderGeometry(.42, .58, .16, 7), bambooDark, 0, .04, 0).castShadow = false;
}

function watchTower(root: Group, b: Box, index: number) {
  const tower = group(root, b.x, 0, b.z);
  tower.rotation.y = index * Math.PI / 2;
  box(tower, darkStone, 3.65, .42, 3.65, 0, .21, 0);
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) {
    box(tower, stone, .52, .72, .52, sx * 1.34, .56, sz * 1.34);
    box(tower, timber, .22, 4.8, .22, sx * 1.28, 3.1, sz * 1.28);
    for (const y of [1.7, 3.4]) box(tower, darkTimber, .26, .10, .26, sx * 1.28, y, sz * 1.28);
  }
  for (const sign of [-1, 1]) {
    box(tower, darkTimber, 2.8, .12, .12, 0, 2.2, sign * 1.28).rotation.z = .53;
    box(tower, darkTimber, 2.8, .12, .12, 0, 3.5, sign * 1.28).rotation.z = -.53;
    box(tower, darkTimber, .12, .12, 2.8, sign * 1.28, 2.2, 0).rotation.x = .53;
  }
  box(tower, timber, 3.15, .22, 3.15, 0, 5.30, 0);
  box(tower, stone, 3.35, .15, 3.35, 0, 5.48, 0);
  for (const side of [-1, 1]) {
    box(tower, lacquer, 3.1, .07, .07, 0, 5.92, side * 1.50);
    box(tower, lacquer, .07, .07, 3.1, side * 1.50, 5.92, 0);
    for (let i = -1; i <= 1; i++) {
      box(tower, lacquer, .07, .58, .07, i * 1.42, 5.70, side * 1.50);
      box(tower, lacquer, .07, .58, .07, side * 1.50, 5.70, i * 1.42);
    }
  }
  const roof = part(tower, new ConeGeometry(2.55, 1.05, 4, 1), roofTile, 0, 6.40, 0);
  roof.rotation.y = Math.PI / 4;
  for (const side of [-1, 1]) {
    box(tower, roofTile, 4.1, .12, .42, 0, 5.98, side * 1.72);
    box(tower, roofTile, .42, .12, 4.1, side * 1.72, 5.98, 0);
  }
  part(tower, new SphereGeometry(.16, 7, 5), brass, 0, 7.02, 0);
  const ladder = group(tower, 0, 0, 1.72);
  for (const side of [-1, 1]) {
    const rail = box(ladder, timber, .09, 5.1, .09, side * .30, 2.55, 0);
    rail.rotation.x = .34;
  }
  for (let i = 0; i < 9; i++) box(ladder, darkTimber, .62, .055, .055, 0, .62 + i * .52, -.10 + i * .16);
  const brazier = group(tower, 1.0, 5.62, -1.0);
  part(brazier, new CylinderGeometry(.34, .22, .30, 8), iron, 0, .15, 0);
  part(brazier, new CylinderGeometry(.30, .27, .08, 8), ember, 0, .32, 0);
  part(brazier, new CylinderGeometry(.05, .10, .52, 5), ember, 0, .58, 0);
}

function marketStall(root: Group, b: Box & { variant: number }) {
  const stall = group(root, b.x, 0, b.z);
  const cloth = [awningRed, awningBlue, awningCream, awningRed][b.variant % 4];
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) {
    box(stall, timber, .10, 2.55, .10, sx * 1.24, 1.27, sz * .72);
    box(stall, brass, .16, .06, .16, sx * 1.24, 2.54, sz * .72);
  }
  box(stall, timber, 2.74, .16, .98, 0, .84, .04);
  for (let i = 0; i < 5; i++) {
    const panel = box(stall, i % 2 ? cloth : awningCream, .62, .06, 1.82, (i - 2) * .62, 2.53, 0);
    panel.rotation.x = -.20;
  }
  for (const sz of [-1, 1]) box(stall, cloth, 3.0, .45, .06, 0, 2.34, sz * .88).rotation.z = 0;
  part(stall, new CylinderGeometry(.10, .10, 4.3, 5), timber, -1.42, 2.05, .98).rotation.z = .13;
  part(stall, new CylinderGeometry(.10, .10, 4.3, 5), timber, 1.42, 2.05, .98).rotation.z = -.13;
  box(stall, darkTimber, 2.9, .08, .08, 0, 3.62, .98);
  lantern(stall, 0, 2.30, .76);
  for (let i = 0; i < 3; i++) {
    const material = goodsMats[(i + b.variant) % goodsMats.length];
    box(stall, material, .38, .34, .46, -0.65 + i * .64, 1.08, -.03);
    part(stall, new SphereGeometry(.16, 7, 5), goodsMats[(i + b.variant + 2) % goodsMats.length], -0.65 + i * .64, 1.38, -.03);
  }
  box(stall, darkTimber, .58, .73, .08, 0, 1.42, -1.05);
  box(stall, paper, .40, .47, .03, 0, 1.45, -1.10).castShadow = false;
}

function guardian(root: Group, b: Box, side: number) {
  const statue = group(root, b.x, 0, b.z);
  statue.rotation.y = Math.PI + side * .06;
  box(statue, darkStone, 2.1, .34, 2.55, 0, .17, 0);
  box(statue, stone, 1.55, .55, 2.1, 0, .58, 0);
  box(statue, paleStone, 1.15, .20, 1.7, 0, .92, 0);
  for (let i = 0; i < 3; i++) {
    const coil = part(statue, new TorusGeometry(.58 - i * .08, .15, 7, 16, Math.PI * 1.65),
      i % 2 ? brass : stone, 0, 1.19 + i * .20, -.12 + i * .15);
    coil.rotation.x = -Math.PI / 2;
    coil.rotation.z = i * 1.1;
    coil.scale.z = .77;
  }
  const neck = part(statue, new CylinderGeometry(.16, .27, 1.12, 7), stone, .20, 1.88, -.20);
  neck.rotation.z = -.36;
  const head = part(statue, new SphereGeometry(.36, 8, 6), paleStone, .38, 2.44, -.20);
  head.scale.set(1.12, .84, 1.18);
  box(statue, iron, .30, .20, .43, .38, 2.33, .05);
  for (const sign of [-1, 1]) {
    const horn = part(statue, new ConeGeometry(.075, .42, 5), brass, .38 + sign * .16, 2.72, -.30);
    horn.rotation.z = sign * .36;
    part(statue, new SphereGeometry(.045, 6, 4), ember, .38 + sign * .13, 2.46, .02).castShadow = false;
    const whisker = part(statue, new CylinderGeometry(.018, .012, .78, 4), brass, .38 + sign * .28, 2.29, .24);
    whisker.rotation.z = Math.PI / 2 + sign * .25;
    whisker.rotation.y = sign * .4;
  }
  for (const sign of [-1, 1]) {
    const claw = part(statue, new ConeGeometry(.09, .42, 5), brass, sign * .56, 1.18, .39);
    claw.rotation.x = Math.PI / 2;
  }
  box(statue, brass, .78, .20, .48, 0, .95, .80);
}

function bellTower(root: Group, b: Box) {
  const tower = group(root, b.x, 0, b.z);
  box(tower, darkStone, 3.1, .38, 3.1, 0, .19, 0);
  box(tower, stone, 2.65, .35, 2.65, 0, .56, 0);
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) {
    box(tower, timber, .20, 4.45, .20, sx * 1.05, 2.77, sz * 1.05);
    box(tower, stone, .44, .44, .44, sx * 1.05, .92, sz * 1.05);
  }
  for (const side of [-1, 1]) {
    box(tower, darkTimber, 2.4, .10, .10, 0, 4.18, side * 1.05);
    box(tower, darkTimber, .10, .10, 2.4, side * 1.05, 4.18, 0);
  }
  box(tower, timber, 2.30, .20, 2.30, 0, 4.92, 0);
  const roof = part(tower, new ConeGeometry(2.35, .92, 4, 1), roofTile, 0, 5.78, 0);
  roof.rotation.y = Math.PI / 4;
  for (const side of [-1, 1]) {
    box(tower, roofTile, 3.6, .12, .38, 0, 5.43, side * 1.58);
    box(tower, roofTile, .38, .12, 3.6, side * 1.58, 5.43, 0);
  }
  part(tower, new SphereGeometry(.14, 6, 4), brass, 0, 6.30, 0);
  box(tower, darkTimber, 1.42, .13, .13, 0, 4.45, 0);
  const bell = part(tower, new CylinderGeometry(.48, .70, .94, 12, 1, true), brass, 0, 3.84, 0);
  bell.castShadow = true;
  part(tower, new CylinderGeometry(.48, .48, .08, 12), brass, 0, 4.34, 0);
  part(tower, new SphereGeometry(.11, 6, 4), iron, 0, 3.29, 0);
  box(tower, darkTimber, .05, 1.25, .05, 0, 3.10, 0);
}

function ruin(root: Group, b: Box, side: number) {
  const wall = group(root, b.x, 0, b.z);
  let z = -b.hz;
  let count = 0;
  while (z < b.hz - .05) {
    const depth = .55 + ((count * 7 + side * 3) % 5) * .13;
    const height = 1.35 + ((count * 11 + 3) % 6) * .22;
    box(wall, count % 2 ? stone : paleStone, .92, height, depth, 0, height / 2, z + depth / 2);
    box(wall, darkStone, 1.02, .10, depth + .04, 0, height + .04, z + depth / 2);
    z += depth + .055;
    count++;
  }
  for (let i = 0; i < 4; i++) {
    const chunk = box(wall, stone, .42 + i * .12, .18 + i * .06, .48 + i * .09,
      (i % 2 ? .44 : -.52), .10 + (i % 2) * .06, -b.hz - .38 + i * .42);
    chunk.rotation.y = i * .7;
  }
  if (side === 0) {
    for (const sign of [-1, 1]) box(wall, stone, 1.0, 2.4, .42, 0, 1.2, sign * (b.hz + .02));
    box(wall, paleStone, 1.04, .38, 5.9, 0, 2.76, 0);
    box(wall, darkStone, 1.12, .18, 6.06, 0, 2.98, 0);
    for (let i = 0; i < 3; i++) box(wall, roofTile, .75, .18, .50, -.18 + i * .17, 3.12 + i * .10, -2.1 + i * 1.9)
      .rotation.x = (i - 1) * .22;
  }
}

function pavilion(root: Group) {
  const deck = group(root, 49.5, 0, 0);
  box(deck, timber, 3.35, .16, 3.35, 0, .13, 0);
  box(deck, darkTimber, 3.7, .12, 3.7, 0, .04, 0);
  for (const spot of pavilionPosts) {
    box(deck, timber, .17, 3.15, .17, spot.x - 49.5, 1.68, spot.z);
    box(deck, brass, .23, .08, .23, spot.x - 49.5, .24, spot.z);
  }
  for (const side of [-1, 1]) {
    box(deck, lacquer, 3.0, .07, .07, 0, 3.02, side * 1.25);
    box(deck, lacquer, .07, .07, 3.0, side * 1.25, 3.02, 0);
    box(deck, timber, 2.55, .09, .42, 0, .52, side * 1.10);
  }
  const roof = part(deck, new ConeGeometry(2.48, .82, 4, 1), roofTile, 0, 3.70, 0);
  roof.rotation.y = Math.PI / 4;
  for (const side of [-1, 1]) {
    box(deck, roofTile, 3.9, .11, .40, 0, 3.36, side * 1.71);
    box(deck, roofTile, .40, .11, 3.9, side * 1.71, 3.36, 0);
  }
  part(deck, new SphereGeometry(.13, 6, 4), brass, 0, 4.14, 0);
  lantern(deck, 0, 2.42, 0);
  box(deck, darkTimber, .05, .82, .05, 0, 2.95, 0);
}

function fence(root: Group, b: Box) {
  const rail = group(root, b.x, 0, b.z);
  const alongX = b.hx > b.hz;
  const span = (alongX ? b.hx : b.hz) * 2;
  if (!alongX) rail.rotation.y = Math.PI / 2;
  for (const offset of [-1, 0, 1]) box(rail, bambooDark, .12, .82, .12, offset * (span / 2 - .08), .41, 0);
  for (const y of [.30, .56]) box(rail, bamboo, span, .075, .075, 0, y, 0);
  for (let i = 0; i < Math.floor(span / .34); i++) {
    const x = (i + .5) / Math.floor(span / .34) * span - span / 2;
    box(rail, bamboo, .055, yLength(i), .055, x, .30 + yLength(i) / 2, 0);
  }
  for (const offset of [-1, 1]) {
    const cap = part(rail, new CylinderGeometry(.10, .12, .12, 6), bambooDark, offset * (span / 2 - .08), .88, 0);
    cap.rotation.z = Math.PI / 2;
  }
}
function yLength(i: number) { return .27 + (i % 3) * .035; }

export function createLandmarks(root: Group) {
  towers.forEach((tower, index) => watchTower(root, tower, index));
  stalls.forEach(stall => marketStall(root, stall));
  statues.forEach((statue, index) => guardian(root, statue, index === 0 ? -1 : 1));
  ruins.forEach((segment, index) => ruin(root, segment, index));
  bellTower(root, bellTowerSpot);
  stoneLanterns.forEach(spot => stoneLantern(root, spot));
  bambooGrove.forEach((spot, index) => bambooCluster(root, spot, index));
  pavilion(root);
  fences.forEach(edge => fence(root, edge));
}
