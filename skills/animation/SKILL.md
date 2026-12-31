---
name: animation
description: Animates game characters so they feel responsive and heavy - attacks, swings, runs, jumps, idles, emotes, cinematics, and full movesets for a weapon, ability or sport - from references through Blender posing to blending, hitstop and cancels in the engine. Use for "animate this", "make him move", "the attack feels weak, stiff, floaty, robotic or slow", or connecting a move to its VFX and sound. Engine steps are written for Roblox.
---

# Animation

**These rules serve the user's idea, not the other way round.** **Not done before? Look up the best way to build it first,** then references and the style of their game, and give it full effort: see `art-direction`.

Load `art-direction` first. For the player's own moves, **how it responds beats how real it is.**
Each move is posed for its own character and purpose; never retime one move and call it another.

**Three rules that always apply**
- **Capture the game.** Know its genre, speed and theme first: `references/genres-and-movesets.md`.
- **Every weapon or ability has its own animations**, from the idle to the finisher, and its own way in and out.
- **A move is never finished without its effect and sound.** Kick, dash, footstep, swing, switch: each marked frame gets
  both, through the `vfx` and `sfx` skills at their full standard, not as a quick extra.

## 1. Plan the move

- **What is the moveset?** List the moves this game and this weapon need before posing the first one.
- **Who is moving, and how do they feel?** A bored master and a nervous rookie swing the same sword differently.
- **What is it for?** A fast light hit, a slow heavy one, a loop seen for hours, a cinematic seen once.
- **References, every time, even for a move you think you know:** look up several videos and pictures of the real action, from the front and the side, stepped through frame by frame.
  Note where the weight is, what leads, and how long each stage lasts. Learn the mechanics; do not trace a
  move from someone's game or film.
- **One list of events** for body, `vfx` and `sfx`: foot plants, swing start, contact, landing, each with its time.

## 2. Rig

- On Roblox use the standard R15 rig unless the body does not fit it. Rename and place parts to match.
- `references/blender-rig.md`: the posing tool for R15 bodies in Blender, and `runtime/`, the ready player that makes the result playable in Studio.
- One set must fit every allowed body: `references/bodies.md`.
- Otherwise: bones at the real joints, weights that bend cleanly. A rigid character needs parts that overlap at
  each joint. Test elbows, knees, shoulders and waist at their extremes before animating.
- Hair, capes, straps and floating pieces get their own joints, so they can follow late.

## 3. Pose the extremes first

Pose only the key moments, hold each one still, and judge it as a black outline from the game's camera:

**ready -> wind-up -> contact -> follow-through -> settle**

- Push poses further than feels natural. A phone player must know the move from its outline.
- One clear line of action through the body. The hips start, then chest, shoulder, arm, hand, weapon.
- Weight sits over the feet. Planted feet do not slide.
- A weapon with two ends is held at its middle, in every stance, start and finish; the hands slide only where a big swing needs reach.
  Measure it (hand to middle), do not judge it by eye.
- A heavy weapon moves the person: the turn comes from its weight, wide and low. Flips are for light bodies and light weapons, or when asked for.
- Attacks that should "cover ground" carry the body through the target and out behind it. Check the distance in studs.
- Several sweeps in a row need different body heights: one low with the chest near the floor, one tall on one leg, one in a long stride.
  The same crouch throughout makes the effects do the work and the body look like a stand for them.
- Fix the poses until they tell the story as stills. Frames between never rescue a weak pose.

## 4. Time it

| Stage | Player's attack, starting point |
|---|---|
| Wind-up | 0.05-0.08 s (3-5 frames at 60). It must feel like the button did it |
| Strike | 1-4 frames, the fastest part, on a curved path |
| Hitstop | attacker and target together, as long as `game-feel` says for its size |
| Follow-through and settle | the longest part; this is what sells weight |

- **Not a fight?** Pick up or place: hand there in 0.1-0.2 s, then the body follows. Kick or throw: contact by 0.15-0.25 s, long follow-through. Wave or emote: 0.2-0.3 s in, held, relaxed out.
  Working loops (chop, water, hammer): slow up, fast down, a small rest. Idle: 2-4 s a breath, nothing ever still.
- **An enemy's big attack is the opposite:** a long, clear wind-up, so the player can read and dodge it.
- A heavy player move gets weight from its follow-through, hitstop and shake before it gets a slower start.
- Speed into fast actions, slow into rest. Linear movement looks robotic; a held pose still breathes.
- Loose things arrive late: cape, hair, off hand, 2-6 frames behind.

- **As smooth as possible.** Fast is not jerky: speed changes over a few frames, never in one. `rig.py` smooths each clip as it
  bakes and prints the sharpest change of joint speed. Above about 15 degrees a frame needs a reason, such as a body roll.
  Check that the smoothing did not pull the weapon off its contact pose.

## 5. Connect it in the engine

- **States:** idle, walk, run, jump, fall, land, attack, hurt, each with allowed ways in and out. Blend over
  0.1-0.2 s, and under 0.05 s into an attack so the wind-up is not blurred away.
- **Roblox:** play on an `Animator`, set `Priority` (Idle, Movement, Action), blend with `Play(fade)` and
  `AdjustWeight`, match walk speed with `AdjustSpeed`. Test unpublished poses as a `KeyframeSequence` in Studio.
- **Markers** in the animation start the hit, VFX, sound and shake, so they stay together if the speed changes.
- **Hitstop:** hold the tracks with `AdjustSpeed(0)`, then restore them. Freeze only the fighters involved, never the server
  or everyone else, and check that a cancel during it cannot leave someone frozen.
- **Contact frame:** trail, burst, layered sound, small shake, all scaled to the hit.
- **Cancels:** once the hit is over, let a dash, jump or next attack interrupt the recovery. Remember a press made slightly
  early and use it when allowed: at least 0.15 s, and up to 0.45 s inside a combo, so steady clicking never drops a hit. Decide on purpose which moves commit the player.
- **Combos:** the next hit follows the last by its place in the string, not by a timer that hitstop can upset. Length
  is a choice, and can be long: see the genres file.
- **Trails belong to the cut.** Start them at the swing, never during the wind-up or a blend. Keep bursts small enough
  that the contact pose stays visible.
- The server decides who was hit; the animation only shows it.

## 6. Check it

Show the user pose sheets early. Then make it playable for them with the controls on screen, film every move including
run, dash, block, jump and both switches, try the extreme bodies, and run `qa` with its `animation.md`.
Every animation ends with that check, also after the last small fix.
