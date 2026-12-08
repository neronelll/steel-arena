import { CapsuleGeometry, Color, CylinderGeometry, Mesh, MeshBasicMaterial, RingGeometry, Vector2 } from 'three';
import { fighterColors } from '../combat/FreeForAll';
import type { BuildId } from '../combat/Roster';
import type { HeroBase } from './HeroBase';
import { buildCloth, buildStyles, dressBuild } from './BuildStyle';
import { batchRigidParts } from './BatchRig';
import { AssassinCloth, hood } from './AssassinCloth';
import { box, group, mat, part } from '../world/Models';

const lining = mat(0x07090f, .22, .74);
const trim = mat(0x6b737f, .82, .30);
const mask = mat(0x0d1016, .32, .55);

export class HeroAppearance {
  private cloth;
  constructor(hero: HeroBase, build: BuildId, id: number) {
    const bright = fighterColors[id];
    const style = buildStyles[build];
    const accent = mat(style.crest, .52, .48);
    accent.emissive.copy(accent.color).multiplyScalar(.24);
    const robe = buildCloth(build);
    hero.uniform.color.copy(robe);
    // A faint self-light keeps the silhouette readable in near-black shadow
    // without turning the cloth into a flat cartoon fill.
    hero.uniform.emissive.copy(robe).multiplyScalar(.42);
    hero.uniform.emissiveIntensity = .55;
    hero.plates.color.copy(robe).lerp(new Color(0x5b6572), .38);
    hero.plates.emissive.copy(robe).lerp(new Color(bright), .35).multiplyScalar(.30);
    hero.plates.emissiveIntensity = .60;
    hero.locomotion = style;
    hero.root.scale.set(style.breadth, style.height, style.breadth);

    const marker = new Mesh(new RingGeometry(.46, id === 0 ? .57 : .525, 36), new MeshBasicMaterial({
      color: bright, transparent: true, opacity: id === 0 ? .58 : .38, depthWrite: false,
    }));
    marker.position.y = .024;
    marker.rotation.x = -Math.PI / 2;
    hero.root.add(marker);

    const head = hero.head;
    head.scale.set(.92, build === 'specter' ? 1.02 : .97, .94);
    part(head, new CapsuleGeometry(.21, .202, 5, 10), lining, 0, -.025, -.03);
    hood(head, hero.uniform, accent);
    const face = part(head, new CapsuleGeometry(.162, .146, 3, 10), mask, 0, -.10, .079);
    face.scale.set(1.05, .69, .86);
    const brow = part(head, new CapsuleGeometry(.078, .21, 3, 9), lining, 0, .031, .185);
    brow.rotation.z = Math.PI / 2;
    // Lit eye slits read as a face under the hood without any cartoon features.
    const eye = mat(bright, .10, .22);
    eye.emissive.setHex(bright);
    eye.emissiveIntensity = 2.1;
    for (const side of [-1, 1]) {
      const slit = box(head, eye, .066, .018, .022, side * .070, .044, .248);
      slit.rotation.z = side * -.20;
      slit.castShadow = false;
      box(head, accent, .086, .013, .028, side * .071, .027, .262).rotation.z = side * -.21;
      const lapel = box(hero.torso, lining, .103, .47, .049, side * .13, .273, .235);
      lapel.rotation.z = side * .47;
      box(hero.torso, accent, .028, .46, .052, side * .157, .28, .258).rotation.z = side * .47;
      const arm = part(hero.torso, new CylinderGeometry(.12, build === 'ember' ? .237 : .179, .144, 6),
        hero.plates, side * .365, .45, .05);
      arm.rotation.z = -side * .33;
      box(hero.torso, accent, .086, .033, .142, side * .384, .532, .068);
    }
    part(hero.torso, new CylinderGeometry(.238, .295, .112, 12), hero.plates, 0, .098, 0);
    const clasp = box(hero.torso, trim, .135, .12, .055, 0, .115, .271);
    clasp.rotation.z = Math.PI / 4;
    box(hero.torso, accent, .073, .077, .042, 0, .119, .304).rotation.z = Math.PI / 4;

    this.cloth = new AssassinCloth(group(hero.torso, 0, .07, 0), group(hero.torso, 0, .52, -.11),
      accent.color.getHex(), robe.getHex(), build === 'crescent' || build === 'specter');
    const collar = part(hero.torso, new CylinderGeometry(.224, .254, .119, 12), accent, 0, .535, -.022);
    collar.scale.z = .87;
    if (build === 'jade') for (const side of [-1, 1]) {
      box(hero.torso, lining, .125, .30, .15, side * .274, .086, -.191);
      box(hero.torso, accent, .118, .033, .144, side * .274, .198, -.187);
    }
    if (build === 'ember') box(head, trim, .108, .125, .045, 0, -.115, .222);
    dressBuild(hero, build, accent);
    for (const joint of [head, hero.torso]) {
      for (const part of joint.children) if (part instanceof Mesh && !part.userData.echo) part.castShadow = false;
      batchRigidParts(joint);
    }
  }

  update(dt: number, velocity: Vector2, yaw: number, attacking: boolean, height: number, dash: number) {
    this.cloth.update(dt, velocity, yaw, attacking, height, dash);
  }
}
