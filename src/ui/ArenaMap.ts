import { Vector3, type Camera } from 'three';
import type { Battle } from '../combat/Battle';
import { cssColor } from '../combat/FreeForAll';
import type { Box } from '../core/Physics';
import {
  bastions, bridges, channels, districts, firePositions, HALF_X, HALF_Z, parapets,
  swingGates, ventPositions,
} from '../world/Layout';

export class ArenaMap {
  private ground = new Vector3();
  draw(ctx: CanvasRenderingContext2D, battle: Battle, camera: Camera, width: number, height: number) {
    const hero = battle.player;
    if (!hero) return;
    const compact = width < 510;
    const w = compact ? 90 : 116, h = w * HALF_Z / HALF_X;
    const x = 14, y = Math.max(108, height - h - (compact ? 202 : 144));
    const sx = w / (HALF_X * 2), sz = h / (HALF_Z * 2);
    const mapX = (v: number) => x + (v + HALF_X) * sx;
    const mapY = (v: number) => y + (v + HALF_Z) * sz;
    ctx.save();
    const footprint = (rect: Box) => ctx.fillRect(mapX(rect.x - rect.hx), mapY(rect.z - rect.hz),
      Math.max(1, rect.hx * 2 * sx), Math.max(1, rect.hz * 2 * sz));
    const marker = (x: number, z: number, radius: number) => {
      ctx.beginPath();
      ctx.arc(mapX(x), mapY(z), radius, 0, Math.PI * 2);
    };

    ctx.fillStyle = '#151d25f2';
    ctx.fillRect(x, y, w, h);
    ctx.strokeStyle = '#9b856d';
    ctx.lineWidth = 1;
    ctx.strokeRect(x, y, w, h);
    ctx.fillStyle = '#295566';
    channels.forEach(footprint);
    ctx.fillStyle = '#9f8c71';
    bridges.forEach(footprint);
    ctx.fillStyle = '#64717b';
    bastions.forEach(footprint);
    ctx.fillStyle = '#93887d';
    parapets.forEach(footprint);
    ctx.strokeStyle = '#de9c64';
    for (const [x, z] of [...ventPositions, ...swingGates]) {
      marker(x, z, 2);
      ctx.stroke();
    }
    ctx.fillStyle = '#d17642';
    for (const [x, z] of firePositions) {
      marker(x, z, 1.4);
      ctx.fill();
    }
    ctx.strokeStyle = '#a0927d';
    for (const { at } of districts) {
      marker(at.x, at.y, 3.2);
      ctx.stroke();
    }
    for (const f of battle.fighters) {
      if (!battle.visibleToPlayer(f) || (f !== hero && f.position.distanceToSquared(hero.position) > 24 ** 2)) continue;
      ctx.fillStyle = cssColor(f);
      ctx.beginPath(); ctx.arc(mapX(f.position.x), mapY(f.position.y), f === hero ? 2.8 : 2, 0, Math.PI * 2); ctx.fill();
    }
    this.ground.set(hero.position.x, 0, hero.position.y).project(camera);
    if (hero.alive && Math.abs(this.ground.x) < 1 && Math.abs(this.ground.y) < 1) {
      ctx.strokeStyle = '#ffebc5';
      ctx.beginPath(); ctx.moveTo(mapX(hero.position.x), mapY(hero.position.y));
      ctx.lineTo(mapX(hero.position.x) + hero.facing.x * 6, mapY(hero.position.y) + hero.facing.y * 6); ctx.stroke();
    }
    ctx.restore();
  }
}
