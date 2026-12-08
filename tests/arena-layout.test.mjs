import assert from 'node:assert/strict';
import { after, test } from 'node:test';
import { Vector2 } from 'three';
import { createServer } from 'vite';

const server = await createServer({ server: { middlewareMode: true }, appType: 'custom' });
after(() => server.close());

const { arenaWalls, barrelPositions, bridges, channels, columns, cratePositions, districts, parapets, spawns } =
  await server.ssrLoadModule('/src/world/Layout.ts');
const { containsBox } = await server.ssrLoadModule('/src/core/Physics.ts');
const { ArenaRoute } = await server.ssrLoadModule('/src/ai/ArenaRoute.ts');
const { ArenaPhysics } = await server.ssrLoadModule('/src/combat/ArenaPhysics.ts');
const physics = new ArenaPhysics(arenaWalls, [], []);

test('initial and reserve spawn points clear the map geometry and props', () => {
  const props = [...cratePositions, ...barrelPositions.map(([x, z]) => new Vector2(x, z))];
  for (const spawn of spawns) {
    const location = spawn.toArray().join(', ');
    assert(!arenaWalls.some(wall => containsBox(spawn, wall, .6)), `Spawn at ${location} intersects a wall`);
    assert(!columns.some(c => spawn.distanceTo(new Vector2(c.x, c.z)) < c.radius + .6),
      `Spawn at ${location} intersects a gate column`);
    assert(!props.some(prop => prop.distanceTo(spawn) < 1.15), `Spawn at ${location} intersects a prop`);
  }
});

test('bridges are open, canals are blocked and low parapets can be vaulted', () => {
  for (const { x, z, hx } of bridges) {
    assert(physics.lineClear(new Vector2(x - hx - .5, z), new Vector2(x + hx + .5, z), false),
      `Bridge at ${x}, ${z} is blocked`);
  }
  for (const { x, z } of channels) assert(physics.obstacle(new Vector2(x, z), false, 3));
  for (const { x, z, vault } of parapets) {
    const center = new Vector2(x, z);
    assert(physics.obstacle(center, false));
    assert(!physics.obstacle(center, false, vault + .25));
  }
});

test('bots can reach every district from every spawn using collision-free routes', () => {
  const routes = new ArenaRoute(arenaWalls);
  for (const spawn of spawns) {
    for (const { at, title } of districts) {
      let point = spawn;
      const visited = new Set();
      while (!point.equals(at)) {
        const id = point.toArray().join(',');
        assert(!visited.has(id), `Route to ${title} stalls at ${id}`);
        visited.add(id);
        const next = routes.next(point, at, new Vector2());
        assert(physics.lineClear(point, next, false), `Route to ${title} leaves the path at ${id}`);
        point = next;
      }
    }
  }
});
