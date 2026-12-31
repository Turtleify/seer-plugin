# VFX lessons

Shared lessons that ship with the plugin. The user's own are in
`~/.seer/lessons.md` and win over these.

## Smoke, fire and explosions are never 3D balls

**Why:** explosions remade as shaded ball clusters were rejected because they read
as 3D objects, not effects.

**How to apply:** fix flatness with technique: layered flipbooks with offset
starts and random rotation, colour and size curves, a dark layer behind the bright
one, soft smoke lit by the scene, and smoke that carries the fire's colour.

## Brightness stacks into flat white faster than you think

**Why:** in the first in-game test, flashes at Brightness 22-26 and rings at 7 became
solid white shapes at Bloom threshold 1.4, and hid the colour and drawing in them.

**How to apply:** this is where every effect starts; the higher numbers in `references/` were measured on single thin layers
and are ceilings. Start additive layers at Brightness 1-3 and flashes at 3-5, look,
then raise only the thinnest layer. Scene lights at 9-12 already light a whole arena.

## A bright setting erases the darks in a rendered fireball

**Why:** simulated fire at Brightness 2.6 went pale and soft, and its smoke glowed at
night.

**How to apply:** keep lit, rendered sheets near Brightness 1-1.3 at LightEmission 0,
and darken the colour over the last half so the smoke settles into the scene. Several
fireballs of 26-46 studs look sharper than one of 58.

## Flat effects cut into the floor

**Why:** a 60-stud slash tilted 14 degrees at 7 studs up sank into the ground.

**How to apply:** half the size times the sine of the tilt must stay below the height.

## Give the scene something for the light to hit

**Why:** pillars and a rough floor around the test spot did as much for the look as the
particles: coloured light and moving shadows sold the power of the hit.

**How to apply:** judge effects in a scene with walls or props, in the light the game really has (Torn light: a bright day as well as a dim one), never on
an empty bright baseplate.

## One big animated picture looks like a picture

**Why:** a whole explosion and an energy swirl, each rendered in 3D but played on one
camera-facing sprite, were called out as 2D, above all in slow motion.

**How to apply:** build fire and smoke from 20-40 small puffs spread through a volume, so
they shift against each other and stay sharp. Make energy shapes as twisting ribbon meshes
at many tilts, so some pass in front of the core and some behind.

## Debris is never boxes

**Why:** block rubble made a good explosion look cheap.

**How to apply:** use a dozen sliced, noisy rock meshes, each stretched differently, with
many crumbs and only 2-3 large pieces. Let some glow and cool to stone.

## Trails do not survive slow motion

**Why:** changing a Trail's Lifetime with the speed made ribbons disappear.

**How to apply:** animate a mesh's size and turn from the effect's own clock instead.

## EditableMesh: bake, destroy, remember the centre

**Why:** a few live EditableMeshes used up the memory budget and the rest failed to build.
Roblox also centres a mesh on its bounding box, so a crescent spins around the wrong point.

**How to apply:** use `CreateDataModelContentAsync`, then `em:Destroy()`, then build the
MeshPart. Store the box centre and offset by it, scaled, when placing the part.

## Large see-through Neon is plastic, and grey grading kills glow

**Why:** a wide half-clear shockwave wall became a yellow plastic ring. Lowering
ColorCorrection Brightness for a dark build-up turned white-hot parts lavender grey.

**How to apply:** keep Neon shapes thin and nearly solid until they vanish. Darken through
scene light, with grading at -0.05 at most.

## An effect must change the place it happens in

**Why:** a clean 3D slash still felt weakest until it cut the ground and the pillars
around it. The user asked for marks that last a couple of seconds.

**How to apply:** raycast the effect's path, open a mark where it really hits, let the
edges char first while the middle stays hot, throw chips, then fade it over a second.

## Scaling a mesh up scales its thickness too

**Why:** a blade grown to 38 studs became a flat pink slab across the player's view.

