import { BoxGeometry, BufferGeometry, Group, Mesh, MeshStandardMaterial, Object3D } from 'three';

export const mat = (color: number, metalness = 0, roughness = .78) =>
  new MeshStandardMaterial({ color, metalness, roughness });

export function part(parent: Object3D, geometry: BufferGeometry,
  material: MeshStandardMaterial, x: number, y: number, z: number) {
  const mesh = new Mesh(geometry, material);
  mesh.position.set(x, y, z);
  mesh.castShadow = true;
  mesh.receiveShadow = true;
  parent.add(mesh);
  return mesh;
}
export function box(parent: Object3D, material: MeshStandardMaterial,
  w: number, h: number, d: number, x = 0, y = 0, z = 0) {
  return part(parent, new BoxGeometry(w, h, d), material, x, y, z);
}
export function group(parent: Object3D, x = 0, y = 0, z = 0) {
  const root = new Group();
  root.position.set(x, y, z);
  parent.add(root);
  return root;
}
