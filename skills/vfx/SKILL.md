---
name: vfx
description: Builds high-quality game visual effects with textures and flipbooks rendered in Blender, layered in the engine and checked frame by frame. Use for any effect in any kind of game: pickups and rewards, harvest and crafting, water, weather, dust, footsteps, creatures, vehicles, portals, menus, fire, smoke, magic, sport, hits, slashes, explosions, trails, auras, camera shake, particle textures and flipbooks, for "make it juicier" or "the effects look basic", and for matching a reference clip of an effect. Engine steps are written for Roblox.
---

# VFX

**These rules serve the user's idea, not the other way round.** Something new or unusual? Look up references, learn the style of their game, and give it full effort: see `art-direction`.

Load the `art-direction` skill first: it holds the user's lessons, the project's
style, and how to pick a target. `SK` is this folder.

**Then read `BUILD.md`.** It has the order of work, the card to fill in before building, and the rules QA already agrees with.

**Then open `styles/torn-light/README.md` and its stills,** unless the user, their picture or the game asks for another look: it is the default style.

**Then open `approved/README.md`:** work the user has approved, with stills and code, and the layers every effect gets in every genre.
Hard rules, always:

- Add by default: more layers and small touches than were asked for, as long as each makes the picture more beautiful and play stays smooth. Where the user was specific, do exactly that.
- Nothing goes to the user that looks thinner, for its size and mood, than the approved work beside it. Compare the two pictures first.
- No bare see-through shape as the main thing, no evenly spaced pieces, no moment whose effect comes after the moment.
- Look at every new particle picture in the game: one drawn for a mesh shows up as a plain rectangle.
- Bright shapes need something dark behind or inside them.
- Never write an asset id you have not checked.

**This is a way of working, not a library of effects.** It gives you the questions, the tools
and the checks. Every effect is designed for its own move and game. Code nobody sees (clocks,
mesh builders, clean-up) may be reused; shapes, textures, timing, colours, camera moves,
sounds and damage are made new. Habits from coding skills such as "reuse what exists" or
"the smallest change" do not apply to anything the player sees or hears.

## Any kind of game

Combat is one genre among many. Start from what the player does in this game and what should feel
good about it; "impact" is whatever that moment is. The same steps, layers and checks apply.

| Game | Moments that need an effect | The feeling, and what changes |
|---|---|---|
| Farming, cozy | seed goes in, watering, a crop pops ripe, harvest, coins, rain, seasons | warm and generous: rounded shapes with leafy, lightly nicked edges, soft pops, bouncy easing, leaves and soil in the crop's own colours |
| Riding, racing | dust and clods under feet or tyres, skid, boost, jump landing, wind | speed and weight: size follows speed and mass, thrown backwards, colour of that ground |
| Building, tycoon | place, upgrade, machine running, money, unlock | satisfaction: quick snap, a sparkle that travels to where the reward goes |
| Exploring, story | weather, fireflies, portals, secrets, a new area | wonder: slow, large, sparse, leading the eye |
| Horror | breath, flicker, something moving in fog | restraint: mostly dark, a little wrong, never pretty |
| Sport, party | goal, perfect timing, streak, confetti | celebration: readable in play, big only when it counts |
| Menus, rewards | open, equip, level up, rare item | clarity: short, on the button or item, never over text |
| Combat | swings, hits, abilities | force: wind-up, strike, freeze, follow-through |

Silence, freeze frames, screen flips and damage to the world are tools for violent or huge moments.
A calm game gets its "wow" from timing, colour, living detail and how the world answers.

## Steps

1. **Know the game, then the scale** (`art-direction`): its genre and mood, how grand this
   moment should feel in it, and where the player sees it from. That sets size, palette and timing.
   Then name the feeling it should give the player and the people around them.
2. **Pick the target.** Given a clip: `python SK/scripts/clip_frames.py`, then
   `references/vfx-reference.md`.
3. **Go all out on shape, and plan the second wave.** See "Shapes and secondary effects" below.
   Do this for every effect, however small.
4. **Plan the layers** before building, starting from the one frame people would
   screenshot: build-up, flash, body, secondary,
   smoke or residue. Mark what is dark, not only what glows. Then list the **extras** nobody
   asked for (`art-direction`): rising wisps, stray strokes, floor light, drifting sparks.
5. **Plan how it touches the world** (next section). Do this before textures: it often
   decides where the effect happens and what the best frame is. If it breaks anything, work
   that out with `references/vfx-destruction.md`.
6. **List its events once, for eyes and ears.** Write every visible event with its time, and beside
   each the sound it makes (`sfx` skill). Sound is part of every effect unless the user
   says no. Planning both together shapes the timing: silence before a hit needs a held picture.
