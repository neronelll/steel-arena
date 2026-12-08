import {
  BufferGeometry, CapsuleGeometry, Color, DodecahedronGeometry, Float32BufferAttribute, Group, IcosahedronGeometry, InstancedMesh, Mesh,
  MeshBasicMaterial, MeshStandardMaterial, Object3D, PlaneGeometry, ShaderMaterial, Vector2,
} from 'three';
import { cherryTrees, grassBeds, ponds } from './Layout';
import { box, group, mat, part } from './Models';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { seeded } from './SurfaceTextures';

export class MoonGarden {
  private water: ShaderMaterial;
  private petals;
  private readonly dummy = new Object3D();
  private readonly origins: number[][] = [];
  private time = 0;
  private canopies: { x: number; z: number; ink: MeshStandardMaterial }[] = [];
  constructor(root: Group) {
    const bank = mat(0x262a33, .44, .65);
    const trunk = mat(0x241a1d, .06, .78);
    const crown = mat(0xffffff, .06, .88);
    crown.vertexColors = true;
    const leaf = mat(0x2b3f31, .08, .86);
    const stalk = mat(0x1e332a, .16, .68);
    const rng = seeded(6901);
    this.water = new ShaderMaterial({
      uniforms: { time: { value: 0 } },
      vertexShader: `varying vec2 p;
      void main(){p=uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.);}`,
      fragmentShader: `varying vec2 p; uniform float time;
      void main(){
        float wave = sin(p.x*66.0 + p.y*24.0 + time*1.35) + .80*sin(p.y*70.0 - p.x*29.0 - time*1.14);
        float thread = smoothstep(1.46,1.80,wave);
        float glow = exp(-8.0*length(p-vec2(.65,.39)));
        gl_FragColor=vec4(vec3(.008,.032,.046) + vec3(.03,.13,.20)*(thread*.55+glow*.70),1.);
        #include <colorspace_fragment>
      }`,
    });
    for (const b of ponds) {
      box(root, bank, b.hx * 2 + .15, .23, b.hz * 2 + .15, b.x, .065, b.z).castShadow = false;
      const pool = new Mesh(new PlaneGeometry(b.hx * 2 - .54, b.hz * 2 - .54), this.water);
      pool.rotation.x = -Math.PI / 2;
      pool.position.set(b.x, .185, b.z);
      root.add(pool);
    }
    for (const [x, z] of cherryTrees) {
      const tree = group(root, x, .04, z);
      part(tree, new CapsuleGeometry(.22, 1.77, 3, 7), trunk, 0, 1.06, 0).rotation.z = .13;
      const blossoms: BufferGeometry[] = [];
      for (let i = 0; i < 5; i++) {
        const a = i * Math.PI * .4 + rng() * .23;
        const limb = part(tree, new CapsuleGeometry(.105, .93, 2, 6), trunk, Math.cos(a) * .34, 1.81, Math.sin(a) * .34);
        limb.rotation.set(Math.sin(a) * .7, 0, -Math.cos(a) * .7);
        for (let k = 0; k < 5; k++) {
          const swirl = a + k * 2.4, radius = k ? .31 + rng() * .23 : 0;
          const size = k ? .29 + rng() * .29 : .65 + rng() * .26;
          const form = new IcosahedronGeometry(size, k === 0 ? 1 : 0);
          const vertices = form.attributes.position;
          const shades: number[] = [];
          const deep = new Color(0x37222a), pale = new Color(k % 2 ? 0x6d474d : 0x7a5350);
          for (let n = 0; n < vertices.count; n++) {
            const edge = Math.max(.25, Math.min(1, .61 + vertices.getY(n) / size * .30 + rng() * .19));
            const shade = deep.clone().lerp(pale, edge);
            shades.push(shade.r, shade.g, shade.b);
          }
          form.setAttribute('color', new Float32BufferAttribute(shades, 3));
          form.scale(1.17, .65 + rng() * .17, 1.03);
          form.rotateY(swirl);
          form.translate(Math.cos(a) * .79 + Math.cos(swirl) * radius, 2.60 + rng() * .35 + (k === 3 ? .18 : 0),
            Math.sin(a) * .79 + Math.sin(swirl) * radius);
          blossoms.push(form);
        }
      }
      const canopy = mergeGeometries(blossoms)!;
      blossoms.forEach(g => g.dispose());
      const ink = crown.clone();
      part(tree, canopy, ink, 0, 0, 0).castShadow = false;
      this.canopies.push({ x, z, ink });
    }
    for (const bed of grassBeds) for (let i = 0; i < 6; i++) {
      const x = bed.x + (rng() - .5) * bed.hx * 1.72, z = bed.z + (rng() - .5) * bed.hz * 1.72;
      const h = 1.35 + rng() * 1.13;
      const bamboo = group(root, x, 0, z);
      bamboo.rotation.z = (rng() - .5) * .19;
      box(bamboo, stalk, .067, h, .065, 0, h * .5, 0);
      for (const side of [-1, 1]) {
        box(bamboo, leaf, .61, .045, .18, side * .24, h * (.71 + side * .12), 0).rotation.z = .33 * side;
      }
    }
    this.petals = new InstancedMesh(new DodecahedronGeometry(1, 0), new MeshBasicMaterial({ color: 0xffffff }),
      cherryTrees.length * 6);
    this.petals.frustumCulled = false;
    root.add(this.petals);
    cherryTrees.forEach(([x, z]) => {
      for (let i = 0; i < 6; i++) {
        this.petals.setColorAt(this.origins.length, new Color(i % 2 ? 0x6b4046 : 0x543238));
        this.origins.push([x + (rng() - .5) * 1.7, z + (rng() - .5) * 1.7, rng(), rng()]);
      }
    });
  }

  update(dt: number, focus: Vector2) {
    this.time += dt;
    this.water.uniforms.time.value = this.time;
    const t = this.time;
    for (const { x, z, ink } of this.canopies) {
      const covered = (x - focus.x) ** 2 + (z - focus.y - 1.65) ** 2 < 2.10 ** 2;
      ink.opacity += ((covered ? .36 : 1) - ink.opacity) * Math.min(1, dt * 13);
      const transparent = ink.opacity < .996;
      if (ink.transparent !== transparent) {
        ink.transparent = transparent;
        ink.depthWrite = !transparent;
        ink.needsUpdate = true;
      }
    }
    let count = 0;
    for (let index = 0; index < this.origins.length; index++) {
      const [x, z, phase, speed] = this.origins[index];
      if ((x - focus.x) ** 2 + (z - focus.y) ** 2 > 29 ** 2) continue;
      const age = (phase + t * (.16 + speed * .07)) % 1;
      this.dummy.position.set(x + 2.5 * age + .36 * Math.sin(t * 2 + index), 2.4 * (1 - age) + .08,
        z - .9 * age + Math.sin(age * 5 + index) * .65);
      const size = .035 + speed * .033;
      this.dummy.scale.set(size, size * .29, size * .65);
      this.dummy.rotation.set(t * 1.4 + phase, index, t * 1.8);
      this.dummy.updateMatrix();
      this.petals.setMatrixAt(count++, this.dummy.matrix);
    }
    this.petals.count = count;
    this.petals.instanceMatrix.needsUpdate = true;
  }
}
