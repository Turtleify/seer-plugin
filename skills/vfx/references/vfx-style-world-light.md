# Style: the whole world is the light

A dark-energy ultimate where the sky, floor and air are part of the effect. Studied frame by frame from a Roblox clip the
user called "the right type of graphics, lighting, and style" (instagram.com/reel/DghGshOKlzt, by zemblo7). Brightness
was read from the video's pixels. How it was built is inferred.

Take the light, contrast and richness; design your own shapes and colours. Load it for ultimates, awakenings,
charge-ups, dark or cosmic magic in this style. In any other style, take only how the world reacts to the effect.

It belongs to one family with the clips in `vfx-style-ink-and-light.md`; the table there shows what they share.

## Beat by beat (about 3.8 s, played three times from different cameras)

| Time | What is on screen |
|---|---|
| 0.0-0.4 | Normal daylight. The character simply starts the move |
| 0.4-0.6 | Violet haze bursts along the **floor**, streaked outward, and the ground turns purple |
| 0.6-2.8 | **The long charge.** Black arcs with bright violet edges writhe around the caster, a new shape every few frames, some passing close to the camera. One star glint sits on the weapon. The world keeps getting darker |
| 2.8-3.04 | **The hush.** Arcs and haze die. Almost black, one small glint left. About a quarter of a second |
| 3.08 | **One frame later everything is white.** Sky white, floor pale violet, dark pillars as the only dark shapes |
| 3.08-3.25 | White drains away. Pillars tear upward, a crescent ring sweeps the floor, hot petals fly out |
| 3.3-4.0 | Pillars crumble into small violet scraps that drift and shrink. Daylight is back |

## The light, measured

Average colour out of 255:

| Moment | Sky | Floor |
|---|---|---|
| Before | 135, 183, 228 | 39, 53, 94 |
| Mid charge | 101, 150, 249 | 21, 11, 89 |
| Hush | 63, 90, 166 | **6, 4, 15** |
| Hit, one frame later | **253, 251, 254** | 125, 120, 209 |
| 0.17 s after | 85, 173, 231 | 40, 46, 99 |

1. **Darken slowly, and mostly the ground.** The floor drops to about a tenth, the sky to about half. The user barely notices
   it happening, so the hit has somewhere to go.
2. **Tint before you darken.** Red and green fall first and blue stays, so the place turns violet, not grey.
3. **Go from darkest to white in one frame,** then drain in under 0.2 s. No fade in.
4. **At the white moment, swap to dark shapes.** Bright shapes vanish against white; deep violet pillars hold the picture.
5. **Bright thin lines on the floor** stay readable in the dark and keep the ground from becoming a hole.

## The shapes

- **Arcs:** jagged, uneven, twisted like roots, never zigzag clip art. Black body, violet rim, white-pink only at the hottest bends.
  They break into dashes as they die.
- **Pillars:** ragged vertical brush strokes, dark blue body with a lit side, tearing into flakes from the edges in.
- **Scraps:** mixed sizes, dark-rimmed with a pink middle. They cross the lens too, large and soft, for depth.
- **Glint:** a tiny white core with one very long, thin horizontal line. It marks where the power is.
- **Haze:** low, streaked away from the caster, darker than the floor in places.
- **Palette:** near-black, deep violet, hot pink-violet, white. One colour family.

## Camera

The same move works from far (the dark spreads across a huge floor), from a low front view (pillars rush past the lens) and
over the shoulder (glint and arcs in the foreground). Always have something near, something at the caster and something far.

## In Roblox

- Drive one value from 0 to 1 through the charge. Use it for `ColorCorrectionEffect` (`TintColor` toward violet, `Brightness`
  down), `Lighting.Ambient`, `OutdoorAmbient` and `Atmosphere`. Lower the floor further with a large soft dark haze layer near the ground.
- On the hit set the bright values on that frame, not through a tween, then ease home in 0.15-0.2 s.
- The white frame plays on the caster's and nearby screens only, once per move, and softer with reduced flashes on.
- Save every value first and restore it, also when the move is interrupted.
- Arcs: a flipbook of unlike drawings, or beams with several textures swapped every 2-3 frames. Dark body at `LightEmission = 0`,
  the rim as a second additive layer.

## Check it

- Measure the average brightness of sky and floor over time. Is there a clear fall, a floor near black, and a jump?
- Pause on the white frame: is there still a strong dark shape?
- Is anything passing close to the camera, and is something still drifting a second later?
