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

**How to apply:** start additive layers at Brightness 1-3 and flashes at 3-5, look,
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

**How to apply:** judge effects in a scene with walls or props and a dim sky, never on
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

**How to apply:** carve the real shape for a few seconds (`carve` in the showcase): a slit
through every side, broken edges, a burning core that holds it up, and light spilling out.
Then heal it. Decide how destructive the move is to the map before building it.
