# QA for light and shaders

Same four questions and score as `SKILL.md`, plus these. Take the frames from the player's own camera, in every light the
game has, from the same spots each time.

**Frames needed for each light:** outdoors; indoors or under a roof; the player close up in sun and in shade; one frame of each main
material close up; running from sun into shade; mid-attack; the biggest effect; and the first two again at the lowest graphics level.

1. **Can you name the time of day** without the label?
2. **Is the sun or moon where the shadows say it is?**
3. **Does light come through things?** Point at the gap each ray comes from. A ray with no gap behind it fails.
4. **Are there real shadows,** soft at the edges, that ground every object? Nothing floats.
5. **Is shade a colour, not a hole?** Not black, not purple, detail still visible.
6. **The player:** a lit side, a shaded side and a clean outline against the background? In shade, can you read the face?
7. **No trick showing:** no pool of light following the player, no fog from a ray in front of the camera, nothing pulsing.
8. **Does each material answer the light its own way?** Metal, stone, wood, cloth and leaves should not look like the same plastic.
9. **Running:** does the light on the player change smoothly between sun and shade?
10. **Attacking:** do the hits still read in the brightest and in the darkest light? Afterwards, is the right time of day back?
11. **Nothing burnt out:** pale floors, white shirts, leaves at night.
12. **Is it more cinematic than real life, and still believable?** If it looks like the default sky with a filter, it fails.
13. **At the lowest graphics level** the fine shadows go. Is it still readable, with the same mood?
14. **Frame rate** with rays, lamps and effects at once.

Say which of these were not checked. A low graphics level in Studio is not a real phone.
