# Starter set

Work that is already done, so nobody pays for it twice. **Take it, then make it yours:** change shapes, colours and layout until it fits the game. References still come first.

| File | What it is |
|---|---|
| `textures/` | Seamless 512 pictures: rock (whole cliffs), stone (loose rocks, close by), strata, soil, grass, sand, leaves, foam, ripples (sea), calm (lake), puff, ring. `_c` colour, `_n` normal, `_r` roughness. See `preview.jpg` |
| `island.json` | A finished plan: an island with a bay, a lake, a pond, a river in five falls, an arch, paths. Run it with `../scripts/world.py` |
| `Place.client.luau` | **For a real game:** starts sea, rivers, swimming, plants, wind, sound and footsteps for each player who joins. See below |
| `stage.luau` | The local test version, for one Studio: the script that put that island together in Studio: own ground materials, sea, rivers, plants, solids, wind, sound, footsteps, in the right order. It is a worked example with that island's numbers and Studio test addresses in it, not a module to paste |
| `places.md` | Kinds of places, how unlike places meet, and what each needs to be believed |

- Colours are pale on purpose: the terrain slot or part colour tints them, so one rock serves a red canyon and a grey cliff.
- Need 1024, another grain or a new kind? `python ../scripts/ground_textures.py OUT rock --seed 7` makes one in seconds. No `_r` file means plain matte.
- To see them in Studio without uploading, copy them as `--studio` does. A published game needs them uploaded, under the game owner's account.
- Trees, rocks, bridge and the rest come out of `../scripts/nature_kit.py` in about ten seconds.

## Into a real game

Say what will change in the place and get the owner's yes first. Do it all in Edit, not in a playtest: what a playtest makes is gone when it stops.

1. **Terrain and solid parts are saved in the place.** Pack the plan with `"sea_water": false`. In Edit run `place = require(pack.Build)(ORIGIN, { variants = .. })`, then `place.solid({ .. })` for trunks, rocks and
   cliffs (shapes: see `World.luau`; sink rocks as `SINK` in `Place.client.luau` does). Bridges and other single pieces, light and MaterialVariants are placed now too. Save.
2. **`ReplicatedStorage.SeerWorld`**, a Folder with: the ModuleScripts `Ocean`, `Inland`, `Water`, `Layers`, `Wind`, `Ambience`, `Steps` (from `../scripts`), the pack from `world.py --pack` (NAME.rbxmx, whole),
   and `Plants`: the uploaded `nature_kit.py` MeshParts with their own names, pivot at the foot.
3. **`StarterPlayer > StarterPlayerScripts`**: `Place.client.luau` as a LocalScript. Fill in `ORIGIN` (as in step 1) and `PICTURES`.
4. **Pictures and models are uploaded only after the user agrees**: say how many; uploads are permanent. Needed: foam c n r, ripples n r, calm n, puff c, ring c, and those of your ground. Upload under the game owner's account.
5. Sea and rivers are made while the game runs: in Game Settings > Security the owner must allow the Mesh and Image APIs, or a published game shows none.

Then start a fresh playtest and read the output: each skipped piece says why.
