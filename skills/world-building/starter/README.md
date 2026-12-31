# Starter set

Work that is already done, so nobody pays for it twice. **Take it, then make it yours:** change shapes, colours and layout until it fits the game. References still come first.

| File | What it is |
|---|---|
| `textures/` | Seamless 512 pictures: rock (whole cliffs), stone (loose rocks, close by), strata, soil, grass, sand, leaves, foam, ripples (sea), calm (lake), puff, ring. `_c` colour, `_n` normal, `_r` roughness. See `preview.jpg` |
| `island.json` | A finished plan: an island with a bay, a lake, a pond, a river in five falls, an arch, paths. Run it with `../scripts/world.py` |
| `stage.luau` | The script that put that island together in Studio: own ground materials, sea, rivers, plants, solids, wind, sound, footsteps, in the right order. It is a worked example with that island's numbers and Studio test addresses in it, not a module to paste |
| `places.md` | Kinds of places, how unlike places meet, and what each needs to be believed |

- Colours are pale on purpose: the terrain slot or part colour tints them, so one rock serves a red canyon and a grey cliff.
- Need 1024, another grain or a new kind? `py ../scripts/ground_textures.py OUT rock --seed 7` makes one in seconds. No `_r` file means plain matte.
- To see them in Studio without uploading, copy them as `--studio` does. A published game needs them uploaded, under the game owner's account.
- Trees, rocks, bridge and the rest come out of `../scripts/nature_kit.py` in about ten seconds.
