---
name: world-building
description: Plans and builds places for games - terrain, islands, mountains, rivers, oceans and water you can swim in, forests, caves, towns and whole maps - from looked-up references to a checked, dressed, lit and sounding world. Use for "make a map", "build terrain", "make an ocean", "make the water better", "add trees and rocks", "the world looks empty/flat/fake", landmarks, paths, level layout, map performance and distance detail. For one house or prop use modeling; for light alone use shaders.
---

# World building

**These rules serve the user's idea, not the other way round.** **Not done before? Look up the best way to build it first,** then references and the style of their game, and give it full effort: see `art-direction`.

Load `art-direction` first for the style and the user's lessons. `SK` is this folder. Every game kind needs places: a farm, a race track,
a haunted hall and a battlefield are planned the same way, only the answers differ.

## 0. What do they really want?

Two things before anything else: **which kind of job is this, and which style is already there?** Read the open place first, then ask only what it cannot tell you, all in one short message.

| The request | Find out | Then |
|---|---|---|
| **A new map** | What is the game about? How do players move, how many at once, how long is a round? How much space does that need? What mood, any example? What must be in it? | Sections 1 to 10, whole |
| **A makeover** of their map | What style do they want? What has to stay: layout, spawns, paths, anything scripts use? | Keep positions and names, change shapes, surfaces, plants, light. Before and after from the same cameras |
| **One more thing** (a bridge, a pond, a new area) | Usually nothing. Study the map instead | Match it, see below. Touch nothing else |
| **Weather or season** (rain, snow, hail, wind, fog, storm) | How strong, does it come and go, may it change play (slippery, slow, hard to see)? | It happens to the whole place, see below |

No answer possible? Choose the likeliest, say so in one line, and go on. Never ask what a look at the map answers. Never rebuild a map when a detail was asked for.

**Match what is there.** Unless they ask for another style, a new piece should look as if the same person built it on the same day. Measure four or five neighbours first:

- shape: blocky parts, smooth meshes or low-poly; how many triangles; sharp or rounded edges; how big against a player
- colour: the real `Color` values, how saturated; reuse their colours instead of picking near ones
- surface: which materials and own variants; plain colour, painted or photo-like
- light, how worn things are, how dense the detail is, how names and folders are organised

Put the new piece beside an old one and take a picture. If a stranger can point at the new one, it is not done, even when it is the prettier one: twice the detail of its neighbours is wrong too.

**Weather is not only particles.** It fits the style (soft round flakes in a cartoon place, thin streaks in a realistic one), and the place answers it:

- Rain: darker, shinier ground, rings on every water, drips from roofs, streams fuller and louder. Snow: settles on what faces up, muffles sound, breath and footprints. Hail: bounces, rattles by what it hits. Wind: one direction for trees, grass, smoke, flags and waves.
- Sky, haze and light change first, then it starts; it fades out the same way. None of it falls under a roof: cast a ray up from the camera.
- It stays around the camera, not over the whole map, and has its own sound.

**A kind of place never built before** goes in this order. Do not start at the scenery.

1. **What does the player do there, and how fast?** Read it from the game: speed, turning, jump height, camera distance, how many at once. Not there yet? Agree on rough
   numbers. This shapes the land; the real place only dresses it. A true glacier is nearly flat, and useless for surfing.
2. **What is the real place like?** References of the place *and* of games with the same movement (section 1). List 5 or more features that belong only there.
3. **Give every feature a job in the game.** A table with two columns: feature, what it does for the player. No job? Then it is background, and gets background detail.
4. **Name what will go wrong with this place,** and plan the cure: a desert is boring and flat at noon, snow hides its own bumps, a cave has no landmarks, a jungle hides the way.
5. **Grey shapes first, and play them.** Move through at full speed. Fun and readable in grey? Then dress one small area completely, show it, and only then spread it.
6. **What does the ground answer?** Sand, snow, mud, ash, metal: what flies up, what mark stays, what it sounds like. Players see that more than any mountain.

`starter/places.md` has two worked examples: the same method giving a huge desert and a glacier for snow surfing. They are thinking to follow, not maps to copy.

**Start from what is already worked out.** `starter/README.md` holds ready textures, a finished island plan, the script that puts a whole place together, and notes on
many kinds of places. It saves the first hours. Then change it until it belongs to this game: nobody should be able to tell two Seer games apart by their rocks.

## 1. References come first. Always

**Nothing is built before pictures have been looked at**, however simple the request and however well you think you know the subject. From
memory, every island and every sea comes out average.

1. Search pictures of the **real thing** (3 or more) and of the **best games** that did it (2 or more). Moving things such as water need video.
2. Open them and look. For each, write what you see in numbers and plain words: how wide against how tall, slope angles, where plants stop,
   the 5 main colours, how far you can see, what the light does.
