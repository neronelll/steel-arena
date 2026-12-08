import type { Pose } from '../classes/Assassin';
import type { Cue } from '../core/SoundManager';
import type { Motif } from '../vfx/StrikeBursts';
import type { BuildId } from './Roster';

export const EMBER_FIELD_REACH = 4.25;
export const EMBER_FIELD_RADIUS = 2.10;

export type Cut = {
  at: number; reach: number; arc: number; damage: number; shape: Motif;
  push?: number; posture?: number; side?: number; angle?: number; size?: number; wave?: boolean;
  tip?: boolean; slow?: number; shot?: 'needle' | 'fan' | 'pierce';
};
export type Move = {
  pose: Pose; end: number; cuts: readonly Cut[]; cue: Cue;
  surge?: readonly [from: number, to: number, speed: number]; field?: number;
};

const full = Math.PI * 2;
const moves: Record<Exclude<BuildId, 'shadow'>, { attack: Move; skill: Move; super: Move }> = {
  crescent: {
    attack: { pose: 'slash', end: .59, cue: 'shadowCut', cuts: [
      { at: .18, reach: 2.02, arc: 2.22, damage: 15, shape: 'crescent', push: 1.2 },
      { at: .36, reach: 1.92, arc: 2.08, damage: 12, shape: 'crescent', side: -1, push: 2.6 },
    ] },
    skill: { pose: 'spin', end: .62, cue: 'swing', surge: [.14, .34, 8.8], cuts: [
      { at: .22, reach: 2.16, arc: 2.05, damage: 16, shape: 'crescent', push: 1.0 },
      { at: .36, reach: 2.03, arc: 2.12, damage: 16, shape: 'crescent', side: -1, push: 5.4 },
    ] },
    super: { pose: 'spin', end: .91, cue: 'moon', cuts: [
      { at: .29, reach: 2.22, arc: full, damage: 10, shape: 'crescent', push: .7, size: 2.6, wave: true },
      { at: .44, reach: 2.70, arc: full, damage: 11, shape: 'crescent', side: -1, push: 1.0, size: 3.08, wave: true },
      { at: .60, reach: 3.2, arc: full, damage: 23, shape: 'crescent', angle: 2.2, push: 6.7, size: 3.64, wave: true },
    ] },
  },
  jade: {
    attack: { pose: 'throw', end: .40, cue: 'kunai', cuts: [
      { at: .17, reach: 9.5, arc: .18, damage: 19, shape: 'thrust', shot: 'needle', size: 1.3 },
    ] },
    skill: { pose: 'throw', end: .59, cue: 'kunai', cuts: [
      { at: .24, reach: 9.05, arc: .46, damage: 0, shape: 'cross', shot: 'fan', size: .95 },
    ] },
    super: { pose: 'stab', end: .69, cue: 'jade', cuts: [
      { at: .35, reach: 26, arc: .12, damage: 49, shape: 'thrust', shot: 'pierce', size: 2.24 },
    ] },
  },
  ember: {
    attack: { pose: 'cleave', end: .64, cue: 'ember', cuts: [
      { at: .27, reach: 1.95, arc: 1.74, damage: 26, shape: 'crescent', push: 3.4, posture: .43, side: -1 },
    ] },
    skill: { pose: 'cleave', end: .77, cue: 'ember', surge: [.19, .41, 5.2], cuts: [
      { at: .40, reach: 2.14, arc: 1.75, damage: 31, shape: 'fissure', push: 6.2, posture: .61, size: 2.6 },
    ] },
    super: { pose: 'seal', end: 1.00, cue: 'ember', field: EMBER_FIELD_REACH, cuts: [
      { at: .56, reach: EMBER_FIELD_RADIUS, arc: full, damage: 52, shape: 'pillar', push: 8.4, posture: .76, wave: true, size: 2.35 },
    ] },
  },
  specter: {
    attack: { pose: 'stab', end: .49, cue: 'shadowCut', cuts: [
      { at: .18, reach: 2.28, arc: .57, damage: 21, shape: 'thrust', push: 2.5, tip: true, size: 1.43 },
    ] },
    skill: { pose: 'cross', end: .63, cue: 'mirage', surge: [.14,.39,10.15], cuts: [
      { at: .25, reach: 2.35, arc: .55, damage: 15, shape: 'thrust', push: .5, size: 1.50 },
      { at: .40, reach: 2.05, arc: 1.24, damage: 15, shape: 'cross', side: -1, push: 4.4, size: 1.36 },
    ] },
    super: { pose: 'cross', end: .97, cue: 'mirage', cuts: [
      { at: .30, reach: 6.8, arc: .62, angle: -.37, damage: 17, shape: 'thrust', size: 3.6, slow: .45, wave: true },
      { at: .45, reach: 6.8, arc: .62, angle: .37, damage: 17, shape: 'thrust', size: 3.6, slow: .45, wave: true, side: -1 },
      { at: .60, reach: 7.0, arc: .48, damage: 26, shape: 'thrust', size: 3.94, push: 6.2, wave: true },
    ] },
  },
};

export function buildMove(id: BuildId, action: { super: boolean; tech?: boolean }) {
  if (id !== 'shadow') return moves[id][action.super ? 'super' : action.tech ? 'skill' : 'attack'];
}
