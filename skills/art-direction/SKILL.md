---
name: art-direction
description: Sets the look, the target and the style rules for anything visual in a game, and remembers the user's feedback. Use before and during any visual work - VFX, UI, 3D models, animation, lighting, icons - and when the user says something looks flat, basic, cheap or "not on that level", gives feedback on a look, shares a reference, or starts a new game's style.
---

# Art direction

Work that runs is not work that looks good. This skill is the difference.

## First: what scale is this?

Decide before anything else, and say it to the user in one line. Take it from how often
the player sees the thing and how much the moment matters, not from how it was worded.

| Scale | Example | What it gets |
|---|---|---|
| **Small** | a tennis hit, a footstep, a pickup | Under 0.4 s, 2-4 layers, no camera work, never hides the ball. Seen hundreds of times, so crisp beats big. |
| **Medium** | a special shot, an ability, a level-up | 0.5-1.5 s, 5-8 layers, a scene light, small shake, its own sound |
| **Big** | an ultimate, a boss attack | 2-4 s: build-up, hold, hit, aftermath. Solid shapes, impact frames, debris, layered sound |
| **Cinematic** | a JJK-style domain expansion | A directed scene, 4 s or more (below) |

**Cinematic work needs all of this:**
- Real references studied first, several clips frame by frame: shots, timing, colour, sound.
- A written shot list: each shot's length, camera move, what changes and what is heard.
- Animated cameras with cuts, a character pose or animation, and a world that changes
  (sky, floor, light), not just an effect on top of it.
- Sound planned per beat: riser, silence before the hit, impact, tail. If no good source
  is available, say so rather than leaving a weak sound in.
- A way to skip or shorten it, and what other players see while it plays.

Small is not low effort: a small effect gets the same care in less time and space.
If the scale is unclear and the answer changes the work, ask. The quality bar in the
user's lessons is the **minimum** at every scale.

## Before making anything

1. **Read the lessons.** `~/.seer/lessons.md` if it exists: what this user has
   already taught, on any project. They win over every other rule here.
2. **Read the project's style.** `.seer/style.md` in the game's folder. If it is
   missing, write it from what the game already looks like: palette (hex), shape
   language, outline and texture treatment, lighting, what to avoid, references.
3. **Have a target.** One picture or clip this piece will be judged against.
   - Use the user's if they gave one. Otherwise look for one, or make 3-4 quick
     concepts with an image generator if one is connected, and let the user pick.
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

One agent making five things makes five basic things. Whenever the user asks for more
than one piece, give **each piece its own subagent** whose whole job is that one piece.

1. **Set what they share first**, yourself: style file, palette, scale of each piece,
   scene and light. Otherwise good pieces will not belong together.
2. **Brief each subagent** with: its one piece and scale, the target, the user's lessons,
   the shared style, the skill to load (`seer:vfx`, ...), the files it owns, and what
   done means: every `seer:qa` score at 4 or more. Tell it to spend its full effort on
   this piece, to keep improving after the first version that works, and to return
   captures with honest scores.
3. **Keep them apart.** No two write the same file. They can render at the same time (two
   or three heavy renders at most), but one running game has one camera: they take turns
   in it, or you do the in-game checks yourself.
4. **Finish it yourself.** Look at every piece side by side, run `qa` on the set, and send
   back whichever is weakest. Do not pass on a subagent's scores unchecked.

One piece with several parts (an ultimate with VFX, camera, animation and sound) is
split the same way, with the shot list as the shared plan. If subagents are not
available, finish one piece to the bar before starting the next.

## Before showing anyone

Run the `qa` skill on it. Nothing visual is finished until it passes.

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
