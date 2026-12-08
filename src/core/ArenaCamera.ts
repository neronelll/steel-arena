import { MathUtils, OrthographicCamera, Vector2, Vector3 } from 'three';

export class ArenaCamera {
  readonly view = new OrthographicCamera(-1, 1, 1, -1, .1, 260);
  private focus = new Vector3();
  private rayPoint = new Vector3();
  private offset = new Vector3(0, Math.sin(MathUtils.degToRad(55)), Math.cos(MathUtils.degToRad(55))).multiplyScalar(23);
  private shake = new Vector3();
  private strength = 0;
  private zoomImpulse = 0;
  private readonly reduce = matchMedia('(prefers-reduced-motion: reduce)');
  punch(amount: number) {
    if (!this.reduce.matches) this.zoomImpulse = Math.max(this.zoomImpulse, amount);
  }

  resize(width: number, height: number) {
    const aspect = width / height;
    const halfHeight = Math.max(6.7, 4.65 / aspect);
    this.view.left = -halfHeight * aspect;
    this.view.right = halfHeight * aspect;
    this.view.top = halfHeight;
    this.view.bottom = -halfHeight;
    this.view.updateProjectionMatrix();
  }
  impact(power: number) { if (!this.reduce.matches) this.strength = Math.max(this.strength, power); }
  follow(p: Vector2, dt: number) {
    const alpha = dt ? 1 - Math.exp(-7 * dt) : 1;
    const leadX = MathUtils.clamp(p.x * .15, -1.05, 1.05);
    const leadZ = MathUtils.clamp(p.y * .24, -1.3, 1.3);
    this.focus.x = MathUtils.lerp(this.focus.x, p.x - leadX, alpha);
    this.focus.z = MathUtils.lerp(this.focus.z, p.y - leadZ, alpha);
    this.shake.set(Math.random() - .5, Math.random() - .5, 0).multiplyScalar(this.strength);
    this.strength *= Math.exp(-18 * dt);
    this.zoomImpulse *= Math.exp(-3.5 * dt);
    const zoom = MathUtils.damp(this.view.zoom, 1 + this.zoomImpulse, 20, dt);
    if (Math.abs(zoom - this.view.zoom) > .00001) { this.view.zoom = zoom; this.view.updateProjectionMatrix(); }
    this.view.position.copy(this.focus).add(this.offset);
    this.view.lookAt(this.focus);
    this.view.position.add(this.shake);
    this.view.updateMatrixWorld();
  }
  screenDirection(out: Vector2, x: number, y: number, magnitude: number) {
    return out.set(x, y * this.offset.length() / this.offset.y).normalize().multiplyScalar(magnitude);
  }
  groundAt(pixel: Vector2, out: Vector2) {
    const world = this.rayPoint.set(2 * pixel.x / innerWidth - 1, 1 - 2 * pixel.y / innerHeight, -1)
      .unproject(this.view);
    const depth = world.y / this.offset.y;
    return out.set(world.x - this.offset.x * depth, world.z - this.offset.z * depth);
  }
}
