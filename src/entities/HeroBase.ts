import { CapsuleGeometry, CylinderGeometry, Group, MathUtils, Vector2, Vector3 } from 'three';
import { box, group, mat, part } from '../world/Models';

const blue = mat(0x161b24);
const armor = mat(0x343b44, .74, .33);
const dark = mat(0x0b0d12);
const up = new Vector3(0, 1, 0);
const joint = new CapsuleGeometry(.12, .17, 3, 6);
joint.userData.shared = true;

export abstract class HeroBase {
  readonly root = new Group();
  readonly position = new Vector2(0, 3.9);
  readonly radius = .43;
  readonly torso = group(this.root, 0, 1.01, 0);
  readonly head = group(this.torso, 0, .73, 0);
  readonly uniform = blue.clone();
  readonly plates = armor.clone();
  readonly lower = group(this.root, 0, .66, 0);
  protected readonly knees: Group[] = [];
  protected readonly legs = [-1, 1].map(side => {
    const hip = group(this.lower, side * .17);
    part(hip, new CylinderGeometry(.133, .114, .34, 7), dark, 0, -.16, 0).userData.echo = true;
    const knee = group(hip, 0, -.29, 0);
    this.knees.push(knee);
    part(knee, new CylinderGeometry(.118, .081, .254, 7), this.plates, 0, -.093, 0).userData.echo = true;
    box(knee, dark, .28, .15, .37, 0, -.25, .06);
    return hip;
  });
  private readonly arms = [-1, 1].map(side => {
    const shoulder = new Vector3(side * .38, .44, .005);
    part(this.torso, joint, this.plates, shoulder.x, shoulder.y, shoulder.z).scale.set(1.22, .76, 1.2);
    return {
      shoulder,
      upper: part(this.torso, new CylinderGeometry(.130, .094, 1, 7), this.uniform, 0, 0, 0),
      fore: part(this.torso, new CylinderGeometry(.11, .089, 1, 7), this.plates, 0, 0, 0),
      hand: part(this.torso, joint, dark, 0, 0, 0),
    };
  });
  locomotion = { cadence: 1, stride: 1, spring: 1, forward: .06 };
  protected gait = 0;
  protected swing = 0;
  private hipsYaw = 0;
  private visualYaw = 0;
  private elbow = new Vector3();
  private axis = new Vector3();

  constructor(color: number) {
    const chest = part(this.torso, new CylinderGeometry(.321, .239, .54, 8), this.uniform, 0, .27, 0);
    chest.scale.z = .74;
    chest.rotation.y = Math.PI / 8;
    chest.userData.echo = true;
    this.uniform.color.setHex(color);
    this.plates.color.setHex(color);
    for (const arm of this.arms) {
      arm.fore.userData.echo = true;
      for (const mesh of [arm.upper, arm.fore, arm.hand]) {
        mesh.userData.animated = true;
        mesh.castShadow = false;
      }
    }
  }

  abstract heldGear(): Group[];
  abstract animate(force: number, sweep: number, hold: number, phase: number): void;

  airPose(dashing: boolean) {
    this.legs[0].rotation.x = dashing ? -.9 : -1.05;
    this.legs[1].rotation.x = dashing ? .94 : .66;
    this.knees[0].rotation.x = .99;
    this.knees[1].rotation.x = 1.08;
    this.torso.rotateX(dashing ? .51 : -.15);
  }

  combatPose(coil: number, lean: number) {
    this.torso.position.y -= coil * .29;
    this.torso.rotateX(coil * lean);
    this.lower.scale.y = 1 - coil * .15;
  }

  poseBody(dt: number, move: Vector2, speed: number, yaw: number, locked = false) {
    this.root.position.set(this.position.x, 0, this.position.y);
    this.root.rotation.set(0, 0, 0);
    this.gait += dt * (5 + speed * 1.54) * this.locomotion.cadence;
    this.swing = MathUtils.damp(this.swing, Math.min(1, speed / 6.7), 14, dt);
    const arc = (delta: number) => Math.atan2(Math.sin(delta), Math.cos(delta));
    this.visualYaw += arc(yaw - this.visualYaw) * (dt && !locked ? 1 - Math.exp(-34 * dt) : 1);
    const walking = move.lengthSq() > .001 && speed > .2;
    const heading = walking ? Math.atan2(move.x, move.y) : this.visualYaw;
    const relative = arc(heading - this.visualYaw);
    const forward = Math.cos(relative), lateral = Math.sin(relative);
    const legYaw = this.visualYaw + lateral * this.swing * .47;
    this.hipsYaw += arc(legYaw - this.hipsYaw) * (dt && !locked ? 1 - Math.exp(-22 * dt) : 1);
    this.lower.rotation.y = this.hipsYaw;
    this.legs.forEach((leg, index) => {
      const cycle = Math.sin(this.gait + index * Math.PI);
      const lift = Math.max(0, cycle);
      const stride = cycle * this.swing * this.locomotion.stride;
      leg.rotation.set(stride * .68 * forward, 0, -stride * .44 * lateral);
      leg.position.y = lift * .092 * this.swing * this.locomotion.spring;
      this.knees[index].rotation.x = lift * .31 * this.swing;
    });
    this.torso.rotation.set(0, this.visualYaw, 0, 'YXZ');
    if (walking) {
      this.torso.rotateX(this.locomotion.forward * this.swing * forward);
      this.torso.rotateZ(-.13 * this.swing * lateral);
    }
    this.lower.scale.y = 1;
    this.torso.position.y = 1.01 + Math.abs(Math.sin(this.gait)) * .04 * this.swing * this.locomotion.spring;
  }

  protected poseHand(i: number, grip: Vector3) {
    const arm = this.arms[i];
    this.elbow.copy(arm.shoulder).lerp(grip, .48);
    this.elbow.x += i === 0 ? -.14 : .14;
    this.elbow.y -= .17;
    this.bone(arm.upper, arm.shoulder, this.elbow);
    this.bone(arm.fore, this.elbow, grip);
    arm.hand.position.copy(grip);
  }

  private bone(mesh: Group | ReturnType<typeof box>, a: Vector3, b: Vector3) {
    this.axis.subVectors(b, a);
    mesh.position.copy(a).lerp(b, .5);
    mesh.scale.y = this.axis.length() + .07;
    mesh.quaternion.setFromUnitVectors(up, this.axis.normalize());
  }
}
