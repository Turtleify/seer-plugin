# The scythe

`combo.jpg`: the seven hits, left to right. `release.jpg`: the charged attack.
`Rift.luau`: what every hit does and when. `Rift_Kit.luau`: how the shapes are built. `draw_textures.py`: its pictures, drawn by numbers.
The code is for reading. Its `K` is `animation/runtime/Toolkit.luau`, its `F` the runtime's player: look calls up there. The clips and the weapon are not included.

| Hit | Reaches past the blade | Arc width, studs | Stays, s | Brushed sheets | Second wave |
|---|---|---|---|---|---|
| 1 | 1.1x | 1.5 | 0.34 | 2 | 1 lick, 2 threads, 5 motes, straight after |
| 2 | 1.25x | 0.95 | 0.30 | 2 | 3 threads that run backwards, 0.05 s later |
| 3 | 1.55x | 0.8 | 0.22 | 2 | 2 licks, 0.04 s later, and a groove in the floor |
| 4 | 1.6x | 1.35 | 0.50 | 1 | 4 threads, 8 motes, 0.1 s later; the floor is torn 30 studs ahead |
| 5 | 1.2x | 1.7 | 0.42 | 1 | backwards, 0.22 s later |
| 6 | 1.2x | 1.9 | 0.62 | 2 | 0.09 s later, and the air breaks like a pane |
| 7 | 1x | 2.4 | 0.95 | 2 | 2 licks, 4 threads, 12 motes; a wall of sky, 5 floor cracks, a crown 0.22 s later |

Every hit also throws sparks at four places along its path, darkens the world for about 0.7 s, lights the floor and shakes the camera.

**Known weak spots, do not copy:** hits 5 to 7 are cluttered, and the rings that close after hit 7 are too many.
