# QA for VFX: good or incredible?

Use this with `SKILL.md` **and `textures.md`** for every effect: check the pictures first, then the whole. Good is not the bar here. An effect that
is clean, correct and forgettable fails.

**Small ones are judged differently:** skip 2, 5 and 12. Ask instead: is it crisp, does it fit, does it still please the hundredth time?

## Ask, looking at the captures

Answer each with something visible in the frame, never a plain yes.

1. **Does it look good, or does it look incredible?** If "good", what would make
   someone stop scrolling?
2. **Is it cinematic, or just basic?** Basic is one burst that appears and fades.
   Cinematic has build-up, a held breath, a hit that changes the whole screen, and
   an aftermath.
3. **What else can the lighting do?** Does the effect light the ground, the
   character and its own smoke, or does it glow without touching anything?
4. **What else can the shadows do?** Does the world darken so the effect can be
   bright? Does the flash throw shadows? Is there real black inside the effect?
   - **Does the world's light tell the story?** For a big move, measure sky and floor brightness over time: a slow fall, a
     dark hush, a jump on the hit, a quick return. A flat line means the world is ignoring the effect.
   - **On the brightest frame, is there still a strong dark shape?** If not, that frame is just a white screen.
5. **What shader work would lift it?** Is any layer a plain fading sprite that could
   flow, tear, burn away or bend light instead?
6. **Is it really 3D?** Capture it from the front, the side and above. Does anything turn
   into a flat card, or vanish? Do shapes pass in front of and behind each other?
7. **Are the small things cared for?** Debris in mixed sizes and shapes, no box parts, no
   round dots for embers, no hard line where smoke meets the floor.
8. **How does it interact with its environment?** What did it cut, burn, crack, push or
   light? If you removed the effect one second later, could you tell where it had been?
   - Does the damage go **all the way** where the effect went, on every side, or only on
     part of one face? Look at the object from the front, the side and close up.
   - Does it have **real depth**, or is it painted on?
   - Is it **as destructive as this move should be** (the levels in the `vfx` skill)?
   - Does it **make sense**? Say what force did it. Would that force leave this mark?
   - Does it **match the scale**? Write both numbers: how wide the effect is at its largest and
     how wide the damage is. Judge it from a frame that shows both, with something of known size in it.
   - Is it **this effect's own**? Put it beside every other effect's damage. If a stranger could
     mix them up, or the code calls another effect's marks, it fails.
   - Does everything still stand, collide and play the same, and heal without a pop?
     Interrupt it and replay it: is the map whole again?
9. **What does it make the player feel?** Name it, for the user of the move and for the one it hits.
   Does the picture give that feeling with nothing explained?
10. **What is extra, and what is reused?** Any shape, texture, camera move, sound or damage
    borrowed from another effect is a flaw unless the two are meant to match. Point to at least three things beyond the literal request (one for Small). Hide the main
    shape: is anything still worth looking at? Are repeated strokes different drawings?
11. **Does each part flow into the next?** Capture every change of stage at 30 frames a second.
    For each, say what from the old stage becomes the new one. A plain cross-fade, a pop, or a
    cut that hides nothing fails.
12. **Should this be distorting anything you see? Yes or no.** Heat, a cut through space, speed,
    gravity and shockwaves usually say yes. If yes, point to where it shows. If it does not, that
    is a flaw to fix.
13. **What is the one frame people would screenshot?** Find it. If there is none,
   design one and build the timing around it.

14. **Are any shapes basic?** Name each shape. A plain arc, ring, coil, ball or cone fails. Would a stranger say it was
   drawn, torn or splashed?
15. **What happens after the first shape?** List the second wave with its times. If a swing is only one path, it fails,
   unless the user asked for that. Are there tiny pieces as well as big ones?
16. **Is anything blurry?** Look at each effect close up, at full size, in the game, not at the file on disk:
   - **Compression:** Roblox compresses uploaded pictures. Look for soft edges, blocks and smeared thin lines. Fix with
     a mesh for hard shapes, a larger picture, fewer flipbook frames per sheet, or thicker lines.
   - **Glow:** compare low and high graphics quality. A wide `BloomEffect` fogs edges only on high.
   - **Stretching:** a small picture shown large is soft whatever its quality.
17. **Does anything cover the screen or miss it?** Check from the player's own camera while moving: no stroke or chip across
   the lens, and the biggest moment inside the view.

18. **Is this the style that was asked for?** If none was, it is Torn light: go through the seven traits in `../vfx/styles/torn-light/README.md`
   and point to each one in a frame. A missing trait is a must-fix. For another style, name it and point to what shows it. Put it beside the last effect you made:
   if only the colours differ, it is your habit, not their style.

19. **Is the theme plain?** Do the theme test in `SKILL.md`, with frames from ordinary moves too. Name what belongs to this theme alone in
   each move. "It is purple" is not an answer.

## The fine-detail pass

