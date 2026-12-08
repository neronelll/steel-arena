import { Color, DirectionalLight, Fog, HemisphereLight, Mesh, MeshBasicMaterial, PlaneGeometry, PMREMGenerator, Scene, Vector2, WebGLRenderer } from 'three';

export function lightArena(scene: Scene, renderer: WebGLRenderer) {
  scene.background = new Color(0x101921);
  scene.fog = new Fog(0x101921, 24, 62);
  scene.add(new HemisphereLight(0x9caec0, 0x353137, 1.28));
  const moon = new DirectionalLight(0xbacfe4, 2.10);
  moon.position.set(-11, 23, 8);
  moon.castShadow = true;
  moon.shadow.mapSize.set(1024, 1024);
  moon.shadow.camera.left = moon.shadow.camera.bottom = -16;
  moon.shadow.camera.right = moon.shadow.camera.top = 16;
  moon.shadow.camera.far = 85;
  moon.shadow.normalBias = .032;
  moon.shadow.bias = -.00022;
  moon.shadow.radius = 3;
  scene.add(moon, moon.target);

  const environment = new Scene();
  environment.background = new Color(0x2a313a);
  const panel = new PlaneGeometry(1, 1);
  for (const [x, y, z, tint, width, height] of [
    [-4, 7, 4, 0x8fa6c9, 8, 3], [4, 2, 1, 0x8a5a3e, 2, 4], [2, 5, -4, 0x64798f, 6, 3],
  ]) {
    const softbox = new Mesh(panel, new MeshBasicMaterial({ color: new Color(tint).multiplyScalar(1.7) }));
    softbox.position.set(x, y, z); softbox.scale.set(width, height, 1); softbox.lookAt(0, 0, 0);
    environment.add(softbox);
  }
  const generator = new PMREMGenerator(renderer);
  scene.environment = generator.fromScene(environment, .08, .1, 25).texture;
  scene.environmentIntensity = .32;
  generator.dispose();
  panel.dispose();
  for (const child of environment.children) if (child instanceof Mesh) child.material.dispose();

  return (focus: Vector2) => {
    const step = .75;
    const x = Math.round(focus.x / step) * step, z = Math.round(focus.y / step) * step;
    moon.position.set(x - 11, 23, z + 8);
    moon.target.position.set(x, 0, z);
  };
}
