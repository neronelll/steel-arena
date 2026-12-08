import { CylinderGeometry, Group, type MeshStandardMaterial, type Object3D } from 'three';
import { box, group, mat, part } from './Models';
import type { Box } from '../core/Physics';

const trim = mat(0x736b70, .29, .72);
const lacquer = mat(0x703738, .22, .58);

function beveled(parent: Object3D, material: MeshStandardMaterial, w: number, h: number, d: number,
  x: number, y: number, z: number) {
  const edge = Math.min(.058, h * .30);
  const piece = group(parent, x, y, z);
  box(piece, material, w, h - edge, d, 0, -edge / 2, 0);
  const geometry = new CylinderGeometry(1 - edge * 2 / Math.min(w, d), 1, edge, 4, 1, false, Math.PI / 4);
  const cap = part(piece, geometry, material, 0, (h - edge) / 2, 0);
  cap.scale.set(w / Math.SQRT2, 1, d / Math.SQRT2);
}

export function barricade(arena: Group, b: Box, stone: MeshStandardMaterial) {
  const wall = group(arena, b.x, 0, b.z);
  const w = 2 * b.hx, d = 2 * b.hz, h = b.vault ?? .72;
  const alongX = w > d;
  const span = alongX ? w : d, width = alongX ? d : w;
  if (alongX) wall.rotation.y = Math.PI / 2;
  box(wall, stone, width, .15, span, 0, .075, 0);
  const count = Math.ceil(span / .87);
  for (let i = 0; i < count; i++) {
    const z = ((i + .5) / count - .5) * span;
    beveled(wall, stone, width * .91, h * .54, span / count - .024, 0, h * .49, z);
  }
  beveled(wall, trim, width, h * .24, span, 0, h * .86, 0);
  for (const sign of [-1, 1]) box(wall, lacquer, width * .95, h * .43, .11, 0, h * .65, sign * (span / 2 - .09));
}
