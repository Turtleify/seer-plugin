# Water and fire that look real

Read this when the user wants realistic, not painted, water, fire, smoke or explosions.
Real water and fire are judged by how they move, tear apart and handle light. Colour comes last.

## The mistake to avoid

A big splash made of several splash pictures standing side by side reads as "copy and pasted
PNGs", even when each picture is sharp. Rule: **one event is one body.** The largest thing in the
moment is a single simulated shape that is right from the front, the side and above. Pictures and
particles only come off it. Look at every big moment from all three directions before it passes.

## Water

### 1. The body: simulate, then play it back

Engines cannot run a liquid simulation in play. Run it in Blender (Mantaflow liquid, a FLIP
solver) and bake it:

- **Simulate the cause, not the splash.** `scripts/water_splash.py` lets a heavy mass of water slam into
  a shallow pool. The sheet, its holes, fingers and drops then form by themselves.
- Shape the cause for the move: a long blade-shaped mass that lands moving forward, a jet from below,
  a body falling in. Make a different one for each different event.
- Remove the pool afterwards, so only what rises above it is left.
- Start with `look` (a few minutes) to judge the shape. Only then render.
- A big hit is a crown **and** the jet that shoots up through its middle a moment later.
- **Render it from its own sides, each cut in two:** what is behind its middle and what is in front.
  In the game the two halves stand apart in depth with the character between them, and the game picks the
  side the camera is really on. Two sides are enough: from the far side, mirror the picture and swap the halves.
- Add one render from **straight above** and lay it flat; it takes over as the camera looks down. Without it
  the two halves show as two rows.
- `scripts/water_pack.py` makes the pictures. Two moments per 1024 picture keep it sharp.
- Show one moment at a time and let it keep growing in between, by the splash's real width and height.
  Two moments laid over each other look blurred.
- Small splashes under about 5 studs, or far away, can stay flipbooks.

What failed, so do not repeat it:

| Tried | Result |
|---|---|
| Throwing balls of liquid outward | a hollow ring of goo |
| The simulated mesh, slimmed for the game | broken crystal or crumpled paper: a game mesh has no refraction |
| A camera inside the crown, picture wrapped on a shell | loose water right at the lens fills the view with glass shards |

For seas and swells, move a grid of points with a few Gerstner waves (points travel in circles:
sharp crests, wide troughs) and scroll the surface picture over it.

### Blender settings for water

**Simulation (Mantaflow, liquid domain)**
- Apply the scale of the domain and of every source. *Geometry* flow for one burst, *Inflow* for a stream
  that is switched off later. Give it an initial velocity.
- Things the water hits are *Effectors*; tick *Is Planar* for thin or open ones, and use 6 to 20 sampling
  substeps so fast water does not leak through.
- 64 to 100 divisions to judge shape and timing, 128 to 250 for the final. Fast sources need 5 to 12 flow
  substeps, or the stream breaks into blobs.
- Mesh on, upres 2 to 3. Cache type *Modular* and *Resumable* when data, mesh and particles are baked apart.
- Turn on spray and foam (bubbles only for views under water). They are set to *Halo*, which Cycles does not
  draw: render small, slightly uneven balls of random size instead.

**Cycles material**
- Clear white surface, roughness 0 to 0.008, full transmission, IOR 1.333. Never tint the surface: colour
  comes from *Volume Absorption*, so thin water stays clear and thick water turns teal.
- Mix in a *Transparent* shader with *Light Path > Is Shadow Ray*, or the water throws heavy black shadows.
- Two noise textures of different scale into a weak bump (0.1 to 0.2), 4D, with W moving over time.
- Foam: Principled mixed with Transparent through noise and a colour ramp, so it breaks up unevenly.
- Open sea: the Ocean modifier; keep the liquid simulation for the splash itself.
- What gets wet turns smooth and glossy: lower its roughness where the water touches it.

### 2. Whitewater: a bare body looks like plastic

Each layer must start **where the simulated water is moving fast or breaking**, not at one point.

| Layer | Where | Look |
|---|---|---|
| Spray and drops | the parts that have flown furthest | many tiny, uneven, falling with gravity |
| Foam | crests, edges, landing spots | a web of bubbles that opens into holes as it thins |
| Mist | above the break, late | soft, large, nearly invisible |
| Bubbles | under the surface | only when the camera sees below it |

