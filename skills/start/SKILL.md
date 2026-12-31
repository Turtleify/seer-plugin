---
name: start
description: The first step for making or changing anything in a game - any effect, model, animation, sound, light, place, menu, mechanic or feel, however short the request. Picks the right Seer skills in the right order, checks what this computer has, and explains how work gets into Roblox Studio, is filmed, and is kept. Load it before any other Seer skill, once per chat, and also for "set up Seer", "what can Seer do", or when a tool is missing.
---

# Start here

The same request should end at the same quality for everyone, in any chat. That comes from doing these steps every time, not from talent.
`SK` in every skill means that skill's own folder; a path like `vfx/scripts/..` starts at the folder all skills are in. `python` means the one `doctor.py` found.

## Every request, in this order

1. **Once per computer:** `python SK/scripts/doctor.py`. It finds Blender, Studio and the rest, and saves their paths in `~/.seer/setup.json`. Something needed is
   missing? Say what and why, with the link, and go on with what can be done without it.
2. **Read:** the game's `.seer/style.md` and `.seer/now.md` if they exist, `~/.seer/lessons.md` if it exists, then `art-direction` and its `lessons.md`. Plan unknown (`~/.seer/budget.md` missing)? Work
   as `budget` says for Lean, and ask about it in one line together with your plan.
3. **Say the plan in a few lines:** what it is, how grand, which style, what you will add. Go on without waiting. Wait only when the answer would change the build, or when you want to change the request.
4. **Load the skill for the piece** (table) and follow its steps.
5. **One moment first,** finished with everything it needs. Compare it with the bar (`qa`, part 5), show a picture, then build the rest.
6. **`qa`**, always, also after the last fix. Then hand over: picture first, how to try it, what was not tested.

| They want | Skill | Usually also |
|---|---|---|
| an effect, magic, weather, a pickup, a hit | `vfx` | `sfx` |
| a sound, ambience | `sfx` | |
| an item, weapon, character, building | `modeling` | `vfx` if it glows or moves |
| a move, attack, dance, run, creature | `animation` | `vfx`, `sfx`, `game-feel` |
| an ability or weapon to play with | `animation`, then `vfx`, then `sfx` | `modeling`, `game-feel` |
| a place, map, water, plants | `world-building` | `shaders`, `sfx` |
| light, mood, "realistic", "shaders" | `shaders` | |
| a menu, shop, icons, on-screen display | `ui` | `game-feel`, `sfx` |
| "feels flat", "not satisfying" | `game-feel` | |
| a whole game, rules, prices, progress | `game-design` | then one piece at a time |
| a big job, a small plan, a messy project | `budget`, before all others | |

**When two rules disagree:** the user's words and pictures for this piece, then their saved lessons, then the game's style file, then the skill for the piece, then `art-direction`, then the rest.

## Working in Studio

Seer drives Studio through its own MCP server: in Studio open Assistant, `...` > Manage MCP Servers > *Enable Studio as MCP server*, and connect Claude Code there
under Quick connect. Then restart Claude. Tools such as `execute_luau`, `screen_capture` and `video_capture` appear. If two places are open, ask which.

**Trying things out, without uploading.** `python SK/scripts/to_studio.py NAME folder` hands over scripts and pictures and prints an address;
`game:GetObjects(address)[1]` loads them. For models: `modeling/scripts/studio_preview.py`. Every change gets a new address, because Studio keeps old files in memory.
- A place that was saved to an account blocks live meshes and pictures until its owner switches on the mesh and image APIs (Game Settings > Security). Say so early.
- Look at one file: `vfx/scripts/vfxtex.py preview`. Scripts, or pictures that belong together: `to_studio.py`. A character with moves: `animation/runtime/pack.py`.
- Try it in a playtest, never on the user's own map. Only a finished thing the user wants to keep is put in while in Edit. Whatever a playtest changes is gone when it stops. Do not stop one the user is playing in.

**What stays, and who sees it**

| | This computer, now | After reopening | Other players |
|---|---|---|---|
| Local pictures and meshes (`rbxasset://textures/vfxpreview/...`) | yes | until Studio updates | no |
| Scripts and parts put in while in Edit | yes | once the place is saved | once published |
| Uploaded pictures, meshes, animations | yes | yes | yes |
| Changes a LocalScript makes | that player only | as the script | each on their own screen |

**Uploading, after a yes.** Pictures: `upload_image` (`vfx/references/vfx-textures.md`). A whole model with its meshes and pictures, or an animation, in Edit:
`game:GetService("AssetService"):CreatePlatformContentAsync(model, Enum.AssetType.Model, { Name = "..." })` (or `Enum.AssetType.Animation` with a KeyframeSequence).
It publishes every live mesh and picture inside as its own asset and returns the address; insert that model instead of building it again. Uploads can never be undone.

So a finished thing for a real game needs: its pictures, meshes and animations uploaded in one batch, the addresses swapped for asset ids, the scripts put in while in Edit, and a
look in a fresh playtest. **Ask first, each time:** uploading (say how many), saving the place, publishing, committing. When something decides who is hit, healed or paid, the server does it: `SK/templates/Act.server.luau` is a small start for that.

**Seeing it as the player does**
1. Compile (`luau-compile --null file`), then `vfx/scripts/luau_globals.sh`: it names helpers that do not exist.
2. Install, then check that a line only the new version has is really in the running copy.
3. `video_capture` from the player's own camera, moving. Start it, trigger the moves from a script with known waits (and `print` the time of each), stop it: the answer holds
   the path of the film. Look at the names and the state on screen: is it the right thing?
4. Pull it apart: `vfx/scripts/check_film.py` for faults and a strip of each impact, or a sheet: `ffmpeg -i film.mp4 -vf "fps=8,scale=480:-1,tile=5x4" sheet.png`.
5. Read the console for errors. Do it a second and a third time: some faults only show then.

**Go easy on the computer.** One Blender render and one Studio job at a time, at most three helpers. Save work to files as you go.
