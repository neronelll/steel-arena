import { MathUtils, Vector3 } from 'three';
import { HeroBase } from '../entities/HeroBase';
import { box, mat } from '../world/Models';
import { builds, type BuildId } from '../combat/Roster';
import { buildStyles } from '../entities/BuildStyle';
import { makeKunai } from './ShadowSteel';

const clamp = (x: number) => MathUtils.clamp(x, 0, 1);
export type Pose = 'slash' | 'kick' | 'throw' | 'stab' | 'flurry' | 'spin' | 'cleave' | 'cross' | 'seal';

export class Assassin extends HeroBase {
  readonly blades;
  private hand = new Vector3();

  constructor(private readonly build: BuildId) {
    const spec = builds[build];
    super(spec.color);
    const [width, length, curve] = spec.weapon;
    this.blades = [-1, 1].map(side => makeKunai(this.torso, width * (side < 0 ? 1 : .86),
      length * (side < 0 ? 1 : .89), spec.color, side * curve));
    const lacquer = mat(spec.color, .55, .34);
    lacquer.color.multiplyScalar(.45);
    for (const side of [-1, 1]) {
      box(this.torso, lacquer, .087, .54, .060, side * .24, .26, -.222).rotation.z = side * -.32;
    }
  }
  override heldGear() { return this.blades.map(b => b.grip); }

  // Distinct poses replace the running gait only while an attack is playing.
  perform(mode: Pose, charge: number, attack: number, sideBias = 1, rotationProgress = attack) {
    const snap = 1 - (1 - clamp(attack)) ** 2.3;
    const kick = mode === 'kick';
    const bias = sideBias;
    const spin = mode === 'spin', cleave = mode === 'cleave', cross = mode === 'cross', seal = mode === 'seal';
    const thrust = mode === 'stab';
    const throwing = mode === 'throw';
    if (throwing) {
      this.torso.rotateX(.21 * snap - .16 * charge);
      this.legs[0].rotation.x -= .36 * snap;
      this.legs[1].rotation.x += .37 * snap;
      this.knees[1].rotation.x += .28 * charge;
    }
    if (spin) {
      this.lower.rotation.y += rotationProgress * Math.PI * 2 * bias;
      this.legs[0].rotation.z -= .34 * snap;
      this.legs[1].rotation.z += .27 * snap;
      this.knees[0].rotation.x += .45 * snap;
      this.root.position.y += .14 * Math.sin(Math.PI * rotationProgress);
    }
    if (cleave || seal) {
      this.torso.rotateX(-.37 * charge + .61 * snap);
      this.legs[0].rotation.x -= .48 * charge + .25 * snap;
      this.legs[1].rotation.x += .27 * charge;
      this.knees[0].rotation.x += .56 * charge;
      this.root.position.y += Math.sin(Math.PI * attack) * (seal ? .12 : .30);
      this.torso.position.y -= .17 * snap;
      this.knees[0].rotation.x += .43 * snap;
      this.knees[1].rotation.x += .30 * snap;
    }
    if (thrust || cross) {
      this.legs[0].rotation.x -= (thrust ? 1.03 : .75) * snap;
      this.legs[1].rotation.x += .38 * snap;
      this.knees[0].rotation.x += .37 * snap;
    }
    const turn = kick ? -1.12 * charge + (2.60 * snap) : spin ? rotationProgress * Math.PI * 2 * bias : (-(throwing ? .90 : .59) * charge + (cross ? 1.46 : thrust ? .25 : 1.22) * snap) * bias;
    this.torso.rotateY(turn);
    this.torso.rotateZ(kick ? -.33 * snap : -.17 * snap * bias);
    this.combatPose(charge * .78 + .13 * (1 - snap), kick ? -.38 : .38);
    if (kick) {
      this.lower.rotation.y = this.torso.rotation.y + .87 * snap;
      this.legs[0].rotation.set(-.21 * charge, .25, -.18 * snap);
      this.legs[1].rotation.set(.55 * charge - 1.64 * snap, -.52 * snap, .69 * snap);
      this.legs[1].position.y = .32 * snap;
      this.knees[0].rotation.x = .18 * Math.max(charge, snap);
      this.knees[1].rotation.x = 1.21 * charge + Math.sin(snap * Math.PI) * .64;
      this.root.position.y += .33 * Math.sin(snap * Math.PI * .83);
    }
    const wide = throwing ? 1 : 0;
    const both = throwing || spin || cleave || cross || seal;
    this.blades.forEach(({ grip }, i) => {
      const side = i === 0 ? -1 : 1;
      const active = both || (bias > 0 ? i === 0 : i === 1) ? snap : snap * .20;
      if (cleave || seal) {
        grip.position.set(side * (.34 + .07 * charge), .26 + .85 * charge + (seal ? .19 : -.16) * active,
          .25 - charge * .32 + .59 * active);
        grip.rotation.set(-1.28 * charge + .86 * active, side * .33, side * (.25 + .26 * active));
        this.poseHand(i, this.hand.copy(grip.position));
        return;
      }
      if (throwing && this.build === 'jade') {
        grip.position.set(side * (.31 + charge * .35), .31 + .26 * charge - .10 * active,
          .16 - .42 * charge + active * (i === 0 ? 1.03 : .73));
        grip.rotation.set(-.94 * charge + .61 * active, side * .53, side * (.55 - active));
        grip.visible = snap < .83;
        this.poseHand(i, this.hand.copy(grip.position));
        return;
      }
      const reach = kick ? .23 + active * .18 : .31 + active * (thrust ? .75 : .51) - charge * .32;
      grip.position.set(side * (.42 + wide * .28 + charge * .13 + (cross ? .37 * (1 - active) : 0)) - active * bias * .35,
        .27 + charge * .25 + active * (i === 0 ? .13 : -.09), reach);
      grip.rotation.set(-.50 * charge + .23 * active, side * .55 + turn * .39, side * (.55 + active * .35));
      grip.visible = mode !== 'throw' || snap < .82;
      this.poseHand(i, this.hand.copy(grip.position));
    });
  }

  override animate(force: number, sweep: number, _hold: number, _phase: number) {
    this.blades.forEach(({ grip }, i) => {
      const side = i === 0 ? -1 : 1;
      grip.visible = true;
      const run = Math.sin(this.gait + i * Math.PI) * this.swing;
      const stance = buildStyles[this.build].stance;
      const breath = Math.sin(this.gait * .56) * .023 * (1 - this.swing);
      grip.position.set(side * (stance[i * 3] + this.swing * .06), stance[i * 3 + 1] + Math.max(0, force) * .06 + run * .11 + breath,
        stance[i * 3 + 2] + run * .22 - this.swing * .09);
      grip.rotation.set(-.28 - this.swing * .30 + run * .37, side * (this.build === 'crescent' ? 1.07 : .46) + sweep * .15, side * .32);
      this.poseHand(i, this.hand.copy(grip.position));
    });
  }
}
