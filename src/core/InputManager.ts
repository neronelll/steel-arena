import { Vector2 } from 'three';

type Stick = { id: number; x: number; y: number; dx: number; dy: number };
const BUFFER_MS = 160;

export class InputManager {
  left?: Stick;
  mouse?: Vector2;
  private mouseMoving = false;
  private readonly gamepadVector = new Vector2();
  private gamepadButtons = 0;
  private gamepadAvailable = true;
  private keys = new Set<string>();
  private attackQueued = 0;
  private superQueued = 0;
  private skillQueued = 0;
  private dashQueued = 0;
  private jumpQueued = 0;
  readonly stickRadius = 56;

  constructor(canvas: HTMLCanvasElement, dash: HTMLButtonElement, ultimate: HTMLButtonElement,
    skill: HTMLButtonElement, jump: HTMLButtonElement, attack: HTMLButtonElement) {
    canvas.addEventListener('contextmenu', e => e.preventDefault());
    canvas.addEventListener('pointerdown', e => {
      if (e.pointerType === 'mouse') return;
      e.preventDefault();
      this.mouse = undefined;
      if (e.clientX > innerWidth / 2 || this.left) return;
      canvas.setPointerCapture(e.pointerId);
      this.left = this.create(e);
    });
    canvas.addEventListener('pointermove', e => {
      if (e.pointerType === 'mouse') return;
      if (this.left?.id === e.pointerId) this.updateStick(this.left, e);
    });
    const finish = (e: PointerEvent) => {
      if (e.pointerType === 'mouse') return;
      if (this.left?.id === e.pointerId) this.left = undefined;
    };
    for (const event of ['pointerup', 'pointercancel', 'lostpointercapture'] as const) {
      canvas.addEventListener(event, finish);
    }
    canvas.addEventListener('mousedown', e => {
      if (e.button === 0) this.attackQueued = performance.now();
      if (e.button === 2) { this.aimMouse(e); this.mouseMoving = true; }
    });
    window.addEventListener('mousemove', e => { if (this.mouseMoving) this.aimMouse(e); });
    window.addEventListener('mouseup', e => { if (e.button === 2) this.mouseMoving = false; });

    dash.addEventListener('pointerdown', e => {
      if (e.button !== 0) return;
      e.preventDefault();
      this.dashQueued = performance.now();
    });
    dash.addEventListener('click', e => { if (e.detail === 0) this.dashQueued = performance.now(); });
    jump.addEventListener('pointerdown', e => {
      if (e.button !== 0) return;
      e.preventDefault();
      this.jumpQueued = performance.now();
    });
    jump.addEventListener('click', e => { if (e.detail === 0) this.jumpQueued = performance.now(); });

    this.bindButton(attack, () => { this.attackQueued = performance.now(); });
    this.bindButton(ultimate, () => { this.superQueued = performance.now(); });
    this.bindButton(skill, () => { this.skillQueued = performance.now(); });

    window.addEventListener('keydown', e => {
      if (!['KeyW', 'KeyA', 'KeyS', 'KeyD', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'Space', 'KeyF', 'KeyE', 'KeyQ'].includes(e.code)) return;
      if (e.code === 'Space' && e.target instanceof HTMLButtonElement) return;
      e.preventDefault();
      if (e.repeat) return;
      if (e.code === 'Space') this.dashQueued = performance.now();
      if (e.code === 'KeyF') this.jumpQueued = performance.now();
      if (e.code === 'KeyE') this.superQueued = performance.now();
      if (e.code === 'KeyQ') this.skillQueued = performance.now();
      this.keys.add(e.code);
    });
    window.addEventListener('keyup', e => this.keys.delete(e.code));
    window.addEventListener('blur', () => this.reset());
  }

