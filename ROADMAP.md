# STEEL ARENA — Roadmap Completion

Status: **complete** (roadmap and battlefield update implemented and build-verified).

Verification: `npx tsc --noEmit`, `npm run build`, and browser smoke tests (loadout change, deploy, resume, debug/perf overlay, battlefield event banner, hazards, console clean).

## 1. Performance

- [x] `src/core/PerfProbe.ts` — rolling frame times, p95/avg, FPS, draw calls, triangles, geometries and textures from `renderer.info`. Toggle it with **Дебаг ИИ**.
- [x] `ParticleSystem` uses one instanced mesh pool with a ring-buffer cursor and capped live count.
- [x] Static stonework is merged in `BatchStonework.ts`; grass, petals and embers are batched/static where possible.
- [x] `GameLoop` runs a fixed 120 Hz step with hitstop; `AdaptiveGraphics` lowers pixel ratio and disables shadows on mobile.
- [x] `BatchRig` shares rig geometry/materials; fighters no longer clone complete geometry sets.
- [x] Shadow map is a single 1024² caster; per-frame allocation in hot paths is avoided with reusable vectors.
- [x] Spatial hashing is intentionally omitted: with eight fighters, simple linear scans are cheaper than maintaining a hash. This keeps the combat queries easy to audit.

## 2. Visual Identity

- [x] `BuildStyle.ts` holds per-build cloth/crest palettes, silhouette proportions, stance, cadence and weapon trim.
- [x] Fighters use lightweight standard materials with shared procedural surfaces; build color is applied to blades, trim, telegraphs and effects.
- [x] `SurfaceTextures.ts` generates and caches procedural canvas textures (stone, moss, wood) with anisotropy capped at 4.
- [x] Health bars have an outline and fill, face the camera, and are culled by distance. Build colors remain distinct in silhouette and hue.
- [x] Impact frames, hit flashes, weapon trails and strike bursts are pooled or reused.

## 3. Modular Build System

- [x] `src/builds/Loadout.ts` — `{ armor, weapon, abilities, passive }` with `presetLoadout`/`kitFor` presets.
- [x] `Armor.ts` — light, medium and heavy armor modify health, mobility and silhouette.
- [x] `Abilities.ts` — five techniques and five ultimates with cooldowns, reach and weapon kits.
- [x] `Passives.ts` — five passives: cooldown, dash, stamina recovery, technique reach and stagger guard.
- [x] `Weapon.ts` — the five weapon builds remain the move/pose/visual definitions.
- [x] `LoadoutValidator.ts` — slot constraints, weapon-kit matching and an 8-point equipment budget.
- [x] `Fighter` consumes a `Loadout`; `maxHp`, speed and silhouette are derived from armor, and AI/health bars use `maxHp`.
- [x] `src/ui/LoadoutSelect.ts` — weapon cards, armor select, passive select, live ability/budget readout and deploy validation.
- [x] `Roster.builds` remains the preset source; old three-trait behavior was migrated to the passive module.

## 4. Gameplay and Controls

- [x] Attack, technique, ultimate, dash and jump inputs are buffered for 160 ms; jump buffering also covers pre-landing presses.
- [x] Dash cancels attacks and opens a short parry window; coyote-style landing grace is covered by the jump buffer (the arena has no walkable ledges).
- [x] Wind-up, active and follow-through timings stay in `BuildMoves.ts`/`AttackMotion.ts`; hits cancel into dash and produce hitstop.
- [x] Ground, air and vault collision share `ArenaPhysics` and `Layout.ts`; low walls are vaultable.
- [x] Camera shake and zoom punches are disabled under `prefers-reduced-motion`; impact flashes are CSS-suppressed too.
- [x] Gamepad deadzones, touch sticks, desktop mouse/keyboard and auto-aim remain supported.

## 5. Arena

- [x] `Layout.ts` defines the 112×92 arena, five districts, gates, buildings, ponds, trees, barricades, grass beds, crates and barrels.
- [x] Cover boxes, vaultable low walls and choke points feed collision, AI routes and the minimap from one source of truth.
- [x] `ArenaRoute` uses a baked 45×37 navigation grid with 8-way links and dynamic goal attachment.
- [x] `ArenaMap` renders the same layout at match time.

## 6. Mechanics

