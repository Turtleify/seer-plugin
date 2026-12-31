# Torn light: the default style

**In one sentence:** a force bursts out of one point, its white-hot heart cooling through stepped colours to ink-dark tips, and as it
moves it tears itself into sharp, ragged scraps until nothing is left.

It is close to the effects of modern anime games: graphic, crisp shapes with rich light, in broad daylight. It is not a flat cartoon, not
realistic smoke, and not a plain glowing shape. Use it for every effect unless the user, their picture or the game's own look says otherwise.

**Look first, then read:** `still_time.jpg` (one burst from first frame to last mark), `still_both.jpg` (one style, two elements),
`shapes.jpg` (its pictures before colour), `calm_drawing.jpg` (a drawn sketch, not a game capture: the style on a gentle harvest).
The first two are fights and loud; calm moments use the same traits at a fraction of the force. They show the look, not what to build: design new shapes for each effect.

## The seven traits

Leave one out and it becomes another style. Check them by eye, in the game.

1. **It has a source.** Everything comes out of one point and points away from it. Fat and white there, thinner, darker and more broken
   further out. Never a shape that merely appears whole.
2. **Every edge is torn.** Outlines have tongues, hooks and splits, as if ripped by speed. No clean arc, ring, circle or straight edge, and
   no two pieces alike. The tongues lean back from the direction of travel.
3. **Light is a staircase of colours.** White heart, pale tint, full colour, deep colour, then a thin breath of a *neighbouring* colour.
   Each step is a slightly larger or blurred copy of **the same torn shape**, so the glow follows its outline. A round soft glow on its own
   is the commonest mistake.
4. **Dark holds up the light.** Near-black brush strokes lie under or behind the bright shapes, and the tips of coloured pieces turn dark. This is
   what makes it readable against a bright sky.
5. **Streaks inside.** Look into any shape and there are folds and threads running the way it moves. Never one flat fill.
6. **It sheds.** Scraps shaped like torn flame peel off along the path and fly free with air between them; needle-thin sparks shoot
   ahead; crumbs drop. Three sizes: one big mass, about a dozen middle pieces, dozens of small ones.
7. **It never fades, it is eaten.** Shapes snap open, hold for a blink, then burn away from the root outward into slivers. Light goes first,
   the coloured pieces next, ink and marks on the ground last.

## Colours

Pick one element colour and fill in the staircase. Two worked examples:

| Step | Blue | Orange | Rule |
|---|---|---|---|
| Heart | `ffffff` | `fff4c0` | white, or almost |
| Pale | `9dbcff` | `ffd27a` to `ff9c30` | the colour with a lot of light in it |
| Full | `6f9dff`, `4a68ff` | `ff8a1c`, `ff6a12` | strongest colour; most of the visible area |
| Deep | `1b2a78` | `7a2406` | the same colour, very dark: tips and dying pieces |
| Neighbour | `8a6cff`, `ff8ec4` | `ff3c12` | one step round the colour wheel, only in the outer glow |
| Ink | `0b0e1c` | `24100a` | near-black with a drop of the colour, never pure black |
| Accent | `ff5c78` | `ff6a4a` | a few thin flecks, no more |

- **Brightening shifts a colour.** Orange at high brightness turns lemon yellow. Keep full colours at 1.1 to 1.3 and choose them redder than you want to see.
- White takes a small part of the picture. If the whole shape is white, the staircase is lost.
- Other elements: leaf green goes from pale yellow-green to bottle green with a breath of teal; water from white foam to navy with a breath of
  mint; gold from cream to brown with a breath of rose.

## Shapes to draw

| Picture | What it is | How it is made |
|---|---|---|
| **Flame** (16 pictures) | a single tongue that shoots up, sways, splits, tears off at the foot | a tapering body cut by noise that **scrolls upwards**; noise cells narrow across and long upwards, or it looks knobbly; root ends in ragged points |
| **Scrap** (16 pictures) | a compact torn piece, about twice as long as wide, two or three horns, a short tail | curved blades joined at the tail, outline bent by noise, streaks along it, dark tips; ends as slivers |
| **Surge** | the body of a stroke through the air: fat start, tongues on its outside, split needle end | a long tapering body whose edge is pushed in and out by noise slanted backwards |
| **Blurred twin** | a glow for each of the above | the same picture, blurred, same frames, same timing |
| **Threads** | branching lines of energy that repeat end to end | thin ridges of noise; the picture slides along the stroke while it plays |
| **Brush** (3 or more) | ink: one heavy load, then parting hairs, gaps, ends of all lengths | streaky noise cut harder and harder towards the end |
| **Needle** | a spark: hair-thin, pointed at both ends, with a faint sheath of light | |
| **Splat, broken ring, scratches** | what the ground gets | uneven tongues outwards; two or three loose brush strokes, never a closed circle; scratches in clusters of different length |

Draw them in white and grey so one picture serves every colour. `example/draw_shapes.py` draws all of these with numpy and Pillow.

**It is not always fire.** Licking tongues in warm colours read as burning, whatever you meant. For a plant, water, paper, wind or a reward, cut the
tongues from *that* thing: leaf blades with veins, splashing crowns, ribbons, petals. Give most of them the subject's own colour and keep the
white-gold for the source alone. Ask of the fullest frame: would a stranger say something is on fire? If so, and it is not, change it.

## Layers, back to front

