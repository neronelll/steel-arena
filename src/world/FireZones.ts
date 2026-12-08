import { Vector2 } from 'three';

export const fires = [[-4.8, 7.8], [4.8, -8.0], [-21, -2.7], [21, 2.8]].map(([x, z]) => new Vector2(x, z));
export function nearFire(position: Vector2) {
  return fires.some(f => f.distanceToSquared(position) <= 1.2 ** 2);
}
export function shotThroughFire(a: Vector2, b: Vector2) {
  const x = b.x - a.x, z = b.y - a.y;
  const length = x * x + z * z;
  if (length < 1) return false;
  return fires.some(f => {
    const t = ((f.x - a.x) * x + (f.y - a.y) * z) / length;
    return t > .04 && t < .97 && (a.x + x * t - f.x) ** 2 + (a.y + z * t - f.y) ** 2 <= 1.18 ** 2;
  });
}
