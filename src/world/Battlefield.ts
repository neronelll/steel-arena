import { Vector2, type Scene } from 'three';
import type { Battle } from '../combat/Battle';
import type { Fighter } from '../combat/Fighter';
import { Hazards } from './Hazards';
import { ArenaWeather } from './ArenaWeather';

type FieldState = 'calm' | 'rain' | 'pressure';

export type FieldStatus = {
  active: boolean;
  name: string;
  detail: string;
  tone: FieldState;
  seconds: number;
  progress: number;
};

type Chapter = { state: FieldState; duration: number; name: string; detail: string };

const origin = new Vector2();
const script: Chapter[] = [
  { state: 'calm', duration: 22, name: '', detail: '' },
  { state: 'rain', duration: 18, name: 'ЛИВЕНЬ', detail: 'Дождь усиливается' },
  { state: 'calm', duration: 16, name: '', detail: '' },
  { state: 'pressure', duration: 22, name: 'СБРОС ДАВЛЕНИЯ', detail: 'Огненные решётки срабатывают чаще' },
];

export class Battlefield {
  readonly hazards: Hazards;
  private readonly weather: ArenaWeather;
  private chapter = 0;
  private clock = script[0].duration;
  private moodTarget = 0;
  private moodCurrent = 0;
  private pressure = 0;

  constructor(scene: Scene, private readonly updateWater: (dt: number) => void) {
    this.weather = new ArenaWeather(scene);
    this.hazards = new Hazards(scene);
  }

  reset() {
    this.chapter = 0;
    this.clock = script[0].duration;
    this.moodTarget = this.moodCurrent = this.pressure = 0;
    this.hazards.reset();
  }

  tick(dt: number, battle: Battle) {
    this.clock -= dt;
    if (this.clock <= 0) this.advance(battle);
    this.moodCurrent += (this.moodTarget - this.moodCurrent) * (1 - Math.exp(-dt * 1.2));
    const pressureTarget = script[this.chapter].state === 'pressure' ? 1 : 0;
    this.pressure += (pressureTarget - this.pressure) * (1 - Math.exp(-dt * 1.2));
    this.hazards.tick(dt, battle, this.pressure);
  }

  present(dt: number, focus: Vector2) {
    this.updateWater(dt);
    this.weather.update(dt, focus, this.moodCurrent);
  }

  avoid(actor: Fighter, move: Vector2) {
    this.hazards.avoid(actor, move);
  }

  status(): FieldStatus {
    const chapter = script[this.chapter];
    return {
      active: chapter.state !== 'calm',
      name: chapter.name,
      detail: chapter.detail,
      tone: chapter.state,
      seconds: Math.max(0, this.clock),
      progress: Math.max(0, Math.min(1, 1 - this.clock / chapter.duration)),
    };
  }

  private advance(battle: Battle) {
    this.chapter = (this.chapter + 1) % script.length;
    const chapter = script[this.chapter];
    this.clock += chapter.duration;
    this.moodTarget = chapter.state === 'pressure' ? 1 : chapter.state === 'rain' ? .62 : 0;
    if (chapter.state !== 'calm') {
      battle.play('bell', battle.player?.position ?? origin);
      if (chapter.state === 'pressure') battle.shake(.20);
    }
  }
}
