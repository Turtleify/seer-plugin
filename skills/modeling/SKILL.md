---
name: modeling
description: Designs and builds 3D models for games in Blender with baked textures - characters, weapons, items, props, vehicles, furniture and buildings. Use for "make me a sword", "model this character", "build a house", matching a reference picture, or when a model looks basic, blocky, plastic, wrongly sized or does not fit the game. Engine steps are written for Roblox.
---

# Modeling

**These rules serve the user's idea, not the other way round.** **Not done before? Look up the best way to build it first,** then references and the style of their game, and give it full effort: see `art-direction`.

Load `art-direction` first for the user's lessons and the project's style. Every model is designed
for its own game and purpose; this is a way of working, not a set of ready models.

## 1. Get the direction

A model has more open choices than an effect, so more of it should come from the user. Take what they
said and showed, then fill in this card:

| Question | Why it matters |
|---|---|
| **What is it, and what is it for?** | held, worn, walked through, looked at, broken? |
| **How big, next to a character?** | give a number in studs, not "big" |
| **How real?** | blocky Roblox, stylised, or like real life |
| **A character: which body type?** | classic blocky, slim R15, or realistic; it changes every proportion |
| **What is its theme?** | one sentence: "a lighthouse that became a sword" |
| **What is it made of, and how old?** | each material, clean or worn |
| **Which colours?** | one main family, one accent, one glow at most |
| **Does it glow, move or come apart?** | those pieces must be separate |
| **What effects and sounds does it have?** | idle, in use, on hit, on pickup; "none" is an answer |
| **Who sees it, from how far?** | decides where the detail goes |
| **What happens to it next?** | animation, many copies, phones |

- **Ask when the answer changes the build** and nothing in the request, picture or game settles it: usually
  realism, size, and purpose. Ask everything at once, three or four questions, each with your suggestion.
- **Decide the rest yourself**, and list those choices in the handover so they are easy to overrule.
- If they say "just try", build with your best answers. If you get stuck on something only they
  know, stop and ask instead of guessing.
- **A reference sets the style, and the style is matched closely** (see the next part). If it, or the request, is someone else's
  character or item, say so in your first lines, check that the user is happy with the new direction, and make an original: its own name, outline, markings and colours.
  The user's own designs are theirs to match exactly.

### Read the style before designing anything

When the user gives a picture, **its style is the brief.** Look at the picture itself and write one line for each:

| Read | Example: a glowing holy greatsword |
|---|---|
| Genre | high fantasy, sacred |
| Feeling | elegant, weightless, divine |
| Shape language | long sweeping curves, slim, pointed; not blocks or machinery |
| Colours and brightness | mostly pale, thin warm metal accents, one vivid glow |
| Materials | polished pale metal, soft organic parts |
| Energy | bright light along the blade, drifting particles |
| Would break it | gears, rust, bolts, dark heavy metal |

- **Match the style as closely as you can.** Same genre, feeling, kind of shapes, proportions, colour family, materials,
  finish and energy. Someone who knows the picture should say "yes, that's what I meant" at first sight.
- **The user's own design, or one they have the rights to: match it exactly,** details included.
- **Someone else's design: stay just as close in style, and make the details new:** its own motifs, exact outline, markings
  and name. This is never a reason to drift to another look. A holy fantasy sword stays a holy fantasy sword, with your own design inside that style.
- **A clever theme must not replace the style.** If your idea pulls it into another genre, drop the idea.
- **Show the user the style line and two or three quick black outlines or plain blockouts first.** Wait for their pick only when the style is
  really unclear; otherwise name the one you go on with. A wrong direction must cost minutes, not an hour.
- Put this table in the builder's brief, together with the picture.

## 2. Collect references

- Gather several pictures from **different angles**: front, back, both sides, top, close-ups of joints
  and materials. One picture hides half the object; say which sides you made up.
- Look up **real measurements** and how the real thing is made. A blade has a bevel, a door has hinges, a coat
  has seams. Knowing why a part exists is where believable detail comes from.
- Write down proportions as ratios (grip to blade, head to body, door to person).

## 3. Design before building

