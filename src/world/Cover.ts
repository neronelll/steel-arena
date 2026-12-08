import { Color, Group, InstancedMesh, Mesh, MeshStandardMaterial, Object3D, Vector2, BoxGeometry } from 'three';
import { barricade } from './Stonework';
import { GrassMotion } from './GrassMotion';
import { box, group, mat } from './Models';
import { containsBox } from '../core/Physics';

import { barricades as cover, grassBeds } from './Layout';

export const inGrass = (position: Vector2) => grassBeds.some(b => containsBox(position, b));

export function createCover(arena: Group, stone: MeshStandardMaterial) {
  for (const w of cover) barricade(arena, w, stone);
  const blades = new InstancedMesh(new BoxGeometry(1, 1, 1), mat(0xffffff), grassBeds.length * 72);
  blades.receiveShadow = true;
  arena.add(blades);
  const motion = new GrassMotion(blades);
  const blade = new Object3D();
  const colors = [0x1a2b24, 0x20362c, 0x101e1a, 0x293a2d, 0x353d2c].map(c => new Color(c));
  let seed = 62963, index = 0;
  const rand = () => ((seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0) / 4294967296);
  const soil = mat(0x101814), border = mat(0x1b241e);
  for (const g of grassBeds) {
    box(arena, soil, g.hx * 2, .024, g.hz * 2, g.x, .013, g.z).castShadow = false;
    box(arena, border, g.hx * 2 + .14, .013, g.hz * 2 + .14, g.x, .008, g.z).castShadow = false;
    for (let i = 0; i < 24; i++) {
      const x = g.x + (2 * rand() - 1) * (g.hx - .10);
      const z = g.z + (2 * rand() - 1) * (g.hz - .10);
      for (let j = 0; j < 3; j++) {
        const height = .33 + rand() ** .78 * .91;
        blade.position.set(x + (rand() - .5) * .17, height * .44, z + (rand() - .5) * .17);
        blade.rotation.set((rand() - .5) * .49, rand() * Math.PI, (rand() - .5) * .55);
        blade.scale.set(.045 + rand() * .059, height, .025 + rand() * .016);
        blade.updateMatrix();
        blades.setMatrixAt(index, blade.matrix);
        motion.add(blade);
        blades.setColorAt(index++, colors[Math.floor(rand() * colors.length)]);
      }
    }
  }
  return { cover, motion };
}

