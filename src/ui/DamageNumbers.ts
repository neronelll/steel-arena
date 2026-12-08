import { Camera, Vector2, Vector3 } from 'three';

export class DamageNumbers {
  private items: { x: number; z: number; y: number; t: number; label: string; critical: boolean; style?: 'counter' | 'fire' | 'shadow' }[] = [];
  private anchor = new Vector3();
  add(position: Vector2, amount: number, critical: boolean, height: number, style?: 'counter' | 'fire' | 'shadow') {
    if (amount <= 0) return;
    if (this.items.length >= 44) this.items.shift();
    this.items.push({ x: position.x + (Math.random() - .5) * .46, z: position.y, y: height,
      t: 0, critical, style, label: String(Math.max(1, Math.round(amount))) + (style === 'counter' ? '!' : '') });
  }
  clear() { this.items.length = 0; }
  draw(ctx: CanvasRenderingContext2D, camera: Camera, width: number, height: number, dt: number) {
    ctx.save();
    ctx.textAlign = 'center';
    ctx.lineJoin = 'round';
    for (let i = this.items.length - 1; i >= 0; i--) {
      const n = this.items[i];
      n.t += dt;
      if (n.t >= .84) { this.items.splice(i, 1); continue; }
      this.anchor.set(n.x, n.y + n.t * 1.32, n.z).project(camera);
      const x = (1 + this.anchor.x) * width / 2, y = (1 - this.anchor.y) * height / 2;
      ctx.globalAlpha = Math.min(1, (.84 - n.t) / .31);
      ctx.font = (n.critical || n.style === 'counter') ? '900 26px system-ui' : '850 18px system-ui';
      ctx.lineWidth = n.critical ? 4 : 3;
      ctx.strokeStyle = '#171a24';
      ctx.fillStyle = n.style === 'counter' ? '#ff802f' : n.style === 'shadow' ? '#dfabff' : n.style === 'fire' ? '#ffc06e' : n.critical ? '#ffdb69' : '#fff';
      ctx.strokeText(n.label, x, y);
      ctx.fillText(n.label, x, y);
    }
    ctx.restore();
  }
}
