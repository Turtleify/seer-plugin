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
  quality hides the problem. Around 0.2 intensity and size 10 kept them sharp (pictures bear more, see Torn light). Put the place's values back after.
- **Limit size by distance to the camera** (about 0.85 of it), and hide chips within 5 studs, or one stroke
  bars the whole screen.
- **Keep the payoff in view.** If the player rushes past the target, slide the burst back along the path until
  it is inside the middle of the screen.
- **Lights that touch a pale floor** need far less brightness than expected; too much floods it with colour.

## Limits and traps found while building a large ability set
- **Editable memory is shared by the whole client: 80 MB, measured on a PC.** A 1024 px picture takes 4 MB, a 512 one 1 MB. A growing mesh takes 10 MB for as long as it exists, even when empty; a finished fixed-size one 0.4 MB (60 x 7 squares), 1.2 (108 x 11) or 3.6 (180 x 20). Past the limit, creation returns nothing and effects quietly go missing.
  - Turn every growing mesh into a fixed one (`CreateEditableMeshAsync(Content.fromObject(mesh), { FixedSize = true })`) and destroy the first, **also when that step fails**: a draft left behind keeps its 10 MB.
  - Need several of the same grid? Draw one and copy it: a copy of a fixed mesh never needs the 10 MB.
  - Load one-off shapes and first molds before the pictures, while there is room. Do a full start with every module, read the console, and measure what is left by creating small pictures until it fails.
- **A glowing picture (`SurfaceAppearance` with `ColorMap` + `EmissiveMask`) only takes live editable pictures**, not baked content. For many pictures use shared slots: read each picture into a buffer at load (`ReadPixelsBuffer`) and destroy it, keep a handful of editable pictures as slots, and `WritePixelsBuffer` the ones a move needs when it starts. Under 1 ms each at 1024, no lost frame, full sharpness.
- **A MeshPart made from an EditableMesh does not centre the mesh.** Shift the points by minus the middle of their bounds first, or the piece is drawn beside its position.
- **Point colours with alpha** show only when the part's Transparency is slightly above 0 (0.02), with Neon.
- **In a place saved to an account** these APIs are blocked until the owner allows mesh and image APIs in Experience Settings > Security. An unsaved local file is not blocked. Tell the user before they save.
- Prepare all of it at load. Creating or first showing a piece in the middle of a move caused 40 to 60 ms hitches.
