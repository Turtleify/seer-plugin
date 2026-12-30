# Build it right the first time

Read this before every effect. It holds the time budget, the card to fill in before building, and the rules QA fails
work on most often.

**Why it exists:** a 7-hit weapon with a charged attack had its first complete version after about 30 minutes. The next hour
went into nine QA rounds, and the last one still failed it. Most of the faults could have been prevented before the first
line of code, and fixing one round's faults often made the next round's.

**First test:** a rebuilt explosion, medium size, took about 9 of its 25 minutes: two batches of work before the judge, one judge, one batch of
fixes. The idea and the known faults were clear from the start, which a new effect does not have.

## The budget

Say the size and the budget to the user in one line before starting. Note the start time and check the clock at every stage.

| Size | Example | Budget | Judges |
|---|---|---|---|
| Small | pickup, footstep, one basic hit | 10 min | none: the maker's own check |
| Medium | one ability, a harvest, a portal | 25 min | one |
| Showcase | full weapon, ultimate, cutscene | 60 min | one, a second only as `qa` allows |

A showcase hour:

| Minutes | Do |
|---|---|
| 0-5 | The card below. Read only the reference files this effect needs |
| 5-20 | **One moment, finished**: the first hit or the main beat, with its light, second wave, mark and sound |
| 20 | Film it, compare it with the target, send the user the picture. Keep building; change course if they answer |
| 20-40 | The rest, using what that first moment proved. Every part still gets its own shapes and timing |
| 40-50 | One full film, `check_film.py`, one judge |
| 50-60 | Every fix in one batch, one more film, hand over |

- **Finish one moment before making seven.** A wrong style or a weak texture then costs one fix, not seven.
- **When time is short, cut parts, never finish.** Five clean layers beat nine that fight each other.
- **At the limit, stop and show it** with its real scores and what is left. More time is the user's choice.

## The card

Fill it in before building, a few words each. An empty line is a fault QA will find later.

| Line | QA heading it answers |
|---|---|
| The user's own words, as a list. Beside each: the moment that will show it | Intent |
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

## Work fast

Most of the time goes into the number of times you stop, think and look again, not into rendering.

- **Batch.** Collect every fix, make them all, then film once. Never film after a single change.
- **One message, many calls:** pack, install, start, film and stop go out together.
- **Slow separate work runs beside yours:** one helper each for body animation and for sound, started right after the card,
  when the computer can take it.
- **Do not sleep while waiting.** Build the next part.
- **Reuse the plumbing** (clock, clean-up, mesh builder, camera, film setup). Design every look new.
- **Check facts by measuring,** once. A judge's eye can be wrong about a grip, a distance or a time.
- **Copy the last good version before a batch of fixes.** If the new film is not clearly better, go back.

## One command to check a film

```
python SK/scripts/check_film.py film.mp4 --at 1.0,1.7,2.4 --out check
```

`--at` lists the impacts on the card. It reports pops and flashes no impact explains, dead moments and sound faults, and saves a strip of
pictures for every impact. Clear these before asking a judge: a judge should never spend a round on something a script finds.
