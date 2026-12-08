import { Mesh, MeshBasicMaterial, PlaneGeometry, RingGeometry, Scene, Vector2 } from 'three';

export class Telegraph {
  private fill = new Mesh(new RingGeometry(.28, 1, 48, 1, -1.19, 2.38),
    new MeshBasicMaterial({ color: 0xfeb448, transparent: true, opacity: .31, depthWrite: false }));
  private edge = new Mesh(new RingGeometry(.965, 1, 48, 1, -1.19, 2.38),
    new MeshBasicMaterial({ color: 0xfff0a8, transparent: true, opacity: .86, depthWrite: false }));
  private band = new Mesh(new PlaneGeometry(1, 1),
    new MeshBasicMaterial({ color: 0xfeb448, transparent: true, opacity: .46, depthWrite: false }));
  private arc = 2.38;

  constructor(scene: Scene) {
    scene.add(this.fill, this.edge, this.band);
    this.band.rotation.order = 'YXZ';
    this.band.renderOrder = 1;
    this.band.visible = false;
    this.fill.rotation.order = this.edge.rotation.order = 'YXZ';
    this.fill.renderOrder = this.edge.renderOrder = 1;
  }

  update(position: Vector2, direction: Vector2, visible: boolean, arc: number, reach: number, width?: number, color = 0xfeb448) {
    if (visible && width === undefined && arc !== this.arc) {
      this.arc = arc;
      this.fill.geometry.dispose();
      this.edge.geometry.dispose();
      this.fill.geometry = new RingGeometry(.28, 1, 48, 1, -arc / 2, arc);
      this.edge.geometry = new RingGeometry(.965, 1, 48, 1, -arc / 2, arc);
    }
    this.fill.visible = this.edge.visible = visible && width === undefined;
    this.band.visible = visible && width !== undefined;
    if (!visible) return;
    const yaw = Math.atan2(direction.x, direction.y);
    if (width !== undefined) {
      this.band.material.color.setHex(color);
      this.band.position.set(position.x + direction.x * reach / 2, .028, position.y + direction.y * reach / 2);
      this.band.rotation.set(-Math.PI / 2, yaw, 0);
      this.band.scale.set(width, reach, 1);
      return;
    }
    this.fill.material.color.setHex(color);
    this.edge.material.color.setHex(color);
    for (const m of [this.fill, this.edge]) {
      m.position.set(position.x, .024, position.y);
      m.rotation.set(-Math.PI / 2, yaw - Math.PI / 2, 0);
      m.scale.set(reach, reach, 1);
    }
  }
}