3. For a hard subject, find how the best was made: talks, papers, developer posts. Say what is known and what is a guess.
4. Name the **three things that make it recognisable**. They get most of the work, and QA checks for them.
5. Copy the look, never the files. A named game sets the target; the shapes, pictures and layout are your own.

No search available? Say so, and ask the user for one picture.

## 2. Plan the place before any detail

Write these down first; ten minutes here saves a day.

- **What do players do here,** and how long does a walk take? Characters run 16 studs a second. Paths 10-14 wide, doors 7 tall, a jump clears 7.
- **One landmark** you see from almost everywhere, and what frames it. From spawn, something interesting is in view at once.
- **A route with a rhythm:** open, narrow, open; a reveal after each turn; a goal always in sight. Paths, rivers and ridges lead the eye.
- **Heights:** three clear levels at least. Flat with bumps on it is not a landscape.
- **A story:** who was here, what did the weather do? One wreck or bridge says more than fifty rocks.
- **Hero pieces and a kit.** Two or three unique, detailed things; everything else from a small set of pieces that repeat, turned, resized and recoloured.
- **The edge:** what stops players and what do they see past it?

Block it out grey, walk it, fix the plan. Only then dress it.

## 3. Terrain: `scripts/world.py`

A written plan (JSON) becomes terrain, previewed and checked in about ten seconds without Studio. `--example` prints a small plan.

```
python -X utf8 SK/scripts/world.py PLAN.json -o OUT                 pictures and checks
python -X utf8 SK/scripts/world.py PLAN.json -o OUT --pack --studio  also a module Studio can load at once
```

It draws land, ridges, peaks, cuts, arches, rivers, beaches and paths, breaks them up with warped noise (fBm and ridged) and erosion, then
paints by slope and height. It fails on: no way to a goal, no room at spawn, a hidden landmark, a tabletop, one single colour. **Fix the plan, not the check.**
Python older than 3.14 needs `python -m pip install zstandard` for `--pack`. For a real game: `starter/Place.client.luau`.
In Studio `World.luau` builds a 1,024-stud island in about two seconds: `require(pack.Build)(origin, { variants = .. })`. On clients use `only = "data"`
for the same heights and places without terrain.

Know about Roblox terrain: a cell is 4 studs, so nothing thinner than 8 survives (use meshes for thin things). Grass blades grow only on `Grass`. A
raycast in the same frame misses new terrain. Own materials go in slots 23-63.

## 4. Surfaces: procedural textures

Avoid Roblox's own pictures; everyone knows them. `ground_textures.py` makes seamless ones from noise: colour, normals and roughness for rock, strata, soil,
grass, sand, foam, ripples, spray and rings. **Procedural texture** means exactly that: made by maths, so it never repeats visibly, belongs to nobody and can be tuned.

- Break up large surfaces on three scales: big stains, middle patches, fine grain. Change hue and brightness slightly from piece to piece.
- One style for all: with low-poly plants the ground needs broad, soft shapes too. Photo-like noise beside flat leaves looks like two games.
- Rock should be a clear step lighter than the sea and the shade, with a darker wet band at the waterline, or cliffs turn into one dark wall.
- Worn light edges, dark cracks, moss on top, wet at the waterline. That is what makes a rock look old.
- **Keep colours calm.** Measure: grass in a photo is around 35-45% saturated. If the picture looks neon, change your colours before touching the grading.
- Preview without uploading: a MaterialVariant refuses local pictures, but takes a baked one:
  `CreateEditableImageAsync` -> `CreateDataModelContentAsync(Content.fromObject(image))` -> assign to `ColorMapContent`, then destroy the image. A
  SurfaceAppearance is the opposite: it wants the living EditableImage.
- Set terrain slots on each client too (`SetMaterialSlot`), or some players see Roblox's own rock.
- A Studio that has been open for a long session can stop drawing own materials: all of them turn plain, even a test checker, while Roblox's own still show. Restarting the playtest does not help; **closing and reopening Studio** does. Check it before changing any texture: open a second, empty Studio and put one baked checker on a part. If it shows there, the textures are fine. Saving the user's place first needs their yes.
- Studio remembers a picture by its address. A changed file needs a new name, or you will be judging the old one.

## 5. Water

Read `water.md` for any sea, lake or river. Short version: `Ocean.luau` is the sea you see, `Water.luau` the sea you feel. **Water nobody can
feel is a picture**: whoever can reach it must float, drift, splash and leave a trail.

## 6. Plants, rocks and set pieces: `nature_kit.py`

Low-poly shapes. Leaves are cards cut from one small painted sheet, the rest is coloured on its points: a tree is about 1,000 triangles close up, 400 further away. It is a starting
kit. Change shapes and colours to fit the reference; a palm beach and a dead forest should not share trees.

