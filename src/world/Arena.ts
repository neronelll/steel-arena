import { Group, Scene } from 'three';
import { batchStonework } from './BatchStonework';
import { Battlefield } from './Battlefield';
import { buildTerrain } from './Canals';
import { createCover } from './Cover';
import { buildFortifications } from './Fortifications';
import { arenaWalls } from './Layout';

export function createArena(scene: Scene) {
  const root = new Group();
  root.name = 'Citadel of the Weirs';
  scene.add(root);
  const updateWater = buildTerrain(root);
  buildFortifications(root);
  const grass = createCover(root);
  batchStonework(root, 18);
  const field = new Battlefield(scene, updateWater);
  return { walls: arenaWalls, grass, field };
}
