import type { Fighter } from './Fighter';
import type { Impact } from './HitResolution';
export type Contact = Impact & { sourceSerial: number };
export class Clash {
  private contacts: { hit: Contact; time: number }[] = [];
  private active = new Map<Fighter, number>();
  mark(f: Fighter, time: number) { this.active.set(f, time); }
  clear() { this.contacts.length = 0; this.active.clear(); }
  submit(hit: Contact, time: number) { this.contacts.push({ hit, time }); }
  resolve(time: number, impact: (a: Fighter, b: Fighter) => void, damage: (hit: Contact) => void) {
    const cancelled = new Set<Fighter>();
    for (const { hit: h, time: first } of this.contacts) {
      if (h.sourceSerial !== h.owner.tactics.serial || !h.owner.alive || !h.foe.alive || cancelled.has(h.owner) || cancelled.has(h.foe)) continue;
      const mutual = this.contacts.some(({ hit: r, time: second }) =>
        r.owner === h.foe && r.foe === h.owner && r.sourceSerial === r.owner.tactics.serial && second >= first &&
        (this.active.get(h.owner) ?? -1) >= second && second - first <= .051);
      if (mutual) {
        cancelled.add(h.owner);
        cancelled.add(h.foe);
        impact(h.owner, h.foe);
      }
    }
    this.contacts = this.contacts.filter(({ hit, time: start }) => {
      if (hit.sourceSerial !== hit.owner.tactics.serial || cancelled.has(hit.owner) || cancelled.has(hit.foe)) return false;
      if (time - start < .051) return true;
      if (hit.foe.alive) damage(hit);
      return false;
    });
  }
}
