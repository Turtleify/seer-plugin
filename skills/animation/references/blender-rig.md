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
6. **Play it in Studio without uploading:** `python SK/runtime/pack.py FOLDER NAME` puts the clips, `Moves.luau`, `Effects.luau`, sound, weapon and pictures into one
   script and prints its address. Start from `runtime/demo/`: a set of two moves that runs as it is. The runtime has the blending, the combo, hitstop, travel,
   targets and the corrections in `bodies.md`; it holds no moves and no look. Its hooks: `F.*` in `Player.client.luau`, `K.*` in `Toolkit.luau`.
7. **The modelled weapon** replaces the boxes when `Weapon.rbxmx` is in the folder: in Blender the grip is at the origin, the shaft points up (+Z), the edge to +Y,
   sizes in studs. Then `modeling/scripts/studio_preview.py weapon.glb -o Weapon.rbxmx`. Give the set file `BLADES`, the outline of its head.
8. **Other players** see nothing of this until each clip is an uploaded animation: `runtime/ToAnimation.luau` turns a clip into one that can be looked at first and
   uploaded after a yes. Put the ids in `uploaded` in `Moves.luau`. Damage: `../start/templates/Act.server.luau`.

**Long moves with a weapon:** write them with `scripts/clipkit.py` (a few keys, feet planted by themselves, the blade's roll solved so that the edge leads), and
measure them with `scripts/check_clips.py` (blade in body or floor, sweep of every cut, grip, sliding feet).

Uneven spacing, big hips, bent knees. Push each pose until its outline is clear, then look at it in the game.
