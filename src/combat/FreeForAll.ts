import type { Fighter } from './Fighter';

export const KILL_LIMIT = 10;
const TIME_LIMIT = 180;
export const callsigns = ['Ты', 'Аки', 'Рин', 'Кай', 'Сора', 'Юки', 'Рэй', 'Хаку'] as const;
export const fighterColors = [0xffe6a9, 0xf080a7, 0x7ae1c9, 0xa999fd, 0xf29a68, 0x77c8fc, 0xf3da74, 0xbae383] as const;
export const names = (f: Fighter) => callsigns[f.id];
export const colors = (f: Fighter) => fighterColors[f.id];
export const cssColor = (f: Fighter) => '#' + colors(f).toString(16).padStart(6, '0');
export function score(f: Fighter) {
  return f.kills * 100 + f.tactics.assists * 40 + Math.round(f.damageDealt * .5) + f.tactics.parries * 8 + f.tactics.counters * 12;
}

export class FreeForAll {
  readonly standings: Fighter[] = [];
  remaining = TIME_LIMIT;
  ended = false;
  private refresh = 0;
  get leader() { return this.standings[0]; }

  reset(fighters: readonly Fighter[]) {
    this.standings.splice(0, this.standings.length, ...fighters);
    this.remaining = TIME_LIMIT;
    this.ended = false;
    this.refresh = 0;
  }

  update(dt: number) {
    this.remaining = Math.max(0, this.remaining - dt);
    this.ended = this.remaining === 0 || this.standings.some(f => f.kills >= KILL_LIMIT);
    this.refresh -= dt;
    if (this.refresh > 0 && !this.ended) return;
    this.refresh = .25;
    this.standings.sort((a, b) => score(b) - score(a) || b.kills - a.kills || b.damageDealt - a.damageDealt || a.deaths - b.deaths);
  }

  place(f: Fighter) {
    const mine = score(f);
    return 1 + this.standings.filter(r => score(r) > mine || score(r) === mine &&
      (r.kills > f.kills || r.kills === f.kills &&
      (r.damageDealt > f.damageDealt || r.damageDealt === f.damageDealt && r.deaths < f.deaths))).length;
  }
}
