import { Vector2 } from 'three';

type Stick = { id: number; x: number; y: number; dx: number; dy: number };
export type AttackInput = { direction?: Vector2; aimAt?: Vector2; at?: number };
const BUFFER_MS = 160;

export class InputManager {
  left?: Stick;
  right?: Stick;
  superStick?: Stick;
  skillStick?: Stick;
  mouse?: Vector2;
  private mousePressed = false;
  private mouseMoving = false;
  private readonly gamepadVector = new Vector2();
  private gamepadButtons = 0;
  private gamepadAvailable = true;
  private keys = new Set<string>();
  private attacks: AttackInput[] = [];
  private supers: AttackInput[] = [];
  private skills: AttackInput[] = [];
  private dashQueued = 0;
  private jumpQueued = 0;
  readonly stickRadius = 56;

  constructor(canvas: HTMLCanvasElement, dash: HTMLButtonElement, ultimate: HTMLButtonElement, skill: HTMLButtonElement, jump: HTMLButtonElement) {
    canvas.addEventListener('contextmenu', e => e.preventDefault());
    canvas.addEventListener('pointerdown', e => {
      if (e.pointerType === 'mouse') return;
      e.preventDefault();
      this.mouse = undefined;
      const side = e.clientX < innerWidth / 2 ? 'left' : 'right';
      if (this[side]) return;
      canvas.setPointerCapture(e.pointerId);
      this[side] = this.create(e);
    });
    canvas.addEventListener('pointermove', e => {
      if (e.pointerType === 'mouse') return;
      for (const stick of [this.left, this.right]) if (stick?.id === e.pointerId) this.updateStick(stick, e);
    });
    const finish = (e: PointerEvent) => {
      if (e.pointerType === 'mouse') return;
      if (this.left?.id === e.pointerId) this.left = undefined;
      if (this.right?.id !== e.pointerId) return;
      if (e.type === 'pointerup') {
        this.updateStick(this.right, e);
        this.enqueue(this.attacks, this.fromStick(this.right));
      }
      this.right = undefined;
    };
    for (const event of ['pointerup', 'pointercancel', 'lostpointercapture'] as const) {
      canvas.addEventListener(event, finish);
    }
    canvas.addEventListener('mousedown', e => {
      if (e.button !== 0 && e.button !== 2) return;
      this.aimMouse(e);
      if (e.button === 0) this.mousePressed = true;
      else this.mouseMoving = true;
    });
    window.addEventListener('mousemove', e => {
      this.aimMouse(e);
    });
    window.addEventListener('mouseup', e => {
      if (e.button === 0 && this.mousePressed) {
        this.mousePressed = false;
        this.enqueue(this.attacks, { aimAt: new Vector2(e.clientX, e.clientY) });
      }
      if (e.button === 2) this.mouseMoving = false;
    });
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
    this.bindAbility(ultimate, 'superStick', this.supers);
    this.bindAbility(skill, 'skillStick', this.skills);
    window.addEventListener('keydown', e => {
      if (!['KeyW', 'KeyA', 'KeyS', 'KeyD', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'Space', 'KeyF', 'KeyE', 'KeyQ'].includes(e.code)) return;
      if (e.code === 'Space' && e.target instanceof HTMLButtonElement) return;
      e.preventDefault();
      if (e.code === 'Space' && !e.repeat) this.dashQueued = performance.now();
      if (e.code === 'KeyF' && !e.repeat) this.jumpQueued = performance.now();
      if (e.code === 'KeyE' && !e.repeat) this.keyboardAbility(this.supers);
      if (e.code === 'KeyQ' && !e.repeat) this.keyboardAbility(this.skills);
      this.keys.add(e.code);
    });
    window.addEventListener('keyup', e => this.keys.delete(e.code));
    window.addEventListener('blur', () => this.reset());
  }

  reset() {
    this.keys.clear();
    this.left = this.right = this.superStick = this.skillStick = undefined;
    this.mouse = undefined;
    this.mousePressed = this.mouseMoving = false;
    this.gamepadButtons = 0;
    this.attacks.length = this.supers.length = this.skills.length = 0;
    this.dashQueued = this.jumpQueued = 0;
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
  private fromStick(stick: Stick): AttackInput {
    const direction = new Vector2(stick.dx, stick.dy);
    return { direction: direction.lengthSq() < 36 ? undefined : direction.normalize() };
  }
  private keyboardAbility(queue: AttackInput[]) {
    this.enqueue(queue, { aimAt: this.mouse?.clone() });
  }
  private bindAbility(button: HTMLButtonElement, key: 'superStick' | 'skillStick', queue: AttackInput[]) {
    button.addEventListener('pointerdown', e => {
      if (e.button !== 0 || this[key] || button.hidden || button.getAttribute('aria-disabled') === 'true') return;
      e.preventDefault();
      button.setPointerCapture(e.pointerId);
      this[key] = this.create(e);
    });
    button.addEventListener('pointermove', e => {
      const stick = this[key];
      if (stick?.id === e.pointerId) this.updateStick(stick, e);
    });
    for (const event of ['pointerup', 'pointercancel', 'lostpointercapture'] as const) {
      button.addEventListener(event, e => {
        const stick = this[key];
        if (stick?.id !== e.pointerId) return;
        if (event === 'pointerup') {
          this.updateStick(stick, e);
          const shot = this.fromStick(stick);
          if (!shot.direction && e.pointerType === 'mouse' && this.mouse) shot.aimAt = this.mouse.clone();
          this.enqueue(queue, shot);
        }
        this[key] = undefined;
      });
    }
    button.addEventListener('click', e => {
      if (e.detail === 0 && !button.hidden && button.getAttribute('aria-disabled') !== 'true') this.keyboardAbility(queue);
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
    const buttons = Number(!!gamepad.buttons[0]?.pressed) + 2 * Number(!!gamepad.buttons[1]?.pressed);
    const newPress = buttons & ~this.gamepadButtons;
    if (newPress & 1) this.jumpQueued = performance.now();
    if (newPress & 2) this.dashQueued = performance.now();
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

  private enqueue(queue: AttackInput[], attack: AttackInput) {
    if (queue.length < 2) queue.push({ ...attack, at: performance.now() });
  }
  private fresh(queue: AttackInput[]) {
    const now = performance.now();
    while (queue.length && now - (queue[0].at ?? now) > BUFFER_MS) queue.shift();
    return queue;
  }
  consumeAttack() { return this.fresh(this.attacks).shift(); }
  consumeSkill() { return this.fresh(this.skills).shift(); }
  consumeSuper() { return this.fresh(this.supers).shift(); }
  private timed(value: number) { return value > 0 && performance.now() - value <= BUFFER_MS; }
  consumeJump() { const queued = this.timed(this.jumpQueued); this.jumpQueued = 0; return queued; }
  consumeDash() {
    const value = this.timed(this.dashQueued);
    this.dashQueued = 0;
    return value;
  }
}
