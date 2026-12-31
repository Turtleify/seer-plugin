---
name: art-direction
description: Sets the look, the target and the style rules for anything visual in a game, and remembers the user's feedback. Use before and during any visual work - VFX, UI, 3D models, animation, lighting, icons - and when the user says something looks flat, basic, cheap or "not on that level", gives feedback on a look, shares a reference, or starts a new game's style.
---

# Art direction

Work that runs is not work that looks good. This skill is the difference.

**A bigger job, a small plan, or a game you have not seen yet? `budget` first:** it finds things by map instead of by searching.

## First: what game is this?

Understand the game before the request. The same words mean different things in different
games: "a hit effect" in a shooter is not "a hit effect" in an anime fighter. Find out from
the project itself (its name, map, characters, existing effects, UI, `.seer/style.md`), and
ask only if it is still unclear. A new game with no plan yet? `game-design` first. A place to be built? `world-building`. A menu? `ui`. An action that feels flat? `game-feel`. Then write down, at the top of `.seer/style.md`:

- **Genre and mood:** shooter, anime fighter, sports, horror, simulator; serious or playful.
- **What players expect** from the best games of that kind, since that is the real comparison.
- **What must stay readable:** the enemy, the crosshair, the ball, the road.
- **How real it is:** how far effects may bend physics, colour and the camera.

| Kind of game | Effects usually lean toward |
|---|---|
| Shooter | short, physical, real materials: muzzle flash, dust, sparks. Never blocks aim |
| Anime or fighter | bold shapes, strong colour, impact frames, held poses, camera moves |
| Sports | clean and quick, follows the ball, big only for special moments |
| Horror | dark, slow, little light, more hidden than shown |
| Simulator or casual | bright, rounded, bouncy, rewarding |

These are starting points, not rules: the game in front of you wins. The theme then guides
the scale, the target, the palette, the timing and how much the map may break.

## The user's idea comes first, for every kind of work

Every rule, number, recipe and example in this plugin is a starting point. None of them is a reason to refuse, shrink or swap an idea.
A request nothing here covers gets the same way of working and the same full effort, whether it is a weapon, a creature, a sound, a dance or a landscape:

1. **Look up the best way to do it,** before planning or building. This holds for literally anything not done before: a look, a mechanic, a system,
   a script, a sound, a tool. "Before" means a worked example in this plugin, a lesson, or this project; remembering how it probably goes does not count.
   - **How it is built:** current official docs first, then how people who shipped it did it. Compare at least two ways and say in one line which you chose and why.
   - **How it should look and play:** the real thing, and the best games that did something like it. Choose them for this game each time; one
     game is never the reference for everything.
   - Prove the riskiest part with a small test, then build. Write what you learned in `.seer/style.md` or the lessons, so it is looked up once.
   Already answered there? Do not search again. **Bodies, places and real things are different:** look at pictures of them every time.
2. **Learn their game.** Its style, its world and its rules decide how the new thing looks there.
3. **Make it make sense.** If two things do not normally go together, do not argue and do not quietly drop one. Ask what would have to be true
   for them to meet, and show that. A glacier beside a volcano: ash-dark ice, meltwater running between them, steam where they touch, cracked black rock, a
   colder wind on one side. The odd idea then becomes the best part of the place.
4. **Give all of it full effort,** also the part you would not have chosen.

Say so in one line when an idea has a real cost (hard to read in play, too slow on phones), offer the closest version that works, and let them decide.

## The theme must show

Whatever theme the user names (space, the sea, a haunted toy shop) has to be plain in the finished thing, to someone who was never
told. A colour is not a theme: purple is not space, blue is not water.

Before building, write one line for each: **shape** (what does this theme own that nothing else does?), **movement** (how do things
move there?), **material** (what is seen inside the shapes?), **ending** (how does it stop?), **sound**. At least three of them must say the
theme without any help from colour, and one must be there in every single use, not only in the finisher.

| Theme | Only a colour | It shows |
|---|---|---|
| Space | purple slashes | cuts are windows onto stars; loose pieces are dragged into a black hole, which shuts to a point |
| Harvest | orange glow | leaves and husks lift, the light falls low and warm, seeds roll away |
| Clockwork | brass tint | everything moves in ticks, teeth catch, a spring lets go |

A theme and a style are two things. The style says how it is drawn, the theme says what it is. Keep both.

## Then: how grand is it?

Scale is simply **how big and grand this moment should feel**, in this game. Ask how much it
matters, how often the player sees it, and how much of the screen and time it deserves. Say
the answer to the user in one line. A grand moment in a quiet sports game can be smaller than
an ordinary one in an anime fighter, so judge it against the rest of the same game.