For a stroke through the air of width `w` (Roblox `Beam`s on one curve):

| Layer | Picture | Width | Colour | LightEmission / Brightness |
|---|---|---|---|---|
| haze | soft band | 2.6 w | pale | 0.12 / 1.6, a tint laid on as colour, since light alone cannot tint a bright sky |
| far glow | blurred surge | 2.3 w | neighbour, half see-through | 0.1 / 1.2 |
| glow | another blurred surge | 1.8 w | full | 0.25 / 1.25 |
| threads | threads, sliding | 1.5 w | pale | 0.5 / 1.6 |
| body | surge | 1.45 w | full | 0.1 / 1.2 |
| ink | brush, 1 to 2 studs below or behind | 0.95 to 2 w | ink | 0 / 1 |
| heart | surge | 0.95 w | white | 1 / 2 to 3 |

**Only the heart is truly additive.** With every layer additive they add up to one white lump.

For a blaze at a point: 25 to 30 single flames in a ring, each with its own foot, height, lean (outwards) and moment (up to 0.05 s apart).
Deep and tall behind, white and short in the middle, low ones in front so nobody sees where it meets the ground. A few have their blurred twin behind.
Then the scraps, needles, crumbs, ground marks, and one short real light in its colour. `LightInfluence` is 0 everywhere.

Bloom: threshold about 1.3, intensity 0.8, size 34 when the light is mostly pictures. When most of it is hard Neon meshes: about 0.2 and size 10, or it lays fog over the edges.
Put the place's own values back afterwards. It softens the heart; it does not replace the staircase.

## Time

For something the size of a hit, in seconds. Calm things take two to four times as long, in the same order.

| When | What |
|---|---|
| 0 | a tiny sharp star and the needles: one or two frames |
| 0 to 0.09 | the main stroke is drawn from its source outwards; the blaze shoots up |
| 0.04 to 0.10 | second and third strokes, thinner, off the first one's line; a small second burst where the stroke lands |
| 0.09 to 0.25 | the hold: it sways and strains but stays; scraps leave it one after another |
| 0.25 to 0.5 | eaten from the root outwards; for a blink the ink stands alone |
| 0.5 to 1.2 | last scraps, ground marks breaking up |

Fast out, heavy drag: pieces cover most of their distance in the first fifth of their life.

## The same style in any game

Keep the seven traits. Change force, colour, amount and speed to the moment. In a warm or cosy game "torn" means a leaf's edge, not a blade's:
wide, round tongues with small nicks, bouncy movement, few sharp points. Sizes: `art-direction`.

| Moment | The source | Body and scraps | Dark | Mood |
|---|---|---|---|---|
| Crop harvested | the hole in the soil | a short curl of golden light; torn leaf shapes tumbling up | soil flecks, dark green tips | warm: slower, rounder tongues, small |
| Rare item opens | the lid's gap | ribbons of light rising, slivers of paper | deep plum behind it | held twice as long, then a soft tear |
| Boost or drift | the tyres | low surges thrown backwards, sparks | rubber-black strokes on the road | long, flat, fast |
| Water, rain | where the drop lands | foam-white crown with navy tips, torn drops | dark wet mark | quick and light |
| Portal | the crack | tongues licking inwards | ink-dark inside | slow, never still |
| Button, menu | the button's edge | two or three thin strokes and a few slivers | a darker rim | tiny, 0.2 s, never over the text |
| Hit, ability | the point of contact | as in the stills | ink strokes | violent |

## Mistakes already made, and the fix

| It looks like | Because | Do |
|---|---|---|
| a cut-out standing on the floor | one wide picture ending in a straight line | single flames at different depths, ragged roots, a splat and light on the ground |
| straw | dozens of thin blades from one point | fewer, compact scraps that leave the source and have sky between them |
| one white lump | too many additive layers, too bright | rule above: only the heart |
| "simpler" than the target | white straight to one flat colour | the full staircase, and streaks |
| neat striped hoops | ink lines evenly spaced on the same curve | different brush pictures, broken, burned away with the light |
| a wheel or target on the ground | closed ring, even spokes | broken strokes, clusters |
| the whole stroke flashes for one frame | a `Beam` whose transparency has only a start and an end key draws one long fade | keep it fully hidden until its drawn part is longer than one step |
| scraps flying sideways | with `VelocityParallel` the picture's top is not its front | turn the particle by -90 degrees and look |
| something on fire that should not be | flame shapes and warm colours used for everything | tongues cut from the subject, in its own colours |
| pillars of fire | tall narrow stretch | `Squash` under about 0.45, lean the outer ones |

## Is it this style? Ask before showing

1. Freeze the fullest frame and shrink it to a thumbnail: source, direction and dark-against-light still read?
2. Zoom into any shape: at least four colour steps, and streaks?
3. Is there one clean curve, circle or straight edge left? Tear it.
4. Do pieces fly free, with background visible between them?
5. Step through the end: is it eaten, or did something fade?
6. Beside `still_time.jpg`: richer, equal or thinner, for its size and mood?

## Files

`example/Bursts.luau` is the code behind the stills, `example/emit.luau` the particle helper it calls, `example/draw_shapes.py` the pictures. They
are one worked example. Take the plumbing if it helps; draw new shapes and choose new timing and colours for every effect.

For the same style without fire, with a theme inside the shapes and used on a weapon: `../../approved/space-scythe`.
