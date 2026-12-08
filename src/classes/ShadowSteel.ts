import { BufferGeometry, CylinderGeometry, Float32BufferAttribute, type Object3D } from 'three';
import { batchRigidParts } from '../entities/BatchRig';
import { box, group, mat, part } from '../world/Models';

const obsidian = mat(0x241f2e, .38, .34);
const edge = mat(0xd6dee8, .55, .22);

const veins = new Map<number, ReturnType<typeof mat>>();
export function makeKunai(parent: Object3D, width = 1, length = 1, tint = 0x9251e1, curve = 0) {
  let enamel = veins.get(tint);
  if (!enamel) {
    enamel = mat(tint, .66, .26);
    enamel.emissive.setHex(tint);
    enamel.emissiveIntensity = .20;
    veins.set(tint, enamel);
  }
  const bend = (z: number) => curve * (z / .74) ** 2;
  const grip = group(parent);
  const blade = new BufferGeometry();
  const outline = [[0, .74], [-.11, .38], [-.085, .20], [0, .16], [.085, .20], [.11, .38]];
  const points: number[] = [];
  for (const sign of [-1, 1]) for (let i = 0; i < outline.length; i++) {
    const [x0, z0] = outline[i], [x1, z1] = outline[(i + 1) % outline.length];
    const a = [x0 * width + bend(z0), 0, z0 * length], b = [x1 * width + bend(z1), 0, z1 * length];
    points.push(bend(.36), .054 * sign, .36 * length, ...(sign > 0 ? b : a), ...(sign > 0 ? a : b));
  }
  blade.setAttribute('position', new Float32BufferAttribute(points, 3));
  blade.computeVertexNormals();
  part(grip, blade, edge, 0, 0, 0);
  const vein = box(grip, enamel, .027, .018, .38 * length, bend(.39), .033, .379 * length);
  vein.rotation.set(.07, curve * .9, 0);
  box(grip, obsidian, .082, .078, .235, 0, 0, .061);
  for (const z of [-.035, .012, .059, .106]) box(grip, enamel, .088, .081, .016, 0, 0, z);
  box(grip, enamel, .23 * width, .057, .065, 0, 0, .178);
  const ring = part(grip, new CylinderGeometry(.076, .071, .044, 8), obsidian, 0, 0, -.10);
  ring.scale.x = .86;
  grip.traverse(node => { node.castShadow = false; });
  batchRigidParts(grip);
  return { grip, base: group(grip, 0, 0, .20 * length), tip: group(grip, bend(.74), 0, .74 * length) };
}
