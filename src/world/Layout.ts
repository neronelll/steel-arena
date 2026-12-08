import { Vector2 } from 'three';
import type { Box } from '../core/Physics';

export const HALF_X = 56;
export const HALF_Z = 46;

export const districts = [
  { title: 'Двор печати', at: new Vector2(0, 0) },
  { title: 'Западные каскады', at: new Vector2(-36, 5) },
  { title: 'Восточные шлюзы', at: new Vector2(36, 5) },
  { title: 'Северный бастион', at: new Vector2(0, -31) },
  { title: 'Оружейный двор', at: new Vector2(0, 33) },
] as const;

export const spawns = [
  [0, 6], [0, -11], [-11, -9], [11, -9], [-12, 12], [12, 12], [-35, 7], [35, 7],
  [-16, -30], [16, -30], [-34, -22], [34, -22], [-33, 25], [33, 25], [-12, 31], [12, 31],
].map(([x, z]) => new Vector2(x, z));

const channelSections = [[-41, -21], [-15, 2.5], [9.5, 23], [29, 41]] as const;
export const channelCenters = [-25, 25] as const;
export const channelHalfWidth = 3.2;
export const channels: Box[] = channelCenters.flatMap(x =>
  channelSections.map(([start, end]) => ({ x, z: (start + end) / 2, hx: channelHalfWidth, hz: (end - start) / 2 })),
);
export const bridges: Box[] = channelCenters.flatMap(x => channelSections.slice(1).map(([start], i) => {
  const end = channelSections[i][1];
  return { x, z: (end + start) / 2, hx: channelHalfWidth + 1.05, hz: (start - end) / 2 };
}));

type Bastion = Box & { height: number };
export const bastions = [
  { x: -12, z: -35, hx: 5.2, hz: 2.4, height: 3.65 },
  { x: 12, z: -35, hx: 5.2, hz: 2.4, height: 3.65 },
  { x: -41, z: -11, hx: 1.8, hz: 6.4, height: 2.3 },
  { x: -40, z: 20, hx: 4.3, hz: 1.85, height: 2.55 },
  { x: 42, z: -16, hx: 4.2, hz: 2.2, height: 2.55 },
  { x: 41, z: 17, hx: 1.75, hz: 5.8, height: 2.3 },
  { x: -15, z: 35, hx: 4.2, hz: 2.1, height: 2.75 },
  { x: 15, z: 35, hx: 4.2, hz: 2.1, height: 2.75 },
  { x: -47, z: -35, hx: 2.1, hz: 2.1, height: 3.55 },
  { x: 47, z: 35, hx: 2.1, hz: 2.1, height: 3.55 },
] satisfies Bastion[];

export const courtyardGates = [[0, -19], [0, 22], [-38, -27], [38, 28]] as const;
export const courtLanterns = [[-5.7, -7.5], [5.7, -7.5], [-4, 9.5], [4, 9.5]] as const;
export const swingGates = [[-17, 6, Math.PI / 2], [17, 6, Math.PI / 2]] as const;
const gatePiers: Box[] = courtyardGates.flatMap(([x, z]) => [-1, 1].map(side =>
  ({ x: x + side * 3.1, z, hx: .57, hz: .65 }),
));
export const columns = swingGates.flatMap(([x, z, angle]) => [-2.25, 2.25].map(offset => ({
  x: x + Math.cos(angle) * offset, z: z - Math.sin(angle) * offset, radius: .26,
})));

type LowWall = Box & { vault: number };
export const parapets = [
  { x: -8.3, z: -4.5, hx: .43, hz: 2.3, vault: .64 },
  { x: 8.3, z: 4.5, hx: .43, hz: 2.3, vault: .64 },
  { x: 11.6, z: -13.6, hx: 2.55, hz: .43, vault: .64 },
  { x: -11.6, z: 15.8, hx: 2.55, hz: .43, vault: .64 },
  { x: -14, z: -22, hx: 3.35, hz: .43, vault: .70 },
  { x: 14, z: 23, hx: 3.35, hz: .43, vault: .70 },
  { x: -36, z: -19, hx: 2.8, hz: .43, vault: .64 },
  { x: 34, z: 18, hx: .43, hz: 3.1, vault: .64 },
  { x: -33, z: 15.5, hx: .43, hz: 2.65, vault: .64 },
  { x: 34, z: -9.5, hx: 2.65, hz: .43, vault: .64 },
  { x: -7.5, z: 29, hx: .43, hz: 2.25, vault: .64 },
  { x: 7.5, z: -28, hx: .43, hz: 2.25, vault: .64 },
] satisfies LowWall[];

export const grassBeds: Box[] = [
  { x: -30.8, z: -6, hx: 1.3, hz: 2.3 }, { x: 31, z: -25, hx: 1.4, hz: 2.7 },
  { x: -30.5, z: 19, hx: 1.35, hz: 2.3 }, { x: 30.5, z: 13, hx: 1.35, hz: 2.1 },
  { x: -18.5, z: -30, hx: 1.45, hz: 2.15 }, { x: 19, z: 32, hx: 1.2, hz: 2.25 },
];

export const ventPositions = [[-12.5, -1.5], [12.5, 1.5], [-37, -2.5], [37, 12]] as const;
export const firePositions = [[-5.7, -13.2], [5.7, 17.4], [-34.5, -14.5], [34.5, 21.7]] as const;

export const cratePositions = [
  [-10, -5], [10, 5], [-19.5, -15], [19.5, 14], [-36, -21], [35.5, -19],
  [-45, 12], [45, -1], [-34, 30], [34, 32], [-10, 27], [10, -26],
].map(([x, z]) => new Vector2(x, z));
export const barrelPositions = [[-10, 9.5], [10, -7], [-32, 1], [31, 10.5], [-5, -24], [5, 25]] as const;

const boundaryThickness = .76;
export const perimeter: Box[] = [-1, 1].flatMap(side => [
  { x: side * (HALF_X + boundaryThickness), z: 0, hx: boundaryThickness, hz: HALF_Z },
  { x: 0, z: side * (HALF_Z + boundaryThickness), hx: HALF_X + 2 * boundaryThickness, hz: boundaryThickness },
]);

export const arenaWalls: readonly Box[] = [
  ...channels, ...bastions, ...gatePiers, ...parapets, ...perimeter,
  ...courtLanterns.map(([x, z]) => ({ x, z, hx: .385, hz: .385 })),
];

export function districtAt(position: Vector2) {
  return districts.reduce((best, district) =>
    position.distanceToSquared(district.at) < position.distanceToSquared(best.at) ? district : best);
}
