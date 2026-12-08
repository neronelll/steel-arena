import { cssColor } from '../combat/FreeForAll';
import { BufferAttribute, BufferGeometry, Camera, LineBasicMaterial, LineSegments, Scene, Vector3 } from 'three';
import type { BotController } from './BotController';
import type { Fighter } from '../combat/Fighter';

const labels = { Patrol: 'ПОИСК', Engage: 'АТАКА', Flank: 'ФЛАНГ', Retreat: 'ОТСТУПЛЕНИЕ' };
export class AIDebugger {
  enabled = false;
  private points = new Float32Array(48);
  private anchor = new Vector3();
  private geometry = new BufferGeometry();
  private lines;

  constructor(scene: Scene) {
    this.geometry.setAttribute('position', new BufferAttribute(this.points, 3));
    const colors = new Float32Array(48);
    for (let i = 0; i < 48; i += 3) colors.set(i < 24 ? [.16,.60,1] : [1,.23,.17], i);
    this.geometry.setAttribute('color', new BufferAttribute(colors, 3));
    this.lines = new LineSegments(this.geometry, new LineBasicMaterial({ vertexColors: true, transparent: true, opacity: .8 }));
    this.lines.frustumCulled = false;
    this.lines.visible = false;
    scene.add(this.lines);
  }
  update(bots: readonly BotController[], active: boolean) {
    this.lines.visible = this.enabled && active;
    if (!this.lines.visible) return;
    this.points.fill(0);
    for (const bot of bots) {
      const f = bot.fighter;
      if (!f.alive) continue;
      this.points.set([f.position.x, .035, f.position.y, bot.destination.x, .035, bot.destination.y], f.id * 6);
    }
    this.geometry.attributes.position.needsUpdate = true;
  }
  callout(ctx: CanvasRenderingContext2D, fighter: Fighter, x: number, y: number) {
    if (!this.enabled || fighter.tactics.calloutLeft <= 0) return;
    ctx.save();
    ctx.textAlign = 'center';
    ctx.font = '900 10px system-ui';
    ctx.lineWidth = 3;
    ctx.strokeStyle = '#12121b';
    ctx.fillStyle = fighter.tactics.callout === 'ПАРИРОВАНИЕ' ? '#ffe485' : '#ff9960';
    ctx.strokeText(fighter.tactics.callout, x, y - 45);
    ctx.fillText(fighter.tactics.callout, x, y - 45);
    ctx.restore();
  }
  draw(ctx: CanvasRenderingContext2D, camera: Camera, width: number, height: number, bots: readonly BotController[]) {
    if (!this.enabled) return;
    ctx.save();
    ctx.textAlign = 'center';
    ctx.font = '700 10px system-ui';
    for (const bot of bots) {
      const f: Fighter = bot.fighter;
      if (!f.alive) continue;
      this.anchor.set(f.position.x, 2.54, f.position.y).project(camera);
      const x = (this.anchor.x + 1) * width / 2, y = (1 - this.anchor.y) * height / 2;
      if (x < 0 || x > width || y < 0 || y > height) continue;
      const label = labels[bot.state] + ' · ' + (bot.target?.definition.name ?? '—');
      const w = ctx.measureText(label).width + 10;
      ctx.fillStyle = '#14232aee';
      ctx.fillRect(x - w / 2, y - 10, w, 14);
      ctx.fillStyle = cssColor(f);
      ctx.fillText(label, x, y);
    }
    ctx.restore();
  }
}
