# Style: ink and light

An anime slash style built on hard black shapes against white-hot light. Studied frame by
frame from one Roblox skill clip the user picked as a quality bar
(instagram.com/reel/DfnZrrIqxZW, by kyr.odev). Times are read from a 30 fps video, so
they are good to about one frame. How it was built is inferred from the picture.

Use the ideas, not the exact design. Load this for slashes, flurries, dashes, sword skills,
awakenings in this style. In any other style, take only the timing, contrast and number of layers.

## One family, three clips

The user picked three clips and pointed out how alike they are. This is what they share. They set the
**quality** to reach. Their look is one style among many: use it only when the request or the game calls for it.

| Shared | Blue and white flurry | Void Rend | Void Requiem |
|---|---|---|---|
| Hard black shapes, white-hot edges | crescents and fans | long blades | arcs and pillars |
| One colour family | blue-violet | red, only at the heart | violet to pink |
| A star glint | freeze-frame star | at the hand, middle turns black | on the weapon, long thin line |
| A quiet moment before the hit | lull between hits | one nearly empty frame | dark hush, 0.25 s |
| New drawing nearly every frame | yes | yes | in the arcs |
| **Its own trick** | blue flips to yellow | red flips to cyan | the world darkens, then flashes white |

Start from the shared rows, choose **one** trick that suits the move, and design new shapes and colours. The first two are in
`vfx-style-ink-and-light.md`, the third in `vfx-style-world-light.md`.

## What happens, beat by beat

The whole move lasts about 3.3 s, and the loudest half is under 1.2 s.

| Time | What is on screen |
|---|---|
| 0.00-0.07 | **Freeze-frame star.** A huge four-point star: dark body, pure white tips, yellow where it crosses the glow (it flips the colours behind it, see below). Several times taller than the character. Two or three frames, then gone |
| 0.10 | Dark shards shoot up around the caster like a crown, thin white edges, pale blue inside |
| 0.17-0.25 | A thin dark ring sweeps over the caster like a dome |
| 0.27-0.37 | White-blue puffs swell into a dome, almost white in the middle |
| 0.40-0.53 | The dome **tears into licks of energy that climb like flame**, thin and bright |
| 0.57-0.73 | Smaller second star, then a **lull**: only mist and wisps |
| 0.77-0.80 | Second hit: flat black saw-toothed discs over white glow, with light rays along the floor |
| 0.93-1.05 | Star again, then one frame of a solid dark shape covering part of the view |
| 1.10-1.90 | **The flurry.** Every frame is a different drawing (next section). The caster is a flat dark cut-out |
| 1.97-2.10 | It all collapses into one white-hot swirl, the brightest moment |
| 2.10-2.50 | The swirl breaks into thin arcs, wisps and one loose crescent that flies off alone |
| 2.50-3.30 | Mist, cracked floor, a few sparks still drifting |

## Why it works

1. **Three values, no middle.** White-hot core, saturated blue-violet glow hugging it, then
   true black. The glow is a tight rim, not a wide soft gradient. Yellow appears
   only where a dark shape flips the blue glow behind it.
2. **Black is a main character.** For every bright stroke there is a dark one: navy or black
   inside with a thin white or blue outline. Dark strokes sit in front of bright ones, so each
   makes the other readable.
3. **No two strokes are the same.** One flurry holds at least six shapes:
   - smooth crescents, fat in the middle and needle-thin at the ends
   - fans with a saw-toothed edge, like a torn feather or a dry brush
   - bow-tie shapes, two fans meeting at a point
   - thin full rings and part rings, tilted every way
   - straight needle lines cutting across everything
   - ragged horizontal streaks that look like speed lines
4. **The drawing changes nearly every frame.** Strokes live 1-3 frames and are replaced, not
   faded. That is what reads as speed.
5. **Loud, quiet, louder.** There is a real lull between hits, and a freeze frame starts each one.
6. **The sides matter as much as the slash.** Rising licks, floor rays, a stray crescent,
   drifting sparks, mist, broken tiles. Nobody asked for them; they make it feel alive.
