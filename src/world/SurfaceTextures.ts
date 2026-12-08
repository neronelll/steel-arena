import { CanvasTexture, RepeatWrapping, SRGBColorSpace } from 'three';
import { mat } from './Models';

export function seeded(seed: number) {
  return () => (seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0) / 4294967296;
}

function layer(size: number) {
  const canvas = document.createElement('canvas');
  canvas.width = canvas.height = size;
  return { canvas, ctx: canvas.getContext('2d')! };
}

function texture(canvas: HTMLCanvasElement, colored = false, x = 1, y = 1) {
  const map = new CanvasTexture(canvas);
  if (colored) map.colorSpace = SRGBColorSpace;
  map.wrapS = map.wrapT = RepeatWrapping;
  map.repeat.set(x, y);
  map.anisotropy = 4;
  return map;
}

export function slate(x = 1, y = 1) {
  const size = 512;
  const color = layer(size), height = layer(size);
  const random = seeded(93671);
  for (const [ctx, fill] of [[color.ctx, '#0b0e12'], [height.ctx, '#404040']] as const) {
    ctx.fillStyle = fill;
    ctx.fillRect(0, 0, size, size);
  }
  const tone = (n: number, warmth: number) => `rgb(${n + warmth},${n + 1},${n + 3 - warmth})`;
  const step = size / 6;
  for (let row = 0; row < 6; row++) for (let col = -1; col < 6; col++) {
    const left = col * step + (row % 2) * step / 2;
    const top = row * step;
    const n = Math.round(53 + random() * 26);
    const warmth = Math.round(random() * 9) - 3;
    const chip = 3 + random() * 8;
    const points = [[3,chip],[chip,3],[step-8,3],[step-3,9],[step-3,step-chip],
      [step-chip,step-3],[10,step-3],[3,step-12]];
    for (const ox of [left, left + size]) {
      if (ox >= size || ox + step <= 0) continue;
      for (const [ctx, base] of [[color.ctx, tone(n, warmth)], [height.ctx, '#939393']] as const) {
        ctx.save();
        ctx.translate(ox, top);
        ctx.beginPath();
        points.forEach(([px, py], i) => i ? ctx.lineTo(px, py) : ctx.moveTo(px, py));
        ctx.closePath();
        ctx.clip();
        ctx.fillStyle = base;
        ctx.fillRect(0, 0, step, step);
        ctx.lineWidth = 3.3;
        ctx.strokeStyle = ctx === color.ctx ? '#aeb2aa29' : '#777';
        ctx.stroke();
        const gradient = ctx.createLinearGradient(0, 0, step, step);
        gradient.addColorStop(0, '#fff0');
        gradient.addColorStop(1, '#0003');
        ctx.fillStyle = gradient;
        ctx.fillRect(0, 0, step, step);
        const noise = seeded(row * 71 + col + 31);
        for (let i = 0; i < 107; i++) {
          const px = noise() * step, py = noise() * step, r = noise();
          ctx.fillStyle = r > .46 ? '#ffffff15' : '#00000022';
          ctx.fillRect(px, py, 1 + noise() * 7, .7 + noise() * 1.8);
        }
        ctx.lineWidth = 1;
        for (let i = 0; i < 3; i++) {
          const py = noise() * step;
          ctx.beginPath();
          ctx.moveTo(noise() * 25, py);
          ctx.lineTo(step * .34, py + 7);
          ctx.lineTo(step * (.47 + noise() * .28), py + 2);
          ctx.strokeStyle = '#090d1549';
          ctx.stroke();
        }
        ctx.restore();
      }
    }
  }
  const material = mat(0xffffff, .12, .82);
  material.map = texture(color.canvas, true, x, y);
  material.bumpMap = texture(height.canvas, false, x, y);
  material.bumpScale = .028;
  return material;
}

export function timber() {
  const { ctx, canvas } = layer(256);
  const { ctx: bump, canvas: relief } = layer(256);
  const random = seeded(371);
  ctx.fillStyle = '#2c211b';
  ctx.fillRect(0, 0, 256, 256);
  bump.fillStyle = '#999';
  bump.fillRect(0, 0, 256, 256);
  for (let i = 0; i < 340; i++) {
    const x = random() * 256, y = random() * 256, span = random() * 145, depth = random() * 2.2;
    ctx.fillStyle = i % 3 ? '#21191548' : '#bc95785c';
    bump.fillStyle = i % 3 ? '#53535374' : '#ededed5c';
    for (const shift of [0, -256]) {
      ctx.fillRect(x + shift, y, span, depth);
      bump.fillRect(x + shift, y, span, depth);
    }
  }
  const material = mat(0xffffff, .03, .86);
  material.map = texture(canvas, true);
  material.bumpMap = texture(relief);
  material.bumpScale = .021;
  return material;
}
