# Build it right the first time

Read this before every effect. It holds the order of work, the card to fill in before building, and the rules QA fails
work on most often.

**Why it exists:** a 7-hit weapon with a charged attack had its first complete version after about 30 minutes. The next hour
went into nine QA rounds, and the last one still failed it. Most of the faults could have been prevented before the first
line of code, and fixing one round's faults often made the next round's.

**First test:** a rebuilt explosion, medium size, took about 9 minutes: two batches of work before the judge, one judge, one batch of
fixes. The idea and the known faults were clear from the start, which a new effect does not have.

## Time

**Quality decides when it is finished, never the clock.** A hard limit was tried, and it made the models and effects worse. The times
below are only a feeling for what is reasonable. Do not announce them as a limit, and do not hand over something thin because one has passed.

Sizes are those of `art-direction`; how many judges is in `qa`.

| Size | Usual time |
|---|---|
| Small | about 10 min |
| Medium | about 25 min |
| Showcase (Big, Cinematic) | an hour or more |

Order of work:

1. The card below. Read only the reference files this effect needs. **Look up a photo of every real thing in it** (a flower, an animal,
   a machine) before modelling it: count its parts, note which way they face and what is longer than what. A flower built from memory came out as a palm tree.
2. **One moment, finished:** the first hit or the main beat, with its light, second wave, mark and sound. Film it, compare it with
   the target and with `approved/`, send the user the picture. Keep building; change course if they answer.
3. The rest, using what that moment proved. Every part still gets its own shapes and timing.
4. Settle the timing of the picture, then the final sound (the first moment had a draft of it). One full film, `check_film.py`, then `qa`, with a judge where its table says so. Every fix in one batch, then film again.
5. **Look at your own film as a harsh stranger.** Name the weakest thing in it. If you can name one that a player would notice, build it again.

- **Save time on the way, not on the result:** batch fixes, run slow work side by side, do not polish what nobody sees.
- **Well past the usual time?** Tell the user in one line what is still weak and that you are fixing it, and go on.
- **Stop when** the next change would only make it different, not better, or when the user says it is good.

## The card

Fill it in before building, a few words each. An empty line is a fault QA will find later.

| Line | QA heading it answers |
|---|---|
| The user's own words, as a list. Beside each: the moment that will show it | Intent |
| The style: Torn light unless something else was asked for. How each of its seven traits shows here | Intent, Texture |
| Target picture or clip, and three things to match in it | Appeal |
| The one frame people would screenshot, and its time | Cinema |
| The main shape of each part as a black outline, no two alike | Silhouette |
| Palette: one dark, one main colour, one hot accent | Value, Colour |
| What passes in front of the player and what passes behind | Depth |
| Timeline: every event with its start, peak and end | Motion, Flow |
| Second wave: what arrives late, and how late | Extras |
| What it lights, what it marks, how that heals | Light, World |
| How each layer is born and how it dies (tears, burns, zips shut; never just fades) | Surface |
| Where the player stays visible at the busiest moment | Fit |
| One sound for each event; the loudest one | Sound |

## Rules QA already agrees with

Numbers are for a character about 5 studs tall seen from 15 studs. Scale them for other games. The user's own words win
over any of them.

**Room for the player** (failed most often)
- Keep a clear space round the character, about one body wide, at every peak. Bursts belong to what was hit.
- At most **three large layers peak together**. Start the others 0.1-0.15 s apart.
- When a new hit starts, the last one drops to 40 percent and the one before it closes.
- Thin out small pieces by half where hits come fastest.
- Wide strokes fade out within 10-13 studs of the camera.

**Textures and shapes**
- No large flat panes, straight sticks or evenly spaced strokes. They read as cards, spilled matches and brooms.
- Broken pieces are uneven splinters with visible thickness, in three sizes, tumbling fast and gone within 0.4 s.
- Sparks are slightly curved, thin at the tail, in three sizes.
- Hide thin things seen edge-on. End wide things softly where they meet the floor.
- Ghost images are tinted and see-through, never brighter than the character.

