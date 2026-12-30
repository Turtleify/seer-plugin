# Seer

A Claude Code plugin for making game visuals that look designed, not default.

**0.1 includes**
- **art-direction**: works out how big the moment is (a tennis hit or a domain
  expansion), gives each piece its own subagent, picks a target, keeps a style file per game, and remembers
  your feedback across projects.
- **qa**: asks "is this actually good?", scores real screenshots against the
  target, and keeps fixing the weakest part until it holds up.
- **vfx**: renders fire, smoke, energy and slash textures in Blender, then layers
  them into effects. The engine steps are for Roblox.

**Planned:** UI, 3D models, animation, image and 3D generators, Unity and Unreal.

## Install

In Claude Code:

```
/plugin marketplace add Turtleify/seer-plugin
/plugin install seer@seer
```

You also need [Blender](https://www.blender.org/download/) (tested with 5.3), Python
with `numpy` and `Pillow`, and for Roblox, Studio's built-in MCP server. `ffmpeg` is
only needed for matching reference clips.

## Your files

- `~/.seer/lessons.md`: what you have taught it, used on every project.
- `.seer/style.md` in a game's folder: that game's look.

## Credits

The VFX references, Luau runtime and texture tools are adapted from RoClicks'
`roblox-vfx` skill and TabooHarmony's Roqer skills, both MIT. Their licenses are in
`skills/vfx/`.
