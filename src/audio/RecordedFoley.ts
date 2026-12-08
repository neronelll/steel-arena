import { foleyClips } from './FoleyClips';
import type { Cue } from '../core/SoundManager';

type Clip = keyof typeof foleyClips;

const blades: Clip[] = ['bladeA', 'bladeB', 'bladeC'];
const steps: Clip[] = ['stepA', 'stepB', 'stepC', 'stepD'];
const strikes: Cue[] = ['swing', 'shadowCut', 'mirage', 'moon', 'jade', 'kunai', 'dash'];
const url = new URL('./foley.mp3', import.meta.url).href;

export class RecordedFoley {
  private bytes = fetch(url).then(response => response.ok ? response.arrayBuffer() : undefined).catch(() => undefined);
  private buffer?: AudioBuffer;
  private decoding = false;
  private voices = 0;
  private foot = 0;
  private blade = 0;

  prime(ctx: AudioContext) {
    if (this.decoding) return;
    this.decoding = true;
    void this.bytes.then(async bytes => {
      if (bytes) this.buffer = await ctx.decodeAudioData(bytes);
    }).catch(() => {});
  }

  play(ctx: AudioContext, master: AudioNode, cue: Cue, volume: number, pan: number, covered: boolean) {
    const buffer = this.buffer;
    if (!buffer) return false;
    const time = ctx.currentTime;
    const variant = () => blades[this.blade++ % blades.length];
    const sample = (clip: Clip, gain: number, rate = 1, delay = 0) => {
      if (this.voices >= 18) return;
      const player = ctx.createBufferSource(), level = ctx.createGain();
      const panner = ctx.createStereoPanner();
      const [offset, duration] = foleyClips[clip];
      player.buffer = buffer;
      player.playbackRate.value = rate * (.94 + Math.random() * .12);
      level.gain.value = gain * volume;
      panner.pan.value = Math.max(-1, Math.min(1, pan));
      player.connect(level);
      const filter = covered ? ctx.createBiquadFilter() : undefined;
      if (filter) {
        filter.type = 'lowpass';
        filter.frequency.value = 1400;
        level.connect(filter).connect(panner);
      } else level.connect(panner);
      panner.connect(master);
      this.voices++;
      player.onended = () => {
        this.voices--;
        player.disconnect(); level.disconnect(); filter?.disconnect(); panner.disconnect();
      };
      player.start(time + delay, offset, duration);
    };

    if (cue === 'step') sample(steps[this.foot++ % steps.length], .27, 1.06);
    else if (cue === 'land') sample(steps[(++this.foot) % steps.length], .63, .80);
    else if (cue === 'wood') sample(Math.random() < .5 ? 'woodA' : 'woodB', .74, .93);
    else if (cue === 'body' || cue === 'thump' || cue === 'shadowKick' || cue === 'ember') {
      sample('impact', cue === 'thump' ? .92 : .66, cue === 'thump' ? .76 : 1.04);
      if (cue === 'ember' || cue === 'shadowKick') sample('swing', .34, .94);
    } else if (cue === 'metal' || cue === 'clash' || cue === 'parry') {
      sample(variant(), cue === 'metal' ? .68 : .86, cue === 'parry' ? 1.31 : .99);
      if (cue === 'clash') sample(variant(), .46, .92, .055);
    } else if (strikes.includes(cue)) {
      sample('swing', cue === 'dash' ? .44 : .66, cue === 'kunai' ? 1.39 : cue === 'moon' ? .83 : 1.06);
      if (cue === 'kunai') sample('swing', .42, 1.49, .067);
    } else if (cue === 'shadowVanish') sample('swing', .40, .76);
    else if (cue === 'shadowFlurry') {
      for (let i = 0; i < 4; i++) sample('swing', .32, 1.34 + i * .12, i * .073);
    } else if (cue === 'shadowEnd') {
      sample('swing', .67, .86);
      sample('impact', .86, .86, .065);
    } else return false;
    return true;
  }
}
