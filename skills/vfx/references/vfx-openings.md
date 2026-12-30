# Openings: portals, rifts, cuts in space, broken reality

Use when something should look **open**, not painted: a portal, a tear, a window, a mirror world, a hole in the floor.
Worked out in Roblox (no custom shaders); the ideas carry to any engine.

## A picture on a shape is a sticker. A window needs these four

1. **The inside is looked up by view direction, not by the shape.** Every frame, for each point of the opening, take the
   direction from the lens to that point and use its compass angle and height as the texture position (`u = angle / 2pi * tile`,
   `v = -height / pi * tile / 2`). The other world then stands still behind the hole while the hole moves: endless depth
   for the price of a few hundred numbers. Needs a picture that tiles, and unwrapping of the angle round the shape's middle.
2. **A lip:** a thin white-hot line, then a tight coloured glow, both along the true edge. The glow is mesh with alpha to
   zero, never bloom alone.
3. **A torn edge:** straight runs between uneven corners (1-4 steps each), different on the two sides. A smooth wave reads as a leaf.
4. **It pulls:** light, dust and scraps nearby fall into it, faster as they near it.

Build it along the **real path** of whatever cut it, opened in the order the blade passed. Turn its width partly towards the
lens (about 60%), or it vanishes edge-on. It opens past its width and settles, holds, then snaps shut to a hairline that is gone last.

**Not a sticker with an outline.** A first version with an even white border, smooth sides and a frozen shape was judged exactly
that. What cured it, in this order: the lip's thickness runs from a hair to a finger along the edge (noise, 0.2-2.3 times); the
edge is redrawn about 14 times a second; the other world stands a step *behind* the lips, with a dark wall between, faded out where
the wall would be seen from outside; slivers of the broken surface hang about and drift in; a trench opens in the floor under it.

**Bigger than the thing that cuts.** Stretch the path outwards from the hand (1.3-1.8 times the weapon's reach for the biggest
moves). Exactly at the blade it looks like a trail; past it, the blade looks as if it cut the world. A big opening should also lie
*across* the view, not along it: one that runs away from the lens folds into a lump. Check it from behind and from in front.

**Moving through one:** a slit opens at the start and closes before the camera reaches it, a long tear marks the way between, and a
second slit lets the body out. A good dash, teleport, door or level change.

## Time and glass

- **Glass:** cut a plane into cells that share their corners, so it is whole before it bursts. Bright rims, faint panes.
  Break it from the middle outwards. Shrink pieces that come within about 20 studs of the lens.
- **Rewind:** fly out, stand still for .1-.3 s, then come back *accelerating* along the same path. Whole again, one glint. It heals the
  damage and tells the story "time" with no words.
- **Sliced things** part along a clean slant (box + two wedges + box), slide down it, hang, and are rewound. Bodies shift by half a width and snap back.
- **Delayed cut:** hairlines only while the move passes, a second of quiet, one small gesture, then all of them open at once.

## Contrast is what makes it glow

- Darken the world for as long as openings are on screen. When a hit follows while the last darkening is wearing off, start again
  from the saved values, not from the half-way ones, and never skip it.
- **Light on the floor kills it.** Lamps bright enough to be seen turned the whole floor white. Start at a tenth of what seems right.
- One bright white frame at most, then back to dark at once: the opening needs something dark to stand on.

## Traps

- A freeze star is four slim blades with a ridge, not a fat star; the accent colour only where they cross.
- The same round puff on every target reads as copies. Tear mist out along the blade's direction, unlike each time.
- Straight runs between few points read as a polygon with an even glow. Use a curve through the points, 50 or more along the edge, a
  slow drift for each lip, and teeth of very different length at uneven distances. Teeth at even steps read as a saw or a leaf.
- A pause in which everything stands still reads as broken, not tense. Keep it near 0.7 s, and let the cuts swell, shiver and leak
  faster and faster until they open. Test it on a *small* charge too: a fix tied to the full one leaves the small one dead.
- The payoff must grow out of what the hero cut. Start the big tear in his first cut; a tear that hangs somewhere else looks pasted.
- A flat, level sweep hides the blade: it lies edge-on. Raise the camera, swell the weapon by a third, and rim it with light.
- Mist cut off in a straight line at the floor gives the flat card away. Lift its centre by half its size.
- Broken panes in one flat colour look like paper. Let some still show the other sky, and make each rim uneven.
- The fighter vanishes in a big effect. Give them a thin line of light that shows through everything while they attack, a black
  cut-out for a few frames on the big hits, half as much mist within five studs, and fade whatever stands between them and the camera.