7. **Make the textures.** Render the body layers in Blender (below). Draw simple
   ones (glints, rings, specks) with `layer_textures.py` or
   `vfxtex.py`. Do not settle for built-in
   particle textures.
8. **Look at every sheet** before using it: `python SK/scripts/vfxtex.py check
   <sheet>`, then open the image. The check finds broken sheets, not ugly ones.
9. **Build it in the engine**, held still at 4-6 moments, close up and from the
   player's camera. Finish **one moment** first, then the rest. Run `check_film.py`, then the `qa` skill.
10. **Build and time the sound** with the `sfx` skill once the picture's timing has settled, so each
   hit lands on its frame. Retime it whenever the picture changes, and check both in one recording.
11. **Upload** only settled textures, in one batch, after saying how many: uploads
   are moderated and cannot be undone. Then check it once in a playtest.

## Shapes and secondary effects

**No basic shapes.** A plain arc, ring, coil, cone, ball or box is a placeholder, never a layer. Draw
shapes that look made by a hand or a force: dry brush strokes with bristles and gaps, hooks, broken
zigzags, thorns, torn edges, ink splatter, shattered stars, licks, claws. Each repeat is a new drawing.
The default style, Torn light, draws these as ragged surges, licking flames and torn scraps. In another style, find the same richness: curling washes and
petals for painterly magic, sparks, grit and steel glints for realism, fat puffs and popping stars for a cartoon.

**One path is never the whole effect.** A sword swing is not one arc, and a harvested crop is not one pop. Unless the user asks for a
single clean line, every action sets off a second wave, each part a beat after the last:

| When | What |
|---|---|
| With it | the main shape, its hard edge, wind dragged behind it |
| 0.03-0.1 s after | strokes at other angles, a thinner echo of the cut off its line, a zigzag crack, splatter behind the target |
| 0.1-0.3 s after | flecks bursting open and getting finer, dust from the real floor, scuffs where the weapon passed low |
| 0.5-1.3 s after | tiny motes drifting on a slow swirl, marks closing, the last wisps |

- **Mix three sizes:** one big mass, several middle strokes, dozens of tiny bits. Most effects lack the last.
- **Misses and movement count too:** a swing in empty air, a dash, a footstep and a weapon switch each get their own.
- **Busy, not messy:** the main shape stays the largest and darkest, and all of it is gone in about a second.

`references/vfx-drawn-meshes.md` shows how to draw these in Blender and use them with no uploads.

**Light that comes after.** The slice is not the end of the slice. In the user's reel the edge has gone by and light is still
catching up with it. Give every stroke this layer, each stroke its own version of it:
- *licks*: tongues of light on the same path, 0.05-0.15 s late, slower than the edge, leaning back, floating off and burning away from the tail;
- *threads*: two to four hair-thin arcs beside the path, each 0.08 s later than the last, some running the other way;
- *motes*: a few small soft lights that wink, rise and hang about for up to a second;
- a soft pulse of real light and a very quiet sound when they pass.
They overlap the start of the next stroke, which is what makes a combo feel like one movement and not seven pictures.

## How does it interact with its environment?

Always ask this. An effect that leaves everything around it untouched looks pasted on
top of the game. Answer each row before building, even if the answer is "nothing".

| Ask | Examples |
|---|---|
| **What does it touch?** | a blade meets the floor and pillars, a blast meets walls, a ball meets clay or grass |
| **What mark does it leave?** | gash, crack, scorch, frost, puddle, footprint. It opens as the hit arrives, glows, cools, then fades |
| **What comes loose?** | chips of that same material, dust, leaves, sparks off metal, splashes off water |
| **What reacts?** | grass bends, cloth and hair blow, props shake, lamps flicker, smoke is pushed aside |
| **What does it light?** | its colour on nearby surfaces and characters, with shadows thrown outward |
| **What is left after?** | how many seconds the marks last, and how they go: never a sudden pop |

- **Find the real contact points.** Raycast along the effect's own path and put marks
  where it hits, turned to that surface. Never place them by hand for one map.
- **Time it to arrival.** The far wall is cut when the blade gets there, not at the start.
- **Match the material.** Use the hit part's colour and material for its chips and dust.
- **Match the scale.** A small hit gets a puff of dust and a faint mark for a
  second. A world-ending move breaks the whole place. Measure both widths and compare them.
- **Go all the way through.** A blade that passes through a pillar cuts every side of it,
  with real depth. A mark on part of one face looks like a sticker.
- **Clean up.** Marks have no collision and a limit on how many exist at once.

### Should this be distorting anything you see? Yes or no.

Ask it for every effect and write the answer down. If no, move on. If yes:

