import {
  Mesh, PlaneGeometry, type Group, type MeshStandardMaterial,
} from 'three';
import { HALF_X, HALF_Z, bridges, channelCenters, channelHalfWidth, channels } from './Layout';
import { box, mat } from './Models';
import { seeded, slate } from './SurfaceTextures';

export function buildTerrain(root: Group) {
  const paving = slate();
  const westPaving = paving.clone();
  westPaving.color.setHex(0xb9ae9d);
  const eastPaving = paving.clone();
  eastPaving.color.setHex(0x9cadb4);
  const deckStones = [0x55585a, 0x434b54, 0x5d6060, 0x676863].map(color => mat(color, .1, .77));
  const random = seeded(7727);
  const outside = mat(0x262d33, .05, .91);
  const channelStone = mat(0x414e56, .12, .7);
  const bridgeInlay = mat(0x8c7253, .31, .62);
  const water = mat(0x1d414d, .17, .29);
  const flow = { value: 0 };
  water.onBeforeCompile = shader => {
    shader.uniforms.flow = flow;
    shader.vertexShader = 'varying vec2 worldWater;\n' + shader.vertexShader.replace(
      '#include <begin_vertex>',
      '#include <begin_vertex>\nworldWater = (modelMatrix * vec4(position, 1.0)).xz;',
    );
    shader.fragmentShader = 'uniform float flow;\nvarying vec2 worldWater;\n' + shader.fragmentShader.replace(
      '#include <color_fragment>',
      `#include <color_fragment>
      float bend = sin(worldWater.x * 3.21 + worldWater.y * .83 + flow * .31);
      float stream = sin(worldWater.y * 5.2 + bend * 1.8 - flow * 1.9);
      float crosswave = sin(worldWater.x * 6.3 + worldWater.y * 1.7 + bend + flow * .9);
      float high = smoothstep(.64, 1.0, stream * .79 + crosswave * .21);
      diffuseColor.rgb *= .82 + .13 * stream + .10 * crosswave;
      diffuseColor.rgb += vec3(.026, .057, .065) * high;`,
    );
  };

  plane(root, outside, 0, 0, 310, 280, -.94);
  // Cut the ground into strips so water can sit below the walkable surface.
  let edge = -HALF_X - 1.52;
  for (const x of channelCenters) {
    const next = x - channelHalfWidth;
    pavedRect(root, x < 0 ? westPaving : paving, edge, next, -HALF_Z - 1.52, HALF_Z + 1.52);
    edge = x + channelHalfWidth;
    const sections = channels.filter(section => section.x === x);
    const first = sections[0], last = sections[sections.length - 1];
    pavedRect(root, paving, next, edge, -HALF_Z - 1.52, first.z - first.hz);
    pavedRect(root, paving, next, edge, last.z + last.hz, HALF_Z + 1.52);
  }
  pavedRect(root, eastPaving, edge, HALF_X + 1.52, -HALF_Z - 1.52, HALF_Z + 1.52);

  for (const channel of channels) {
    plane(root, water, channel.x, channel.z, channel.hx * 2, channel.hz * 2, -.55);
    for (const side of [-1, 1]) {
      const bank = channel.x + side * (channel.hx - .23);
      box(root, channelStone, .46, .71, channel.hz * 2, bank, -.33, channel.z);
      box(root, channelStone, channel.hx * 2 - .92, .71, .22, channel.x, -.33, channel.z + side * (channel.hz - .11));
      const count = Math.floor(channel.hz * 2 / 1.45);
      for (let i = 0; i < count; i++) {
        const z = channel.z + ((i + .5) / count - .5) * channel.hz * 2;
        box(root, outside, .48, .078, .041, bank, .034, z).castShadow = false;
      }
    }
  }

  for (const bridge of bridges) {
    pavedRect(root, paving, bridge.x - channelHalfWidth, bridge.x + channelHalfWidth,
      bridge.z - bridge.hz, bridge.z + bridge.hz);
    const count = Math.floor(bridge.hz * 2 / .48);
    const gap = (bridge.hz * 2 - .46) / count;
    for (let i = 0; i < count; i++) {
      const z = bridge.z - bridge.hz + .23 + (i + .5) * gap;
      const stone = deckStones[Math.floor(random() * deckStones.length)];
      box(root, stone, channelHalfWidth * 2, .14, gap - .032, bridge.x, -.057, z).castShadow = false;
    }
    for (const side of [-1, 1]) {
      const z = bridge.z + side * (bridge.hz - .28);
      box(root, channelStone, bridge.hx * 2, .22, .58, bridge.x, -.105, z).castShadow = false;
      box(root, bridgeInlay, bridge.hx * 2, .012, .075, bridge.x, .011, z).castShadow = false;
    }
  }

  for (const x of [-5.2, 5.2]) {
    for (const [z, length] of [[-25, 16], [0, 18], [28, 17]]) {
      box(root, bridgeInlay, .065, .007, length, x, .009, z).castShadow = false;
    }
  }

  return (dt: number) => { flow.value += dt; };
}

function pavedRect(root: Group, material: MeshStandardMaterial, left: number, right: number, north: number, south: number) {
  const tileRepeat = 7.8;
  const mesh = plane(root, material, (left + right) / 2, (north + south) / 2, right - left, south - north, 0);
  const uv = mesh.geometry.attributes.uv;
  for (let i = 0; i < uv.count; i++) {
    uv.setXY(i, (left + (right - left) * uv.getX(i)) / tileRepeat,
      -(south - (south - north) * uv.getY(i)) / tileRepeat);
  }
}

function plane(root: Group, material: MeshStandardMaterial, x: number, z: number, width: number, depth: number, y: number) {
  const mesh = new Mesh(new PlaneGeometry(width, depth), material);
  mesh.rotation.x = -Math.PI / 2;
  mesh.position.set(x, y, z);
  mesh.receiveShadow = true;
  root.add(mesh);
  return mesh;
}