Do this last, on every medium effect or bigger. A contact sheet hides small things, so never
do it from one: view **single frames at full size**, one after another, for every hit, every change of
stage and the first and last half second.

**Very small details are the point of this pass**, not a bonus. At each of those frames, zoom in on
every shape, even a thin slash that lasts one frame, and ask:

- **What is inside it?** Look within its outline, not only at the outline. Is there a second picture,
  a colour change, streaks, texture, a gradient? A flat empty fill is usually the flaw.
- **What happens to the things behind?** Tinted, flipped, bent, lit, hidden or ignored? Ignored is
  usually the flaw. Lines behind should carry on, cut off or change on purpose.
- **Why is every colour there?** Name the cause of each one. Any you cannot explain is a mistake,
  or a trick you have not understood yet.
- **What do the edges do?** Clean, torn or glowing by choice; no straight cuts, halos or boxes.
- **What is on screen for only 1-2 frames?** List it. Those frames carry the impact.
- **What are the smallest pieces doing?** Sparks, chips and wisps need their own size, colour and path.

With a reference clip, do the same to the clip and put matching moments side by side. Write down
at least five small details from it, and mark each as matched, changed on purpose, or missing.
A pass that finds nothing was not done closely enough: look again.

## Where the lift comes from

Pick the one or two that serve the move. Using all of them is noise.

**Shader looks.** Roblox has no custom shaders for effects, so the shader runs in
Blender and is baked into the flipbook (`render_fx.py`). An engine with custom
shaders, such as Unity or Unreal, can run the same ideas live.

| Look | How |
|---|---|
| Flowing energy | two noises scrolling at different speeds, multiplied |
| Burn-away | rising noise threshold with a thin hot rim on the cut edge |
| Heat inside matter | dark crust with a bright ramp showing through the cracks |
| Rim glow | brightness from the viewing angle, so edges burn and centres stay dark |
| Swirl and bend | warp the texture's coordinates with noise before sampling it |
| Lit smoke | render with one strong side light, and the fire lighting it from inside |

**Light and shadow in the scene**
- A light at the hit, in the effect's colour, that spikes and dies in 0.1-0.3 s;
  a weaker, warmer or cooler one that lingers. Turn its shadows on for big moves.
- Darken the scene a little for the build-up, so the hit has somewhere to go.
- Smoke and dust take the light's colour on the side facing it.

**The screen**, for big moves only
- Bloom raised for the flash, then eased back.
- A colour shift during the build-up, and 1-2 high-contrast impact frames on the hit.
- A short blur, a small zoom, and shake that dies quickly.
- Return every setting to the place's own value, even if the effect is interrupted.

**The world:** cracks, scorch, dust pushed along the ground, debris, bending grass.

## Extra scores

Add these to the table in `SKILL.md`:

| | Question | 1-5 |
|---|---|---|
| Light | Does it light its surroundings and cast or deepen shadow? | |
| Surface | Do the layers flow, tear or burn, rather than just fade? | |
| World | Does it damage what it touches, fully and with depth, in a way that fits its cause, as wide as the effect is big, unlike any other effect, then heal? | |
| Flow | Does every stage grow out of the one before it, with no pop or gap? | |
| Extras | Is there life beyond the main shape, with real variety and no cheap texture? | |
| Cinema | Build-up, hold, hit and aftermath, with one frame worth a screenshot? | |

**An ultimate or showcase effect passes** with nothing below 4 and a 5 in Appeal or
Cinema. **A basic hit** used every second stays small: score its Light, World and
Cinema for its size, and never add screen effects just to raise them.

## Does it flow?

Good stills can still feel choppy. "When you put them all together, it should feel really clean."
- Run `vfx/scripts/check_film.py film.mp4 --at <impact times>` on a real-time film. It lists sudden pops, dead moments and whole-screen flashes.
  Every pop must be an impact you meant. One was not: the world went dark within one frame at the first hit of every combo.
- No more than three whole-screen flashes in any second.
- Watch the hand-over: something of the last stroke is still moving when the next begins, and nothing vanishes from one frame to the next.
- Look for things that appear for one to four frames and are gone: broken pieces flying back past the lens, a pillar the camera backs into.
- Film through solid things too: a pillar the attack has just cut may stand between a filmed camera and the fighter.

## Traps judges found late

- Judge the climax against the build-up, and the empowered move against the plain one.
- Look for petals, tubs, tubes, domes and repeated clumps: signs that a shape was scaled instead of drawn.
- Load everything at once and check memory and the console. Effects that work alone can go missing together without an error on screen.
- View it in the light players start in, and in one opposite light.
- Read the pose too: a stiff body or the same rest stance after every move weakens a good effect.

## Limits that still hold

- The player can always see what matters: the ball, the crop, the road, the enemy, their own character.
- Full-screen flashes are brief and never strobe. Offer a reduced-effects setting
  for flashes and shake.
- Check a phone at low graphics quality: shadows, bloom and particle counts are cut
  there, so the shape and timing must work without them.
