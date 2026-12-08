export class ImpactFrame {
  private last = -Infinity;
  private animation?: Animation;
  private readonly reduce = matchMedia('(prefers-reduced-motion: reduce)');
  constructor(private overlay: HTMLElement) {
    const paper = document.createElement('canvas');
    paper.width = paper.height = 512;
    const pen = paper.getContext('2d')!;
    const mark = (i: number) => (Math.sin(i * 42.938) * 12457.34) % 1;
    for (let i = 0; i < 114; i++) {
      const angle = i * Math.PI / 57 + .017 * mark(i + 1);
      const depth = 98 + 94 * Math.abs(mark(i + 31));
      const width = .002 + .019 * Math.abs(mark(i + 71));
      const x = Math.cos(angle), y = Math.sin(angle);
      pen.fillStyle = i % 4 === 0 ? '#f5f4ff' : i % 4 === 2 ? '#0c0b10' : '#c1c5db95';
      pen.beginPath();
      pen.moveTo(256 + x * depth, 256 + y * depth);
      pen.lineTo(256 + Math.cos(angle - width) * 410, 256 + Math.sin(angle - width) * 410);
      pen.lineTo(256 + Math.cos(angle + width) * 410, 256 + Math.sin(angle + width) * 410);
      pen.fill();
    }
    overlay.style.setProperty('--ink-rays', 'url(' + paper.toDataURL() + ')');
  }
  play(tone: 'white' | 'gold' | 'shadow' = 'white') {
    const now = performance.now();
    if (this.reduce.matches || now - this.last < 310) return;
    this.last = now;
    this.overlay.dataset.tone = tone;
    this.animation?.cancel();
    this.animation = this.overlay.animate([{ opacity: .55 }, { opacity: .35, offset: .26 },
      { opacity: .13, offset: .55 }, { opacity: 0 }], 82);
  }
}
