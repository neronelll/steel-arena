import { Color, Group, InstancedMesh, Object3D, Vector2, BoxGeometry } from 'three';
import { GrassMotion } from './GrassMotion';
import { box, mat } from './Models';
import { seeded } from './SurfaceTextures';
import { containsBox } from '../core/Physics';

import { grassBeds } from './Layout';

export const inGrass = (position: Vector2) => grassBeds.some(b => containsBox(position, b));

export function createCover(arena: Group) {
  const blades = new InstancedMesh(new BoxGeometry(1, 1, 1), mat(0xffffff), grassBeds.length * 72);
  blades.receiveShadow = true;
  arena.add(blades);
  const motion = new GrassMotion(blades);
  const blade = new Object3D();
  const colors = [0x434134, 0x4d4838, 0x373a35, 0x6a5b43, 0x514b40].map(c => new Color(c));
  const rand = seeded(62963);
  let index = 0;
  const soil = mat(0x232727), border = mat(0x302d28);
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
  return motion;
}

