# QA for animation

Evidence: a recording from the game camera at full speed, single frames of every key pose, and one side view.

1. **Can you name the move** from its contact pose filled in black?
2. **Does it respond at once?** Count frames from button press to first visible movement, and to contact.
3. **Do the stages read:** wind-up, strike, contact, follow-through, settle? Is the strike clearly the fastest?
4. **Is there weight?** Hips lead, body over the feet, longer recovery for heavier moves.
5. **Do the feet slide** while planted? Do hands stay on what they hold?
6. **Does anything pop?** Watch every blend: into the move, out of it, and cancelled at three different moments.
7. **Do body, effect, sound, shake and hitstop meet on one frame?** Give the difference in milliseconds.
8. **Does anything gap or clip** at the extreme poses, from behind too?
9. **Do loose things follow late,** and does a held pose still breathe?
10. **Does it suit this character?** Would another character do it differently?
11. **Spam it.** Mash, cancel, get hit during it, turn, jump. Nothing sticks, freezes or doubles.
12. **Is it fine on the hundredth time?** Loops hide their seam; common moves do not tire the eye.
13. **Does it capture the genre?** Hide the interface: do the idle and the run alone say what kind of game this is?
(14, 16 and blocks: only if it fights.)
14. **Is each weapon or ability its own fighter?** Compare outlines of stance, run and first attack. If only the prop
    differs, it fails.
15. **Does every action have its effect and its sound** on the marked frame, at the standard of `vfx.md` and `sfx.md`?
    An animation with weak effects is not finished; say so.
16. **Does the full combo come out** by clicking steadily, on a target and in empty air? Do its hits differ and build up?
17. **Does it hold on other bodies:** blocky, tall and thin, short? Hands on the weapon, feet on the floor.

18. **Is it smooth?** Give the bake's sharpest change of joint speed for each clip, then step through the fastest part in the
    game. Any joint that jumps in one frame fails, unless that snap was planned.
19. **Which references was it built from?** Name them, and say what was taken from each.

20. **Does the movement fit the chosen style,** and match its effect's style, or is it the last set's posing again?

Also check at low frame rate, with network delay, and as another player sees it. Say which were not tested.

Add **Response**, **Pose** and **Weight** to the score table in `SKILL.md`. It passes with nothing below 4.
21. **Hide the effects: does the body still act?** The commonest late finding is one pose held while only the effects
    move. Check form changes, blocks, dashes and power-ups first; attacks usually get the care.
22. **Is the settle varied?** Every move ending in the same wide stance reads as a scarecrow.
23. **Mash everything at random for 30 seconds,** then compare light, camera, speed and hidden parts with the start values.
