import { Vector2 } from 'three';

export const DASH_TIME = .18;

export class Agility {
  height = 0;
  leapDelay = 0;
  private lift = 0;
  readonly heading = new Vector2();

  leap(direction: Vector2) {
    this.heading.copy(direction).normalize();
    this.lift = 9.35;
    this.leapDelay = .67;
  }

  update(dt: number) {
    this.leapDelay = Math.max(0, this.leapDelay - dt);
    if (this.lift === 0 && this.height === 0) return false;
    this.height += (this.lift - 14 * dt) * dt;
    this.lift -= 28 * dt;
    if (this.height > 0) return false;
    this.height = this.lift = 0;
    return true;
  }

  reset() { this.height = this.lift = this.leapDelay = 0; }
}
