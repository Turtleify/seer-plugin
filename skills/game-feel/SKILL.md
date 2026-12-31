---
name: game-feel
description: Makes actions in a game feel good and alive - quick answers to every press, weight, impact, bounce, camera, rumble, and forgiving controls. Use when a game feels flat, stiff, floaty, laggy, weak or lifeless, when something should feel satisfying, juicy, punchy or cosy, and after building any action a player repeats - picking up, planting, jumping, driving, building, opening, buying, scoring, hitting. For every genre. Roblox first.
---

# Game feel

**These rules serve the user's idea, not the other way round.** **Not done before? Look up the best way to build it first,** then references and the style of their game, and give it full effort: see `art-direction`.

**Feel is the answer the game gives to a press.** Get the answer itself right first; shaking the camera over a slow answer only makes it worse.
This is for every genre: a watering can needs it as much as a sword.

## 1. In this order

1. **Now.** Something visible happens on the player's own screen in the same frame as the press, at most a tenth of a second later. Do not wait
   for the server: show the start at once, let the server confirm the result.
2. **Forgiving.** Pressed slightly early still counts (about 0.12 s). Jumping just after the edge still counts (about 0.1 s). Aim, pick-up and
   landing zones are a little kinder than they look. Players call this "tight controls".
3. **Shape.** Every action has a small wind-up, a fast middle and a soft end. Even speed feels like a machine, unless it is one.
4. **Weight.** What did it cost, what gave way, how long until it is still again? Heavy: slow start, dips below rest, low sound. Light: quick, overshoots, high sound.
5. **Trace.** Something stays for a while: a dent, wet soil, a swinging lamp, a chalk mark. It tells the player it really happened.
6. **Extras last:** camera, freeze, flash, rumble, particles (`vfx`), sound (`sfx`).

Test 1 to 4 with all extras off. If it is not pleasant yet, extras will not save it.

## 2. What should it feel like?

One sentence, before any number, from the game's own mood: "pulling a carrot: it holds, holds, then gives, and you nearly fall over".
Then pick two or three answers that say it, not all of them.

| Action | What carries the feeling |
|---|---|
| Pulling up a crop | resists for 0.2 s, soil bulges, pops free, crumbs, one happy bounce |
| Watering | the ground darkens where the water lands, leaves lift one by one |
| Placing a wall | snaps the last bit by itself, dust from the joint, a solid knock, the neighbours tremble a hair |
| Drifting a car | camera swings late, back end sinks, tyres sing higher with the angle, a shove when it grips |
| Stroking a pet | it leans into the hand, and a moment later it answers |
| Opening something rare | a hold longer than is comfortable, everything goes quiet, then all at once |
| A door in a horror game | it moves slower than you want, and sticks once |
| A goal | the net keeps moving, the crowd arrives half a second after |
| A sword hit | pose freezes, target gives way in the blow's direction, camera kicks the same way |

## 3. In proportion

If everything is big, nothing is. Give each event a size once (the table in `art-direction`) and stick to it. These values are for things that happen again and again in
play, in the units of `Feel.luau`. A directed scene uses `../vfx/references/vfx-camera-world.md`, whose shake is in degrees.

| | Small | Medium | Big |
|---|---|---|---|
| How often | all the time | every few seconds | a few times a match |
| For example | step, pickup, one crop, menu press | a hit that lands, a heavy landing, upgrade, rare crop | finisher, ultimate, rare find, goal, level up |
| Shake (0 to 1) | 0 to 0.15 | 0.4 | 0.85 |
| Freeze | none | 0.05 s | 0.11 s, never over 0.15 |
| View widens or tightens | none | 1.5 degrees | 5 degrees |
| Rumble | none | short | strong |

- Things done hundreds of times need **variety**, not size: pitch a few percent up or down, two or three slightly different movements.
- A row of successes may climb: each pitch a step higher, and the last one lands.
- **Calm games go through the body and the world, not the camera.** A cosy or horror game takes 0 for shake, kick and freeze at every size (`Feel.settings.calm = true`).
- Other players' events reach you smaller with distance, and never freeze your screen.

## 4. The tool

`scripts/Feel.luau` (client) keeps all of it in one place, so two events never fight over the camera:

- `Feel.play("medium", { at = position, from = direction, tracks = { animation }, target = model })` does shake, kick, freeze, flash and rumble for that size.
- `Feel.pop(uiScaleOrModel)` squashes and springs back, and always returns to rest. `Feel.press("jump")` and `Feel.asked("jump")` are the early press.
- `Feel.settings`: put shake and flash in the game's options.

It moves the camera after Roblox has placed it, so nothing builds up. **A camera your own script holds still must be set again every frame.** Freezing holds
only the poses: moving and dodging go on. Animations that others see replicate from their owner; keep freezes short and on your own character.
Change the numbers in `TIERS` for the game; do not sprinkle new ones through the code.

## 5. Check

- **Film it and count frames** from press to first change. Six frames at 60 a second is the limit.
- Fire it twice, 0.03 s apart. Does everything return to rest: size, speed, camera, view?
- Do it thirty times in a row. The first thing that annoys is too big.
- Turn sound off, then shake and flash off. Can you still tell what happened?
- At most three big flashes in any second.
- On a phone: is the thumb covering the answer?
- Compare before and after, side by side (`qa`). You cannot feel a rumble or a delay on a real network: ask the user to try those two.
