import { Vector3, type Camera } from 'three';
import type { Battle } from '../combat/Battle';
import { cssColor } from '../combat/FreeForAll';
import {
  barricades, bellTower, buildings, districts, fences, HALF_X, HALF_Z, ponds, ruins, stalls,
  towers, ventPositions,
} from '../world/Layout';

export class ArenaMap {
  private ground = new Vector3();
  draw(ctx: CanvasRenderingContext2D, battle: Battle, camera: Camera, width: number, height: number) {
    const hero = battle.player;
    if (!hero) return;
    const w = width < 510 ? 90 : 116, h = w * HALF_Z / HALF_X;
    const x = 14, y = Math.max(108, height - h - 144);
    const sx = w / (HALF_X * 2), sz = h / (HALF_Z * 2);
    const mapX = (v: number) => x + (v + HALF_X) * sx;
    const mapY = (v: number) => y + (v + HALF_Z) * sz;
    ctx.save();
    ctx.fillStyle = '#11131def';
    ctx.fillRect(x, y, w, h);
    ctx.strokeStyle = '#b68b65';
    ctx.lineWidth = 1;
    ctx.strokeRect(x, y, w, h);
    ctx.fillStyle = '#694450';
    for (const b of buildings) ctx.fillRect(mapX(b.x - b.hx), mapY(b.z - b.hz), 2 * b.hx * sx, 2 * b.hz * sz);
    ctx.fillStyle = '#26545f';
    for (const b of ponds) ctx.fillRect(mapX(b.x - b.hx), mapY(b.z - b.hz), 2 * b.hx * sx, 2 * b.hz * sz);
    ctx.fillStyle = '#878385';
    for (const b of barricades) ctx.fillRect(mapX(b.x - b.hx), mapY(b.z - b.hz), Math.max(1, 2 * b.hx * sx), Math.max(1, 2 * b.hz * sz));
    ctx.fillStyle = '#6e5a55';
    for (const b of towers) ctx.fillRect(mapX(b.x - b.hx), mapY(b.z - b.hz), 2 * b.hx * sx, 2 * b.hz * sz);
    ctx.fillStyle = '#7c644f';
    for (const b of stalls) ctx.fillRect(mapX(b.x - b.hx), mapY(b.z - b.hz), 2 * b.hx * sx, 2 * b.hz * sz);
    ctx.fillStyle = '#77716b';
    for (const b of [...ruins, bellTower]) ctx.fillRect(mapX(b.x - b.hx), mapY(b.z - b.hz), Math.max(1, 2 * b.hx * sx), Math.max(1, 2 * b.hz * sz));
    ctx.strokeStyle = '#947b60';
    ctx.lineWidth = 1;
    for (const b of fences) ctx.strokeRect(mapX(b.x - b.hx), mapY(b.z - b.hz), Math.max(1, 2 * b.hx * sx), Math.max(1, 2 * b.hz * sz));
    ctx.strokeStyle = '#b97956';
    for (const [x, z] of ventPositions) {
      ctx.beginPath(); ctx.arc(mapX(x), mapY(z), 2, 0, Math.PI * 2); ctx.stroke();
    }
    for (const { at } of districts) {
      ctx.strokeStyle = '#bd806b';
      ctx.beginPath(); ctx.arc(mapX(at.x), mapY(at.y), 3.8, 0, Math.PI * 2); ctx.stroke();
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