**How to apply:** make a separate thin version for anything that grows large, and stop it
short of where the player stands.

## A cut goes through the whole object, and it is deep

**Why:** glowing marks on the pillars covered part of one face, so they read as stickers.
The user wanted deep, temporary cuts through all of it, without the pillar falling apart.

**How to apply:** carve the real shape for a few seconds (`SubtractAsync` in Roblox): a slit
through every side, broken edges, a burning core that holds it up, and light spilling out.
Then heal it. Decide how destructive the move is to the map before building it.

## Watch the whole thing at full speed, and let someone else judge it

**Why:** on the supernova every still looked good, but the video showed an empty opening and
two seconds of plain white. A fresh reviewer then failed it: the finale was weaker than the
middle. Moving the blast into the void was the biggest improvement of the whole effect.

**How to apply:** record it, cut a sheet at 4 frames a second, then give only the frames and
the brief to a new subagent. Fix its top flaws and send it back to a new one.

## Additive layers pile up to white

**Why:** 70 glowing puffs from one point made a white blob that hid every colour.

**How to apply:** spawn them on the surface of a shell, use few, keep Brightness near 0.2, and
let one or two alpha-blended pictures carry the colour. Fix which layer is in front, or the
colours change from one run to the next.

## Big camera-facing sprites are sliced by the floor

**Why:** each gas cloud ended in a hard line, which together looked like broken blocks.

**How to apply:** hide the floor while they are thick, drift them behind the scene, or keep
the camera close to the ground. Do not cover the cut with more sprites.

## A Roblox sky: how the faces and brightness really work

**Why:** measured with labelled faces. `SkyboxRt` is toward -X and `SkyboxLf` toward +X. The
top of Up points to +X and the top of Dn to -X. A sky dims at night and Atmosphere hides its
lower half.

**How to apply:** `render_sky.py` already does the faces. For full strength set ClockTime 12 and
take Atmosphere out; use a night time on purpose for a dim starry backdrop.

## Uniform bright lines look like plastic hoops or lasers

**Why:** neon rings, orbit lines and straight ground cracks all read as computer drawings.

**How to apply:** use soft pictures for shock fronts and end them within half a second. Break
cracks into legs that turn and get thinner.

## A finale needs ground under it, lit by it

**Why:** the supernova over a floor that stayed black, then faded in late, looked like
wallpaper behind a slab.

**How to apply:** bring the floor back under the white frame. Lay a faint copy of the blast's
own picture flat on it, put soft haze over the horizon, and light the ruins in the last shot.

## Tint a colourful picture lightly

**Why:** strong tints on a rainbow picture multiplied its other colours to black, and the
"very colorful" blast turned blue.

**How to apply:** tint with pale colours only, and put layers in a fixed order from small in
front to large behind, or one pops through another partway.

## A new sky takes a few frames to appear

**Why:** for one frame the game showed a plain blue daytime sky in the middle of the void.

**How to apply:** hold a solid cover for about a tenth of a second when swapping skies. Check
transitions at 30 frames a second, since a sheet at 4 a second skips right past this.

## Borrowed damage is always the wrong damage

**Why:** the supernova called the sword slash's cracks because the function was there. They were
the wrong shape for a blast and a tenth of its size, under an explosion that filled the sky.

**How to apply:** design damage from the force that made it, compare its width with the effect's
in numbers, and check it looks like no other effect's. See `references/vfx-destruction.md`.

## Take sound and dust from where a thing really lands

**Why:** thirty slabs fell back on fixed timers, so nothing marked their landing.

**How to apply:** work out the time and place it meets the ground, stop it there, and start its
boom and its dust from that one result.

## Basic shapes and a single path look cheap

**Why:** a scythe swing drawn as one clean arc with a ring was called too simple. In good clips a swing is
never one path: other strokes, splatter and tiny bits always follow it.

**How to apply:** draw torn, brushed, jagged shapes and give every action a second wave. One clean line only on request.

