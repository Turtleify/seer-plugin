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
