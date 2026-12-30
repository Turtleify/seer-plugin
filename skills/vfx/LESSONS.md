# VFX lessons

Shared lessons that ship with the plugin. The user's own are in
`~/.seer/lessons.md` and win over these.

## Smoke, fire and explosions are never 3D balls

**Why:** explosions remade as shaded ball clusters were rejected because they read
as 3D objects, not effects.

**How to apply:** fix flatness with technique: layered flipbooks with offset
starts and random rotation, colour and size curves, a dark layer behind the bright
one, soft smoke lit by the scene, and smoke that carries the fire's colour.