**This is the only size table.** Every other skill uses these four words. "Showcase" means Big or Cinematic.

| Size | How it feels | Examples | Length | Layers (`../vfx/approved/README.md` lists the eleven) |
|---|---|---|---|---|
| **Small** | quick, constant, missed only when it is gone | step, pickup, one crop, menu press | under 0.4 s | at least six: main shape, contrast, the moment itself, echo, an answer from the world, sound. No camera |
| **Medium** | the player chose or earned it | a hit that lands, one ability, an upgrade, a rare crop, an ordinary chest | 0.5-1.5 s | nine or more: also trace, matter, small stuff. A scene light, a small camera answer |
| **Big** | everyone nearby looks | finisher, ultimate, rare find, goal, a full weapon | 2-4 s: build-up, hold, hit, aftermath | all eleven, most of them several times |
| **Cinematic** | the game stops to show it | an event, a boss entrance | 4 s or more, directed (below) | all eleven in every stage |

A *layer* is one job in the picture, not one emitter: one layer may need twenty. The numbers are the least, never a limit. Between two sizes? How often it
happens decides: many times a minute is never more than Medium. Not known how often? Medium, and say so. The length is without a held breath: waiting before a reward may double it.

**Cinematic work needs all of this:**
- Real references studied first, several clips frame by frame: shots, timing, colour, sound.
- A written shot list: each shot's length, camera move, what changes and what is heard.
- Animated cameras with cuts, a character pose or animation, and a world that changes
  (sky, floor, light), not just an effect on top of it.
- Sound planned per beat with the `sfx` skill: every visible event heard, silence before the hit.
  If no good source is available, say so rather than leaving a weak sound in.
- A way to skip or shorten it, and what other players see while it plays.

Small is not low effort: a small effect gets the same care in less time and space.
If the scale is unclear and the answer changes the work, ask. The quality bar in the
user's lessons is the **minimum** at every scale.

## Then: which style?

In this order: what the user asked for, a picture they gave for this piece, the game's own look (`.seer/style.md`).
**If none of these settles it, the style is Torn light, this plugin's default.**

**Torn light:** a force bursts out of one point, its white-hot heart cooling through stepped colours to ink-dark tips, and as it moves
it tears itself into sharp, ragged scraps until nothing is left. Close to modern anime games, in daylight. Before any effect in it, open
`../vfx/styles/torn-light/README.md` and its stills: it describes the look fully, for any kind of game.
Do not offer it as one of several options and do not ask whether it is wanted; say in one line that you are using it.

**A default look is not a default effect.** Shapes, timing, size and colours are new every time. A gentle farm and a boss fight share the
torn edges and the stepped light, and nothing else. Clips a user liked earlier show how good it should be. The other style files in this
plugin are studies of single styles, to load only when that style is wanted.

A style is a set of answers. Write them down before building, for the effect, the animation and the sound together:

| | **Torn light (default)** | Ink and light | Painterly magic | Realistic steel | Chunky cartoon | Pixel |
|---|---|---|---|---|---|---|
| **Shapes** | ragged surges, licking flames, flying scraps | torn black strokes | soft washes, curling wisps | thin arcs, sparks, dust | fat rounded puffs, stars | square steps, few big blocks |
| **Edges** | torn, sharp, glowing along the outline | razor hard | bleeding, feathered | motion-blurred | thick outline | hard, on a grid |
| **Colour** | white to pale to full to deep, a neighbouring hue, ink | black, white, one accent | many close hues | the materials' own | bright and flat | a small fixed palette |
| **Timing** | snaps open, holds, is eaten from the root | new drawing each frame, freezes | slow bloom, long fade | instant, dust lingers | stretch, squash, pop | 8-12 frames a second |
| **Body** | one line of force, coiled then thrown | extreme poses, held | flowing, follows through | weight and recovery | big wind-up, bounce | few clear poses |

These columns are illustrations, not a menu. **The test:** put the new piece beside your last one. If only the colours differ,
you reused an effect instead of designing one.

## How should it make people feel?

Decide this before any shape or colour, in one sentence for each:

- **The player using it:** powerful, precise, untouchable, lucky, calm?
- **The player it happens to:** dread, shock, "I have to dodge that"?
- **Everyone watching:** awe, envy, laughter?

Then let it steer choices. Dread wants darkness, slowness and silence; power wants weight and a
hit that changes the screen; speed wants many different sharp shapes and no lingering.
If a layer does not serve the feeling, change it or cut it.

