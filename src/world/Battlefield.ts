import { Vector2, type Group, type Scene } from 'three';
import type { Battle } from '../combat/Battle';
import type { Fighter } from '../combat/Fighter';
import { Decor } from './Decor';
import { Hazards } from './Hazards';
import { Skyline } from './Skyline';
import { Weather } from './Weather';

type FieldState = 'calm' | 'wind' | 'blood';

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
  { state: 'wind', duration: 18, name: 'ВЕТЕР С ВОСТОКА', detail: 'Пепел и лепестки застилают двор' },
  { state: 'calm', duration: 16, name: '', detail: '' },
  { state: 'blood', duration: 22, name: 'БАГРОВАЯ ЛУНА', detail: 'Жаровни вырываются чаще' },
];

export class Battlefield {
  readonly hazards: Hazards;
  private readonly sky: Skyline;
  private readonly weather: Weather;
  private readonly decor: Decor;
  private chapter = 0;
  private clock = script[0].duration;
  private moodTarget = 0;
  private moodCurrent = 0;

  constructor(scene: Scene, root: Group) {
    this.sky = new Skyline(scene);
    this.weather = new Weather(scene);
    this.decor = new Decor(root);
    this.hazards = new Hazards(scene);
  }

  get mood() { return this.moodCurrent; }

  reset() {
    this.chapter = 0;
    this.clock = script[0].duration;
    this.moodTarget = this.moodCurrent = 0;
    this.hazards.reset();
  }

  tick(dt: number, battle: Battle) {
    this.clock -= dt;
    if (this.clock <= 0) this.advance(battle);
    this.moodCurrent += (this.moodTarget - this.moodCurrent) * (1 - Math.exp(-dt * 1.2));
    this.hazards.tick(dt, battle, this.moodCurrent);
  }

  present(dt: number, focus: Vector2) {
    this.sky.update(dt, focus, this.moodCurrent);
    this.weather.update(dt, focus, this.moodCurrent);
    this.decor.update(dt, this.moodCurrent);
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
    this.moodTarget = chapter.state === 'blood' ? 1 : chapter.state === 'wind' ? .32 : 0;
    if (chapter.state !== 'calm') {
      battle.play('bell', battle.player?.position ?? origin);
      if (chapter.state === 'blood') battle.shake(.20);
    }
  }
}
