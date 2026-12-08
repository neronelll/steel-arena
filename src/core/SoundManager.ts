import { RecordedFoley } from '../audio/RecordedFoley';

export type Cue = 'swing' | 'metal' | 'wood' | 'clash' | 'thump' | 'parry' | 'kunai' | 'shadowCut' | 'shadowKick' | 'shadowVanish' | 'shadowFlurry' | 'shadowEnd' | 'moon' | 'jade' | 'ember' | 'mirage' | 'body' | 'step' | 'land' | 'dash' | 'vent' | 'creak' | 'bell';
export class SoundManager {
  private ctx?: AudioContext;
  private master?: GainNode;
  private noise?: AudioBuffer;
  private foley = new RecordedFoley();
  enabled = true;
  private cooldown = new Map<Cue, number>();

  constructor() {
    const unlock = () => {
      if (!this.enabled || (!this.ctx && !window.AudioContext)) return;
      try {
        this.ctx ??= new AudioContext();
        if (!this.master) {
          this.master = this.ctx.createGain();
          this.master.gain.value = .69;
          const limiter = this.ctx.createDynamicsCompressor();
          limiter.threshold.value = -17;
          limiter.ratio.value = 3.5;
          limiter.attack.value = .005;
          this.master.connect(limiter).connect(this.ctx.destination);
          this.foley.prime(this.ctx);
          this.noise = this.ctx.createBuffer(1, this.ctx.sampleRate, this.ctx.sampleRate);
          const data = this.noise.getChannelData(0);
          for (let i = 0; i < data.length; i++) data[i] = Math.random() * 2 - 1;
        }
        if (this.ctx.state !== 'running') void this.ctx.resume().catch(() => {});
      } catch { /* Audio availability varies by browser. */ }
    };
    window.addEventListener('pointerdown', unlock, true);
    window.addEventListener('touchend', unlock, { passive: true, capture: true });
    window.addEventListener('keydown', unlock, true);
    this.unlock = unlock;
  }
  private unlock: () => void;

  toggle() {
    this.enabled = !this.enabled;
    if (this.enabled) this.unlock();
    if (this.ctx && this.master) this.master.gain.setTargetAtTime(this.enabled ? .69 : 0, this.ctx.currentTime, .02);
  }

