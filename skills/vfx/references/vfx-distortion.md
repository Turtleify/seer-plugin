# Should this be distorting anything you see? Yes or no.

Ask it for every effect and write the answer down. If no, move on. If yes:

| Cause | What the view does |
|---|---|
| **Heat** | the air above and behind it wobbles and rises |
| **A cut through space** | the view splits, shifts or changes colour along the slash line, then snaps shut |
| **Speed** | things around the mover stretch and smear along the path |
| **Gravity** | light and objects curve toward the middle, as around the black hole |
| **A tear or impact frame** | colours inside the shape flip to their opposites: blue to yellow, white to black |
| **Shockwave** | a thin ring bends the view as it passes, for a moment |

Roblox has no custom shaders, so nothing there truly bends the screen. What to use instead:

- **A window, not a warp:** fill the cut with a dark or recoloured picture that has a hard, thin
  bright edge. The clip in `vfx-style-ink-and-light.md` sells its cuts this way.
- **Flip the colours:** `ColorCorrectionEffect.Contrast = -2` inverts the whole screen for a frame or two.
  For one shape only, see `vfx-style-ink-and-light.md`.
- **Bake it:** bend the picture itself before it goes in, as `render_blackhole.py` does.
- **Move the real things:** stretch, shift or bend nearby stones, stars and sparks along the pull.
- **Use the camera:** a quick field-of-view kick, short blur and speed lines for speed.
- **Glass parts did not work** when tested: no visible bending, and every particle behind the
  glass disappeared.

Unity and Unreal can bend the view live with a distortion shader. Keep it brief everywhere, and
never over something the player must aim at.
