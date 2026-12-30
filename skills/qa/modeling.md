# QA for models

Judge captures from the game: front, back, both sides, top, close up, and at normal player distance.
Every answer points at something visible.

**Low poly is a pass, not a fault.** Judge what a player sees, never how many triangles there are to admire. Flat
faces, few sides and painted detail are fine when the outline, colours and finish look good. Do not ask for more geometry
unless you can name the view where the shape looks wrong; try a texture or shading fix first.

1. **Is it the style the user showed?** Do this first, at the blockout and again at the end. Put it beside their picture and
   compare genre, feeling, shape language, colours, materials and energy. Would a stranger put both in the same game?
   Name the three biggest style differences and fix them. If a stranger would say no, it **fails**, however well made it is: go back to the design. Then go through their words one at a time.
2. **Known by its outline?** Fill it black at thumbnail size.
3. **Is the size right** beside a character, a door, a hand? Give the number.
4. **Is every side finished?** The back and underside are where effort runs out.
5. **Can you name each material** without being told? Do they shine differently?
6. **Does it hold up as close as a player gets?** Look at three places. Painted detail counts. Visible facets are fine if
   they look deliberate; a round part that looks broken is not.
7. **Is there calm as well as detail,** and does the eye land in the right place first?
8. **Does it make sense?** Could it be held, opened, worn or stood in? Does anything float with no reason?
9. **Does it fit its game** beside three things already in it?
10. **Is it its own design?** Not a recolour of something made earlier, nor someone else's.
11. **Does it move safely?** Characters: raise the arms, bend the knees, twist. No gaps, nothing poking through.
12. **Is it alive enough for its scale?** Glow, moving parts and sounds present, or left out on purpose.

| Mesh and texture check | Pass |
|---|---|
| Triangles | at or under the target in the `modeling` skill. Being lower is good. Being higher needs a visible reason |
| Surface | no holes, inside-out faces, flicker, or loose bits |
| Textures | no stretching, visible seams, blur or flat plastic at player distance |
| Pivot and pieces | held, hinged and glowing parts separate, turning around the right point |

Add **Material** and **Finish on every side** to the score table in `SKILL.md`. It passes with nothing below 4, on looks at playing distance.
Stop as soon as it passes: more rounds on details nobody will see cost time and add nothing.