1. **One idea.** The object should *be* the theme, not wear it.
2. **Outline.** Solid black, small, it must still be recognisable and unlike its neighbours in the game.
3. **Forms in three sizes:** a few big, some medium, many small. Leave calm areas; detail everywhere reads as noise.
4. **Focus.** Put the finest detail where people look: a face, a guard, a doorway.
5. **Separate** what will move, glow, swap or break.

**Low poly is the default.** Quality comes from the outline, proportions, colours and textures, not from triangle count.
Low poly is also quicker to build and lighter to play. Go higher only when the user asks for it, or
when a picture shows that a shape looks wrong without it.

| Model | Whole-model target (triangles) | Too much |
|---|---|---|
| Small pickup or repeated prop | 100-500, at most 1,000 | 2,000: it multiplies with every copy |
| Furniture, middle-size prop | 1,000-4,000 | 5,000 |
| Common item or weapon | 500-1,500 | 5,000 |
| Avatar accessory | under 3,500 | 4,000: the Marketplace limit |
| Hero weapon, vehicle, giant creature | 2,000-5,000; up to 15,000 when it fills the screen | 20,000: split it |
| Character | 3,000-8,000, at most 10,000 | 15,000 |
| Building | small repeating pieces of 50-500 each | |

**One mesh part:** above 10,000 is heavy, and 20,000 is the most Roblox accepts. Split before that.

Pick the number **before** building and tell the builder. Passing it needs a reason you can point to in a picture.

## 4. Build in Blender, in this order

Build the low-poly model directly; do not sculpt a dense one and reduce it afterwards. One script, simple shapes, and
usually two rounds of looking and fixing.
**Keep it quick.** Show the user the plain shapes first, within the first few minutes, then a textured version. Two rounds
without a clear step forward? Change the method, not the numbers, and show the user where it stands.

1. Big shapes at true scale beside a plain figure of a character. Render black outlines from every side.
2. Medium shapes: thickness, layers, joins. Round parts get 6-10 sides, thin ones 4-6. Only the main edges get a
   bevel, one segment wide; smooth shading does the rest.
3. Small shapes: model only what changes the outline at playing distance. Paint rivets, stitches, rope, seams,
   engraving and small bolts into the textures.
4. **Textures, made and baked in Blender:** base colour, roughness, metalness, normal, glow. Each material needs
   its own roughness, worn edges, dirt in the corners, and one human touch such as a chip or maker's mark.
5. Look at one sheet of renders after each stage: outline, all sides, one close-up. Small pictures are enough until the end. Fix the outline before adding detail.
6. Bring the exported file back in and check it there: that is what the game will get.

**Characters: silhouette and proportions are the job; style is only the finish.** Measure the target body first (each
part's size, joint positions, head to height). Block him in plain shapes, black and grey only, and get
him right from the front, side and back beside that body before any texture or detail. Show the user at this
stage. If he is not cool as a black shape, detail will not save him. "Looks like Roblox" means simple, chunky,
clean forms, a slightly large head and one or two standout features, not many small ones.
Then hair and clothes as big shapes, then folds and seams, and the face last from
a close-up. Hair is one chunky piece with clear locks. One mesh per body part, each overlapping its neighbour
well past the joint. Bend the arms, knees and waist before calling it finished: gaps show up there.

**Weapons and items:** read `references/items-and-weapons.md`. Size it against the hand and the body. Check it edge-on. The pivot sits where it is held.

**Buildings:** looking up references is required first, never optional: real photos and the best games that did it (`world-building`, part 1 and 2). Start from doors, steps and ceilings that fit a character and the camera behind them. Build from
repeating pieces with a few unique ones. Say how light gets in, what the weather did, and who lives there.

## 5. Give it life

An item can have an idle glow, a loose piece that sways, a glint, a sound when drawn, used, hit and dropped. Use
the `vfx` and `sfx` skills from the same list of events. Ordinary items may need none: match the scale.

## 6. Put it in Roblox

- Look up today's limits per mesh. Export GLB, metres and studs differ, so **measure the size after import**.
- Uploading: `start`, "What stays". Permanent, so say how many and get a yes first. Check size, direction, textures and holes after insert.
- Metal reflects the sky and glow shifts toward white: judge colours in the game's own light, never only in Blender.
- Give hands an attachment at the grip. Decorative parts have no collision and no mass.

## 7. Check it

Run the `qa` skill with its `modeling.md`, on captures from the game. Every model ends here, also after the last small fix.