  reset() {
    this.keys.clear();
    this.left = undefined;
    this.mouse = undefined;
    this.mouseMoving = false;
    this.gamepadButtons = 0;
    this.attackQueued = this.superQueued = this.skillQueued = this.dashQueued = this.jumpQueued = 0;
  }
  private create(e: PointerEvent) {
    return { id: e.pointerId, x: e.clientX, y: e.clientY, dx: 0, dy: 0 };
  }
  private updateStick(stick: Stick, e: PointerEvent) {
    const dx = e.clientX - stick.x, dy = e.clientY - stick.y;
    const distance = Math.hypot(dx, dy);
    const scale = distance > this.stickRadius ? this.stickRadius / distance : 1;
    stick.dx = dx * scale;
    stick.dy = dy * scale;
  }
  private bindButton(button: HTMLButtonElement, fire: () => void) {
    button.addEventListener('pointerdown', e => {
      if (e.button !== 0 || button.hidden || button.getAttribute('aria-disabled') === 'true') return;
      e.preventDefault();
      fire();
    });
    button.addEventListener('click', e => {
      if (e.detail === 0 && !button.hidden && button.getAttribute('aria-disabled') !== 'true') fire();
    });
  }
  private aimMouse(e: MouseEvent) { (this.mouse ??= new Vector2()).set(e.clientX, e.clientY); }
  get movementTarget() { return this.mouseMoving ? this.mouse : undefined; }

  movement(p: Vector2) {
    const held = (key: string, arrow: string) => Number(this.keys.has(key) || this.keys.has(arrow));
    p.set(held('KeyD', 'ArrowRight') - held('KeyA', 'ArrowLeft'), held('KeyS', 'ArrowDown') - held('KeyW', 'ArrowUp'));
    const left = this.left;
    if (left) this.addAnalog(p, left.dx / this.stickRadius, left.dy / this.stickRadius, .11);
    const gamepad = this.readGamepad();
    if (!gamepad) {
      this.gamepadButtons = 0;
      return p.clampLength(0, 1);
    }
    const [x = 0, y = 0] = gamepad.axes;
    this.addAnalog(p, x, y, .17);
    const pressed = (index: number) => Number(!!gamepad.buttons[index]?.pressed);
    const buttons = pressed(0) + 2 * pressed(1) + 4 * pressed(2) + 8 * pressed(3) + 16 * pressed(5);
    const newPress = buttons & ~this.gamepadButtons;
    const now = performance.now();
    if (newPress & 1) this.jumpQueued = now;
    if (newPress & 2) this.dashQueued = now;
    if (newPress & 4) this.attackQueued = now;
    if (newPress & 8) this.skillQueued = now;
    if (newPress & 16) this.superQueued = now;
    this.gamepadButtons = buttons;
    return p.clampLength(0, 1);
  }

  private readGamepad() {
    if (!this.gamepadAvailable) return;
    try {
      return navigator.getGamepads?.().find(pad => pad?.connected && pad.mapping === 'standard');
    } catch {
      this.gamepadAvailable = false;
    }
  }

  private addAnalog(out: Vector2, x: number, y: number, deadzone: number) {
    const magnitude = Math.hypot(x, y);
    if (magnitude <= deadzone) return;
    const remapped = Math.min(1, (magnitude - deadzone) / (1 - deadzone));
    out.addScaledVector(this.gamepadVector.set(x, y), remapped / magnitude);
  }

  private take(value: number) {
    const queued = value > 0 && performance.now() - value <= BUFFER_MS;
    return queued;
  }
  consumeAttack() { const fired = this.take(this.attackQueued); this.attackQueued = 0; return fired; }
  consumeSkill() { const fired = this.take(this.skillQueued); this.skillQueued = 0; return fired; }
  consumeSuper() { const fired = this.take(this.superQueued); this.superQueued = 0; return fired; }
  consumeJump() { const queued = this.take(this.jumpQueued); this.jumpQueued = 0; return queued; }
  consumeDash() { const queued = this.take(this.dashQueued); this.dashQueued = 0; return queued; }
}