  play(cue: Cue, volume = 1, pan = 0, covered = false) {
    const ctx = this.ctx, master = this.master;
    if (!this.enabled || !ctx || !master || ctx.state !== 'running' || volume < .025) return;
    const t = ctx.currentTime;
    if ((this.cooldown.get(cue) ?? -1) > t) return;
    this.cooldown.set(cue, t + (cue === 'step' ? .068 : cue === 'metal' ? .045 : .032));
    if (this.foley.play(ctx, master, cue, volume, pan, covered)) return;
    if (cue === 'step') return;
    const bus = ctx.createStereoPanner();
    bus.pan.value = Math.max(-1, Math.min(1, pan));
    bus.connect(master);
    const envelope = (start: number, length: number, amplitude: number) => {
      const gain = ctx.createGain();
      gain.gain.setValueAtTime(.0001, start);
      gain.gain.exponentialRampToValueAtTime(Math.max(.001, amplitude * volume), start + .006);
      gain.gain.exponentialRampToValueAtTime(.0001, start + length);
      gain.connect(bus);
      return gain;
    };
    const tone = (from: number, to: number, length: number, gain: number, delay = 0) => {
      const start = t + delay;
      const osc = ctx.createOscillator();
      osc.frequency.setValueAtTime(from, start);
      osc.frequency.exponentialRampToValueAtTime(to, start + length);
      osc.connect(envelope(start, length, gain));
      osc.start(start);
      osc.stop(start + length);
    };
    const hiss = (from: number, to: number, length: number, gain: number, delay = 0) => {
      const start = t + delay;
      const source = ctx.createBufferSource(), filter = ctx.createBiquadFilter();
      source.buffer = this.noise!;
      filter.type = 'bandpass';
      filter.Q.value = .85;
      filter.frequency.setValueAtTime(from, start);
      filter.frequency.exponentialRampToValueAtTime(to, start + length);
      source.connect(filter).connect(envelope(start, length, gain));
      source.start(start, Math.random() * .6);
      source.stop(start + length);
    };
    if (cue === 'swing' || cue === 'dash') {
      hiss(4400, 780, .105, .52);
      hiss(1900, 230, .15, .29, .014);
    }
    if (cue === 'vent') {
      hiss(2100, 260, .62, .45);
      hiss(760, 120, .55, .27, .05);
      tone(96, 38, .48, .34);
    }
    if (cue === 'creak') {
      hiss(940, 220, .38, .11);
      tone(172, 104, .44, .13);
      tone(268, 214, .21, .07, .08);
    }
    if (cue === 'bell') {
      for (const [freq, dur, level, delay] of [[196, 1.4, .17, 0], [392, 1.1, .10, .012],
        [587, .82, .07, .026], [784, .55, .04, .04]] as const) tone(freq, freq * .996, dur, level, delay);
    }
    if (cue === 'thump' || cue === 'body' || cue === 'land') {
      tone(86, 34, .29, .52);
      tone(128, 57, .15, .2);
      hiss(580, 100, .12, .26);
    }
    if (cue === 'kunai') {
      for (const offset of [0, .051]) {
        hiss(5200, 1220, .19, .40, offset);
        tone(910, 344, .145, .09, offset);
      }
    }
    if (cue === 'moon') { hiss(7300, 370, .23, .42); tone(1370, 415, .18, .18); }
    if (cue === 'jade') { hiss(9700, 1210, .29, .44); tone(1050, 180, .31, .29); }
    if (cue === 'ember') { tone(103, 37, .31, .43); hiss(2500, 210, .19, .40); }
    if (cue === 'mirage') { hiss(9100, 620, .14, .38); tone(2030, 435, .22, .18); }
    if (cue === 'shadowCut') { hiss(6100, 1020, .114, .56); tone(1540, 795, .10, .12); }
    if (cue === 'shadowKick') { hiss(2540, 310, .17, .50); tone(104, 51, .21, .46); }
    if (cue === 'shadowVanish') { hiss(1660, 102, .31, .49); tone(180, 39, .37, .30); }
    if (cue === 'shadowFlurry') {
      for (let i = 0; i < 10; i++) {
        const offset = i * .041;
        hiss(4400 + (i % 3) * 950, 680 + i * 95, .088, .24, offset);
        tone(1180 + i * 47, 412, .07, .048, offset);
      }
    }
    if (cue === 'shadowEnd') { tone(112, 34, .33, .50); hiss(7200, 295, .22, .45); tone(2290, 968, .14, .12); }
    if (cue === 'parry') { tone(1360, 1810, .20, .30); tone(2410, 2510, .14, .19, .035); hiss(5700, 910, .09, .29); }
    if (cue === 'clash') {
      for (const delay of [0, .051]) {
        tone(910, 882, .17, .24, delay);
        tone(2210, 2100, .113, .19, delay);
        tone(3450, 3240, .067, .13, delay);
        hiss(4750, 1410, .07, .32, delay);
      }
    }
    if (cue === 'metal') {
      for (const [freq, dur, level] of [[612,.18,.18],[1137,.16,.12],[1993,.11,.08],[3339,.065,.044]]) tone(freq, freq * .95, dur, level);
      hiss(3200, 850, .043, .22);
    }
    if (cue === 'wood') {
      tone(154, 43, .23, .28);
      hiss(850, 150, .19, .59);
      hiss(490, 170, .098, .35, .038);
    }
    window.setTimeout(() => bus.disconnect(), cue === 'bell' ? 1500 : cue === 'vent' ? 900 : 635);
  }
}
