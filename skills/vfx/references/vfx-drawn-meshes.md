# Drawn shapes as meshes

For hard-edged effects: brush strokes, torn cuts, splatter, shards, stars, licks. Python in Blender draws
them as flat or slightly thick triangles with a colour per face, and the game rebuilds them while loading.
Nothing is uploaded, and there is no picture to be compressed, so edges stay sharp at any distance.
Use pictures for smoke, fire and soft glows instead.

The full working example is `../../animation/example/`: `vfx/arcs.py`, `vfx/shapes.py`,
`vfx/pack_shapes.py` and `game/Vfx.luau`. Take the method and the plumbing. Draw new shapes for each move,
in that game's style: the example's black ink is one choice, and flat cartoon puffs or pixel blocks can be drawn the same way.

## Draw them

1. **Follow the real weapon.** `arcs.py` reads the finished animation and returns where the blade tip
   goes, frame by frame. Draw the cut along that path, so it always fits the swing.
2. **Build a stroke from strands.** Many thin strips side by side, each with its own start, end, width and gaps,
   make a dry brush. Then add thorns off the outside edge, a thin bright rim and splatter past the end.
3. **Draw every stage:** lead, full, torn, flecks. The game swaps drawings instead of fading one.
4. **Few colours:** black, white, accent, flipped accent, deep accent. The first two carry the shape.
5. **Render one sheet of every shape** and look at it before opening the game. Fix kinks (too few points on a
   tight path), thin line-like brushes, and anything that is still a plain primitive.

The example: 104 shapes, 126,000 triangles in all, at most about 4,200 each, about 2 MB as text.

## Use them in Roblox

`EditableMesh` with face colours -> `AssetService:CreateDataModelContentAsync` -> destroy the EditableMesh ->
`CreateMeshPartAsync`. Keep one part per shape and clone it. Neon material, white part colour.
Loading took about 7 seconds on a PC while the player could already move; frames stayed at 60 a second.

- **Animate with size and position each frame**, and swap drawings. Destroy on the last frame.
- **Neon ignores the world's light**, so darkening `Lighting` leaves the effect bright.
- **Watch `BloomEffect`.** At high graphics quality a wide one lays fog over hard edges and turns black grey. Low
  quality hides the problem. Around 0.2 intensity and size 10 kept them sharp. Put the place's values back after.
- **Limit size by distance to the camera** (about 0.85 of it), and hide chips within 5 studs, or one stroke
  bars the whole screen.
- **Keep the payoff in view.** If the player rushes past the target, slide the burst back along the path until
  it is inside the middle of the screen.
- **Lights that touch a pale floor** need far less brightness than expected; too much floods it with colour.