| Cause | What the view does |
|---|---|
| **Heat** | the air above and behind it wobbles and rises |
| **A cut through space** | the view splits, shifts or changes colour along the slash line, then snaps shut |
| **Speed** | things around the mover stretch and smear along the path |
| **Gravity** | light and objects curve toward the middle, as around the black hole |
| **A tear or impact frame** | colours inside the shape flip to their opposites: blue to yellow, white to black |
| **Shockwave** | a thin ring bends the view as it passes, for a moment |

Roblox has no custom shaders, so nothing there truly bends the screen. What to use instead:

- **A window, not a warp:** fill the cut with a dark or recoloured picture that has a hard, thin
  bright edge. The clip in `vfx-style-ink-and-light.md` sells its cuts this way.
- **Flip the colours:** `ColorCorrectionEffect.Contrast = -2` inverts the whole screen for a frame or two.
  For one shape only, see `vfx-style-ink-and-light.md`.
- **Bake it:** bend the picture itself before it goes in, as `render_blackhole.py` does.
- **Move the real things:** stretch, shift or bend nearby stones, stars and sparks along the pull.
- **Use the camera:** a quick field-of-view kick, short blur and speed lines for speed.
- **Glass parts did not work** when tested: no visible bending, and every particle behind the
  glass disappeared.

Unity and Unreal can bend the view live with a distortion shader. Keep it brief everywhere, and
never over something the player must aim at.

### Is it destructive to the map?

**Damage must make sense for its cause, match the effect's size, and belong to this effect only.**
`references/vfx-destruction.md` is how to design it.

Decide the level on purpose, and say it to the user in one line. Take it from the move's scale
and what the game needs, and ask when it would change how the game plays.

| Level | What happens | Use for |
|---|---|---|
| **0 None** | light, dust, wind only | small hits, pickups, anything seen constantly |
| **1 Surface** | scorch, scratch, crack, ball mark | medium hits |
| **2 Deep, temporary** | real cuts, craters and missing chunks that heal in 4-8 s | big moves (the usual choice) |
| **3 Broken, temporary** | pieces fall, then rebuild | cinematic moves, only if the user wants it |
| **4 Permanent** | the map stays broken for the round | only when the game is designed around it |

- **Levels 0-3 are drawn on each client.** The real part keeps its collision, so players
  never fall through a hole or lose cover. Level 4 is a gameplay system: the server owns it.
- **Keep it standing** unless the user asked for collapse: leave a core inside a deep cut.
- **Material decides the damage.** Stone chips and chars, wood splinters, metal glows and
  bends, glass shatters, grass and dirt throw up clods.
- **Say what cannot be damaged:** spawns, goals, court lines, UI signs, other players.
- **Plan the repair too.** It heals visibly (fades or grows back), never pops, and goes back
  to normal if the effect is interrupted or played again.
- **In Roblox,** `GeometryService:SubtractAsync` on the client can remove any shape you design
  from a real part, prepared during the wind-up. Nine pillars took under 0.2 s on a PC. It
  handles anchored Parts up to 80 studs; anything else falls back to a surface mark.

## Rendering in Blender

Runs in the background, without touching a Blender window the user has open:

```
blender -b --factory-startup -P SK/scripts/render_fx.py -- <effect> --out <folder>
```

| Effect | What | Good for |
|---|---|---|
| `explosion` | simulated fire turning to smoke | blasts, fireballs, muzzle smoke |
| `vortex` | energy ribbons around a core | charge-ups, auras, portals |
| `slash` | a crescent that sweeps and tears | swings, claws, wind cuts |
| `firepuff` | one rolling fire billow | explosions built from 20-40 small puffs |
| `smokepuff` | one lit smoke billow | smoke, dust, aftermath |
| `nebula` | layered shells of glowing threads | supernovas, magic gas, space clouds |
| `star` | the boiling face of a sun (`--grid 2`) | suns, plasma orbs |

Two more scripts draw whole scenes:

| Script | Makes |
|---|---|
| `render_sky.py` (run in Blender) | six seamless space sky faces; `--galaxy` makes a spiral galaxy picture instead |
| `render_blackhole.py` (plain Python) | a black hole with truly bent light |

`--cutout` on `render_fx.py` also saves a version with real transparency. BillboardGuis and
SurfaceGuis need it: an additive sheet shows there as a black square.

- `--palette "#dark,#middle,#hot"`, `--seed N`, `--grid 2|4|8`, `--name`, `--blend`
  (also saves the .blend). For the explosion, `--resolution 64 --samples 24` is a
  quick draft; the defaults are for the final sheet.
- On Windows Blender is usually `C:/Program Files/Blender Foundation/Blender
  <version>/blender.exe`. Tested with 5.3.
- **These are starting points.** For anything else, copy a scene function into the
  game's own script and change it: the effect should look designed for its move.