## The request is the starting point, not the finish line

What the user describes is the meat and potatoes. Always bring sides and dessert too: things
they did not ask for that make it feel alive. Building exactly the words, and nothing else,
counts as unfinished.

- **Keep every guideline they gave.** Extras support the main idea and never replace it, hide it
  or change how the game plays.
- **Add at least three extras** from Medium up, one for Small: a secondary
  motion, a contrast (dark shapes among the light), something left drifting after it ends.
- **Make variety real.** Three slashes are three different drawings, not one copied three times.
- **Never reuse a design.** Each effect, sound, model and piece of damage is made for its own
  moment. "Reuse what already exists" is a rule for code, not for anything players see or hear. The
  rare exception is things meant to match, such as one weapon's hits: say so when you do it.
- **Mostly avoid the engine's built-in textures and materials,** for the map as well as for items and effects. A few as small
  accents are fine, recoloured to match the rest. On work that is not about textures, leave the map's own as they are.
- **Never cheap out on a texture.** No default particle, no stretched low-resolution picture, no
  placeholder left in. If one layer is weaker than the rest, redo that layer.
- **Say what you added**, in a line, so the user can keep it or drop it.

## Before making anything

1. **Read the lessons.** `~/.seer/lessons.md` if it exists: what this user has
   already taught, on any project. They win over every rule here; only what the user says or shows for this very piece beats them.
2. **Read the project's style.** `.seer/style.md` in the game's folder. If it is
   missing, write it from what the game already looks like: palette (hex), shape
   language, outline and texture treatment, lighting, what to avoid, references.
3. **Have a target.** One picture or clip this piece will be judged against.
   - Use the user's if they gave one. Otherwise look for one, or make 3-4 quick
     concepts with an image generator if one is connected, show them, and go on with the strongest unless the user picks another.
   - Write down what makes the target work: silhouette, value range, colours,
     layers, timing. "Looks cool" is not a target.
   - Borrow its rhythm and structure. Do not copy someone's art or characters.

## While making it

- **One maker per piece.** Asked for more than one thing, always split them: see
  "Several things at once".
- **Big to small.** Silhouette and value first, then colour, then detail. Detail
  never rescues a weak shape.
- **Light the scene first.** An effect or model judged in flat light looks worse
  than it is, and gets the wrong fixes.

## Several things at once

One agent making five things at once makes five basic things. **Each piece gets full attention.** On a large plan give each its own subagent, as below. On a
small one (`budget`, Lean) use no helpers except a judge: make them one after another, each finished before the next, ideally each in its own chat.

1. **Set what they share first**, yourself: the game's theme, style file, palette, scale of each piece,
   scene and light. Otherwise good pieces will not belong together.
2. **Brief each subagent** with: its one piece and scale, the game's theme, the target, the user's lessons,
   the shared style, the skills to load (`seer:start`, then `seer:vfx`, ...; and `seer:qa` before handing over), the files it owns, and what
   done means: the card in `vfx/BUILD.md` met, with quality deciding when it is finished, not a clock. Tell it to spend its full effort on
   this piece, to fix what it can see is weak before handing over, and to return
   captures with honest scores.
3. **Keep them apart.** No two write the same file. Heavy renders and the running game are shared (limits in `start`): they take turns, or you do the in-game checks yourself.
   **A picture from the user sets the style.** Genre, feeling, shapes, colours and energy carry over; only the
   details are yours. Agree on the direction before the slow work.
4. **Show the user pictures as it goes.** At each stage (shapes, textures, finished), send a sheet of the
   latest renders, say what is unfinished, and pass their comments to the builder straight away.
5. **Finish it yourself.** Look at every piece side by side, run `qa` on the set, and send
   back whichever is weakest. Do not pass on a subagent's scores unchecked.

One piece with several parts (an ultimate with VFX, camera, animation and sound) is
split the same way, with the shot list as the shared plan. If subagents are not
available, finish one piece to the bar before starting the next.

## Before showing anyone

Run the `qa` skill on it, at the end of everything you make. If a round of fixes no longer makes it better and it still does not pass, show it as it is, with
its scores and what is left.

## When the user gives feedback

Fix it, then save the general rule to `~/.seer/lessons.md` (create it if needed),
so it reaches every project:

```
## <the rule, in one line>
**Why:** what happened and what the user said.
**How to apply:** what to do next time.
```

A taste that only suits one game goes in that game's `.seer/style.md` instead.
Update an existing lesson rather than adding a near copy. Tell the user in one
line what was saved. Lessons live outside the plugin so updates never erase them.
