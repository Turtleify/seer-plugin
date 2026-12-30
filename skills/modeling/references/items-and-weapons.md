# Items and weapons

## The object's story

Answer these in a sentence each; every one of them turns into something you can see.

- **Who made it, and for what?** A tool, a gift, a trophy and a mass-made sword are finished differently.
- **What has it been through?** Wear goes where hands, edges and the ground touch it, not evenly all over.
- **How does it work?** If it opens, folds, burns or loads, build the hinge, latch or wick that lets it.
- **What makes it rare?** Common items get one good idea. Legendary ones get a second read up close, moving
  parts and their own light. Rarity comes from the design, never only from more glow.

## Size it against the body

| Item | Starting size beside a 5-stud character |
|---|---|
| Dagger, wand | 1.5-2 studs |
| One-handed sword, hammer | 3-4 |
| Greatsword, staff, spear | 5.5-7.5 |
| Potion, coin, key | make it 1.5-2 times real size, or it vanishes at player distance |

- Grip: as thick as the hand can close on, one hand's width long per hand, plus a little.
- Exaggerate the working end (blade, hammer head, barrel); keep the grip believable.
- Hold it in the character's hand early. Check it against the legs, the ground and the camera, and how it sits on the back.

## Parts, from big to small

Weapon: working end, joint or guard, grip, end cap. Give each its own shape and material, with a clear
border between them. The place where two parts meet is where cheap models give themselves away: add the collar,
bolt, wrap or weld that would really hold them together.

- **Break the symmetry once or twice:** a notch, a bent piece, a loose strap, one missing slat.
- **Calm next to busy.** A detailed guard needs a quieter blade.
- **Edges:** every hard edge has a bevel that catches light. A blade has a separate, brighter cutting edge.
- **Light has a source.** Decide where it comes from, make that brightest, and let it fade along the item.
- **Glass and crystal** need thickness, bright rims and something inside. Flat bright colour looks like plastic.

## Moving and loose pieces

Separate them from the start, each with its pivot where it really turns. Test every one at both ends of
its movement for clipping. Give each a reason: shutters open as it charges, shards circle as it wakes.

## Its life in the game

Write one list, then use the `vfx`, `sfx` and `animation` skills from it. "Nothing" is a fine answer for small items.

| State | Looks | Sounds |
|---|---|---|
| Lying in the world | glint, slow turn, light on the ground | faint hum when near |
| Picked up, drawn | parts wake, light rises | its material, then its power |
| Held, idle | small drift or flicker | almost nothing |
| Used | trail from the working end, parts react | the swing, scaled to its weight |
| Hits | sparks or marks that suit its material | contact, body, ring |
| Put away | light sinks, parts close | a short, soft version of the draw |

## Review sheet

One picture, sent to the user at each stage: front, back, three-quarter, edge-on, solid black, in a
character's hand, at player distance, and close-ups of the joint, grip and working end.

## Low poly that still looks expensive

Targets are in `SKILL.md`: 500-1,500 for a common item, 2,000-5,000 for a hero one. Spend them like this:

1. **Outline first.** Most of the budget goes where the black shape changes: tip, guard, notches, missing pieces.
2. **Simple solids.** A grip is an 8-sided tube, an arm is a tapered box, a slat is a strip, a crystal is a few flat faces.
3. **Let the textures do the small work:** wraps, rope, stitches, bolts, rings, engraving, scratches, shading in the corners.
4. **Clean colour blocks,** dark next to light, with a brighter painted line along main edges.
5. **No hidden faces,** and nothing modelled that disappears at playing distance.

Small round things are where triangles vanish: rope, wraps, bolts, rails and rings. Check them first when over budget.

If a model is already too dense, rebuild its parts with fewer sides and bake the old detail onto them. Show old and
new side by side with both counts. A slightly chunkier look is fine as long as it still looks good.

## Seeing it in Studio before any upload

`py skills/modeling/scripts/studio_preview.py MODEL.glb` puts the model, with all its maps, into Studio on this computer only.
Uploads are permanent, so look here first. Learnt while making it:

- `SurfaceAppearance` refuses local files; EditableImages made from them work.
- Live meshes and images share one small memory budget. Bake each mesh and free it; keep only the colour map full size.
- A light inside a lantern sits very close to its own metal, so start near 0.25 brightness. Bright brass turns flat yellow.
- Judge glow in the game's own light, asleep and awake, before changing any texture.
