# STEEL ARENA — Roblox

This repository holds the Roblox version of STEEL ARENA. The code is Luau and
Rojo, and the game runs in Roblox Studio. There is no web build on this branch;
the last web commit is kept in the tag `web-version-backup`.

## Play it

```bash
cd roblox
rojo build default.project.json -o SteelArena.rbxlx
```

Open the place file in Studio and press **Play**. For live sync, run
`rojo serve` and connect the Rojo plugin from Studio.

## Stack

- Luau modules under `roblox/src`, grouped into `shared`, `server` and `client`.
- `roblox/default.project.json` maps `src/server` to `ServerScriptService`,
  `src/client` to `StarterPlayerScripts` and `src/shared` to
  `ReplicatedStorage/Shared`.
- No package manager and no third-party modules. Everything uses the Roblox API
  and procedural geometry, textures and sounds.
- No paid assets. Particles use built-in Roblox textures and sounds use built-in
  foley ids.

## Checks before you commit

Run all three from `roblox/`:

```bash
rojo sourcemap default.project.json -o sourcemap.json
luau-lsp analyze --definitions=<Roblox API dump> --sourcemap=sourcemap.json src
rojo build default.project.json -o SteelArena.rbxlx
```

`sourcemap.json`, `*.rbxlx` and the place backup files are build output. They are
git-ignored and never committed.

`luau-lsp analyze` must report zero `TypeError` lines. Unused-variable warnings
are allowed, but remove them when you touch that file anyway.

## Where state lives

- The **server** owns health, damage, cooldowns, currency, quests and DataStore.
- The **client** only reads replicated state and sends intent (an action, a
  loadout, a shop request).
- Replicated state is published in three ways:
  1. attributes on the fighter model (`Health`, `Stamina`, `UltCharge`,
     `ActionKind`, `Status`, `Shield`, `Streak`, `Combo`, `Alive`, `BuildId`);
  2. attributes on `ReplicatedStorage/SteelArenaState` (`TimeLeft`,
     `StormActive`, `StormRadius`, `ShrineReady`, `ShrineLeft`, `Weather`,
     `MutatorName`, `Round`);
  3. remotes under `ReplicatedStorage/SteelArenaRemotes` (`Action`, `Loadout`,
     `Effect`, `MatchEvent`, `Profile`, `Shop`).
- Never trust a client value for damage, range or currency. Validate every
  remote payload on the server before you use it.

## Remote contract

| Remote | Direction | Payload |
| --- | --- | --- |
| `Action` | client → server | action name: `attack`, `heavy`, `execute`, `tech`, `ultimate`, `dash`, `jump` |
| `Loadout` | client → server | `{ buildId, armorId, passiveId, difficulty }` |
| `Shop` | client → server | `{ action = "profile" / "buy" / "equip" / "settings", ... }` |
| `Effect` | server → client | `(kind, data)` for visual effects, sounds and weather |
| `MatchEvent` | server → client | `(kind, data)` for rounds, notices, pickups, results, stats |
| `Profile` | server → client | the profile table, `"levelUp"`, `"quest"`, `"quests"` |

Add a new event kind only when the existing ones cannot express it, and handle
unknown kinds silently on the client.

## Code map