- Roblox hides the back of a face, Blender shows it. Turn leaves outward, or set `DoubleSided` on grass and flowers.
- `SmoothPlastic` shines. Painted pieces need a white roughness picture (the preview script adds it).
- Rocks wear the same material as the cliff they fell from. Sink them a third into the ground.
- Vary each one: size 0.6-1.6, turn, a little hue. **Keep every tint at or below 1**; above it a part's colour wraps to 0 and a tree turns emerald.
- Plants grow in groups with clearings, fewer on slopes, none on paths. The plan's `props` do this. 
- A cut-out picture hides painted colours: tint those pieces with `SurfaceAppearance.Color`. Never destroy the models others are cloned from, or later copies lose their leaves' picture.

**One wind moves it all: `Wind.luau`.** `wind.set(speed, turn, seconds)` goes from a breath to a storm. Gusts travel over the land: grass bows, trunks lean a little and slowly, **leaves
rustle by themselves** (each crown is three sets of leaves that sit through each other and shiver out of step), dust, mist and clouds follow, and the leaf sound swells in the same moment. Grass must not
out-move the leaves above it. Call `sea.state` with it for a storm.

**Solid or not.** What looks like it would hold you holds you: rocks, cliffs, stumps, trunks, bridges, wrecks. What would give way does not: grass, flowers, bushes, reeds. `place.solid` makes the invisible
bodies: plain cylinders for trunks, the model's own shape for things people climb.

**Underfoot: `Steps.luau`.** Each step sounds like its ground (grass, sand, wet sand, stone, dirt, wood, water) as the foot in the picture lands, throws up a little of it, and leaves prints in sand until the
sea wipes them. Harder landings do more of it. A new surface is one row in `Steps.KINDS`.

### Rocks and water that belong there
A fresh judge named these first, so check them yourself:
- **Loose rocks wear the ground's colours with a picture made for close by.** `rock` is for whole cliffs; from ten studs away its brush strokes look like cloth. `stone` has chipped faces and cracks: use it on Boulder, Cliff and Stones as a MaterialVariant with `StudsPerTile` about 20. A material on a mesh goes by that number, not by the mesh's own mapping. Blocks without a picture beside a textured cliff look like plastic.
- **A rock lies in the ground, not on it.** Sink it by a third. A separate heap of sand round its foot shows its cut edge: don't.
- **Rock in water:** a wall must not meet it in one straight line. Put fallen blocks of different sizes at the foot, half under.
- **Foam has places:** crests, shore, rocks, falls. A web over the whole bay looks like a storm and hides how the colour changes with depth.
- **Cliff walls:** vary the size of the blocks, lean them a little, cut their corners. Straight equal blocks look like crates or a ruin.
- **Two waters never meet in a line.** The river starts well inside the lake and fades in while the lake fades out; at the sea it fades under foam. No visible side edges.
- **A waterfall is torn at its sides** and held by rocks at the lip and the foot. Pure white foam burns out in full sun: tint it a little blue-grey.

## 7. Detail where the player is

**Light to run is part of the look.** Read `light.md` while planning: how big games do it, Roblox's limits, what each part cost here and how to measure. Short version: shapes, textures and light are cheap; what a script moves every frame is not.

| Distance | Show |
|---|---|
| Around you, to about 150 studs | full models, grass, flowers, small stones |
| To about 420 | simpler models, no small things |
| Beyond | flat pictures of the same tree; the haze hides the change |
| Horizon | haze, sky, a silhouette or two |

`Layers.luau` does this for scattered things on the client, a little each frame. Collision comes from simple invisible parts on the server. For big things placed in Edit use
Roblox's own: `Model.LevelOfDetail = SLIM` with streaming on, one model per group of neighbours; `RenderFidelity = Automatic` on meshes.

## 8. Light and air

Use `shaders`. For places: a low side sun, haze coloured like the horizon, distance paler and bluer, shade that is a colour. Set the light before judging any texture.

**Put the sun where the place needs it.** Try some twenty sun positions, cast rays from the spots players look at (beach, spawn, path) towards each, and count how many are lit. Here a late sun behind the hill left both beaches in the shade (5% and 0% lit) and the sand looked like cement; a low morning sun from the sea lit 96% and 100%, with the forest at 91%. Keep the sun about 30 to 45 degrees high, for long shadows.

## 9. The place makes the sound

`Ambience.luau`: every sound has a source on the map, never one looping track.

- Surf sits on the nearest shore on each side of you and swells with the sea. **A wave is heard when that wave breaks in the picture,** a crash only where it hits a cliff.
- Wind grows with height, a stream gets louder at its nearest bend, birds call from the cliffs by day. Under water everything goes dull.
- Same rule elsewhere: a generator hums from the generator, a market murmurs from the stalls. Choose the recordings with `sfx`.

## 10. Check it: `qa`, with `qa/world.md`

Then hand over with pictures from a player's eyes, and say what was not checked.
