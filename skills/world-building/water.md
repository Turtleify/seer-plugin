# Water

## Look first

Calm lake, tropical shore, open Atlantic and flood are different things. Collect video of the right one and note: how long the waves are against
how high, how dark the deep part is, where light comes through, what the foam does after the crest, how far away the horizon disappears.

**What the best do.** Rare's talk on *Sea of Thieves* (SIGGRAPH 2018, https://doi.org/10.1145/3214745.3214820) describes: many waves summed; a dark deep colour and a
bright scattered one, mixed by view angle, sun and wave crest; foam born on crests and around things, then left to fade. Surf games in Roblox get far with
long smooth swells, near-black navy, teal light through crests, torn foam with holes, and warm haze. How those are built is not public; do not claim to know.

## The sea you see: `Ocean.luau`

```lua
local sea = require(Ocean).start({ level = 0, state = "normal", ground = place, foam = "..", ripples = "..", puff = ".." })
-- uploaded pictures: foam = { c = "rbxassetid://..", n = "..", r = ".." }, ripples = { n = "..", r = ".." }; the same for Inland, with calm = { n = ".." }
sea.state("storm", 20)      sea.height(x, z)      sea.flow(x, z)      sea.normal(x, z)
```

- **Few triangles, much light.** 48 x 48 points around the camera, five waves; the small ripples are only a normal map. About 4 ms a frame on a PC.
- **Translucent:** near shore you see the sand; deep water is dark; crests glow teal. All of it is painted on the points.
- A mesh ends at 2,048 studs, so flat sheets carry the colour to the horizon and haze hides the join.
- A colour picture on a SurfaceAppearance hides painted colours. Use only normal and roughness on the water, and a second thin sheet for foam.
- Painted transparency works only when the part's own Transparency is a little above 0 (0.02).
- Too strong a ripple map looks like tinfoil, too shiny like salt. Lower the normals first, then raise the roughness.
- Ripple picture: add up many small smooth waves that mostly run one way (`ground_textures.py ripples`). Folded or ridged noise draws worms, very fine noise looks like TV static, and too much depth looks like gel. Judge it from a swimmer's height and from far out.
- White water wherever the sea meets a cliff. Without it, rocks look pasted in.
- `DoubleSided`, so there is a surface to look up at from below.
- The time comes from the server clock, so every player sees the same wave.

## The sea you feel: `Water.luau`

```lua
local water = require(Water).start({ sea = sea, bodies = inland.bodies, puff = "..", ring = ".." })      water.float(crate)
```

Wade: slower with every step deeper, kicks of spray, the surf shoves your legs. Deeper: you swim on the real wave, the swell carries you there and back, a leap out makes a splash,
dive with C. Rings and a foam trail follow you, and the camera under water sees teal and not far.

- **Leave the engine's own water out of the sea** (`"sea_water": false` in the plan). It holds swimmers at its own flat level, however high your wave is.
- Swimming uses the Humanoid's own `Swimming` state, so each avatar's swim animations play by themselves. Switch off `Freefall`, `Running`, `GettingUp` and the like meanwhile, or
  it leaves the state at once. Keep `FallingDown` off always: surf should shove, never knock flat.
- Height is held by a `LinearVelocity` on one axis, so rocks and the sea bed still stop you. The drift moves the character directly.
- With no engine water there is no drag: slow the swimmer yourself, or one leap glides on for ever.
- Loose things need gravity cancelled while they float.

**It runs on each player's own screen.** For fair play in a match, check positions on the server. Boats need the same height function on whoever owns the boat.

## Size decides the waves

Wind needs room and depth to build a wave, so the same wind gives a pond almost nothing and an ocean hills. `Inland.waves(width, wind)` works it out (a standard
wind-wave formula; it reads a little high for small waters).

| Water | Looks like | Feels like |
|---|---|---|
| Pond, to about 60 studs | a mirror with a shiver, reeds, lily pads, rings from every touch | still |
| Lake, 60 to 400 | low short ripples all going one way, small laps at the bank | hardly moves you |
| River | the surface runs, white only where it drops, squeezes or hits rock | pulls you downhill |
| Shore | the swell slows, bunches up, steepens, breaks, runs up the sand and drains back | shoves in, sucks out |
| Open sea | long, wide, slow hills, small foam on the crests | lifts and sets you down |

**Shore is not open sea.** `world.py` works out how long a wave needs to reach every spot, so crests bend round the island and arrive in line with each beach; `Ocean.surf` breaks them where
the water is about as deep as the wave is high.

## Rivers only go down: `Inland.luau`

```lua
local inland = require(Inland).start({ ground = place, foam = "..", ripples = "..", calm = "..", puff = "..", ring = "..", wind = 7, sea = sea })
```

- The bed never rises, from the source to the sea. `world.py` cuts it and fails the plan if it does.
- **Steep means steps, not a slide.** Real mountain streams fall in stairs: pool, drop, pool, 1 to 4 widths apart; gentle ones wind, with deep and shallow by turns.
- Every river needs a source (lake, spring, snow) and an end. A lake's surface is level and its rim holds it, except where the river leaves.
- Falls: clear at the lip, white further down, mist and rings at the foot, louder the higher they are.

**Where waters meet, both change.** A river mouth or a waterfall calls `sea.stir(x, z, power)`: the sea there turns white and restless, rings run out and swimmers are pushed off shore.

**Memory:** about eight growing meshes fit in one client, and live pictures count too. Each script frees its own in `stop()`; wait a few seconds before loading the next.

## Test it with real keys

Walk in, swim out, let go of everything for ten seconds, leap, let go again, dive, come up, swim ashore. Log height against the wave four times a second: at the surface the difference stays under about 1.5 studs.
Letting go of all keys is the test that finds the endless glide.
