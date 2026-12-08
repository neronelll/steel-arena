export type ArmorId = 'light' | 'medium' | 'heavy';
export type ArmorDef = {
  name: string; note: string; defense: number; mobility: number; silhouette: number; color: number; cost: number;
};
export const armors: Record<ArmorId, ArmorDef> = {
  light: { name: 'Лёгкая', note: 'Быстрее, но меньше здоровья', defense: 0.9, mobility: 1.15, silhouette: 0.9, color: 0x3a3a44, cost: 1 },
  medium: { name: 'Средняя', note: 'Сбалансированная защита', defense: 1.0, mobility: 1.0, silhouette: 1.0, color: 0x4a4a55, cost: 2 },
  heavy: { name: 'Тяжёлая', note: 'Больше здоровья, но медленнее', defense: 1.25, mobility: 0.85, silhouette: 1.15, color: 0x5a5a66, cost: 3 },
};
export const armorIds = Object.keys(armors) as ArmorId[];
