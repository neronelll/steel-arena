import {
  BufferAttribute, BufferGeometry, Color, DoubleSide, DynamicDrawUsage, Float32BufferAttribute,
  Group, MathUtils, Mesh, MeshStandardMaterial, Vector2,
} from 'three';
import { mat, part } from '../world/Models';

export function hood(head: Group, cloth: MeshStandardMaterial, accent: MeshStandardMaterial) {
  const rim: number[] = [];
  const on = (u: number, v: number) => {
    const angle = MathUtils.lerp(.44, Math.PI * 2 - .44, u);
    const y = MathUtils.lerp(-.25, .31, v);
    const radius = (.25 + .062 * Math.sin(v * Math.PI)) * Math.sqrt(Math.max(.012, 1 - ((v - .32) / .70) ** 2));
    return [Math.sin(angle) * radius, y, Math.cos(angle) * radius * (1.12 + .12 * v) - .04 + v * .06];
  };
  const slices = 20, rows = 9;
  for (let j = 0; j <= rows; j++) for (let i = 0; i <= slices; i++) rim.push(...on(i / slices, j / rows));
  const indices: number[] = [];
  for (let j = 0; j < rows; j++) for (let i = 0; i < slices; i++) {
    const a = i + j * (slices + 1), b = a + slices + 1;
    indices.push(a, a + 1, b, b, a + 1, b + 1);
  }
  const geo = new BufferGeometry();
  geo.setAttribute('position', new Float32BufferAttribute(rim, 3));
  geo.setIndex(indices); geo.computeVertexNormals();
  cloth.side = DoubleSide;
  part(head, geo, cloth, 0, 0, 0).userData.echo = true;

  const piping = new BufferGeometry();
  const edge: number[] = [];
  for (const u of [0, 1]) for (let j = 0; j < rows; j++) {
    const [x, y, z] = on(u, j / rows), [a, b, c] = on(u, (j + 1) / rows);
    const sign = u === 0 ? 1 : -1;
    edge.push(x, y, z + .01, a, b, c + .01, x + .036 * sign, y, z,
      x + .036 * sign, y, z, a, b, c + .01, a + .036 * sign, b, c);
  }
  piping.setAttribute('position', new Float32BufferAttribute(edge, 3)); piping.computeVertexNormals();
  accent.side = DoubleSide;
  part(head, piping, accent, 0, 0, 0);
}

type Panel = {
  mesh: Mesh; data: BufferAttribute; angle: number; sweep: number; length: number; scarf: boolean;
};

export class AssassinCloth {
  private panels: Panel[] = [];
  private air = new Vector2();
  private momentum = new Vector2();
  private yaw = 0;
  private swing = 0;
  private time = 0;
  private frame = 0;

  constructor(waist: Group, collar: Group, color: number, base: number, long: boolean) {
    const ink = mat(base, .11, .83);
    const lining = new Color(base).lerp(new Color(color), .60);
    ink.vertexColors = true; ink.color.setHex(0xffffff); ink.side = DoubleSide;
    for (const angle of [-1.17, 1.17, Math.PI - .57, Math.PI + .57]) {
      this.panel(waist, ink, angle, .43, long ? .89 : .75, new Color(base), lining, false);
    }
    for (const side of [-1, 1]) this.panel(collar, ink, Math.PI + side * .17, .19, long ? 1.27 : .98,
      new Color(color).multiplyScalar(.69), new Color(color), true);
    this.update(1 / 60, new Vector2(), 0, false, 0, 0);
  }

  private panel(parent: Group, material: MeshStandardMaterial, angle: number, sweep: number, length: number,
    body: Color, hem: Color, scarf: boolean) {
    const geo = new BufferGeometry();
    const data = new BufferAttribute(new Float32Array(7 * 5 * 3), 3).setUsage(DynamicDrawUsage);
    geo.setAttribute('position', data);
    const shade: number[] = [], index: number[] = [];
    for (let row = 0; row <= 6; row++) for (let col = 0; col <= 4; col++) {
      const color = (row >= 5 || col === 0 || col === 4 ? hem : body).clone().multiplyScalar(.72 + .28 * Math.sin(col * .84 + .15));
      shade.push(color.r, color.g, color.b);
      if (row && col) {
        const a = row * 5 + col;
        index.push(a, a - 1, a - 5, a - 5, a - 1, a - 6);
      }
    }
    geo.setIndex(index);
    geo.setAttribute('color', new Float32BufferAttribute(shade, 3));
    const mesh = new Mesh(geo, material);
    mesh.frustumCulled = false;
    mesh.castShadow = !scarf;
    mesh.userData.echo = !scarf && angle > 2;
    parent.add(mesh);
    this.panels.push({ mesh, data, angle, sweep, length, scarf });
  }

  update(dt: number, velocity: Vector2, yaw: number, attacking: boolean, height: number, dash: number) {
    this.time += dt;
    if (dt === 0 || (++this.frame % 2 !== 1)) return;
    const time = Math.min(dt * 2, .055);
    const s = Math.sin(yaw), c = Math.cos(yaw);
    const flowX = -(velocity.x * c - velocity.y * s) * .073;
    const flowZ = -(velocity.x * s + velocity.y * c) * .074 - (dash > 0 ? .50 : 0);
    this.momentum.x += (flowX - this.air.x) * time * 54;
    this.momentum.y += (flowZ - this.air.y) * time * 54;
    this.momentum.multiplyScalar(Math.exp(-9 * time));
    this.air.addScaledVector(this.momentum, time).clampLength(0, .90);
    const turn = Math.atan2(Math.sin(yaw - this.yaw), Math.cos(yaw - this.yaw));
    this.yaw = yaw;
    this.swing = MathUtils.damp(this.swing, MathUtils.clamp(turn * 2.4, -.72, .72), 10, time);
    for (const p of this.panels) {
      const billow = this.air.length() + Number(attacking) * .18;
      for (let row = 0; row <= 6; row++) for (let col = 0; col <= 4; col++) {
        const t = row / 6, cross = col / 2 - 1;
        const bend = t * t, wave = Math.sin(this.time * 12 - t * 5 + p.angle * 1.7);
        const angle = p.angle + cross * p.sweep * (p.scarf ? 1 - t * .47 : 1 + t * .13) + this.swing * bend;
        const radius = p.scarf ? .18 + p.length * t * (.44 + .40 * billow) : .286 + .19 * t + .052 * Math.cos(cross * 5) * t;
        const x = Math.sin(angle) * radius + this.air.x * bend * (p.scarf ? .95 : .49) + wave * .07 * bend;
        const z = Math.cos(angle) * radius + this.air.y * bend * (p.scarf ? .76 : .38);
        const y = p.scarf ? -p.length * t * (.55 - .38 * billow) : -p.length * t * (.83 - .25 * billow);
        p.data.setXYZ(row * 5 + col, x, y + bend * (wave * .065 + height * .11) - Math.abs(cross) * .037 * t, z);
      }
      p.data.needsUpdate = true;
      p.mesh.geometry.computeVertexNormals();
    }
  }
}