- One sheet is one layer. A finished effect combines several with sparks, a flash,
  dark shapes, light and camera.

## A worked example, not a library

Read it to learn how the parts fit together, then design your own. Take the plumbing if it helps;
do not hand the user one of these effects, or a recoloured one, as their effect.

`templates/Showcase.client.luau` plays four complete effects with keys and slow
motion: build-up, impact frames, lights with shadows, debris, shake and aftermath,
all on one clock. Read it before building a big effect, and use it as the user's test
range. It also builds jagged
rocks, twisting ribbons and a blade as meshes while the game loads, with no uploads.
`scripts/luau_globals.sh` names every helper a Luau file calls that does not exist. Run it before each test: the compiler lets them pass and the effect dies halfway.
`scripts/check_film.py` checks a film for pops, flashes, dead moments and sound faults, and cuts a strip of every impact.
`scripts/layer_textures.py` draws its glow, flash, spark, ring, dust, scorch
and magic circle.

### Cinematic moves

For an ultimate or any move that takes over the world. `effects.supernova` in the showcase is one
example of how the beats connect: gather, ignite, void, black hole, silence, blast, ruins.
Write your own beats from your move's idea.

- **One shot per beat** (`film`), each with one subject. Give a Skip button and a free camera.
- **Save the world first, always put it back** (`keep`, `normalWorld`, `clearNova`): sky, light,
  floor, camera. Test by starting another effect halfway and by skipping.
- **Every stage grows out of the last one.** Something from the old stage must turn into the new
  one: the galaxy spins faster, squeezes to a white-hot core, and the black hole opens inside
  that core, in one camera move. If one thing fades out while another fades in, it is not a
  transition. `galaxy()` in the showcase drives both sides from one clock.
- **Hide a sky swap** behind a flash, a cut to black, or something passing the camera.
- **Silence before the biggest hit.** Under half a second of black with one point of light.
- **The finale must beat the middle.** Put the two frames side by side before calling it done.

## References

| File | Load when |
|---|---|
| `BUILD.md` | always, first |
| `LESSONS.md` | always |
| `styles/torn-light/README.md` | always, unless another style was asked for: the default look, with stills, layers, colours and mistakes |
| `references/vfx-design.md` | medium and showcase effects: palette, dark layers, brightness, timing |
| `references/vfx-craft.md` | building in Roblox: runtime, properties, layer skeletons, checking |
| `references/vfx-textures.md` | drawing, previewing and uploading textures |
| `references/vfx-rendered-flipbooks.md` | writing your own Blender scene |
| `references/vfx-motion.md` | projectiles, trails, beams, slashes, auras |
| `references/vfx-mesh-shapes.md` | crescents, shockwaves, domes as meshes |
| `references/vfx-drawn-meshes.md` | brush strokes, torn cuts along a weapon's real path, splatter, flecks: hard-edged shapes with no uploads and no blur |
| `references/vfx-real-water-fire.md` | realistic, not painted, water, fire, smoke or explosions: simulating them in Blender, the fire rules, what failed |
| `references/craft-fire-water-ultimates.md` | fire, water, smoke, big bursts, or any long showpiece moment |
| `references/vfx-destruction.md` | anything that marks, breaks, melts or moves the world |
| `references/vfx-camera-world.md` | shake, impact frames, lights, craters |
| `references/vfx-reference.md` | matching a reference clip |
| `references/vfx-openings.md` | portals, rifts, cuts in space, mirrors, shattering glass, time that rewinds |
| `references/vfx-style-ink-and-light.md` | only when this style is wanted: black shapes against white-hot light, freeze frames, unlike strokes |
| `references/vfx-style-world-light.md` | only when this style is wanted, for ultimates and dark or cosmic magic: the sky and floor darken, then flash |

## Rules

- **Finish with `qa`, every time,** and look again after the last fix. Not checked means not done.
- Effects are layered particles, beams and trails. A mesh is one layer of an
  effect, never a cluster of balls standing in for smoke or fire.
- **Solid things are solid.** Blades, ribbons, rocks and shockwaves are real meshes with
  thickness (`meshFrom` in the showcase). Only fire, smoke, sparks and glows are sprites,
  spread through a volume so they have depth.
- **Never blurry.** Uploaded pictures are compressed. Hard edges are meshes, soft things are pictures, and both are
  checked at full size in the game.
- Every effect has something dark in it, or its bright parts will not read.
- White is for the heart and the hottest instant, not large areas.
- Only the hottest layer adds light. Glow comes from blurred, stepped-colour copies of the shape itself, never from a round soft blob alone.
- Effects play on each client; the server only says which one and where. Gameplay
  never waits for an effect.
- Keep phones in mind: big see-through layers cost the most.
