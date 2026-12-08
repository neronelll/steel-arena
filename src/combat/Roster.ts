const full = Math.PI * 2;
type Aim = { reach: number; arc: number; width?: number };
type Build = {
  name: string; role: string; skill: string; short: string; super: string; color: number;
  hp: number; speed: number; weapon: readonly [number, number, number];
  attack: Aim; technique: Aim; ultimate: Aim; cooldown: number; spacing: number; dash: number;
};
export const builds = {
  shadow: { name: 'Тень', role: 'Удар ногой · крит со спины', skill: 'Двойной кунай', short: 'КУНАИ', super: 'Шквал из тени',
    color: 0xb46afa, hp: 100, speed: 7.65, weapon: [.98, 1.09, -.17],
    attack: { reach: 1.59, arc: 1.16 }, technique: { reach: 8.15, arc: .36, width: 2.45 }, ultimate: { reach: 7.8, arc: 1.21 }, cooldown: 5.2, spacing: 1.2, dash: 22 },
  crescent: { name: 'Полумесяц', role: 'Быстрые взмахи · бой в толпе', skill: 'Режущий вихрь', short: 'ВИХРЬ', super: 'Три луны',
    color: 0x54b8ff, hp: 114, speed: 7.02, weapon: [1.19, 1.87, .31],
    attack: { reach: 2.02, arc: 2.22 }, technique: { reach: 3.8, arc: 2.05 }, ultimate: { reach: 3.2, arc: full }, cooldown: 5.6, spacing: 1.7, dash: 22 },
  jade: { name: 'Нефрит', role: 'Метательные клинки · бой на дистанции', skill: 'Возвратный веер', short: 'ВЕЕР', super: 'Нефритовый разлом',
    color: 0x4fe9b0, hp: 93, speed: 7.15, weapon: [.68, .87, .01],
    attack: { reach: 9.5, arc: .18, width: .56 }, technique: { reach: 9.05, arc: .46, width: 3.3 }, ultimate: { reach: 26, arc: .12, width: .92 }, cooldown: 5, spacing: 6, dash: 22 },
  ember: { name: 'Пепел', role: 'Тяжёлые клинки · сбивание стойки', skill: 'Падающий клинок', short: 'ОБВАЛ', super: 'Столп пепла',
    color: 0xff9a47, hp: 134, speed: 6.55, weapon: [1.95, 1.38, .09],
    attack: { reach: 1.95, arc: 1.74 }, technique: { reach: 3.2, arc: 1.75 }, ultimate: { reach: 6.35, arc: 1.07 }, cooldown: 6.2, spacing: 1.65, dash: 20 },
  specter: { name: 'Мираж', role: 'Молниеносные выпады · длинные разрезы', skill: 'Фантомный шаг', short: 'МИРАЖ', super: 'Перекрёстный разрез',
    color: 0xadc2ff, hp: 104, speed: 7.42, weapon: [.57, 1.84, -.025],
    attack: { reach: 2.28, arc: .57 }, technique: { reach: 4.56, arc: .44, width: 1.4 }, ultimate: { reach: 7.0, arc: 1.36 }, cooldown: 5.8, spacing: 1.95, dash: 24 },
} as const satisfies Record<string, Build>;

export type BuildId = keyof typeof builds;
export const buildIds = Object.keys(builds) as BuildId[];
