# Designing destruction

Read this for any effect at level 1 or above in "Is it destructive to the map?" (`SKILL.md`).
It is a way of working something out, not a set of damage to pick from. The answer must be new
each time.

## Three tests

Every piece of damage passes all three, or it is redesigned.

1. **It makes sense.** You can say what force did it, and that force would really do that.
2. **It matches the scale.** Its area fits how big the effect looks on screen.
3. **It belongs to this effect only.** No other effect in the game leaves the same marks.

## 1. Start from the force

Finish this sentence first: *"This effect ___, so the ground ___, and the objects ___."*

| Force | What it really does |
|---|---|
| **Cutting** | thin, clean, along one line; nothing beside the line is touched |
| **Blunt impact** | dents, cracks spreading from one point, a ring of raised ground |
| **Blast** | digs out the middle, throws a rim outward, strips the sides that faced it |
| **Heat** | melts, sags, drips, glazes and chars; the shaded side survives |
| **Pull or gravity** | things lean, lift and tear toward the middle; surfaces peel up |
| **Cold** | crusts over, splits, shatters into flat plates |
| **Electricity** | branching burns that jump to metal and to the tallest things |
| **Water or wind** | scours, soaks, strips loose things, piles them up on the far side |

Most big effects have two forces, one after the other. Let the second act on what the first
left behind. Then let the hit thing's **material** and **distance** change the result: near is
destroyed, middle is broken, far is only dusty, bent or shaken.

## 2. Measure the scale

Do this with numbers, before building. A feeling that it is "big enough" is usually wrong.

1. Write down how wide the effect is at its largest, in the engine's units.
2. Pick how far the damage reaches from this table.
3. Write down the damage's real width after building, and compare the two.

| Kind of effect | Damage width compared with the effect |
|---|---|
| Blade, beam, bullet | as long as its path; narrow |
| Contact hit | 0.5 to 1 times |
| Explosion | 1 to 1.5 times, with dust and shake going further |
| World-ending move | at least as wide as the blast looks; reaches past everything the player can see near them |

- **Depth and height grow too.** A crater ten times wider with the same knee-high rim looks
  like a stain. Rim, slabs and thrown pieces scale with the width.
- **Size needs a ruler.** Keep something of known size in the shot: the player, a pillar, a house.
- **Mix the sizes.** A few huge pieces, more middle ones, many small. All one size reads as gravel.
- **Bigger is slower.** Large pieces rise, turn and fall slowly. Fast ones look like toys.
- **Show it.** If the camera never pulls back far enough to see the whole wound, nobody knows it is there.
- **It works downward too.** A light tap that leaves a crater is just as wrong.

## 3. Make it its own

List the damage every other effect in the game already leaves. The new one must differ in at
least **three** of these: outline, depth, how the pieces are shaped, how it glows and cools,
how it spreads, what it does to upright objects, how it heals.

The clock, the mesh builder, the clean-up and the save-and-restore code can be shared between
effects: that is plumbing nobody sees. The shapes, marks, pieces, timing and healing cannot.
**Being able to call an existing function is never a reason for the damage to look like that.**
Sharing a look is right only when the player should read two things as the same: one weapon's
light hits, or a set of moves meant to match. Say so when you do it.

## 4. Build it in this order

1. **Outline**, seen from above and from the player's eyes, in plain grey. Fix the size here.
2. **Depth:** rim, walls, broken edges. Then the mixed pieces.
3. **Arrival:** each part starts when the force reaches it, near before far.
4. **Heat and light:** what glows, how it cools, what it lights.
5. **Objects:** what this force does to each kind of thing standing there.
6. **Healing:** in a way that suits the force, never a pop. It ends whole even if interrupted.

In Roblox, build large ground shapes as one mesh (under 20,000 triangles, the most one mesh may have; split above that), not
hundreds of parts. A mesh baked from an EditableMesh **keeps its own origin**: placing it as if it
were centred leaves it floating by half its height. Faces are one-sided, so if you can see
through a wall from inside, reverse the winding.

**Rubble that looks real:** split a block unevenly, again and again, stopping early for some pieces, so slabs and chips
mix. Equal cubes look like a grid coming loose. Chips fly, slabs topple. Let the break run outward from the hit. When a piece looks for
the floor, look *through* whatever is breaking or standing upright: a pillar's own top was once taken for the floor, and its pieces hung
in the air. Cap the total, with fewer pieces per object when many break at once.

## Worked example: how one was reasoned out

This shows the thinking. Do not reuse the result.

- **What was wrong:** a supernova filled the sky, but its damage was seven cracks borrowed from
  a sword slash. They reached about 50 studs under a blast hundreds of studs wide. It failed all three tests.
- **Force:** *it bursts with star-hot heat, so the ground is thrown outward and melts, and the
  pillars lose the side that faced it.* No blade, so no cuts.
- **Scale:** the blast pictures are up to 620 studs wide at the hit, so the crater is about 580 across at the
  rim with walls 60 to 90 high. The whole arena sits in the bottom of it, as the ruler.
- **Its own:** a mountain ring, black glass, a molten net that cools from white to red, plates
  as big as houses, pillars melted to a slope. No other effect leaves any of those.
- **What only showed up in the game:** the walls faced the wrong way, the ring floated 45 studs
  up, and the last shot was too dark. A picture from the player's height caught all three.

## Levels: is it destructive to the map?

**Damage must make sense for its cause, match the effect's size, and belong to this effect only.**

Decide the level on purpose, and say it to the user in one line. Take it from the move's scale
and what the game needs, and ask when it would change how the game plays.

| Level | What happens | Use for |
|---|---|---|
| **0 None** | light, dust, wind only | small hits, pickups, anything seen constantly |
| **1 Surface** | scorch, scratch, crack, ball mark | medium hits |
| **2 Deep, temporary** | real cuts, craters and missing chunks that heal in 4-8 s | big moves (the usual choice) |
| **3 Broken, temporary** | pieces fall, then rebuild | cinematic moves, only if the user wants it |
| **4 Permanent** | the map stays broken for the round | only when the game is designed around it |

- **Levels 0-3 are drawn on each client.** The real part keeps its collision, so players
  never fall through a hole or lose cover. Level 4 is a gameplay system: the server owns it.
- **Keep it standing** unless the user asked for collapse: leave a core inside a deep cut.
- **Material decides the damage.** Stone chips and chars, wood splinters, metal glows and
  bends, glass shatters, grass and dirt throw up clods.
- **Say what cannot be damaged:** spawns, goals, court lines, UI signs, other players.
- **Plan the repair too.** It heals visibly (fades or grows back), never pops, and goes back
  to normal if the effect is interrupted or played again.
- **In Roblox,** `GeometryService:SubtractAsync` on the client can remove any shape you design
  from a real part, prepared during the wind-up. Nine pillars took under 0.2 s on a PC. It
  handles anchored Parts up to 80 studs; anything else falls back to a surface mark.