## Sharp shapes can still be fogged by the place's own glow

**Why:** meshes with razor edges looked soft at high graphics quality. The place had a wide `BloomEffect`.

**How to apply:** check both quality levels, narrow the glow while the effect system runs, and restore it after.

## Film from the player's camera, moving

**Why:** a side view looked great while in play the final burst went off behind the camera, and one stroke barred the
whole screen.

**How to apply:** limit size by camera distance, and slide the payoff into view.

## One lead shape per moment, and the fighter in front of it

**Why:** a finisher stacked a star, a burst, a ring, streaks and smoke in one instant, in front of the player, behind a target
that had turned black. Nobody could read it. The same star and ring also turned up in four different moves.

**How to apply:** keep the hits inside a rush small, clear them, hold a beat, then show one huge shape found nowhere else, placed
behind the fighter as seen by the camera. Fade targets that stand between the camera and the fighter.

## Dust is brushed, not bubbled

**Why:** round puffs with an outline looked like clip art, even drawn as one merged shape.

**How to apply:** low waves of dry-brush strokes that curl over at the head, thinning into streaks and grit.

## A theme drawn too small is only a colour

**Why:** cuts were filled with a real starry sky, but its stars were a pixel wide on screen. In grey, a stranger called the effect ink and wind, not
space. Bigger stars, visible clouds of colour inside every piece and a solid black middle in the swirl made it space.

**How to apply:** draw what proves the theme at the size it has **on screen**, not in the picture file. Check it in grey, on an ordinary hit
(`qa`, theme test). A picture cropped to a narrow strip may have landed on its emptiest part: choose the crop, don't take the corner.

## One long stroke from several Beams without seams

**Why:** a painted stroke along a curve showed cracks, doubled pieces and patches in the wrong colour at every joint.

**How to apply:** for N beams in a row use `TextureMode = Stretch`, `TextureLength = 1 / N` and `SetTextureOffset((k - 1) / N)`. Keep `FaceCamera` off
and turn each shared Attachment by hand every frame: X along the path, Y across it, facing the camera. Pieces of about 1.5 radians are enough.
Keep the width under about 0.85 of the radius of the bend, or the inside folds over, and give wide pieces many `Segments` (90): with few, the
picture on the inside of the bend turns into saw teeth. Shift back layers sideways, never along the path.

## Bright weather needs its own glow

**Why:** glow tuned at sunset turned every torn edge into a white blur in daylight.

**How to apply:** set bloom per light, and film the effect in the brightest and the darkest one before calling it done.

## Switching an effect off is a feature

**Why:** removing a LocalScript did not stop connections or loops that a ModuleScript had started while it was being required. Old effects kept
running under the new one, with their light, text and frozen walking speed.

**How to apply:** let modules return a function that the main script calls, so their work ends with that script. Give every ScreenGui, folder and
Lighting object a name with one common start, so a menu can sweep it all away. Test by switching in the middle of a move, there and back.

## The white is the blade's line, not the whole band

**Why:** the biggest cut opened as one broad white coil. It looked like a striped wheel and hid the stars inside until it was nearly over.

**How to apply:** in a wide stroke, keep the white to about a third, on the outer edge, and let what proves the theme be visible from the first frame.

## A Beam lays its picture sideways
A stroke drawn from left to right (a needle, a cut, dry brush) comes out crosswise on a `Beam`: points turn into blunt rods, long streaks into short bars, and stacked cuts wash out into white haze.
**Why:** the height of the picture runs along the beam and its width runs across it. Trails and particles do not do this, so the same picture looks right there.
**How to apply:** keep a copy turned by 90 degrees for beams (`stroke_b.png`). If a beam looks blurry, blunt or banded, check this before touching width, glow or brightness. For a bowed beam, a small hook at the end means `CurveSize0` / `CurveSize1` have the wrong sign or are swapped.

