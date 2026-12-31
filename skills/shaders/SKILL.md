---
name: shaders
description: Lights a game so it looks cinematic - sunrise, daylight, sunset, moonlight, interiors - with soft shadows, light coming through gaps, air, and light that lands believably on the player and on every material. Use for "shaders", "lighting", "make it look cinematic/realistic", "graphics", "sunset", "sunrise", "night", "moonlight", "sun rays", "god rays", "soft light", "shadows", or a place that looks flat, gray, too dark or washed out. The engine steps are for Roblox.
---

# Shaders and light

**These rules serve the user's idea, not the other way round.** **Not done before? Look up the best way to build it first,** then references and the style of their game, and give it full effort: see `art-direction`.

**Default look: very cinematic.** Believable light, pushed a little past real life: a low sun from the side, long soft shadows,
light coming through gaps, a bright edge round the player, deeper shade, richer colour. Another look (flat cartoon, gray
horror, clean and bright) is chosen the usual way in `art-direction`, and then it replaces this one.

**Roblox allows no custom shaders.** The look is made from the sun, sky, air, lamps, post effects and a few fakes. Tell the user
once, in one sentence, and go on.

**Light only.** Do not change the map, its materials or its textures to make the light look good, unless they ask.
If the map is what holds it back (a roof with no gaps, a near-white floor), say so and let them choose.

## The order

Each step hides the mistakes of the one before it. Never start with bloom.

1. **Mood.** One real photo or film still per light. Note: time of day, where the sun stands seen from the camera, shadow
   length, colour of the lit side against the shaded side, how clear the distance is.
2. **Clear the ground.** Write down every current `Lighting` value. Search the scripts for others that write to `Lighting`:
   they will fight yours. Set `LightingStyle` to Realistic in Studio's Properties: `Soft` has no soft sun shadows.
   Ask before changing it in a real game, since it changes every place in it.
3. **Sun or moon first.** `ClockTime` and `GeographicLatitude` together, then read `Lighting:GetSunDirection()`.
   Bring it in **from the side, through the windows and trees**, not from behind a wall or behind the camera. This one choice
   makes most of the picture. Day 30-55 degrees high, sunrise and sunset 5-13.
4. **Shade.** Dimmer and slightly cooler than the light, never black and never purple. If all shade turns purple or blue,
   the ambient colours are too strong: pull them toward gray.
5. **Air.** Haze in the colour of the horizon. Sunset orange lives in the air and on lit edges, not in a tint over everything.
6. **Rays where light really gets through** (below).
7. **The player** (below).
8. **Post effects last and gentle.** Contrast and saturation about .1, a high bloom threshold, no depth of field in play.
   If the picture needs a strong effect to look good, go back to step 3.
9. **Move and fight in it**, at the highest and lowest graphics level. Then `qa` with its `lighting.md`.

## Rays

A ray belongs only where a gap lets light through: a window, a broken roof, leaves. Find them instead of placing them by
eye: cast from the floor toward the sun, and keep spots that are lit while most of the ground beside them is dark.

- One `Beam` per gap, along the sun's direction, `LightInfluence` 0, `LightEmission` 1, faded at both ends, with a little dust.
- **At least 10 `Segments`.** The fade is only drawn at segments. With 1, the ray is invisible and nothing reports it.
- **Steady.** `TextureSpeed` 0, no pulsing, no flicker.
- **Fade a ray as the camera comes near it,** or it fogs the whole picture.
- `SunRaysEffect` only shows when the sun is on screen, and does nothing for the moon.

## Light on the player

Players look at their character more than at anything else, so it gets its own check.

- **Edge:** a dim lamp without shadows, on the light's side and a little behind them as seen on screen. Keep it **low and tilted up**:
  from above it paints a pool on the floor that follows them around, which gives the trick away.
- **Fill:** a weak lamp near the camera, only strong in shade, so a face can be read. Too much and the body looks flat.
- **Ease between sun and shade.** Test with rays from the body toward the sun, and blend over about a third of a second.
- **Attacks and effects:** the player must still stand out when an effect lights up or darkens the scene. An effect that dims the place must
  read the current light just before it starts, not when the game loaded, or it puts the wrong time of day back.

## Light on materials

Put one of each main material in the light and in the shade, and look close. If all of them answer the light the same way, it is not done.

| Material | Should show |
|---|---|
| Metal, gold | the sky's colour and a sharp highlight that moves with the camera |
| Marble, wet floor | soft reflection, brighter at a low angle |
| Stone, brick | side light picking out the bumps, no shine |
| Wood | a dull sheen, warm in low sun |
| Cloth | no highlight, folds readable in shade |
| Leaves | bright on the lit side, darker beneath, never white at night |

Metal looks like gray paint when `EnvironmentSpecularScale` is low. A pale floor glares first: lower the lamp or the sun before
you touch the floor.

## The four lights

`scripts/CinematicLight.client.luau` has all four, with a key to switch, rays, the player's lights, and everything put back when it goes.
**They are tested starting points, not finished answers:** tune them to the game's colours, and make a new light the same way.

| Light | What makes it | Goes wrong when |
|---|---|---|
| Sunrise | low sun from the side, pale gold on lit faces, pink horizon, thin mist | purple shade; the sun behind a wall, so nothing is lit |
| Daylight | clear afternoon sun at 45 degrees, dappled shade, only slightly cool shadows | sun overhead: flat, no shadows |
| Sunset | big sun low between the trees, orange air, long shadows | everything one orange; no cool shade to stand against |
| Moonlight | visible moon, cool rays, enough fill to play | real darkness; leaves or pale floors turn white |

The engine's moon is too weak alone. One unseen lamp with shadows stands in the moon's direction and follows the player in steps.
Change lights behind a short dip to black: a sun jumping across the sky is ugly.

`scripts/light_test_scene.luau` builds a small grove and a barred hall with a row of materials, for judging a light when the game
has no map yet. It is a test bench, not a map: never add it to a user's game without asking.

## Rules

- **Play beats mood.** If a beautiful sun hides an enemy, move the sun.
- The sun or moon is really there in the sky, on the side the shadows say.
- Put back every value you changed when a place with its own light is left.
- Few lamps with `Shadows` on: one or two per view.
- Judge at a fixed graphics level. Studio's automatic level drops on its own, and shadows and shine vanish with it.
- **Finish with `qa`, every time.**