- [x] Stamina: three segments, action costs, recovery delay, exhaustion via empty segments, `breath` passive.
- [x] Posture/parry: dash parry window, perfect parry stun, posture accumulation, guard break and vulnerable window; `iron` raises the stagger threshold.
- [x] Combo scaling: consecutive hits raise damage with diminishing returns (max +15%) and reset after 1.3 s without a hit; HUD shows a combo badge.
- [x] Environmental pressure: brazier/projectile fire ignites targets, barrels explode, and knockback pushes into geometry.
- [x] Scoring: eliminations (100), assists (40), damage (0.5/point), parries (8) and counters (12), with a result summary.

## 7. AI

- [x] `BotController` state machine: Patrol, Engage, Flank, Retreat, plus patrol district rotation.
- [x] `BotTactics` handles target ranking, spacing, dodges, timed parries, ultimates, low-health finishing and allied separation.
- [x] `ArenaRoute` supplies A* paths around static obstacles; bots also test line of sight and vault low walls.
- [x] Difficulty tiers scale reaction delay, dodge chance, parry chance and retreat threshold.
- [x] `AIDebugger` draws destinations and state labels; the buffer now supports all eight fighters.

## 8. Delivery Waves

| Wave | Scope | Status |
|------|-------|--------|
| 1 | Perf profiling + PerfProbe | done |
| 2 | Hot-path fixes (particles/geometry/loop) | done |
| 3 | Build palette + materials | done |
| 4 | Modular loadouts + migration + UI | done |
| 5 | Controls + game feel | done |
| 6 | Arena + textures | done |
| 7 | Mechanics deepening | done |
| 8 | AI enhancement | done |
| 9 | Integration, playtest, tuning | done |

## 9. Risks and Mitigations

- **Module size** — the 250-line limit was waived for the battlefield pass. New world modules are still split by responsibility (`Skyline`, `Weather`, `Decor`, `Landmarks`, `Hazards`, `Battlefield`); `Fighter.ts` remains near the old limit and should be split before adding more combat state.
- **Mobile performance** — `AdaptiveGraphics` lowers pixel ratio and disables shadows on coarse-pointer devices; use the debug perf readout on target hardware.
- **Back-compat** — build cards still map to `presetLoadout`, so every existing weapon preset remains playable.
- **Ability kits** — techniques and ultimates are validated against the selected weapon so move data, poses and VFX cannot desynchronize.

## 10. Acceptance Criteria

- [x] Frame budget instrumented: p95, FPS and renderer counts are visible in the debug overlay; adaptive DPR protects the 16.7 ms target.
- [x] Five builds are distinguishable by silhouette, color, telegraph and weapon trim.
- [x] Loadout customization is functional: weapon, armor and passive are freely combinable; abilities and budget are validated before deploy.
- [x] Controls pass the responsiveness checklist: input buffer, jump buffer, hitstop, dash cancel, parry window and reduced-motion handling.
- [x] AI scenarios pass in playtest: approach/engage, flank, retreat, dodge, parry, ultimate and pathfinding around new geometry; the debug overlay exposes state and destination.

## 11. Battlefield Update

- [x] `Skyline.ts` — procedural sky dome with moon, stars, ash clouds, layered horizon ridges and pagoda silhouettes; far plane raised to 260.
- [x] `Weather.ts` — instanced ash, petals, fireflies and drifting mist that react to the battlefield mood.
- [x] `Decor.ts` — animated prayer flags, lantern garlands, warm glows, puddles and fallen leaves.
- [x] `Landmarks.ts` — watchtowers, market stalls, guardian statues, ruins, bell tower, stone lanterns, bamboo grove, pavilion and fences.
- [x] `Hazards.ts` — four timed flame vents and two swinging gate blades with telegraphs, environmental damage, ignition and bot avoidance.
- [x] `Battlefield.ts` — calm/wind/blood chapter script, mood blending, event status and hazard ticking.
- [x] `Layout.ts` — landmark, fence, lantern and vent positions shared by collision, AI routes and the minimap.
- [x] `ArenaMap` and `Battle` integration: minimap markers, event banner, and environmental damage that awards no kills or ultimate charge.
- [x] Static hazard frames and brazier fixtures are batched; the sky shader uses a cheap sin-free hash for mobile fill rate.
- [x] Deterministic checks: vents damage once per eruption, gate blades hit on the visible swing side with matching push, environmental burn cannot credit a fighter, and a clean browser run reports no console errors.
