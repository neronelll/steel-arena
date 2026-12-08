# STEEL ARENA

Build a mobile-first 2.5D ninja arena. Every fighter is an Assassin with one of five weapon builds and a passive talent. Eight solo fighters compete for eliminations on a 112 × 92 arena.

## Stack and visuals

- Use strict TypeScript and ES modules with Vite. Run the dev server with `npm run dev -- --host` for local Wi-Fi access.
- Use Three.js and `@types/three`. Keep models, animations and visual effects procedural. Use the licensed recorded foley in `src/audio`, with procedural Web Audio fallback. Use original effects, without blood or gore.
- Keep the ninja arena, individual silhouettes and health bars readable. Use build colors for blade trim, target locks and effects. Preserve wind-up, active and follow-through phases. Use pools for frequent visual effects.
- The look is grounded and grim: near-black stone, cold moonlight, desaturated cloth and metal, ember-warm lantern light. No cartoon shading, pastel palettes or bright toy colors. Ability VFX are dark ink and shadow with a thin hot core.

## Controls

- The left stick moves. There is no aiming: attack, technique and ultimate are dedicated buttons and every strike locks onto the closest visible enemy automatically. A small bracket marks the current target.
- Dash, jump, attack, technique and ultimate have dedicated buttons. Desktop uses WASD or arrows, held right mouse button to move in any direction, left mouse button to attack, Space for dash, F for jump, Q and E. Standard controllers map jump, dash, attack, technique and ultimate to their face buttons; the left stick moves.
- A jump can clear low walls. Ground, air and weapon collisions use the same arena layout.
- Keep the match viewport locked for touch and respect reduced motion for screen flashes.

## Code

- Prefer cohesive modules; the old 250-line limit is waived. `src/classes/Assassin.ts` defines the common rig and combat poses.
- `src/combat/Roster.ts` defines the weapon build presets, `src/builds/` defines armor, abilities, passives and loadouts, `BuildMoves.ts` defines attack profiles and `FreeForAll.ts` handles solo standings.
- `src/world/Layout.ts` shares arena geometry and district positions with collision, AI and the minimap.
