import { Vector2 } from 'three';
import type { Box, Circle } from '../core/Physics';

export const HALF_X = 56;
export const HALF_Z = 46;
export const districts = [
  { title: 'Двор алых врат', at: new Vector2(0, 0) },
  { title: 'Сад сакуры', at: new Vector2(-30, 0) },
  { title: 'Лунный пруд', at: new Vector2(29, 0) },
  { title: 'Северное додзё', at: new Vector2(0, -27) },
  { title: 'Бамбуковые тропы', at: new Vector2(0, 27) },
] as const;
export const spawns = [[0, 10], [-10, 4], [10, 4], [0, -11], [-19, -10], [19, -10], [-19, 12], [19, 12],
  [-31, 8], [31, 8], [-11, -23], [11, -23], [-10, 27], [10, 27]].map(([x, z]) => new Vector2(x, z));
export const gates = [[0, 7.8, 0], [0, -8, Math.PI], [-22, .1, Math.PI / 2], [21, .1, -Math.PI / 2],
  [0, -19, 0], [0, 21, 0], [-43, 13, Math.PI / 2], [43, -13, -Math.PI / 2]] as const;
export const buildings = [
  { x: 0, z: -35, hx: 8, hz: 4.4 }, { x: -18, z: -30, hx: 4.4, hz: 3.2 },
  { x: 18, z: -30, hx: 4.4, hz: 3.2 }, { x: -44, z: -20, hx: 4.5, hz: 3.5 },
  { x: 44, z: 20, hx: 4.5, hz: 3.5 }, { x: -37, z: 32, hx: 4.5, hz: 3.5 },
  { x: 37, z: -32, hx: 4.5, hz: 3.5 }, { x: 0, z: 37, hx: 6.4, hz: 3.3 },
] satisfies Box[];
export const ponds: Box[] = [
  { x: 32, z: -6, hx: 6.4, hz: 3.0 }, { x: 32, z: 6, hx: 6.4, hz: 3.0 },
  { x: 42, z: -2, hx: 3.0, hz: 6.8 }, { x: -39, z: -23, hx: 2.45, hz: 3.7 },
];
export const cherryTrees = [[-25, -5], [-30, -7], [-35, -4], [-34, 4], [-28, 4], [-39, 3], [-11, -4],
  [11, -4], [-13, 9], [13, 9], [-23, 18], [22, -18], [-10, -26], [13, -23], [47, 13]] as const;

/** Corner beacon towers: tall silhouettes, solid stone feet. */
export const towers: Box[] = [[-49, -35], [49, -35], [-49, 35], [49, 35]]
  .map(([x, z]) => ({ x, z, hx: 1.8, hz: 1.8 }));
