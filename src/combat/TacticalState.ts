import type { Fighter } from './Fighter';

export const ATTACK_COST = .78;
export const DASH_COST = 1;
export class TacticalState {
  stamina = 3;
  skill = 0;
  private recover = 0;
  parry = 0;
  stun = 0;
  posture = 0;
  guard = 1;
  private postureGrace = 0;
  vulnerable = 0;
  serial = 0;
  parries = 0;
  counters = 0;
  combo = 0;
  assists = 0;
  lastHitBy?: Fighter;
  lastHitAt = -Infinity;
  private comboLeft = 0;
  callout = '';
  calloutLeft = 0;
  private burn?: { owner?: Fighter; left: number; tick: number };

  get comboDamage() { return 1 + .15 * (1 - Math.pow(.72, this.combo)); }
  land() { this.combo++; this.comboLeft = 1.3; }

  spend(cost: number) {
    if (this.stamina + .00001 < cost) return false;
    this.stamina = Math.max(0, this.stamina - cost);
    this.recover = .23;
    return true;
  }
  openParry() { this.parry = .18; }
  perfect() {
    this.parry = 0;
    this.stamina = Math.min(3, this.stamina + 1);
    this.parries++;
    this.signal('ПАРИРОВАНИЕ');
  }
  stagger(value: number) {
    if (value <= 0 || this.vulnerable > 0) return false;
    this.posture += value;
    this.postureGrace = 2.4;
    if (this.posture < this.guard) return false;
    this.posture = 0;
    this.vulnerable = 1;
    this.signal('СТОЙКА СБИТА');
    return true;
  }
  signal(text: string) { this.callout = text; this.calloutLeft = 1.1; }
  /** Omit the owner for environmental fire so its damage is not credited to a fighter. */
  ignite(owner?: Fighter) { if (!this.burn) this.burn = { owner, left: 2, tick: .5 }; }
  step(dt: number, resting: boolean, recoveryRate: number): Fighter | null | undefined {
    this.skill = Math.max(0, this.skill - dt);
    this.parry = Math.max(0, this.parry - dt);
    this.stun = Math.max(0, this.stun - dt);
    this.vulnerable = Math.max(0, this.vulnerable - dt);
    this.calloutLeft = Math.max(0, this.calloutLeft - dt);
    this.comboLeft = Math.max(0, this.comboLeft - dt);
    if (this.comboLeft <= 0) this.combo = 0;
    this.postureGrace -= dt;
    if (this.postureGrace <= 0) this.posture = Math.max(0, this.posture - dt * .20);
    this.recover -= dt;
    if (resting && this.recover <= 0) this.stamina = Math.min(3, this.stamina + dt * 1.65 * recoveryRate);
    const fire = this.burn;
    if (!fire) return;
    fire.left -= dt; fire.tick -= dt;
    if (fire.left < .000001) this.burn = undefined;
    if (fire.tick <= .000001) { fire.tick += .5; return fire.owner ?? null; }
  }
  reset() {
    this.stamina = 3;
    this.skill = 0;
    this.recover = this.parry = this.stun = this.posture = this.postureGrace = this.vulnerable = this.calloutLeft = this.comboLeft = 0;
    this.combo = 0;
    this.lastHitBy = undefined;
    this.burn = undefined;
    this.serial++;
  }
}
