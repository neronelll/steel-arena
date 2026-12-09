# STEEL ARENA — Roblox

STEEL ARENA is a free-for-all ninja arena fighter. This repository holds the Roblox version (Luau + Rojo).

## Play it

1. Install [Rojo](https://rojo.space) 7.4 or newer.
2. Install [Roblox Studio](https://create.roblox.com/).
3. Run:

```bash
cd roblox
rojo build default.project.json -o SteelArena.rbxlx
```

4. Open `SteelArena.rbxlx` in Studio and press **Play**.

To live-sync instead of building, start `rojo serve` in `roblox/` and connect from the Rojo Studio plugin.

## What is in the box

- Five weapon builds with passives, status effects and backstab bonuses.
- Light, heavy and execution attacks, parry counters and shields.
- A shrinking storm zone, pickups on the arena, round mutators.
- Bots with healing, target focus and finishers.
- Kill feed, scoreboard, spectator mode, sound kit and a cosmetics shop.
- Saved progression (XP, ranks, coins, owned cosmetics) through DataStore.

Full details and controls are in [roblox/README.md](roblox/README.md).

## Layout

```
roblox/
  default.project.json   Rojo project file
  src/shared/            Config, builds, ranks, cosmetics
  src/server/            Arena, combat, bots, match, storm, powerups, progress
  src/client/            Camera, HUD, input, effects, UI, sound
```

## Checks

```bash
cd roblox
rojo sourcemap default.project.json -o sourcemap.json
luau-lsp analyze --sourcemap=sourcemap.json src
rojo build default.project.json -o SteelArena.rbxlx
```

## Web version

The earlier Three.js web version is not part of this branch. Its last commit is kept in the tag `web-version-backup`.

## Credits

Built by the STEEL ARENA team. Original effects, no blood or gore.