**Flow**
- Nothing large appears or disappears in one frame unless it is an impact on the card. Closing takes 5-7 frames, from
  the ends inward, and keeps its rough edge.
- A shape that bursts keeps its filling until the burst covers it.
- Sky and light changes take about 0.3 s. A whole-screen veil lasts one or two frames.
- At most three whole-screen flashes in any second.
- Cut the camera on an impact or behind something that covers the screen, never in the middle of a move.

**Sound**
- The payoff is at least 2 dB louder than everything else, with a short silence before it. True peak stays under -2 dB.

**Breaking off**
- Every screen, sky, light and camera change goes back to normal when the move is interrupted.

## Pick the building block first (Roblox)

Take the cheapest block that can do the layer well. Drawing or simulating something the engine already does is lost time.

| Layer | Block |
|---|---|
| Sparks, dust, smoke, splashes, bursts | `ParticleEmitter`, with a drawn or rendered flipbook when the shape must change |
| Energy between two points, lasers, light pillars, streams | two `Beam`s: a thin bright core and a wide faint one, both clear at their ends |
| Something that follows a moving thing | `Trail` between two attachments, always with a texture |
| Hard edges: blades, torn cuts, splinters, rings with thickness | a mesh |
| Rolling fire, splashing water, thick smoke | simulated in Blender, then packed as a flipbook |
| Light on the floor and on characters | a `PointLight` in the effect's own colour. Glowing particles and beams light nothing by themselves |

Blender's materials and lamps never reach Roblox. What arrives is a shape and a picture; the glow is made in the engine.

**What makes its own light, and what is lit by the world?** Decide it for every layer:

| | `LightEmission` | `LightInfluence` | Starts from |
|---|---|---|---|
| Magic, energy, sparks, slashes, loot and menu glows | near 1 | 0 | the move, the pickup, the button |
| Fire | about 0.5-1 | 0 | always on: `Loop`, random start frame |
| Dust, dirt, leaves, footsteps, snow | 0 | near 1 | the foot, tyre or ball touching the ground |
| Smoke, steam, fog | 0-0.2 | 0.35-1 | slow and steady, few large ones |
| Water, rain, splashes | 0-0.3 | 0.5-1 | the moment of contact |

- **Torn light has its own layer table** in `styles/torn-light/README.md`; where numbers differ, it wins for that style.
- **Full glow adds up.** Several layers at `LightEmission` 1 turn flat white, and black disappears completely. Keep one hot layer, put a
  dark one at `LightEmission` 0 behind it, and give deep colours such as purple a stronger lamp.
- `emitter:Clear()` just before `Emit` wipes out the last hit too. Use it only when the old one must stop.
- Put emitters on an attachment at the point of contact. `LockedToPart` only for what should travel along.

## Work fast

Most of the time goes into the number of times you stop, think and look again, not into rendering.

- **Batch.** Collect every fix, make them all, then film once. Never film after a single change.
- **One message, many calls:** pack, install, start, film and stop go out together.
- **Slow separate work runs beside yours:** one helper each for body animation and for sound, started right after the card,
  when the computer can take it.
- **Do not sleep while waiting.** Build the next part.
- **Reuse the plumbing:** `../animation/runtime/Toolkit.luau` is the clock, clean-up, mesh builder, particles, light and camera that the approved work was built on. Design every look new.
- **Check facts by measuring,** once. A judge's eye can be wrong about a grip, a distance or a time.
- **Copy the last good version before a batch of fixes.** If the new film is not clearly better, go back.

## One command to check a film

```
python SK/scripts/check_film.py film.mp4 --at 1.0,1.7,2.4 --out check
```

`--at` lists the impacts on the card. It reports pops and flashes no impact explains, dead moments and sound faults, and saves a strip of
pictures for every impact. Clear these before asking a judge: a judge should never spend a round on something a script finds.

Then put a sheet of the film beside the nearest still in `approved/` and build up every move that looks thinner, before the judge or the user sees it.
