import { Group, Mesh, PlaneGeometry, Scene } from 'three';
import { box, group, mat } from './Models';
import { createCover } from './Cover';
import { slate } from './SurfaceTextures';
import { batchStonework } from './BatchStonework';
import { Braziers } from './Braziers';
import type { Box } from '../core/Physics';
import { HALF_X, HALF_Z, buildings, fences, gates, landmarkBoxes, ponds } from './Layout';
import { lanternGate, temple, courtyards, boundary } from './Temple';
import { MoonGarden } from './MoonGarden';
import { createLandmarks } from './Landmarks';
import { Battlefield } from './Battlefield';

export function createArena(scene: Scene) {
  const arena = new Group();
  scene.add(arena);
  box(arena, mat(0x080a0e), 145, .10, 123, 0, -.54, 0).castShadow = false;
  box(arena, mat(0x14171d), HALF_X * 2 + .75, .46, HALF_Z * 2 + .75, 0, -.25, 0).castShadow = false;
  // The plinth used to fall away into black once the camera reached a wall.
  // A tiled outer apron keeps the horizon readable while fog does the rest.
  const apron = new Mesh(new PlaneGeometry(360, 300), slate(30, 26));
  apron.rotation.x = -Math.PI / 2;
  apron.position.y = -.018;
  apron.receiveShadow = true;
  arena.add(apron);
  const paving = new PlaneGeometry(HALF_X * 2 + .32, HALF_Z * 2 + .32);
  const uv = paving.attributes.uv;
  for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * 14, uv.getY(i) * 12);
  const stone = slate(.87);
  const floor = new Mesh(paving, stone);
  floor.rotation.x = -Math.PI / 2;
  floor.receiveShadow = true;
  arena.add(floor);

  const walls: Box[] = [...buildings, ...ponds, ...landmarkBoxes, ...fences];
  for (const sign of [-1, 1]) {
    const x = sign * (HALF_X + .2), z = sign * (HALF_Z + .2);
    walls.push({ x, z: 0, hx: .31, hz: HALF_Z + .55 }, { x: 0, z, hx: HALF_X + .55, hz: .31 });
    boundary(arena, x, 0, HALF_Z * 2, Math.PI / 2);
    boundary(arena, 0, z, HALF_X * 2, 0);
  }
  for (const [x, z, angle] of gates) lanternGate(arena, x, z, angle);
  for (const b of buildings) temple(arena, b);
  courtyards(arena);
  createLandmarks(arena);
  const terrain = createCover(arena, stone);
  const garden = new MoonGarden(arena);
  const field = new Battlefield(scene, arena);
  batchStonework(arena, 15);
  return { walls: [...walls, ...terrain.cover], grass: terrain.motion, braziers: new Braziers(scene), garden, field };
}
