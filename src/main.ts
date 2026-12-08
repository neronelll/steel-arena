import { Scene, Vector2 } from 'three';
import { AdaptiveGraphics } from './core/AdaptiveGraphics';
import { ContactShadows } from './world/ContactShadows';
import { SoundManager } from './core/SoundManager';
import { AIDebugger } from './ai/AIDebugger';
import { ArenaCamera } from './core/ArenaCamera';
import { GameLoop } from './core/GameLoop';
import { InputManager, type AttackInput } from './core/InputManager';
import { PerfProbe } from './core/PerfProbe';
import { Battle } from './combat/Battle';
import { Fighter, type Command } from './combat/Fighter';
import { EMBER_FIELD_RADIUS, EMBER_FIELD_REACH } from './combat/BuildMoves';
import type { Loadout } from './builds/Loadout';
import { ImpactFrame } from './ui/ImpactFrame';
import { HUD } from './ui/HUD';
import { Telegraph } from './ui/Telegraph';
import { lightArena } from './world/Atmosphere';
import { createArena } from './world/Arena';
import './style.css';
import './ui/obsidian.css';

function start() {
  const graphics = new AdaptiveGraphics();
  const renderer = graphics.renderer;
  document.querySelector('#game')!.prepend(renderer.domElement);
  const scene = new Scene();
  const followMoon = lightArena(scene, renderer);

  const contactShadows = new ContactShadows(scene);
  const camera = new ArenaCamera();
  const loop = new GameLoop();
  const perf = new PerfProbe(renderer, document.querySelector<HTMLElement>('#perf') ?? undefined);
  const { walls, grass, braziers, garden, field: battlefield } = createArena(scene);
  const sound = new SoundManager();
  const debuggerUI = new AIDebugger(scene);
  const impact = new ImpactFrame(document.querySelector<HTMLElement>('#impact-frame')!);
  const shadowTitle = document.querySelector<HTMLElement>('#shadow-title')!;
  const showUltimate = (actor: Fighter) => {
    shadowTitle.textContent = actor.definition.super.toUpperCase();
    shadowTitle.style.setProperty('--ultimate-ink', '#' + actor.definition.color.toString(16).padStart(6, '0'));
    shadowTitle.getAnimations().forEach(a => a.cancel());
    shadowTitle.animate([{ opacity: 0, transform: 'scale(1.13)' }, { opacity: 1, transform: 'scale(1)', offset: .19 },
      { opacity: 1, offset: .67 }, { opacity: 0, transform: 'scale(.98)' }], 790);
  };
  const battle = new Battle(scene, walls, strength => {
    camera.impact(strength);
    loop.hitstop(.06);
  }, (cue, at) => {
    const player = battle.player;
    if (!player) return;
    const distance = player.position.distanceTo(at);
    const step = cue === 'step';
    const range = step ? 9 : 22;
    if (distance >= range) return;
    const occluded = distance > 1.2 && !battle.lineClear(player.position, at, true);
    sound.play(cue, (1 - distance / range) ** 1.55 * (occluded ? .56 : 1), (at.x - player.position.x) / 8, occluded);
  }, (cue, at, actor) => {
    const near = (battle.player?.position.distanceToSquared(at) ?? Infinity) < 6.2 ** 2;
    if (!near) return;
    if (cue === 'ultimate') {
      camera.punch(.15);
      if (actor === battle.player && actor) showUltimate(actor);
    }
    else if (cue === 'clash') { camera.punch(.22); camera.impact(.43); loop.hitstop(.10); impact.play(); }
    else if (cue === 'parry') { camera.impact(.27); loop.hitstop(.075); impact.play('gold'); }
    else if (cue === 'breakGuard') { camera.impact(.35); loop.hitstop(.06); }
    else if (cue === 'shadowStart') {
      camera.punch(.24); impact.play('shadow');
      if (actor) showUltimate(actor);
    } else if (cue === 'shadowHit') { camera.punch(.29); camera.impact(.43); impact.play('shadow'); }
    else { camera.punch(.10); camera.impact(.39); impact.play(); }
  });
  battle.field = battlefield;
  const tag = new Telegraph(scene);
  let picking = true;
  const hud = new HUD(begin, () => {
    picking = true;
    input.reset();
    hud.showSelection('change');
  }, () => {
    picking = false;
    input.reset();
    hud.showMatch(battle);
  }, () => { if (battle.player) begin(battle.player.loadout); });
  const input = new InputManager(hud.canvas, hud.dash, hud.ultimate, hud.skill, hud.jump);
  hud.showSelection('start');
  hud.controls(
    () => { sound.toggle(); return sound.enabled; },
    () => { debuggerUI.enabled = !debuggerUI.enabled; perf.toggle(debuggerUI.enabled); return debuggerUI.enabled; },
    () => { input.reset(); battle.auto = !battle.auto; return battle.auto; },
  );
  const command: Command = { move: new Vector2(), aim: new Vector2() };
  const attackAim = new Vector2(), superAim = new Vector2(), skillAim = new Vector2(), marker = new Vector2(), field = new Vector2();

  function begin(loadout: Loadout) {
    input.reset();
    battle.start(loadout, hud.difficulty);
    picking = false;
    camera.follow(battle.player!.position, 0);
    hud.showMatch(battle);
  }
  function resize() {
    graphics.resize();
    camera.resize(innerWidth, innerHeight);
    hud.resize();
  }
  window.addEventListener('resize', resize);
  resize();
  camera.follow(marker, 0);

  function screen(out: Vector2, x: number, y: number) {
    return camera.screenDirection(out, x, y, 1);
  }
  function autoAim(hero: Fighter, out: Vector2, enemiesOnly = false) {
    let best = Infinity;
    out.copy(hero.facing);
    for (const target of [...battle.fighters, ...battle.targets]) {
      if (enemiesOnly && !(target instanceof Fighter)) continue;
      if (!target.alive || (target instanceof Fighter && (target === hero || !battle.visibleToPlayer(target)))) continue;
      const weight = target instanceof Fighter ? 1 : 1.21;
      const distance = target.position.distanceToSquared(hero.position) * weight;
      if (distance < best && distance > .001) {
        best = distance;
        out.subVectors(target.position, hero.position).normalize();
      }
    }
    return out;
  }
  function getAim(hero: Fighter, out: Vector2, mode: 'attack' | 'super' | 'skill' = 'attack') {
    const stick = mode === 'skill' ? input.skillStick : mode === 'super' ? input.superStick : input.right;
    if (stick) {
      if (Math.hypot(stick.dx, stick.dy) >= 6) return screen(out, stick.dx, stick.dy);
      return autoAim(hero, out, mode !== 'attack');
    }
    if (input.mouse) {
      camera.groundAt(input.mouse, out).sub(hero.position);
      if (out.lengthSq() > .001) return out.normalize();
    }
    return command.move.lengthSq() > .002 ? out.copy(command.move).normalize() : out.copy(hero.facing);
  }
  function release(hero: Fighter, out: Vector2, request: AttackInput, enemiesOnly = false) {
    if (request.direction) return screen(out, request.direction.x, request.direction.y);
    if (request.aimAt) {
      camera.groundAt(request.aimAt, out).sub(hero.position);
      if (out.lengthSq() > .001) return out.normalize();
    }
    return autoAim(hero, out, enemiesOnly);
  }

  loop.start(dt => {
    const hero = battle.player;
    if (!hero || picking) return;
    const move = input.movement(command.move);
    const target = input.movementTarget;
    if (target) {
      camera.groundAt(target, move).sub(hero.position).multiplyScalar(1.25).clampLength(0, 1);
    } else {
      camera.screenDirection(move, move.x, move.y, move.length());
    }
    getAim(hero, command.aim);
    command.dash = hero.canDash && input.consumeDash();
    command.jump = hero.canJump && input.consumeJump();
    const attack = hero.canAttack ? input.consumeAttack() : undefined;
    const ultimate = hero.canSuper ? input.consumeSuper() : undefined;
    const skill = hero.canSkill ? input.consumeSkill() : undefined;
    command.attack = attack ? release(hero, attackAim, attack) : undefined;
    command.super = ultimate ? release(hero, superAim, ultimate, true) : undefined;
    command.skill = skill ? release(hero, skillAim, skill, true) : undefined;
    battle.tick(dt, command);
    if (battle.match.ended) {
      picking = true;
      input.reset();
      hud.showResult(battle);
    }
  }, dt => {
    dt = graphics.frame(dt, picking);
    if (!dt) return;
    const hero = battle.player;
    tag.update(marker, marker, false, 1, 1);
    if (hero) {
      camera.follow(hero.position, dt);
      if (!battle.auto && !picking && hero.alive && (input.right || input.mouse || input.superStick || input.skillStick)) {
        const mode = input.skillStick ? 'skill' : input.superStick ? 'super' : 'attack';
        getAim(hero, marker, mode);
        const shape = hero.definition[mode === 'skill' ? 'technique' : mode === 'super' ? 'ultimate' : 'attack'];
        if (mode === 'super' && hero.build === 'ember') {
          battle.aimPoint(hero.position, marker, EMBER_FIELD_REACH, field);
          tag.update(field, marker, true, Math.PI * 2, EMBER_FIELD_RADIUS, undefined, hero.definition.color);
        } else {
          tag.update(hero.position, marker, true, shape.arc, shape.reach, 'width' in shape ? shape.width : undefined, hero.definition.color);
        }
      }
    }
    battle.present(dt);
    contactShadows.update(battle.fighters);
    battle.flash(dt);
    grass.update(dt, battle.fighters);
    const focus = hero?.position ?? marker;
    braziers.update(dt, focus);
    garden.update(dt, focus);
    battlefield.present(dt, focus);
    followMoon(focus);
    debuggerUI.update(debuggerUI.enabled ? battle.activeBots : [], !picking);
    hud.draw(input, battle, camera.view, debuggerUI, dt);
    perf.sample(dt);
    renderer.render(scene, camera.view);
    perf.capture();
  });
}

try {
  start();
} catch (error) {
  console.error(error);
  const message = document.querySelector<HTMLElement>('#error')!;
  message.hidden = false;
  message.textContent = 'Не удалось запустить Three.js. Проверьте поддержку WebGL 2 в браузере.';
}
