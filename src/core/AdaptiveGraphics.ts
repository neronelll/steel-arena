import { ACESFilmicToneMapping, PCFShadowMap, WebGLRenderer } from 'three';

export class AdaptiveGraphics {
  readonly renderer: WebGLRenderer;
  readonly mobile = matchMedia('(pointer: coarse)').matches;
  private ceiling = Math.min(devicePixelRatio, this.mobile ? 1.25 : 1.7);
  private scale = this.ceiling;
  private average = 1 / 60;
  private assessment = 0;
  private settle = 1.5;
  private shadowAge = Infinity;
  private visualAge = 0;

  constructor() {
    this.renderer = new WebGLRenderer({ antialias: !this.mobile, powerPreference: 'high-performance' });
    this.renderer.setPixelRatio(this.scale);
    this.renderer.toneMapping = ACESFilmicToneMapping;
    this.renderer.toneMappingExposure = 1.13;
    this.renderer.shadowMap.enabled = !this.mobile;
    this.renderer.shadowMap.type = PCFShadowMap;
    this.renderer.shadowMap.autoUpdate = false;
  }

  resize() {
    const ceiling = Math.min(devicePixelRatio, this.mobile ? 1.25 : 1.7);
    this.scale = Math.min(this.scale + Math.max(0, ceiling - this.ceiling), ceiling);
    this.ceiling = ceiling;
    this.renderer.setPixelRatio(this.scale);
    this.renderer.setSize(innerWidth, innerHeight, false);
    this.shadowAge = Infinity;
  }

  frame(dt: number, idle: boolean) {
    this.visualAge += dt;
    if (idle && this.visualAge < 1 / 30 - .003) return 0;
    this.shadowAge += this.visualAge;
    if (!this.mobile && this.shadowAge >= (idle ? .12 : .031)) {
      this.renderer.shadowMap.needsUpdate = true;
      this.shadowAge = 0;
    }
    if (!idle) this.adapt(dt);
    const delta = this.visualAge;
    this.visualAge = 0;
    return delta;
  }

  private adapt(dt: number) {
    this.average += (dt - this.average) * (1 - Math.exp(-dt * 2.8));
    this.settle -= dt;
    if (this.settle > 0) return;
    this.assessment += this.average > .0215 ? dt : this.average < .0172 ? -dt * .42 : 0;
    if (this.average >= .0172 && this.average <= .0215) this.assessment *= Math.exp(-dt * 3);
    const floor = Math.min(this.ceiling, this.mobile ? .74 : .80);
    const next = this.assessment > .85 ? Math.max(floor, this.scale - .12) :
      this.assessment < -1.65 ? Math.min(this.ceiling, this.scale + .10) : this.scale;
    if (next === this.scale) {
      this.assessment = Math.max(-1.65, Math.min(.85, this.assessment));
      return;
    }
    this.scale = next;
    this.renderer.setPixelRatio(next);
    this.assessment = 0;
    this.settle = 1.45;
  }
}
