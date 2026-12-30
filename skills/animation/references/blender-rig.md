# The Blender rig

`scripts/rig.py` poses a Roblox R15 body in Blender from a short text file. You say where the hands, feet, hips and weapon
are; it bends the elbows and knees. It is a posing tool: it contains no moves. `example/` shows one finished
set (a scythe that breaks into two daggers). **Learn how it is written, never reuse its poses.**

1. **Measure the body:** run `scripts/measure_body.luau` in a playtest and save the answer as `body.json`.
2. **Write the set file:** `BODY`, `SHAFT` (the two ends of the two-handed weapon's handle), `PROPS` (plain boxes) and `CLIPS`.
   Every channel is explained at the top of `rig.py`. A clip has `dur`, keys or an `at(t)` function for loops,
   `events` (time, name) for effects and sound, and `info` (when it may be cancelled, when the next hit may start).
3. **Look at it:** (`blender` is the full path to the program)
   ```
   blender -b --factory-startup -P rig.py -- set.py NAME sheet frames=0,.1,.2 views=25,115,205
   ```
   `views` 25 is from behind, 115 the side, 205 the front. A sheet takes seconds; draw only what you are changing.
4. **Read the report.** `worst` = hands or feet that miss their target, or enter the body or floor (studs). `POPS` = a joint
   turning very far in one frame; fine inside a fast swing, a mistake anywhere else. `seam` must be 0 for loops.
5. **Bake:** `... NAME bake` writes `out/NAME.json`. `... all blend name=x` writes one `.blend` with every clip on a timeline, so
   the user can scrub through it.
6. **Play it in Studio without uploading:** the example first draws its effect shapes with
   `blender -b --factory-startup -P vfx/shapes.py`, from its own folder. Then `example/game/pack.py` puts the baked clips and a script into one `.rbxmx`, and
   `vfxtex.py preview` (in the `vfx` skill) gives an address that `game:GetObjects` opens in Edit. The example's script
   shows a player with blending, its own clock for hitstop, combos, cancels and the corrections in `bodies.md`.
   It moves the joints on the player's own computer, so **other players do not see it**. For a released game, convert the
   clips to uploaded animations (ask before uploading) or send the state to other players and play it there too.

Uneven spacing, big hips, bent knees. Push each pose until its outline is clear, then look at it in the game.
