# STEEL ARENA — Roblox port

A complete Roblox (Rojo + Luau) port of STEEL ARENA: an eight-fighter solo
ninja arena with five weapon builds, procedural VFX, a shrinking storm zone,
field pickups, round mutators, persistent progression and a cosmetic shop.

The project is in this folder only. The web build stays in `src/` at the
repository root and is not touched by this port.

## Open the game

1. Install [Rojo 7](https://rojo.space/) and Roblox Studio.
2. In this folder run:
   ```
   rojo serve
   ```
3. In Roblox Studio, open the **Rojo** plugin, connect to `localhost:34872`
   and sync.
4. Press **Play**. The arena, seven bots and the HUD start automatically.

To make a place file without Studio:

```
rojo build -o SteelArena.rbxlx
```

Then open `SteelArena.rbxlx` in Studio.

## What is in the game

- **Arena** — 112 × 92 dark stone courtyard: two-tier pagoda over the central
  temple, stairs, pillars, four torii gates, district walls you can jump, stone
  lanterns, braziers, ash-dark trees, bamboo, crates, powder barrels, two raised
  terraces with stairs, wall banners and a glowing temple sigil. Night lighting
  with fog, bloom, atmosphere and slow falling ash.
- **Five builds** — shadow, crescent, jade, ember and specter. Each has its own
  range, arc, weapon model, technique, ultimate, status effect and backstab
  bonus. Pick armor (light, medium, heavy) and a passive talent.
- **Combat depth** — auto-target (no aiming), wind-up / active / follow-through
  swings, stamina, dash parry with a perfect-dodge counter window, posture and
  stagger, combo scaling, heavy guard-breaking strikes, executions on staggered
  or low-health enemies and build statuses (burn, slow, mark).
- **Storm zone** — after 92 seconds the safe zone closes on the temple. Fighters
  outside take damage every tick. The HUD shows radius and damage.
- **Field pickups** — health, stamina, ultimate charge, haste and shields spawn
  on six pads. Bots pick them up too.
- **Round mutators** — quiet night, blood moon, dead fog, arena fire and hunt.
  Each round changes damage, bot aggression, fog or flame vent rate.
- **Bots** — seven fighters with pathfinding, spacing, strafing, dodges, parries,
  heavy attacks, executions, target focus, pickup hunting and retreat rules.
  Difficulty changes reaction time, dodge chance and technique use.
- **Progression** — XP, levels and rank titles saved in DataStore. Each match
  gives XP and coins from kills, place and victory. If DataStore is off (Studio
  without API access), progress stays for the session.
- **Cosmetic shop** — six blade trails, four kill effects and four victory
  poses. Buy with coins and equip from the lobby (`B`).
- **VFX** — build-colored blade trails and cosmetic trail colors, slash
  crescents, kunai, rings, jade beam, ember pillar, dash afterimages, hit sparks,
  shield hits, burn/slow/mark motes, damage numbers, executions, screen flash
  and camera shake.
- **HUD** — health, stamina, ultimate charge, cooldowns, heavy strike, execution
  prompt, combo meter, status effects, kills, place, timer, leader, storm line,
  radar, target bracket, kill feed, streak banners, full scoreboard, death
  screen with killer name, respawn countdown, spectate camera and result screen
  with XP and coin reward.
- **Touch and gamepad** — on-screen action buttons, console face buttons, Tab
  scoreboard on desktop, B shop, V spectate cycle.

## Controls

| Action | Keyboard | Gamepad | Touch |
| --- | --- | --- | --- |
| Move | WASD / arrows | left stick | thumbstick |
| Attack (auto-target) | left mouse | X | УДАР |
| Heavy strike | R | L1 | ТЯЖ |
| Execute | X | — | КАЗНЬ |
| Technique | Q | R1 | ПРИЁМ |
| Ultimate | E | Y | УЛЬТА |
| Dash / parry | Space | B | РЫВОК |
| Jump | F | A | ПРЫЖОК |
| Scoreboard | Tab | — | ТАБЛО |
| Cosmetic shop | B | — | МАГАЗИН (лобби) |
| Spectate next | V | — | — |

## Code map

```
src/shared/       Config, Builds, TargetUtil, Ranks, Cosmetics
src/server/       Main, Arena, CharacterFactory, Characters, Combat,
                  Bots, Match, Powerups, Storm, Progress
src/client/       Main, CameraRig, Animator, Effects, Hud, LoadoutUI,
                  Input, KillFeed, Scoreboard, ShopUI, SoundKit
```

- `Config.luau` — arena size, spawns, hazards, storm, pickups, mutators and tuning.
- `Builds.luau` — the five kits, armors, passives, statuses and stat resolution.
- `Ranks.luau` — XP curve, rank titles and match rewards.
- `Cosmetics.luau` — trails, kill effects, poses and default unlocks.
- `Arena.luau` — procedural map, pagoda, terraces, lighting, barrels and vents.
- `CharacterFactory.luau` — common assassin rig, weapons and build trim.
- `Combat.luau` — server-authoritative strikes, heavy attacks, executions,
  statuses, damage, shields and parry.
- `Bots.luau` — the solo AI brain.
- `Match.luau` — rounds, mutators, storm, rewards, kill feed and standings.
- `Powerups.luau` — field pickup pads and effects.
- `Storm.luau` — shrinking zone, wall ring and damage.
- `Progress.luau` — DataStore profiles, leaderstats, purchases and equips.
- `Effects.luau` / `Animator.luau` — client VFX and procedural animation.
- `KillFeed.luau` / `Scoreboard.luau` / `ShopUI.luau` — match and shop UI.
- `SoundKit.luau` — quiet ambience, heartbeat and storm rumble.

## Notes

- No paid assets or audio ids are required. Arena surfaces use Roblox materials;
  particles use built-in Roblox textures; sounds use built-in Roblox foley with
  a silent fallback if a platform build lacks one.
- The arena is built once by the server and replicated. All damage, cooldowns,
  pickups, storm damage and scores are server-authoritative; the client only
  sends actions and shop requests.
- Progress uses the `SteelArenaProfiles_v2` DataStore with pcall guards. Enable
  **Studio Access to API Services** to test saving in Studio.
- `rojo sourcemap` + `luau-lsp analyze` pass with the Roblox API definitions.
