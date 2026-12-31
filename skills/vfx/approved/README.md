# Approved work: the bar every new effect is measured against

Only effects that a user approved live here, as real code and stills from the game. Read `~/.seer/approved/` too, if it exists: what this user approved.
**They show how much care, not what to make.** Copy the amount of detail, the size for the moment and the finish. Never copy the shapes,
colours, timing or sound: those are designed new for each game. Hidden helpers (clocks, mesh builders, clean-up) may be reused.
All of them happen to be loud and violent. That is their genre, not the standard: a farm, a shop or a horror game gets the same care in its own mood.

| Folder | What | Look at it for | What was said |
|---|---|---|---|
| `scythe/` | seven hits and a charged attack | how much one short moment can hold | "that should be like the minimum amount of like detail that goes into it" |
| `space-scythe/` | the same moves as `scythe/`, redrawn with a space theme in the Torn light style | a theme that shows in every hit; one set of moves, a second look | of both scythes: "both acceptable. and are actually good" |
| `supernova/` | a 13 second event that takes over the world | stages, silence, scale, an answer from the whole map | asked for it to be saved; its sound: "perfect right now" |

## Add by default

- **If the user did not say how much, add.** Small touches, living details, without being asked. The least for each size is in `art-direction`; there is no upper limit.
- **If the user did say, do exactly that.** Their words beat this file.
- **Beauty decides, not the count.** A layer stays if the picture is more beautiful with it. It goes if it only clutters, hides the
  player, the item or the text, or costs smooth play. Look at the frame with and without it when in doubt.

## The layers, for any effect in any game

1. **Main shape:** one clear, solid form that reads at a glance.
2. **Contrast:** something deeper inside or behind the bright parts. Bright on pale disappears.
3. **Trace:** what the movement leaves behind, wider and softer than the main shape, and gone first.
4. **Echo:** a second, quieter answer a moment later (about 0.05 to 0.2 s for quick things, longer for calm ones).
5. **Matter:** pieces of what it is made of, in very different sizes, never evenly spaced.
6. **Small stuff:** specks, drops, dust or petals along the way, not only at the end.
7. **The moment itself:** something on the very frame it happens. A large slow thing may follow it, never replace it.
8. **The world answers:** light on the ground and on people, a mark, grass that bends, water that rings.
9. **Camera and screen,** as far as the mood allows: a kick, a drift, or nothing.
10. **What stays:** the last things to settle, so it does not just switch off.
11. **Sound** for each of these.

| Layer | Sword swing | Crop is harvested | Rare item in a shop | Car drifts | Rain starts |
|---|---|---|---|---|---|
| Main shape | torn arc | plant pops up and squashes | item turns in a shaft of light | thick smoke off the tyres | sheets of slanted drops |
| Contrast | dark core, bright edges | darker soil hole below | the screen behind goes deeper | dark rubber lines | darker sky and ground |
| Echo | thin late lines | leaves sway back | second, slower ring of glints | smoke curls over | first puddles ring |
| Matter | splinters | clods, leaves, a worm | folded paper, ribbon | gravel, bits of rubber | splashes, dripping edges |
| World | floor cracks | neighbours nod, a bird leaves | other cards dim and lean away | cones wobble, leaves lift | people get wet shine |
| Camera | kick | tiny bounce | slow push in | leans with the slide | none |
| Stays | marks that heal | an open patch of soil | a slow shimmer | tracks | wet shine, last drips |

These rows show the thinking. Do not build them word for word. A footstep or a button is small and short, yet still has a shape,
an echo and an answer. In a set of moments, each has its own main shape and one of them is clearly the largest.

## How to use it

- **Before building:** open the stills of the nearest folder and write down each layer for this moment.
- **Before showing:** put a sheet of the new film beside the still, same number of frames and same size. For each moment say *richer*,
  *equal* or *thinner* **for its size and mood**, and build up what is thinner. A calm moment beside a loud picture: count the layers that are there and how
  carefully each is drawn, not the light or the size. A pass from a judge does not replace this.
- **The judge** gets the still as "the minimum bar for care and detail; not for style, size or loudness".

## Adding to it

New approved work goes in `~/.seer/approved/<name>/`, never in this folder: an update of the plugin replaces it. Only after the user says in their own words that an effect is good. An unanswered hand-over or a judge's pass is not approval.
Save its code, the script that drew its pictures, one still sheet, and a line with the user's words in its `NOTES.md`. First choice are
genres that are missing. Keep three to six; when a better one comes in, ask which one to drop. No films, no asset ids that belong to one account.
If the user corrects the same thing twice, make it a rule above.
