# How good fire, water and ultimates are built (from artists' breakdowns, adapted to an engine without custom shaders)
Facts from the pages listed at the end; lines marked (ours) are our translation to Roblox and still need proof in the game.

## Fire slash
- **Two layers of nearly the same shape: a hot fire sheet on top of a smoke sheet.** The fire ends first and uncovers the smoke. If shapes and texture detail don't match, it reads as two things.
- **Heat over life:** strongest glow at the start, then a clear move through orange and red to dark smoke. A glow that simply gets weaker everywhere looks cheap.
- **Erode, never fade:** the picture is eaten away by noise until only licks remain. A plain fade is judged weaker.
- **Known mistakes:** a hard edge that cuts the front; a hard black outline round the whole effect; smoke whose detail doesn't match the fire. (All three were in our first version.)
- (ours) Erosion without shaders: draw the sheet as a flipbook whose frames are the same flame eaten by the same noise at a rising threshold, with a bright rim at the eaten edge; or keep one picture and move per-vertex alpha by noise on a fine mesh. Stream the picture along the blade with UVs while it erodes. Two pictures moving at different speeds hide the repeat.

## Drawing flames
- Start with an S-curve for the wind, then a body that is thick at the root and tapers. Flames rise; only explosions mushroom.
- Bite C-shapes of different sizes out of the outline; leave small hooks where bites meet. Slightly wobbly, never exact. Inside, a few swoops that follow the outline.
- Avoid twins: no two neighbouring licks with the same size, angle or beat. The motion is a wave travelling up, like a flag.
- Zones: hot centre, body, thin edge line, flashes of glow.

## Fire particles
- Flipbook sprites, random size and life; small at birth and death, large in mid life; pushed opposite to the movement so they trail. Sparks live shorter and curl.
- Visible sprite seams in a cloud: halve the life, fade faster, make it softer and more see-through at the edges, fill gaps with one more sprite.

## Explosion / impact
- **Opposite motions:** the bright star shrinks from big to small WHILE everything else expands. The other way round loses the punch.
- Build-up: shapes fly inward, a ring shrinks, the star flickers as it grows; bright ones vanish into a dark one just before the bang.
- Expanding shells with dark smoke moving over them break the round outline and look lit from inside.
- Alternate light and dark sparkles. Darkest values lean to the complement of the main colour (cool dark for fire).

## Water
- Separate layers that never move in lockstep: deep body, mid blue, darker "thick" patches, light flow lines, foam only where water meets air. Several blues, not one.
- Order: outline, depth colour, shadow, foam last. Rounded outer corners, pointed inner corners.
- **Make the final splash first**, it matters most; derive the stream and small splashes from it.
- Dissolve through noise with a thin foam band at the eaten edge.

## Ultimates
- Build-up, peak, release. Add a second phase shortly after the first to give weight. At the end the core holds a moment, then the outer power collapses quickly, as if it can't be sustained.
- The peak (most elements, strongest contrast, most saturated) comes early in the life of each effect; the rest is a longer, calm, low-contrast release. No linear curves.
- Pure white only for the instant of impact; the body stays in mid values. Check a grayscale still: is the hero the strongest contrast?
- Primary elements: clear outline, sharp, bright. Secondary: softer, darker, simpler. Don't stack many see-through layers over the target.
- The brightest, sharpest part is the leading edge; it reads as speed without blur.
- Size matches importance: hit < medium < large < ultimate, each clearly a step.
- Can you hear the sound in your head from the picture alone? Then the timing is right.

## Proved in a game (ours, Roblox)
- **Big burst = drawn frames, not a growing shape.** A ball, dome or crown mesh that scales up reads as plastic or glass. About 16 frames of one burst, white core to torn rags, on two or three slightly bowed cards at different depths, one mirrored and later, plus real 3D debris and a ground wave.
- How a frame is drawn: start from an outline whose reach varies by ridged noise around the angle (tongues of unlike length). For later frames, trace each point back through two large eddies and several small swirls. Colour by heat, eat the edge by a threshold, and put lit smoke behind. `scripts/vfxflow.py` has the noise sampling, colour ramp, brush hairs and a small flow solver.
- **One connected mass with a hot root.** Several copies of one flame picture around a point read as flowers.
- Columns of fire: bundles of ragged tongues of different height and lean, thin feet, never tubes.
- Coloured light on the floor must stay dimmer than the effect that casts it. Check it on a pale floor.
- The climax must beat the build-up in size, brightness and detail. Put the two stills side by side.
- The power-up version of a move must visibly beat the plain one, also when it hits nothing.

## Sources
realtimevfx.com/t/wip-help-fire-slash-craving-for-tips/20818 · 80.lv: anime fire beam in Unreal · Zelda-style combat VFX · League-inspired explosion in UE5 · fireball in UE5 · layered water (Avatar) · VFX staples: shape, colour, motion · stylized water for Nimue · vfxapprentice.com: stylized fire, water FX, 10 tips from the League style guide · devforum.roblox.com/t/1794034
