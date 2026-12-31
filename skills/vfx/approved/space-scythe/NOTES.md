# The space scythe

The same weapon and moves as `../scythe`, redrawn: the theme is **space**, the style is **Torn light** (`styles/torn-light`). Open both folders side by side
to see how one set of moves becomes a different effect. The user approved both.

`combo.jpg`: the seven hits. `charge.jpg`: charge, sweep, line, tear, the sky takes over, it breaks.
`Rift.luau`: what happens when. `Rift_Torn.luau`: strokes, scraps, holes and bursts. `draw_textures.py`: the pictures, drawn by numbers.
The code is for reading. Its `K` is `animation/runtime/Toolkit.luau` and its `F` the runtime's player, so every call in it can be looked up there; the clips and
the weapon are not included. Its `Kit` script is a changed copy of `../scythe/Rift_Kit.luau`.

**How the theme shows without its colour**
- Every cut and every loose piece is a window onto stars, drawn large enough to be seen as stars on screen.
- Swirls are holes: solid black in the middle, one thin bright edge, arms outside, needles falling in. They shut to a point.
- The charge ends with the other sky filling the picture, then breaking into the pieces that fly.

**What had to be learned**
- White is only the blade's line, about a third of a wide stroke. As a full band it became a striped wheel.
- A cut that goes most of the way round is a crescent: thin start, fattest late, thin end. Too thin and the sky inside is lost.
- Pieces never fly at the lens, and a stroke between lens and fighter narrows, so the fighter stays in sight.
- An opening that waits must keep creeping. The big picture stays for the first frames of the burst and fades inside it.

**Known weak spots, do not copy:** thin lines at some joints of the big curves, slightly blurry burst tips.
