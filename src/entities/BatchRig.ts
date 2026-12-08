import { BufferGeometry, Group, Mesh, MeshStandardMaterial, StaticDrawUsage } from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';

export function batchRigidParts(parent: Group) {
  const batches = new Map<string, Mesh<BufferGeometry, MeshStandardMaterial>[]>();
  for (const mesh of parent.children) {
    if (!(mesh instanceof Mesh) || !(mesh.material instanceof MeshStandardMaterial) ||
        mesh.userData.animated || mesh.geometry.attributes.position.usage !== StaticDrawUsage || mesh.geometry.userData.shared) continue;
    const geometry: BufferGeometry = mesh.geometry;
    const attributes = Object.keys(geometry.attributes).sort().join('/');
    const key = [mesh.material.uuid, mesh.castShadow, mesh.receiveShadow, mesh.userData.echo,
      !!geometry.index, attributes].join(':');
    if (!batches.has(key)) batches.set(key, []);
    batches.get(key)!.push(mesh);
  }
  for (const parts of batches.values()) {
    if (parts.length < 2) continue;
    const first = parts[0];
    const geometries = parts.map(mesh => {
      mesh.updateMatrix();
      return mesh.geometry.clone().applyMatrix4(mesh.matrix);
    });
    const merged = mergeGeometries(geometries);
    geometries.forEach(g => g.dispose());
    if (!merged) continue;
    const mesh = new Mesh(merged, first.material);
    mesh.castShadow = first.castShadow;
    mesh.receiveShadow = first.receiveShadow;
    mesh.userData.echo = first.userData.echo;
    for (const child of parts) {
      child.removeFromParent();
      child.geometry.dispose();
    }
    parent.add(mesh);
  }
}
