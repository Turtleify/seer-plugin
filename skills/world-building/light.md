# Rich to look at, light to run

A world looks detailed because of what is close, what repeats well and how it is lit, not because everything is there at once. Plan this before building; it is hard to add later.

## How big games do it
- **Layers by distance.** Real shapes near you, simpler ones behind, flat pictures of trees far off, haze over the last change. Croteam lists the stack for Serious Sam 4 the same way: bare terrain, forest pictures, near trees, small plants, blades of grass.
- **Few models, many copies.** Turn, resize and tint the same three rocks. Identical mesh and identical look are drawn in one go. The risk is that people notice the repeat: change angle, size, colour and neighbours, and keep one or two shapes that exist only once.
- **Rules place plants, not hands.** Horizon Zero Dawn grows its plants around the player from rules (Guerrilla, GDC 2017): about 250 of 500 kinds near you at a time.
- **Do not draw what is hidden.** Hills, bends and cliffs are free savings, so lay out paths to use them. Roblox skips hidden things by itself.
- **The picture lives in light, haze and textures** that repeat across the ground, not in triangles.

## In Roblox (their guide, December 2026)
- A rough ceiling on a weak device: under 1,000 draw calls and 1,000,000 triangles. Choose the weakest device you care about and test on it.
- Same mesh id + same SurfaceAppearance (or same material) = one draw call for all copies. Upload each mesh once and clone it. Tint with `SurfaceAppearance.Color` or `Part.Color`, not with a second picture.
- Streaming on. Big things built in Edit: `Model.LevelOfDetail = SLIM` on one model per group of neighbours, never on thousands of small props; it does not work for models made while the game runs.
- `RenderFidelity = Automatic`. No shadows from grass, flowers and pebbles. Box or Hull collision, none on plants.
- Pictures: 512 is usually enough, 256 for small things. Roblox's own materials cost the least memory; own ones only where they carry the look.
- Partly see-through surfaces stacked behind each other are drawn again and again: few leaf cards per tree, small mist.

## What it cost here (island, one fast PC, 2026-12)
The graphics card needed 3 to 4 ms a frame, of 16.7 allowed. **Standing detail was cheap; moving things were not:**

| Part | Cost each frame | What helped, without a visible change |
|---|---|---|
| Sea | 5 ms of script + about 3 ms to hand over | points behind the camera keep their place: 3.4 ms; every second frame when seen from high up |
| Wind in the plants | 2 ms + about 1 ms of new shadows | nothing behind you moves; far plants move every 3rd or 5th frame: about 1 ms |
| Shadows | 1 ms | small plants cast none |
| 1,250 plants and rocks standing still | under 1 ms | already layered |

The forest went from 50 to a steady 60 frames a second. Walking through it for 8 seconds: 16.7 ms on average, 25 at worst, at most 222 draw calls and 479,000 triangles.

**So:** spend freely on shapes, textures and light; be stingy with what a script moves every frame. Before moving something, ask: is it on screen, is it near, would half as often look the same?

## Measure, do not guess
1. Fix the camera, wait a second, average about 80 frames. `Stats` has `RenderCPUFrameTime`, `RenderGPUFrameTime`, `SceneDrawcallCount`, `SceneTriangleCount`, `ShadowsTriangleCount`; each script here has `look()` or `cost()`.
2. Switch parts off one at a time and note the difference. A frame of 16.7 ms only means the screen is the limit: compare the render times instead.
3. Fix the biggest one, take the same pictures again, compare.
4. Measure the worst view and while walking, not only the pretty one. A fast PC says nothing about a phone: say so when none was tested. On a weak device use `Layers` `scale = 0.6` and `Ocean` `every = 2`.

Sources: Roblox "Improve performance", "Design for performance" and "SLIM"; Guerrilla's "GPU-based procedural placement in Horizon Zero Dawn"; Croteam's "4 million acres" (GDC 2019).

## When something looks wrong, count before you turn numbers

Too much foam had five possible sources (crests, trails, drifting patches, breaking waves, surf against cliffs). Guessing changed three of them for little. A temporary
copy that added up each source by water depth found it in one run: a rule that whitens one grid point beside a rock. Far away the points stand wide apart, so a thin line became a belt.
**Anything painted on single grid points must fade as the grid gets coarser**, and must be looked at from close by and from high up.