### 3. Light

Water is clear. Its colour is what is behind it, above it and how deep it is.

- **Depth:** thin is pale and clear, thick turns teal, then deep blue. Never one flat blue.
- **Sky at a low angle:** more reflection at the rim, clearer looking straight in.
- **Bending:** things behind thick water should shift. Without custom shaders, test a glass-like
  inner layer, but check that it does not hide particles behind it.
- **Caustics:** a moving web of light on the floor and on things in shallow water.
- **No black water.** Even in shade it is deep teal, and a thin crest with light behind it glows turquoise.
  Dark waves with solid white caps read as snowy mountains. Foam has holes.
- **One simulation feeds every size.** Cut the small splashes and flying shreds out of the same renders as the big
  one. Pictures from an older method (tufts like grass, square crumples like ice) stand out at once beside it.
- **Drops are torn scraps,** cut from the simulated picture. A round glass bead looks like a bubble.
- **Hard, small highlights.** Wide soft white shine looks like plastic.

Roblox has no custom shaders: depth and sky come from the render,
caustics are a floor picture. Say plainly that these are stand-ins.

### 4. The place answers

The floor gets darker and shinier where water lands, with a ragged edge that dries. **No outline
round a puddle:** that is the quickest way to make it look drawn. Rings appear where drops fall. A few drops on
the lens only when the camera is close.

## Fire

- Simulate gas and render it with a real light model: `scripts/gas/gas_sim.py`, then `gas_pack.py`. Drawn tongues, straight lines and star
  shapes look like stock particles.
- A blast simulated from rest rolls up into a mushroom. That is right for an explosion and wrong
  for a wall, pillar or slash. For those, simulate a **steady** fire and let a mask do the
  shooting up and tearing off.
- Blend two moments in linear light **before** colouring, or olive patches appear.
- Depth comes from three distances: smoke behind, body, bright bits and embers in front, each with
  its own speed. Dark smoke next to flame makes the flame look hot.
- Clear parts of a flame surface still mirror the sky, which shows as a glassy outline. Make it fully
  matte (in Roblox, an all-white `RoughnessMap`).
- A standing fire needs a ragged foot, set level with the floor. A picture sunk into the floor is cut
  off in a straight line. Put small flames and rolling gas in front of the foot.
- No clean crescents or thin parallel arcs beside a cut: they read as random lines. Use rolling gas and sparks.
- An explosion goes white-yellow, orange, dark red, smoke, in that order. Do not fade a bright
  fireball out.

### Starting points for realistic fire

1. Flames **roll**: a front curls outward and over. They do not just rise or fade.
2. On a body, small flames, on a few parts only.
3. No scorch mark under the caster.
4. Soot is faint.
5. A held fireball is small and sits in one hand.
6. Smoke starts thin and builds slowly.
7. A mark ends exactly where the flames ended, so every mark brings flames that reach its edge.

They come from one game whose fire was carried by a person. Rules 1, 6 and 7 are how fire behaves; the rest is taste: change them when the idea asks for it.

## Check

1. Freeze the biggest moment. View it from the front, the side and above.
2. Hide the particles: is the body alone believable? Hide the body: do they still trace its shape?
3. Can you find the same picture twice? Change or remove one.
4. Any straight edge, square card, outline or pale plastic shine? Fix it.
5. Step through the frames: does growth ever jump?

## Tells that give fire or water away

Found by an independent judge in work that had already passed its maker's own check.

| Tell | Why it happens | Do |
|---|---|---|
| A pillar with straight sides | The gas ran into the border of its picture | Eat the borders away with noise that climbs with the flame |
| An explosion like a balloon | Smooth outline, detail only inside | Break the outline into lumps and holes, darken the dents, leave the inside alone; bending the picture hard smears it |
| Bare glowing lines on the floor | A crack drawn as one strip | A row of small fires over broken embers, no strip |
| Star flares at every hit | A stock picture | A small white-hot spot and sparks |
| A bright hoop or edge of even width | Drawn as one stroke | Fray it along its own direction; short gaps across it look like a row of lamps |
| Flames smeared sideways | A tall narrow picture stretched wide | Keep the proportions it was drawn in; use more tongues instead |
| A round wall or grey shell | A mesh whose rim is still visible | Fade it out well before its edge, vary its reach, open gaps |