```
roblox/
  default.project.json       Rojo project
  src/shared/
    Config.luau              all tuning numbers in one place
    Builds.luau              five weapon builds, armor and passives
    Settings.luau            player preferences and their limits
    Quests.luau              quest definitions and snapshots
    Achievements.luau        lifetime badges read from the profile
    Ranks.luau               XP curve, titles, match rewards
    Cosmetics.luau           trails, kill effects, poses
    TargetUtil.luau          target search, line of sight, arcs
  src/server/
    Main.server.luau         bootstrap, remotes, request gating
    Arena.luau               map, hazards, vents, barrels
    CharacterFactory.luau    the assassin rig and weapons
    Characters.luau          fighter registry and per-frame upkeep
    Combat.luau              strikes, statuses, shields, finishers
    Bots.luau                solo bot brain
    Match.luau               rounds, mutators, rewards, standings
    Powerups.luau            pickup pads
    Storm.luau               shrinking zone
    Shrine.luau              center objective
    Streaks.luau             kill streak rewards
    Quests.luau              quest progress and rewards
    Stats.luau               per-round player statistics
    Weather.luau             weather mood cycle
    ArenaEvents.luau         random arena events
    AntiCheat.luau           request gate and teleport guard
    Champions.luau           session records and the round headline
    Progress.luau            DataStore profiles, leaderstats, shop
  src/client/
    Main.client.luau         bootstrap and wiring
    CameraRig.luau           follow camera, shake, spectate
    Animator.luau            procedural attack poses
    Effects.luau             VFX, sounds, trails, damage numbers
    Hud.luau                 bars, buttons, radar, result screen
    Input.luau               keyboard, mouse, gamepad
    LoadoutUI.luau           build selection
    ShopUI.luau              cosmetic shop
    Scoreboard.luau          full table
    KillFeed.luau            kill and pickup feed, streak banner
    Notifications.luau       stacked notices
    Compass.luau             shrine and storm markers
    StatsUI.luau             round summary
    QuestUI.luau             quest panel
    AchievementsUI.luau      lifetime badge panel
    SettingsUI.luau          preferences panel
    HelpUI.luau              controls and rules
    Tutorial.luau            first-match steps
    WeatherFX.luau           weather particles
    SoundKit.luau            ambience, heartbeat, round sting
```

## Rules for new gameplay

- Put new numbers in `Config.luau`. Do not bury tuning values inside modules.
- Server modules may require other server modules, but avoid require cycles. If a
  module needs the match state, accept a getter as an argument instead of
  requiring `Match`.
- The client never writes to a fighter attribute that the server owns.
- Every timer uses `task.delay` with a guard that re-checks the round state, so a
  delayed call after a round end does nothing.
- Wrap `DataStore` calls in `pcall`. Studio without API access must still run.
- Keep the look grim: near-black stone, cold moonlight, desaturated cloth and
  metal, ember lantern light. No blood or gore. Ability effects are dark ink with
  a thin hot core.
- Keep combat readable: wind-up, active and follow-through phases stay visible,
  and the target bracket must always show the current lock.

## UI rules

- The HUD is mobile-first. Test new panels at 360 × 640 as well as desktop.
- Fixed HUD slots on the right edge: `БИЛД` 216, `ТАБЛО` 250, `НАСТР` 284,
  `ПОМОЩЬ` 318. The radar ends at 226. The kill feed sits on the left from 112.
  Do not place a new panel on top of these.
- Every panel gets a close button and a backdrop click that closes it.
- Use the existing helper style: `make`, `corner`, `stroke`, `label`. Keep the
  same colors: back `12,13,18`, gold `232,201,138`, text `226,222,212`.
- Text is short and in Russian, in capitals for titles.

## Performance notes

- Effects are pooled or created per event and removed with `Debris`. Do not
  spawn a part every frame.
- The client redraws HUD values in `RenderStepped`; keep that path free of
  allocations and `Instance.new` calls.
- Bots repath every ~1.2 s at most. Do not call `ComputeAsync` in a tight loop.
- Radar, compass and target bracket refresh at 0.1–0.2 s, not every frame.

## Testing checklist

There is no automated test runner, so check by hand in Studio:

1. `rojo build` passes and the place opens.
2. Spawn, move, attack, heavy, execute, dash parry, technique and ultimate work.
3. A full round ends with a result screen, round stats and XP.
4. A second round starts with a new mutator and fresh quest progress.
5. Shrine grants the charge once, then shows the cooldown.
6. Shop purchase and equip survive a rejoin (with API access on).
7. Settings panel changes sound, shake, damage numbers and radar.
8. Quests and achievements open with K and L and show saved values.
9. Weather changes every minute or so and the particles follow it.
10. On a phone-sized window, no HUD button overlaps another.

## Git

- Commit only when asked. Keep messages short and in English.
- Do not force push. Do not rewrite history on `main`.
- Do not delete branches or files you did not create without a clear request.
