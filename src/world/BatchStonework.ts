import { BufferGeometry, Group, InstancedMesh, Mesh, MeshStandardMaterial, Vector3, type Material } from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';

export function batchStonework(arena: Group, cellSize = Infinity) {
  arena.updateMatrixWorld(true);
  const batches = new Map<string, { material: Material; meshes: Mesh[]; cast: boolean; receive: boolean }>();
  const position = new Vector3();
  arena.traverse(object => {
    if (!(object instanceof Mesh) || object instanceof InstancedMesh || !(object.material instanceof MeshStandardMaterial)) return;
    position.setFromMatrixPosition(object.matrixWorld);
    const x = Math.floor(position.x / cellSize), z = Math.floor(position.z / cellSize);
    const key = x + '/' + z + '/' + Number(object.geometry.index !== null) + '/' + object.material.uuid + '/' + Number(object.castShadow) + '/' + Number(object.receiveShadow);
    const batch = batches.get(key) ?? { material: object.material, meshes: [], cast: object.castShadow, receive: object.receiveShadow };
    batch.meshes.push(object);
    batches.set(key, batch);
  });
  for (const { material, meshes, cast, receive } of batches.values()) {
    if (meshes.length < 2) continue;
    const geometry: BufferGeometry[] = meshes.map(mesh => mesh.geometry.clone().applyMatrix4(mesh.matrixWorld));
    const merged = mergeGeometries(geometry);
    geometry.forEach(g => g.dispose());
    if (!merged) continue;
    for (const mesh of meshes) { mesh.removeFromParent(); mesh.geometry.dispose(); }
    const mesh = new Mesh(merged, material);
    mesh.castShadow = cast;
    mesh.receiveShadow = receive;
    arena.add(mesh);
  }
}
