import { Vector2 } from 'three';
import { HALF_X, HALF_Z, columns } from '../world/Layout';
import { crossesBox, type Box } from '../core/Physics';

const step = 2.5;
const width = 2 * Math.floor(HALF_X / step) + 1;
const depth = 2 * Math.floor(HALF_Z / step) + 1;
const size = width * depth;
const grid = Array.from({ length: size }, (_, i) =>
  new Vector2((i % width - (width - 1) / 2) * step, (Math.floor(i / width) - (depth - 1) / 2) * step));
const obstacleMargin = .59;
const neighbors = [[1,0],[-1,0],[0,1],[0,-1],[1,1],[-1,1],[1,-1],[-1,-1]];

export class ArenaRoute {
  private blockers: Box[];
  private previous = new Int16Array(size);
  private queue = new Int16Array(size);
  private links: number[][];
  constructor(walls: readonly Box[]) {
    this.blockers = [...walls, ...columns.map(c => ({ x: c.x, z: c.z, hx: c.radius, hz: c.radius }))]
      .map(b => ({ ...b, hx: b.hx + obstacleMargin, hz: b.hz + obstacleMargin }));
    this.links = grid.map((a, i) => {
      if (Math.abs(a.x) > HALF_X - .65 || Math.abs(a.y) > HALF_Z - .65 || !this.clear(a, a)) return [];
      const x = i % width, z = Math.floor(i / width);
      return neighbors.flatMap(([dx, dz]) => {
        if (x + dx < 0 || x + dx >= width || z + dz < 0 || z + dz >= depth) return [];
        const j = (z + dz) * width + x + dx, b = grid[j];
        return Math.abs(b.x) <= HALF_X - .65 && Math.abs(b.y) <= HALF_Z - .65 && this.clear(a, b) ? [j] : [];
      });
    });
  }
  private clear(a: Vector2, b: Vector2) { return !this.blockers.some(w => crossesBox(a, b, w)); }
  next(from: Vector2, goal: Vector2, out: Vector2) {
    if (this.clear(from, goal)) return out.copy(goal);
    const start = this.attach(from), end = this.attach(goal);
    if (start < 0 || end < 0) return out.copy(goal);
    this.previous.fill(-1);
    this.previous[start] = start;
    let read = 0, write = 1;
    this.queue[0] = start;
    while (read < write && this.previous[end] < 0) {
      const current = this.queue[read++];
      for (const next of this.links[current]) {
        if (this.previous[next] !== -1) continue;
        this.previous[next] = current;
        this.queue[write++] = next;
      }
    }
    if (this.previous[end] < 0) return out.copy(goal);
    let at = end;
    while (at !== start && !this.clear(from, grid[at])) at = this.previous[at];
    return out.copy(grid[at]);
  }
  private attach(p: Vector2) {
    let i = -1, min = 30;
    grid.forEach((q, index) => {
      const d = p.distanceToSquared(q);
      if (d >= min || !this.links[index].length || !this.clear(p, q)) return;
      min = d; i = index;
    });
    return i;
  }
}
