import { AdditiveBlending, Color, DoubleSide, Mesh, PlaneGeometry, Scene, ShaderMaterial, Vector2 } from 'three';

type Motif = 'rift' | 'blade' | 'seal' | 'burst' | 'wake';
const styles: Record<Motif, number> = { rift: 0, blade: 1, seal: 2, burst: 3, wake: 4 };
const vertexShader = `varying vec2 p;
void main(){p=uv*2.-1.;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}`;
const fragmentShader = `
varying vec2 p;
uniform float time;
uniform float style;
uniform vec3 violet;
float band(float x,float w){return 1.-smoothstep(w,w*2.7,abs(x));}
void main() {
  float r=length(p), a=atan(p.y,p.x), v=0.;
  float fade=1.-smoothstep(.20,1.,time);
  if(style<.5){
    float open=sin(3.14159*max(.001,time));
    v=band(p.x-.11*sin(p.y*8.+time*14.),.025+.13*open)*(1.-smoothstep(.24,1.,abs(p.y)));
    v+=.38*band(r-.28-time*.51,.033)*pow(abs(cos(a*5.+time*3.)),5.);
  }else if(style<1.5){
    float w=(1.-pow(abs(p.x),2.))*sin(.3+time*2.7);
    float arc=p.y-(p.x*p.x*.54-.20);
    v=(.96*band(arc,.025+.082*w)+.53*band(arc-.16,.030)+.29*band(arc+.23,.025))*(1.-smoothstep(.58,1.,abs(p.x)));
  }else if(style<2.5){
    v=.8*band(r-(.82-.13*time),.018)+.7*band(r-.59,.015)*pow(abs(cos(a*6.-time*2.)),4.);
    v+=.35*band(max(abs(p.x)+abs(p.y),r*1.25)-.51,.018);
    fade=.68+.32*sin(time*15.);
  }else if(style<3.5){
    float wave=.16+.72*sqrt(time);
    float cuts=pow(abs(cos(a*7.+r*.85+time)),14.)*(1.-smoothstep(.12,1.,r));
    v=.9*band(r-wave,.026)+.64*band(r-wave*.68,.019)+cuts;
  }else{
    float mask=1.-smoothstep(.38,1.,abs(p.x));
    v=mask*(.72*band(p.y,.056)+.46*band(abs(p.y)-(.10+.25*abs(p.x)),.049));
  }
  float core=smoothstep(.57,1.1,v);
  gl_FragColor=vec4(mix(violet*.62,vec3(.92,.80,1.),core),clamp(v,0.,1.)*fade*.70);
  #include <colorspace_fragment>
}`;
export class ShadowFX {
  private cursor = 0;
  private items;
  constructor(scene: Scene) {
    const geometry = new PlaneGeometry(2, 2);
    this.items = Array.from({ length: 44 }, () => {
      const material = new ShaderMaterial({ vertexShader, fragmentShader, transparent: true, depthWrite: false,
        blending: AdditiveBlending, side: DoubleSide,
        uniforms: { time: { value: 0 }, style: { value: 0 }, violet: { value: new Color(0x7a2bc4) } } });
      const mesh = new Mesh(geometry, material);
      mesh.visible = false; mesh.renderOrder = 3;
      scene.add(mesh);
      return { mesh, age: 0, duration: 1, track: undefined as Vector2 | undefined };
    });
  }
  spawn(motif: Motif, p: Vector2, angle: number, scale: number, life: number, y = .11, track?: Vector2) {
    const e = this.items[this.cursor++ % this.items.length];
    e.age = 0; e.duration = life; e.track = track;
    const m = e.mesh;
    m.position.set(p.x, y, p.y);
    m.rotation.set(-Math.PI / 2 + (motif === 'rift' ? .64 : motif === 'blade' ? .12 * Math.sin(angle) : 0), 0, angle);
    m.scale.set(scale, scale * (motif === 'wake' ? .41 : motif === 'rift' ? 1.23 : 1), 1);
    m.material.uniforms.style.value = styles[motif];
    m.material.uniforms.time.value = 0;
    m.visible = true;
    return m;
  }
  update(dt: number) {
    for (const e of this.items) {
      if (!e.mesh.visible) continue;
      e.age += dt;
      if (e.track) { e.mesh.position.x = e.track.x; e.mesh.position.z = e.track.y; }
      e.mesh.material.uniforms.time.value = e.age / e.duration;
      if (e.age >= e.duration) e.mesh.visible = false;
    }
  }
  clear() { for (const e of this.items) e.mesh.visible = false; }
}
