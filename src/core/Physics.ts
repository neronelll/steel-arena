import { Vector2 } from 'three';

export type Box = { x: number; z: number; hx: number; hz: number; vault?: number };
export type Circle = { x: number; z: number; radius: number };

export function resolveBox(p: Vector2, radius: number, b: Box) {
  const x = p.x - b.x, z = p.y - b.z;
  const dx = x - Math.max(-b.hx, Math.min(b.hx, x));
  const dz = z - Math.max(-b.hz, Math.min(b.hz, z));
  const d = Math.hypot(dx, dz);
  if (d >= radius) return;
  if (d > 0.00001) {
    p.x += dx * (radius / d - 1);
    p.y += dz * (radius / d - 1);
  } else if (b.hx - Math.abs(x) < b.hz - Math.abs(z)) {
    p.x = b.x + (x < 0 ? -1 : 1) * (b.hx + radius);
  } else {
    p.y = b.z + (z < 0 ? -1 : 1) * (b.hz + radius);
  }
}

export function resolveCircle(p: Vector2, radius: number, c: Circle) {
  const dx = p.x - c.x, dz = p.y - c.z;
  const d = Math.hypot(dx, dz), total = radius + c.radius;
  if (d >= total) return;
  if (d < 0.00001) p.x = c.x + total;
  else p.set(c.x + dx * total / d, c.z + dz * total / d);
}

export function containsBox(p: Vector2, b: Box, margin = 0) {
  return Math.abs(p.x - b.x) <= b.hx + margin && Math.abs(p.y - b.z) <= b.hz + margin;
}

export function crossesBox(a: Vector2, b: Vector2, rect: Box) {
  let enter = 0, exit = 1;
  for (const [start, end, center, half] of [[a.x, b.x, rect.x, rect.hx], [a.y, b.y, rect.z, rect.hz]]) {
    const delta = end - start;
    if (Math.abs(delta) < .000001) {
      if (Math.abs(start - center) > half) return false;
      continue;
    }
    const t0 = (center - half - start) / delta, t1 = (center + half - start) / delta;
    enter = Math.max(enter, Math.min(t0, t1));
    exit = Math.min(exit, Math.max(t0, t1));
    if (enter > exit) return false;
  }
  return true;
}