- Light on a lip must not grow with nearness: thin it when the camera is close, or one tear fills the screen with a flat band.
- Cracks belong on a surface. A crack drawing standing in the air is seen at once as a pasted picture.
- Use four or more crack drawings in turn. One drawing turned about is recognised by the third target.
- Curls that sweep all the way round with a smooth inside read as an eye with lashes. Short arcs, ragged at the root.
- Thin crossed planes show a dotted seam where one is seen edge-on. Make the second narrower and one flat colour.
- A low camera in front puts the opening across the hero. Film from above the lips, so the hero stands inside what was cut.
- Ghost copies of a body and panes of glass fade out near the lens (7-15 and 14-34 studs), or a stray limb fills the screen.
- Drifting grains that look right at dusk are confetti in daylight. Look at every light the game has.
- Film at the strongest version (full charge) and check that it really was that one.

## The line: an impact frame that opens

Asked for by the user in place of a plain explosion: "it draws a line, that line expands out, and then it explodes after a short delay." Five beats, in real time, while the world's clock stands still (total about half a second):

| From | What |
|---|---|
| 0.00 s | Everything stops. The picture goes black and colourless; only what glows is left, and that is hidden too. The fighter is a cut-out with a thin outline |
| 0-0.10 | One thin line draws itself across the whole screen, slightly aslant. One dry, thin sound with it |
| 0.10-0.17 | It hangs there |
| 0.17-0.33 | It is stretched open into a tear with uneven lips; the other world shows inside and a little colour comes back. The tearing sound is cut off before it is done |
| 0.33-0.52 | **Nothing moves and nothing is heard.** At least 0.1 s of real silence |
| 0.52 | The lips fly off the screen in 0.14 s and what they leave behind is the explosion, thrown out along that same line |

- Draw the line right before the lens. Out in the world a pillar breaks it in two and the floor cuts its end off.
- When the camera moves as it blows, let the lips ride with the camera. Otherwise the tear seems to shrink just when it should burst.
- Nothing else may glow in the black frame: hide the older tears, their light and any glowing edges, and close them for good while nobody sees it. Given back, they turn up behind the explosion as clutter.
- Keep the hole filled until the burst has begun, and cover the frame in which it empties with one very short flash. Emptied early, it becomes a hollow wire outline and the payoff deflates.
- Once the lips have flown off, delete them. Told to close like any other tear, they shrink back into the picture.
- It replaces the freeze star and the negative frames. Both together are four flashes in a third of a second.
- Test it cut off in the middle (dash, attack, death): the black must always go away.

**A stronger last beat: the other sky takes the whole screen, then breaks.** It replaced an explosion that judges kept failing.
- The lips fly off the picture in about 0.1 s and for two or three frames there is nothing but the other sky and his cut-out.
  Change the camera's place then: nobody can see the cut.
- Aim the brightest part of the sky picture at the middle of the screen. Left to chance, the hole is sometimes plain black. Use
  fewer repeats than for small tears, or the same cloud shows twice.
- What flies off is made of that sky: long, uneven, thick splinters cut like flint, some faces dark, some lit, a bright edge on
  some sides only. They start spread over the whole view, away from the fighter, wear down to needles and are gone in half a second. A
  few tiny ones hang in the air until time takes them back.
- One weak flash (a third of full white, 0.05 s). Stronger or longer, and it greys out the fighter on the best frame.

## Keeping a long combo clean

What fresh judges and the flow check found once every single hit looked good on its own:
- **Old marks make room.** When a new hit begins, the tear of the hit before dims to about 40 percent and the ones before that close. Otherwise the leftovers outshine the new cut.
- **Thin out the small stuff in the fastest hits.** Half the needles and sparks where hits come closest together.
- **The burst belongs to what was hit.** Keep it at least 5 studs from the fighter, or it swallows the pose.
- **No long splinter near the lens.** Within about 10 studs it turns into a flat bar across the screen.
- **Broken glass needs a ragged outline and depth.** Drop most of the outer tiles and start the rest at different distances, or it reads as a rectangle.
- **A cut surface seen from above is a flat bright card.** Let its glow go within 0.4 s.
- **A filmed camera needs an empty foreground.** Hide tall things between lens and fighter for the whole shot, then fade them back in. Test it standing right beside a pillar, not only in the open.
- **Darken the world over about 0.3 s,** never in one frame.
- **A tear closes over 5 to 7 frames, its ends first.** Gone in one frame, it reads as a glitch.
- **Sparks in three sizes, slightly curved, with a thin tail.** Straight white sticks of one length look like spilled matches.
- **Hide a glass pane when it is seen edge-on.** It turns into a dotted line.
- **A pale veil over the whole screen lasts one or two frames.** Longer, and it greys out the explosion under it.
- **A wide smear thins out near the lens and at the floor.** Otherwise it is a flat disc over the picture, or it is sawn off in a straight line.
- **The ghost he leaves behind is tinted and see-through.** A solid white one is brighter than the fighter.
- **Measure a grip before changing it.** A judge saw empty hands in two frames where the weapon was rolling behind the back. Log the distance from each hand to the shaft on every frame, then decide.
