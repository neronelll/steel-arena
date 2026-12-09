# STEEL ARENA — Roblox

This repository holds the Roblox version only. The code is Luau, built with Rojo.

## Stack

- Luau modules under `roblox/src`, split into `shared`, `server` and `client`.
- `roblox/default.project.json` is the Rojo project. Run every command from `roblox/`.
- No web stack in this branch: no Vite, no TypeScript, no Three.js.

## Checks before you commit

```bash
cd roblox
rojo sourcemap default.project.json -o sourcemap.json
luau-lsp analyze --sourcemap=sourcemap.json src
rojo build default.project.json -o SteelArena.rbxlx
```

`sourcemap.json` and `*.rbxlx` are build output and stay out of git.

## Rules

- Keep the grim ninja look: near-black stone, cold moonlight, desaturated cloth and metal, ember-warm lantern light. Ability effects are dark ink with a thin hot core. No blood or gore.
- Server modules own state. The client reads state from remotes and never changes health, damage or currency.
- Wrap DataStore calls in `pcall` so Studio without API access still runs.
- Keep the combat timing phases: wind-up, active, follow-through.
- Mobile buttons must stay readable on a small screen.
- Update `roblox/README.md` when you change controls or features.

## Layout

- `roblox/src/shared/Config.luau` — tuning values (storm, powerups, progression, mutators, attacks).
- `roblox/src/shared/Builds.luau` — five weapon builds.
- `roblox/src/server/Arena.luau` — arena geometry and hazards.
- `roblox/src/server/Combat.luau` — damage, statuses, shields, finishers.
- `roblox/src/server/Bots.luau` — bot behaviour.
- `roblox/src/server/Match.luau` — rounds, mutators, rewards.
- `roblox/src/client/` — camera, HUD, input, effects and UI.
