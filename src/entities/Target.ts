import { CylinderGeometry, Group, Scene, Vector2 } from 'three';
import { timber } from '../world/SurfaceTextures';
import { HitFlash } from '../vfx/HitFlash';
import { box, group, mat, part } from '../world/Models';

const iron = mat(0x637886, .5, .42), plate = mat(0xb9cbd2, .5, .39);
const brass = mat(0xe5a25f, .4);
const wood = mat(0x574034), brace = mat(0x473733);
const strap = mat(0x4a4b50, .72, .38), rivet = mat(0x987964, .69, .36);
let agedBoards: ReturnType<typeof timber> | undefined;

export class Target {
  readonly root: Group;
  readonly body: Group;
  readonly position: Vector2;
  readonly radius: number;
  private recoil = 0;
  private recoilDirection = new Vector2();
  alive = true;
  readonly flash: HitFlash;
  private hp: number;

  constructor(scene: Scene, readonly id: number, x: number, z: number, readonly kind: 'armor' | 'wood') {
    this.position = new Vector2(x, z);
    this.root = group(scene, x, 0, z);
    this.body = group(this.root);
    this.radius = kind === 'wood' ? .61 : .53;
    this.hp = kind === 'wood' ? 45 : Infinity;
    if (kind === 'wood') {
      const boards = agedBoards ??= timber();
      box(this.body, wood, .98, .93, .95, 0, .48, 0);
      for (const sign of [-1, 1]) {
        for (const y of [.22, .48, .74]) {
          box(this.body, boards, .97, .218, .045, 0, y, sign * .49);
          box(this.body, boards, .045, .218, .97, sign * .50, y, 0);
        }
        for (const x of [-.39, .39]) {
          box(this.body, brace, .12, 1, .11, x, .5, sign * .51);
          box(this.body, brace, .11, 1, .12, sign * .52, .5, x);
        }
        const diagonal = box(this.body, brace, .1, 1.04, .055, 0, .49, sign * .53);
        diagonal.rotation.z = sign * .68;
      }
      box(this.body, boards, 1.07, .12, 1.06, 0, .96, 0);
      for (const sx of [-1, 1]) for (const sz of [-1, 1]) {
        box(this.body, strap, .046, .94, .19, sx * .529, .51, sz * .421);
        box(this.body, strap, .20, .94, .046, sx * .428, .51, sz * .531);
        box(this.body, strap, .20, .039, .19, sx * .43, 1.024, sz * .42);
        for (const y of [.22, .83]) {
          box(this.body, rivet, .051, .042, .018, sx * .426, y, sz * .561).castShadow = false;
        }
      }
    } else {
      part(this.root, new CylinderGeometry(.47, .50, .15, 12), iron, 0, .075, 0);
      box(this.body, wood, .18, 1.34, .18, 0, .77, 0);
      box(this.body, iron, .68, .69, .37, 0, 1.19, 0);
      box(this.body, plate, .57, .57, .13, 0, 1.22, .21);
      box(this.body, brass, .09, .36, .07, 0, 1.2, .3);
      box(this.body, plate, .36, .32, .35, 0, 1.75, 0);
      box(this.body, iron, .29, .065, .061, 0, 1.76, .19);
      for (const side of [-1, 1]) box(this.body, brass, .24, .21, .29, side * .40, 1.41, 0);
    }
    this.flash = new HitFlash(this.root);
  }
  reset() {
    this.hp = this.kind === 'wood' ? 45 : Infinity;
    this.alive = this.root.visible = true;
    this.recoil = 0;
    this.body.rotation.set(0, 0, 0);
  }
  hit(damage: number, direction: Vector2) {
    this.flash.hit();
    const dealt = Math.min(this.hp, damage);
    this.hp -= dealt;
    this.recoil = .32;
    this.recoilDirection.copy(direction);
    if (this.hp <= 0) {
      this.alive = false;
      this.root.visible = false;
    }
    return dealt;
  }
  update(dt: number) {
    if (!this.alive || this.recoil <= 0) return;
    this.recoil = Math.max(0, this.recoil - dt);
    const t = this.recoil / .32;
    const angle = Math.sin((1 - t) * Math.PI * 2.1) * t * (this.kind === 'armor' ? .48 : .19);
    this.body.rotation.set(this.recoilDirection.y * angle, 0, -this.recoilDirection.x * angle);
  }
}
