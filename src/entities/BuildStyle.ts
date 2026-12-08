import { Color, CylinderGeometry, type MeshStandardMaterial } from 'three';
import type { BuildId } from '../combat/Roster';
import { box, group, mat, part } from '../world/Models';
import type { HeroBase } from './HeroBase';

export const buildStyles = {
  shadow:   { cloth: 0x272031, crest: 0x9a6ec2, height: .94, breadth: .91, cadence: 1.26, stride: 1.06, spring: .63, forward: .35, stance: [ .38, .11, -.05, .28, .40, .37] },
  crescent: { cloth: 0x1d2a36, crest: 0x5b93b8, height: 1.02, breadth: .99, cadence: 1.13, stride: 1.20, spring: .88, forward: .22, stance: [ .67, .30, .05, .67, .36, .12] },
  jade:     { cloth: 0x1b2d26, crest: 0x479b7d, height: .94, breadth: .89, cadence: 1.32, stride: .98, spring: 1.16, forward: .25, stance: [ .38, .47, .61, .38, .22, -.04] },
  ember:    { cloth: 0x2d211b, crest: 0xb0653c, height: 1.02, breadth: 1.16, cadence: .89, stride: 1.20, spring: .55, forward: .27, stance: [ .38, .62, .32, .41, .09, .45] },
  specter:  { cloth: 0x272a34, crest: 0x8b98b4, height: 1.07, breadth: .92, cadence: 1.21, stride: 1.18, spring: .64, forward: .37, stance: [ .27, .29, .75, .44, .25, -.07] },
} as const;

const iron = mat(0x39414b, .45, .42);
const hide = mat(0x1a1c20, .16, .9);
export function dressBuild(hero: HeroBase, build: BuildId, crest: MeshStandardMaterial) {
  const { head, torso } = hero;
  switch (build) {
    case 'shadow': {
      part(head, new CylinderGeometry(.06, .171, .18, 8), hero.uniform, 0, .23, -.09).rotation.x = -.35;
      const scarf = box(torso, hide, .17, .62, .06, 0, .30, -.245);
      scarf.rotation.z = .12;
      box(torso, hide, .28, .37, .08, -.23, .36, -.23).rotation.z = -.26;
      break;
    }
    case 'crescent': {
      for (const side of [-1, 1]) {
        for (let i = 0; i < 2; i++) {
          const pauldron = box(torso, i ? crest : iron, .24, .085, .38, side * (.33 + i * .12), .56 - i * .065, -.03);
          pauldron.rotation.z = side * -.31;
        }
      }
      break;
    }
    case 'jade': {
      const rack = group(torso, .12, .26, -.28);
      rack.rotation.z = -.46;
      box(rack, hide, .23, .49, .15);
      for (let i = 0; i < 3; i++) {
        const grip = box(rack, crest, .043, .30, .051, (i - 1) * .075, .23, -.015);
        grip.rotation.z = (i - 1) * .29;
      }
      break;
    }
    case 'ember': {
      for (const side of [-1, 1]) for (let i = 0; i < 3; i++) {
        const plate = box(torso, i === 0 ? crest : iron, .27, .10, .36 - .03 * i,
          side * (.39 + .035 * i), .57 - .098 * i, .015);
        plate.rotation.z = -.29 * side;
      }
      box(head, iron, .30, .115, .072, 0, -.10, .247);
      break;
    }
    case 'specter': {
      const visor = part(head, new CylinderGeometry(.122, .078, .22, 7), crest, 0, -.07, .19);
      visor.scale.z = .47;
      box(torso, iron, .13, .52, .09, -.23, .29, -.23).rotation.z = .34;
      break;
    }
  }
}

export function buildCloth(build: BuildId) { return new Color(buildStyles[build].cloth); }