/** Market row pressed against the southern wall. */
export const stalls = [
  { x: -23, z: 41, hx: 1.55, hz: .85, variant: 0 },
  { x: -14, z: 41, hx: 1.55, hz: .85, variant: 1 },
  { x: 14, z: 41, hx: 1.55, hz: .85, variant: 2 },
  { x: 23, z: 41, hx: 1.55, hz: .85, variant: 3 },
] satisfies (Box & { variant: number })[];
/** Paired guardians at the north approach. */
export const statues: Box[] = [
  { x: -7.2, z: -20.5, hx: 1.08, hz: 1.35 },
  { x: 7.2, z: -20.5, hx: 1.08, hz: 1.35 },
];
/** Broken west wall: two teeth of masonry and a breached gate. */
export const ruins: Box[] = [
  { x: -51.8, z: -5.25, hx: .56, hz: 2.85 },
  { x: -51.8, z: 5.25, hx: .56, hz: 2.85 },
];
export const bellTower: Box = { x: 11.5, z: -36.8, hx: 1.7, hz: 1.7 };
export const landmarkBoxes: Box[] = [...towers, ...stalls, ...statues, ...ruins, bellTower];
/** Bamboo rails: vaultable cover that also shapes lanes in the south garden. */
export const fences: Box[] = [
  { x: -7.5, z: 19.5, hx: .22, hz: 2.1, vault: .62 },
  { x: 7.5, z: 19.5, hx: .22, hz: 2.1, vault: .62 },
  { x: -17, z: 25.5, hx: 2.0, hz: .22, vault: .62 },
  { x: 17, z: 25.5, hx: 2.0, hz: .22, vault: .62 },
];
/** Stone lanterns line the central approach. */
export const stoneLanterns: Circle[] = [
  { x: -9.4, z: -13, radius: .34 }, { x: 9.4, z: -13, radius: .34 },
  { x: -9.4, z: 13, radius: .34 }, { x: 9.4, z: 13, radius: .34 },
  { x: -16, z: -7, radius: .34 }, { x: 16, z: -7, radius: .34 },
  { x: -16, z: 7, radius: .34 }, { x: 16, z: 7, radius: .34 },
];
/** A dense bamboo stand in the south-west quarter. */
export const bambooGrove: Circle[] = [
  { x: -30, z: 20, radius: .38 }, { x: -27.5, z: 21.5, radius: .40 },
  { x: -25, z: 20.5, radius: .36 }, { x: -22.5, z: 22, radius: .42 },
  { x: -30, z: 24.5, radius: .37 }, { x: -27, z: 25.5, radius: .44 },
  { x: -24.5, z: 26, radius: .39 }, { x: -21.5, z: 25.5, radius: .36 },
];
/** Open pavilion over the moon pond; only the four posts are solid. */
export const pavilionPosts: Circle[] = [
  { x: 48.2, z: -1.25, radius: .19 }, { x: 50.8, z: -1.25, radius: .19 },
  { x: 48.2, z: 1.25, radius: .19 }, { x: 50.8, z: 1.25, radius: .19 },
];
/** Flame vents are flat hazards, not collision footprints. */
export const ventPositions: [number, number][] = [[16, 0], [-16, 0], [0, 15], [0, -15]];

export const columns: Circle[] = [
  ...gates.flatMap(([x, z, angle]) => [-2.25, 2.25].map(offset => ({
    x: x + Math.cos(angle) * offset, z: z - Math.sin(angle) * offset, radius: .32,
  }))),
  ...cherryTrees.map(([x, z]) => ({ x, z, radius: .35 })),
  ...stoneLanterns, ...bambooGrove, ...pavilionPosts,
];
export const barricades: Box[] = [
  ...[-1, 1].flatMap(x => [-1, 1].flatMap(z => [
    { x: 5.9 * x, z: 4.9 * z, hx: .32, hz: 1.65, vault: .68 },
    { x: 14.2 * x, z: 15.3 * z, hx: 2.55, hz: .36, vault: .68 },
    { x: 18.5 * x, z: 32.6 * z, hx: .32, hz: 2.4, vault: .68 },
    { x: 39 * x, z: 17 * z, hx: 1.9, hz: .38, vault: .68 },
    { x: 9.2 * x, z: z * 32, hx: .37, hz: 2.5, vault: .68 },
  ])),
  { x: -32, z: 0, hx: 1.9, hz: .36, vault: .68 },
  { x: 0, z: -26, hx: 2.6, hz: .31, vault: .68 },
];
export const grassBeds: Box[] = [-1, 1].flatMap(x => [-1, 1].flatMap(z => [
  { x: 10.1 * x, z: 9.4 * z, hx: 1.72, hz: 2.15 },
  { x: 23.8 * x, z: 12.5 * z, hx: 1.8, hz: 2.1 },
  { x: 13.9 * x, z: 26.4 * z, hx: 1.45, hz: 2.35 },
  { x: 25.3 * x, z: 29 * z, hx: 1.95, hz: 2.35 },
  { x: 47 * x, z: 9 * z, hx: 1.8, hz: 2.1 },
  { x: 5.4 * x, z: 29 * z, hx: 1.48, hz: 2.2 },
]));
export const cratePositions = [-1, 1].flatMap(x => [-1, 1].flatMap(z => [
  new Vector2(x * 7.6, z * 4.5), new Vector2(x * 23, z * 6.6),
  new Vector2(x * 35, z * 15), new Vector2(x * 9.6, z * 24),
]));
export const barrelPositions = [[-4.9, 2.85], [4.9, -2.85], [-27, -.8], [24, 5.1], [-4.7, -24], [4.7, 24]] as const;
export function districtAt(position: Vector2) {
  return districts.reduce((best, d) => position.distanceToSquared(d.at) < position.distanceToSquared(best.at) ? d : best);
}