7. **The caster joins in** as a dark silhouette, so the light seems to come from the move.

## A second clip in this style: short hits in daylight

"Void Rend" (instagram.com/reel/DgzOB3GKBgj, by zemblo7; the user: "the right type of graphics, lighting, and style"). The video
runs at about 24 fps, and the hit is over in about a second. It shows how to make this work on a plain bright map:

| From the start | What is on screen |
|---|---|
| 0.00 | Black and white ring whips round the caster as they crouch, scuffing white streaks on the floor |
| 0.12 | Huge white star flare at the hand, then its **middle turns black** with faint rainbow edges |
| 0.32 | The star shrinks to a small black point |
| 0.38 | **One nearly empty frame.** Only the caster and a few floor streaks |
| 0.41-0.52 | A solid white bar shoots past the camera, then frays into torn flame shapes |
| 0.55-1.0 | The burst: each frame has one new long black blade with a white glow at a new angle, over white-hot stars and red spikes |
| 1.0-1.4 | One loose white crescent curls off, black scraps drift, then a clean empty scene |

- **One accent colour, only at the heart.** Everything is black and white except the red spikes in the middle.
- **The flip gives the second accent for free.** Where a black blade crosses the red, the red turns **cyan**. Those few tiny cyan
  bits are the smallest detail in the clip and make the blades look like cuts through the picture.
- **Blades are unlike each other:** solid, hollow, speckled with holes, dashed along their length, or one hairline.
- **Size steps:** hairlines, medium shards, and one blade larger than the screen. The large one sells the power.
- **Faint grey rings and brush smears** sit behind it all, so the bright parts have a soft backdrop.
- **It ends completely.** The scene is clean about 0.4 s after the last blade, ready for the next hit.

## The star flips the colours behind it

Easy to miss, and the user had to point it out. Where the star crosses the glowing strokes, the
picture inside it is the opposite: blue turns yellow, white turns dark. The strokes carry on in
the same places, so it reads as a tear through the scene and not a shape on top. Measured
against the frame before it, the plain sky, sea and floor behind the star do **not** flip: they
become one flat dark grey-blue. So the glow is reversed, over a flat dark base.

In Roblox (each tested in Studio):
- **Whole screen:** a `ColorCorrectionEffect` with `Contrast = -2` turns everything on screen to its
  opposite colours, sky and characters included; ScreenGuis keep theirs. Use 1-2 frames on a hit,
  then remove it, also when interrupted.
- **Only inside a shape:** particles cannot do it (`LightEmission` of -1 and -2 draws a solid picture,
  2 only adds light). Fake it (not built yet): a dark shape, with a copy of the strokes behind it drawn in
  opposite colours, cut to the shape and lined up with the real ones. Opposite = 255 minus each channel.

## Building it in Roblox

- **Stroke set:** draw 8-12 different strokes, each as a matching pair: a white one with a
  coloured rim, and a dark one with a thin light outline. A flipbook of unlike frames played
  in 0.1 s gives the "new drawing every frame" look.
- **Dark strokes need `LightEmission = 0`** and normal alpha, with a higher `ZOffset` than the glow.
  Additive textures cannot make black.
- **Freeze star:** one particle or a crossed pair of thin solid meshes, 2-3 frames, at full
  size on frame one, then shrink. Never fade it in.
- **Hard edges:** let strokes end by eroding or by being replaced. Slow fading looks cheap.
- **Silhouette:** a `Highlight` with a dark `FillColor` and `FillTransparency` near 0 for the
  flurry only. Always remove it, also when interrupted.
- **Rising licks:** thin wavy textures, stretched up, speed 6-14, life 0.3-0.7 s, white in the
  middle and coloured at the edge. Start them as the main shape breaks up.
- **Flash safety:** keep the freeze shapes to part of the screen, not full-screen strobing.

## Check it

- Step through the flurry: do five frames in a row look like five different drawings?
- Turn it to greyscale: are there real blacks, real whites and little in between?
- Hide the main slash: is there still something worth looking at?