## Hundreds of things that bend or fold: a few live meshes, many wearers
A swarm of 400 sheets and 240 folding figures held 17 ms a frame on a PC in Studio.
**Why:** one live mesh (`CreateEditableMeshAsync` with `FixedSize = true`) can be worn by any number of cloned MeshParts. Moving its points moves all of them.
**How to apply:** five shapes for the ripple, five for the crowd, one for the figure in the close-up, so neighbours never move alike. Move the parts with one `workspace:BulkMoveTo` a frame. Bake a fold in Blender as point positions a few frames per crease, and blend between them.

## Torn pieces: take them from the real thing
Outlined blobs read as pebbles or popcorn, however good the rest is.
**Why:** a pale rim all round with a flat inside looks like glass, and one outline repeated looks copied.
**How to apply:** cut the scrap out of the effect's own picture: two straight edges, two torn ones with white fibres only there, one crease with a lit and a shaded side, opaque, no glow. At least three different pieces.

## Cuts that read as cuts
Straight lines through one point look like a snowflake.
**How to apply:** two or three bowed cuts for each target, side by side, every target with its own slant. Let the halves slip along the cut during the hush, then burst.

## An ability must work the second time
The first cast of an ability was perfect in every film; from the second one on, the object in its close-up was gone.
**Why:** `v.Unit` of a vector with length 0 is not a number (NaN). One such value in a stored speed or place never goes away, and the part ends up a million studs off without any error.
**How to apply:** guard every `.Unit` whose vector can be zero, above all "last movement direction". Let a simulation reset any entry that is not equal to itself (`x ~= x`). In QA cast each ability at least three times in one session, also running, from the air, right after another ability and after a respawn, and **measure** that the main object is in the picture.

## A creature made of small things must really be made of them
A whale with a paper picture on its skin looked like a smooth white blob. Built from about 4,000 separate small sheets it read as paper at once.
**Why:** the eye finds the material in the edges, gaps and small shadows between pieces. A picture on a smooth body has none.
**How to apply:** scatter real pieces over the shape, each with its own tilt, tone and edge, on top of a plain core that closes the gaps. Core tone: a little darker than the pieces. Nearly black makes the body look hollow. Keep each mesh under the triangle limit and lower lamps until the tones of neighbouring pieces differ.

## Show the whole animal before it attacks
While forming, the fins hung down and the horn grew first: viewers saw a four-legged beast with a tail.
**How to apply:** one three-quarter view with head, limbs and tail in frame, limbs spread the way the animal is known for, the odd part (a horn) last. Then one outside view of the attack itself; a ride on its back alone hides what is coming. Ask someone who does not know the idea what they see.

## Spikes that end in blunt blocks
A burst of needles showed as a half disc with a cut edge.
**Why:** a particle turned along its flight (`VelocityParallel`) needs its picture drawn upright; a sideways one is laid across the flight.
**How to apply:** use the upright copy, two sizes and speeds in one burst, and fade both ends of every ray.

## Covering the sun takes more than one switch
With the sun disc hidden, a white glow still shone through closed paper and hid the subject.
**How to apply:** turn off `CelestialBodiesShown` and `SunRaysEffect`, and bring `Atmosphere` haze and glare to 0. Save each old value, and restore on finish, death, and leaving. Film the ability in the brightest light the place has, not only the prettiest.

## Broken supports take their load along
A pillar broke and its top slab stayed hanging in the air.
**How to apply:** when something tall breaks, also break or drop whatever rests on it.

## Film the build you just made
One round of judging was spent on an old build because the install had silently been refused.
**How to apply:** after installing, search the installed script for a line that only the new version has, before filming.

## A sunset lives in the haze
Clearing the `Atmosphere` haze turned an orange evening into bright daytime blue in the middle of an ability.
**How to apply:** with a low sun, lower only the glare and darken with exposure. Clear the haze only when the sun is high. Film the ability once in every light the place offers.
