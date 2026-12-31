# Seer

A Claude Code plugin for making game visuals and sound that feel designed, not default.

It works for any kind of game, from farming and riding to horror, sport and combat.

It is a framework, not an effects library. It teaches Claude how to plan an effect, make its
textures, build it, fit it to the world and judge it honestly, so every effect is made for your
game. The showcase is one worked example of the method.

**It includes**
- **start**: the first step for every request: checks your computer, picks the right skills in the right order, and knows how work gets into Studio, stays there
  and reaches other players. A short note at the start of each chat makes sure it is used.
- **game-design**: plans how a game plays: the first seconds, the loops, teaching, economy and performance budgets, each with a check that can
  fail. Comes with a small simulator that plays your prices and upgrades before you build them.
- **art-direction**: learns what kind of game it is and how grand the
  moment should feel, gives each piece its own subagent, picks a target, keeps a
  style file per game, and remembers your feedback across projects.
- **Quality first**: no hard time limit. What QA asks for is decided
  before building, so checking confirms the work instead of redoing it.
- **A default look, Torn light**: white-hot force that cools through stepped colours to ink-dark tips and tears itself into scraps. Described in
  words, pictures and code, for any genre. Ask for another style, or show a picture, and that wins.
- **qa**: asks "is this actually good?", scores real screenshots against the
  target, and fixes what matters within a set number of rounds. What is left is shown, never hidden.
- **vfx**: harvest sparkles, dust, weather, magic, menus or hits: renders textures and shapes in Blender, then layers
  them into effects, and designs damage that fits each effect's cause and size. The engine
  steps are for Roblox.
- **sfx**: gives every visible event its own sound, layered and reshaped from free licensed
  library recordings, then measures the recorded mix, since Claude cannot hear it.
- **modeling**: designs items, weapons, characters and buildings, builds them low poly in Blender with
  painted textures, and previews them in Studio without uploading.
- **animation**: plans character moves around clear poses, fast wind-ups, impact and follow-through, with
  a moveset of its own for each weapon or ability and the game's genre in mind. Includes an R15 posing tool for Blender
  and a ready player that makes the moves playable. One set fits every R15 body.
- **world-building**: looks up references, plans a place, turns the plan into checked terrain, then adds own textures, plants, rocks, distance
  layers, sound tied to the map, one wind that moves leaves and grass, footsteps, and ponds, rivers and seas that each behave their own way.
  Comes with starter textures, a finished example island and notes on many kinds of places, so nobody has to work those out again.
- **ui**: menus and on-screen displays made from the game's own world, every state included, that fit PC, phone and controller. Comes with the
  invisible plumbing and one worked example.
- **game-feel**: makes any repeated action feel good, from pulling a carrot to landing a hit: quick answers, forgiving controls, weight, and
  shake or freezes in proportion.
- **budget**: the same quality for far fewer tokens. Keeps a map of the project (where everything is, and a short history) so Claude goes
  straight to the right line, and has a lean way of working for small plans.
- **shaders**: cinematic light: sunrise, daylight, sunset and moonlight with soft shadows, rays through real gaps,
  and a check of how light falls on the player and each material, also while fighting.

**Planned:** image and 3D generators, Unity and Unreal.

## Install

In Claude Code:

```
/plugin marketplace add Turtleify/seer-plugin
/plugin install seer@seer
```

You also need [Blender](https://www.blender.org/download/) (tested with 5.3), Python
with `numpy` and `Pillow`, and for Roblox, Studio's built-in MCP server. `ffmpeg` is
needed for checking sound and matching reference clips.

Then ask Claude to *check the Seer setup*. It says what is missing. If you do not have `numpy` and `Pillow`: `python -m pip install numpy Pillow`.

## Getting the most out of it

**Describe what you want to see, moment by moment.** You do not need any technical words. The fastest good request has five short parts:

1. **The game:** "a cosy fishing game", "a fast arena fighter".
2. **What happens, in order:** "the line goes tight, the water bulges, the fish bursts out, drops hang in the air for a blink, then it lands in the basket."
3. **How big it should feel:** something you do a hundred times, or the best moment of the match?
4. **How it should make people feel:** proud, scared, calm, lucky.
5. **A picture or a clip,** and what you like about it: "this one for the colours, that one for how heavy it feels."

> Cosy fishing game. When you catch a rare fish: the water glows first, everything goes quiet, then it leaps out turning in slow motion with gold drops, and lands in
> your hands. It happens once an hour and should feel like winning something. Colours like this picture.

**While it works**
- **React to the first picture.** It comes early on purpose. "Wrong direction, more like this" costs a minute then and an hour later.
- **Point at the exact spot:** "the last hit looks flat", "the start is too slow". That works far better than "make it better".
- **Say what you love, too.** It stays in, and is remembered for next time.
- **Not sure?** Ask for two or three quick sketches and pick one.

**To go faster and spend less**
- One thing at a time, one chat for each. Finished? Type `/clear`; Seer keeps notes in the project, so the new chat knows where things are.
- Build the thing people see most first. Get one moment right, then ask for the rest in the same style.
- Tell it your Claude plan once. On a small plan it does one piece after another instead of several at once.
- Leave out what you do not care about: it chooses, and says what it chose. Write down only what must be so.
- Correct something once and it is saved as a lesson for all your projects.

## Your files

- `~/.seer/lessons.md`: what you have taught it, used on every project.
- `.seer/style.md` in a game's folder: that game's look.
- `.seer/map.md`, `.seer/history.md` and `.seer/now.md`: where everything is, what changed, and where to go on.

## Credits

The VFX references, Luau runtime and texture tools are adapted from RoClicks'
`roblox-vfx` skill and TabooHarmony's Roqer skills, both MIT. Their licenses are in
`skills/vfx/`. Some of the sizes and checks in `ui` were learned from RoClicks' `roblox-ui-maker` (MIT).
