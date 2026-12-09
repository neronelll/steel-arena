# ПЛАН РОБЛОКС-ВЕРСИИ

План на этом шаге: добавить около 3000 строк к Roblox-версии и переписать
`AGENTS.md`. Ниже — что вошло в план, что сделано и что осталось.

## Что сделано

| # | Модуль | Тип | Строк | Задача |
| --- | --- | --- | --- | --- |
| 1 | `shared/Quests.luau` | shared | ~175 | шесть целей, снимок прогресса |
| 2 | `server/Quests.luau` | server | ~130 | прогресс, награды, push в профиль |
| 3 | `client/QuestUI.luau` | client | ~320 | панель заданий с полосами |
| 4 | `server/AntiCheat.luau` | server | ~145 | лимит запросов, защита от телепорта |
| 5 | `server/Weather.luau` | server | ~155 | цикл погоды и рассылка |
| 6 | `client/WeatherFX.luau` | client | ~175 | частицы погоды одним эмиттером |
| 7 | `server/Stats.luau` | server | ~175 | статистика раунда по игрокам |
| 8 | `client/StatsUI.luau` | client | ~240 | итоги раунда с оценкой D–S |
| 9 | `client/Notifications.luau` | client | ~175 | стек уведомлений |
| 10 | `client/Compass.luau` | client | ~220 | маркеры святилища и зоны |
| 11 | `client/Tutorial.luau` | client | ~285 | обучение в первом бою |
| 12 | `server/ArenaEvents.luau` | server | ~235 | случайные события арены |
| 13 | `server/Champions.luau` | server | ~150 | рекорды сессии |
| 14 | `shared/Achievements.luau` | shared | ~120 | восемь достижений |
| 15 | `client/AchievementsUI.luau` | client | ~275 | панель достижений |
| — | `AGENTS.md` | docs | ~185 | полный гайд по репозиторию |
| — | `roblox/README.md` | docs | ~181 | описание новых систем |

Новые файлы: 15 модулей Luau. Правки: `Main.server`, `Main.client`, `Match`,
`Combat`, `Shrine`, `Progress`, `Config`, `Input`, `HelpUI`, `README.md`,
`AGENTS.md`.

## Итог по строкам

- Luau до шага: 9 341 строка, 31 файл.
- Luau после шага: 12 068 строк, 46 файлов (+2 727).
- Документация: +200 строк (`AGENTS.md`, `roblox/README.md`, этот план).
- Всего около 2 930 строк. Плюс правки в существующих модулях.

## Проверки

```bash
cd roblox
rojo sourcemap default.project.json -o sourcemap.json
luau-lsp analyze --definitions=<dump> --sourcemap=sourcemap.json src
rojo build default.project.json -o SteelArena.rbxlx
```

- `luau-lsp analyze`: 0 ошибок типа.
- `rojo build`: собирается, место около 380 КБ.
- В Studio не запускалось: нужен ручной прогон по списку из `AGENTS.md`.

## Что осталось на следующий шаг

1. Прогон в Studio: обучение, панели, погода, события арены.
2. Проверить, что события арены возвращают множители после раунда.
3. Проверить мобильную раскладку панелей заданий и достижений.
4. Добавить звук для новых панелей.
5. Сохранять рекорды сессии в DataStore, если это нужно.
6. Отдельный режим тренировки с манекенами.
