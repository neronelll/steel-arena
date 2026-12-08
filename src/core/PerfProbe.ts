import type { WebGLRenderer } from 'three';

const WINDOW = 240;

export class PerfProbe {
  private times = new Float32Array(WINDOW);
  private sorted = new Float32Array(WINDOW);
  private cursor = 0;
  private count = 0;
  private refresh = 0;
  private visible = false;
  fps = 60;
  p95 = 16.7;
  average = 16.7;
  calls = 0;
  triangles = 0;
  geometries = 0;
  textures = 0;

  constructor(private renderer: WebGLRenderer, private element?: HTMLElement) {}

  toggle(on: boolean) {
    this.visible = on;
    if (this.element) this.element.hidden = !on;
    if (on) this.paint();
  }

  sample(dt: number) {
    if (dt <= 0) return;
    this.times[this.cursor] = dt * 1000;
    this.cursor = (this.cursor + 1) % WINDOW;
    this.count = Math.min(WINDOW, this.count + 1);
    this.refresh -= dt;
    if (this.refresh > 0) return;
    this.refresh = .5;
    this.sorted.set(this.times);
    const times = this.sorted.subarray(0, this.count).sort();
    let sum = 0;
    for (const time of times) sum += time;
    this.average = sum / this.count;
    this.p95 = times[Math.min(this.count - 1, Math.floor(this.count * .95))];
    this.fps = 1000 / Math.max(this.average, .01);
    this.paint();
  }

  capture() {
    const info = this.renderer.info;
    this.calls = info.render.calls;
    this.triangles = info.render.triangles;
    this.geometries = info.memory.geometries;
    this.textures = info.memory.textures;
  }

  private paint() {
    if (!this.visible || !this.element) return;
    const tris = this.triangles >= 1000 ? (this.triangles / 1000).toFixed(1) + 'k' : String(this.triangles);
    this.element.textContent = `${this.fps.toFixed(0)} FPS · p95 ${this.p95.toFixed(1)} мс · ${this.calls} вызовов · ${tris} трис · ${this.geometries} гео · ${this.textures} текстур`;
  }
}
