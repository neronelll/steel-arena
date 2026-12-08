import { AdditiveBlending, BufferAttribute, BufferGeometry, DoubleSide, DynamicDrawUsage, Color, Mesh, Scene, ShaderMaterial, Vector3 } from 'three';

export class WeaponTrail {
  private readonly max = 14;
  private points = Array.from({ length: this.max }, () => ({ a: new Vector3(), b: new Vector3(), age: Infinity }));
  private positions = new Float32Array(this.max * 6);
  private fades = new Float32Array(this.max * 2);
  private head = 0;
  private count = 0;
  readonly edgeTint = new Color();
  private geometry = new BufferGeometry();

  constructor(scene: Scene, warm = false) {
    this.geometry.setAttribute('position', new BufferAttribute(this.positions, 3).setUsage(DynamicDrawUsage));
    this.geometry.setAttribute('fade', new BufferAttribute(this.fades, 1).setUsage(DynamicDrawUsage));
    const indices = [];
    for (let i = 0; i < this.max - 1; i++) {
      const j = i * 2;
      indices.push(j, j + 1, j + 2, j + 1, j + 3, j + 2);
    }
    this.geometry.setIndex(indices);
    const mesh = new Mesh(this.geometry, new ShaderMaterial({
      transparent: true, depthWrite: false, side: DoubleSide, blending: AdditiveBlending,
      uniforms: { edgeColor: { value: this.edgeTint.setHex(warm ? 0xc9741f : 0x2f7fa8) } },
      vertexShader: `
        attribute float fade;
        varying float opacity;
        varying float sideOfBlade;
        void main() {
          opacity = abs(fade);
          sideOfBlade = fade < 0.0 ? 0.0 : 1.0;
          gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
        }`,
      fragmentShader: `
        varying float opacity;
        varying float sideOfBlade;
        uniform vec3 edgeColor;
        void main() {
          float core = smoothstep(.40,.58,sideOfBlade) * (1.0-smoothstep(.71,.81,sideOfBlade));
          float edge = smoothstep(.02,.23,sideOfBlade) * (1.0-smoothstep(.91,1.0,sideOfBlade));
          gl_FragColor = vec4(mix(edgeColor*.80,vec3(.96,.97,.92),core),opacity*edge*(.36 + core*.46));
          #include <colorspace_fragment>
        }
      `,
    }));
    mesh.frustumCulled = false;
    mesh.renderOrder = 2;
    scene.add(mesh);
    this.geometry.setDrawRange(0, 0);
  }
  clear() {
    this.count = 0;
    this.geometry.setDrawRange(0, 0);
  }
  sample(base: Vector3, tip: Vector3) {
    if (this.count > 0 && this.points[(this.head + this.max - 1) % this.max].age > .025) this.count = 0;
    const point = this.points[this.head];
    point.a.copy(base).lerp(tip, -.16);
    point.b.copy(tip).lerp(base, -.22);
    point.b.y += .18;
    point.age = 0;
    this.head = (this.head + 1) % this.max;
    this.count = Math.min(this.count + 1, this.max);
  }
  update(dt: number) {
    if (!this.count) return;
    if (this.points[(this.head + this.max - 1) % this.max].age >= .17) { this.clear(); return; }
    for (let i = 0; i < this.count; i++) {
      const p = this.points[(this.head - this.count + i + this.max) % this.max];
      p.age += dt;
      p.a.toArray(this.positions, i * 6);
      p.b.toArray(this.positions, i * 6 + 3);
      const alpha = Math.max(0, 1 - p.age / .17) * Math.min(1, i / 3);
      this.fades[2 * i] = -Math.max(.00001, alpha * .90);
      this.fades[2 * i + 1] = alpha * .89;
    }
    this.geometry.setDrawRange(0, Math.max(0, this.count - 1) * 6);
    this.geometry.attributes.position.needsUpdate = true;
    this.geometry.attributes.fade.needsUpdate = true;
  }
}
