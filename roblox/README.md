# STEEL ARENA — Roblox port

A complete Roblox (Rojo + Luau) port of STEEL ARENA: an eight-fighter solo
ninja arena with five weapon builds, procedural VFX, a shrinking storm zone,
field pickups, round mutators, persistent progression and a cosmetic shop.

The project is in this folder only. The repository now holds the Roblox
version; the old web build is kept in the git tag `web-version-backup`.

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
  on six pads. Bots pick them up too, and the feed lists each pickup.
- **Center shrine** — stand in the sigil for three seconds to gain 35 ultimate
  charge and 30 health. The sigil dims for 25 seconds after each use, so the
  middle of the arena is a real objective.
- **Streak rewards** — 3 kills give a barrier, 5 kills give healing and haste,
  7 kills refill part of the ultimate, and every 10th kill is a full heal with a
  bigger barrier. A bounty also pays 25 ultimate charge to the fighter who
  removes the current leader.
- **Assists** — fighters who damaged a victim shortly before the kill get XP and
  10 ultimate charge. The result screen names the MVP by score.
- **Round mutators** — quiet night, blood moon, dead fog, arena fire and hunt.
  Each round changes damage, bot aggression, fog or flame vent rate.
- **Bots** — seven fighters with pathfinding, spacing, strafing, dodges, parries,
  heavy attacks, executions, target focus, pickup hunting and retreat rules.
  Difficulty changes reaction time, dodge chance and technique use. Bots now
  run out of the storm and punish a perfect dodge with a heavy counter.
- **Progression** — XP, levels and rank titles saved in DataStore. Each match
  gives XP and coins from kills, place and victory. If DataStore is off (Studio
  without API access), progress stays for the session.
- **Cosmetic shop** — six blade trails, four kill effects and four victory
  poses. Buy with coins and equip from the lobby (`B`). Two clicks confirm a
  purchase, and the panel lists your lifetime stats.
- **VFX** — build-colored blade trails and cosmetic trail colors, slash
  crescents, kunai, rings, jade beam, ember pillar, dash afterimages, hit sparks,
  shield hits, burn/slow/mark motes, damage numbers, hit marker on your own
  strikes, executions, screen flash and camera shake.
- **HUD** — health, stamina, ultimate charge, cooldowns, heavy strike, execution
  prompt, combo meter, status effects, kills, place, timer, leader, storm line
  with the distance to the safe zone, shrine timer on the radar, target
  bracket, kill feed and pickup feed, streak banners, low-health tint, full
  scoreboard, death
  screen with killer name, respawn countdown, spectate camera and result screen
  with XP and coin reward.
- **Quests** — six goals (kills, wins, perfect dodges, executions, shrine holds
  and total damage). Rewards arrive the moment a goal closes and are saved in
  the profile. Open the panel with `K`.
- **Round stats** — after each round the player sees their own damage, taken
  damage, parries, executions, shrine holds and best combo, plus a grade from
  D to S.
- **Weather** — the server cycles clear night, ash wind, cold rain, embers and
  mist. The client draws one reusable particle emitter, so the cost stays low.
- **Arena events** — a random event every 60–85 seconds: supply refresh, faster
  flame vents, aggressive bots, a group heal or a shake that pushes fighters.
- **Achievements** — eight lifetime badges (first kill, ten kills, a hundred
  kills, veteran, first win, ten wins, five-kill streak and level 10). They read
  saved stats, so nothing extra is stored. Open the panel with `L`.
- **Records** — a session hall of fame for kills, damage, streak and parries.
  The best new record is announced at the end of the round.
- **Onboarding and markers** — a short first-match tutorial, on-screen markers
  for the shrine and the storm edge, and stacked notices for events.
- **Preferences** — sound level, camera shake, floating damage numbers and the
  radar can be changed in the settings panel (`P`). Values are saved in the
  profile.
- **Help panel** — the full control list and round rules, opened with `H` or the
  ПОМОЩЬ button.
- **Touch and gamepad** — on-screen action buttons, console face buttons, Tab
  scoreboard on desktop, B shop, P settings, H help, V / C spectate cycle.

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
| Spectate next / previous | V / C | — | — |
| Settings | P | — | НАСТР |
| Help | H | — | ПОМОЩЬ |
| Quests | K | — | — |
| Achievements | L | — | — |

## Code map

```
src/shared/       Config, Builds, TargetUtil, Ranks, Cosmetics, Settings,
                  Quests
src/server/       Main, Arena, CharacterFactory, Characters, Combat,
                  Bots, Match, Powerups, Storm, Streaks, Shrine, Progress,
                  Quests, Stats, Champions, Weather, ArenaEvents, AntiCheat
src/shared/       Achievements
src/client/       Main, CameraRig, Animator, Effects, Hud, LoadoutUI,
                  Input, KillFeed, Scoreboard, ShopUI, SettingsUI, HelpUI,
                  QuestUI, AchievementsUI, StatsUI, Notifications, Compass,
                  Tutorial, WeatherFX, SoundKit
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
- `Streaks.luau` — kill streak rewards (barrier, heal, ultimate, full heal).
- `Shrine.luau` — center sigil objective and its recharge timer.
- `Settings.luau` — preferences, limits and the player attributes that read them.
- `SettingsUI.luau` / `HelpUI.luau` — preferences and controls panels.
- `Quests.luau` (shared and server) — quest list, progress and rewards.
- `QuestUI.luau` — quest panel with progress bars.
- `Stats.luau` / `StatsUI.luau` — per-round numbers and the summary panel.
- `Champions.luau` — session records and the round headline.
- `Weather.luau` / `WeatherFX.luau` — weather cycle and its particles.
- `ArenaEvents.luau` — random arena events with safe restore.
- `AntiCheat.luau` — request gate and teleport guard.
- `Notifications.luau` / `Compass.luau` — stacked notices and objective markers.
- `Tutorial.luau` — first-match steps.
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
- `rojo sourcemap` + `luau-lsp analyze` pass with the Roblox API definitions
  (zero type errors). `AGENTS.md` at the repository root lists the conventions
  and the manual test checklist.
