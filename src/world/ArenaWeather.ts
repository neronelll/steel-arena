import {
  AdditiveBlending, BufferGeometry, Float32BufferAttribute, LineSegments,
  ShaderMaterial, Vector2, type Scene,
} from 'three';
import { seeded } from './SurfaceTextures';

export class ArenaWeather {
  private readonly uniforms = {
    time: { value: 0 },
    focus: { value: new Vector2() },
    storm: { value: 0 },
  };

  constructor(scene: Scene) {
    const reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;
    const random = seeded(268199);
    const points: number[] = [];
    const tails: number[] = [];
    for (let i = 0; i < (reduced ? 95 : 330); i++) {
      const x = random() * 38, z = random() * 34, phase = random() * 10;
      points.push(x, phase, z, x, phase, z);
      tails.push(0, 1);
    }
    const geometry = new BufferGeometry();
    geometry.setAttribute('position', new Float32BufferAttribute(points, 3));
    geometry.setAttribute('tail', new Float32BufferAttribute(tails, 1));
    const rain = new LineSegments(geometry, new ShaderMaterial({
      uniforms: this.uniforms,
      transparent: true,
      blending: AdditiveBlending,
      depthWrite: false,
      vertexShader: `
        uniform float time;
        uniform vec2 focus;
        uniform float storm;
        attribute float tail;
        varying float light;
        void main() {
          float speed = 5.0 + mod(position.y, 3.0);
          float height = mod(position.y - time * speed, 10.0);
          vec2 offset = mod(position.xz - focus - vec2(time * 1.65, 0.0), vec2(38.0, 34.0)) - vec2(19.0, 17.0);
          light = (1.0 - smoothstep(13.0, 16.8, length(offset))) * smoothstep(0.1, 0.4, height)
            * (1.0 - smoothstep(9.0, 10.0, height)) * (0.25 + 0.75 * tail);
          vec2 at = focus + offset + vec2(tail * (0.10 + storm * 0.12), 0.02 * tail);
          gl_Position = projectionMatrix * viewMatrix * vec4(at.x, height + tail * (0.33 + storm * 0.25), at.y, 1.0);
        }`,
      fragmentShader: `
        uniform float storm;
        varying float light;
        void main() {
          gl_FragColor = vec4(0.38, 0.58, 0.70, light * (0.11 + 0.25 * storm));
        }`,
    }));
    rain.frustumCulled = false;
    scene.add(rain);
  }

  update(dt: number, focus: Vector2, storm: number) {
    this.uniforms.time.value += dt;
    this.uniforms.focus.value.copy(focus);
    this.uniforms.storm.value = storm;
  }
}
