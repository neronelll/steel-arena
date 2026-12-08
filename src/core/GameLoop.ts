export class GameLoop {
  private remainingStop = 0;
  hitstop(seconds: number) {
    this.remainingStop = Math.max(this.remainingStop, seconds);
  }
  start(step: (dt: number) => void, render: (dt: number) => void) {
    const fixed = 1 / 120;
    let last = performance.now(), accumulator = 0;
    const frame = (now: number) => {
      const dt = Math.min(0.05, (now - last) / 1000);
      last = now;
      accumulator += dt;
      while (accumulator > 0) {
        if (this.remainingStop > 0) {
          const paused = Math.min(accumulator, this.remainingStop);
          accumulator -= paused;
          this.remainingStop -= paused;
          continue;
        }
        if (accumulator < fixed) break;
        accumulator -= fixed;
        step(fixed);
      }
      render(dt);
      requestAnimationFrame(frame);
    };
    requestAnimationFrame(frame);
  }
}
