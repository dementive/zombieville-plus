# Zombieville Plus

A big content mod for **Zombieville USA 3D** (Unreal Engine 5.3): new maps, zombies, bosses, jobs, gadgets, weather and a better camera.
It is written in Lua for [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS). All models, textures and creatures are made by the Python and Blender tools in this repo.
Code and art were made with Claude (Anthropic).

![The Wheel](docs/pictures/1_the_wheel.png)

| | | |
|---|---|---|
| ![The Skull](docs/pictures/2_the_skull.png) | ![Dead Beach](docs/pictures/3_dead_beach.png) | ![Thin Ice](docs/pictures/4_thin_ice.png) |
| ![The Crash](docs/pictures/5_the_crash.png) | ![Town](docs/pictures/town.png) | ![Unique zombies](docs/pictures/unique_zombies.png) |

## What is in it

| Pack | What it adds | State |
|---|---|---|
| `example` | the gentleman spider, the slime, crowned zombies | done |
| `carnival` | map: the Wheel, a carnival with working rides | done |
| `frost` | map: Thin Ice, a frozen lake that breaks | done |
| `graves` | map: the Skull, a graveyard that bites | done |
| `beach` | map: Dead Beach, shark, tide and boardwalk | done |
| `area52` | map: the Crash, a UFO in the desert | done |
| `freaks` | eight new zombie types | done |
| `bosses` | seven boss fights | done |
| `juice` | weather, hits, explosions, kill streaks, picture | done |
| `market` | the Black Market: 13 gadgets, 12 trinkets, 2 pets, trophies | done |
| `jobs` | the jobs board: 75 jobs, 17 challenges, a daily special | done |
| `armor` | five sets of armor, worn by all 22 characters, and a vendor in town | done |
| `people` | every zombie and creature looks like its own person, some have names | done |

`mods/ZombievillePlus/packs/packs.txt` decides which packs are loaded.

## Installing

**To play:** see [nexus/README.txt](nexus/README.txt).

**From this repo:** you need the game, UE4SS (4.0.0, experimental build) in `Exodus/Binaries/Win64/ue4ss`, and Python 3.
Put this folder inside the game folder as `ZombievilleMods`, close the game, then:

```
python tools/release.py install "../Exodus/Binaries/Win64/ue4ss"
```

`remove` instead of `install` takes the mod out again. Progress made in the mod survives both.
In the game: F10 opens the settings (also from the pause menu), Q and R turn the camera, Ctrl and the mouse wheel zoom, V changes the view.

## Folders

| Folder | What |
|---|---|
| `mods/ZombievillePlus` | the mod: start script, shared pictures and one folder per content pack |
| `mods/shared/zcore` | the library all packs use: zombies, creatures, maps, missions, effects, camera, menus ... |
| `mods/ZBridge` | lets the test tools talk to a running test copy of the game; not part of the installed mod |
| `art` | sources of the models and textures (`*_src`, `recipes`) and what the tools made of them |
| `tools` | art kits, test runner, speed test, installer |
| `tests` | `core` for the library, `packs` for the content, `demos` for scenes to look at |
| `docs` | start with `GUIDE.md`; then `ART.md`, `MAPS.md`, `GAME.md` (how the game works inside), `STATUS.md`, and `packs/` with a page per pack |
| `nexus` | version, page text (BBCode), changelog and readme for the download |

## Working on it

```
python tools/luacheck.py mods                                                   check the Lua files for typing mistakes
python tools/ztest.py run tests/core/zombies.lua --mode null --start mission    run one test in its own copy of the game
python tools/ztest.py run tests/core/soak_all.lua --mode null --start town --timeout 580    a mission on every map with everything on
python tools/perf.py area52 --packs example,area52 --crowd 28 --kinds           frame rate, and who uses the time
sh tools/bl.sh modelkit art/model_src/<file>.py                                 build models (needs Blender on the PATH)
```

Tests run in throwaway copies with their own save folder; the real game and its saves are only read.
Places can be changed with the variables `ZMOD_GAME`, `ZMOD_MIRROR`, `ZMOD_LABS` and `ZMOD_LUA_DLL`.

## Making a release

```
python tools/nexus.py build     the zip, the page text and the pictures, in dist/<version>/
python tools/nexus.py test      unpack that zip into a test copy of the game and play it
```

The top of `tools/nexus.py` explains the steps. Only committed files go into the zip.

## Not in this repo

- The game and UE4SS.
- `reference/`, `art/original/` and `art/scans/`: data read out of the game (type lists, level positions, its own textures, body shapes). The mod runs without
  them. Some art tools need them: skins painted over the game's own (`skinkit`), and fitting clothes and armor (`peoplekit`, `bodykit`, `fitkit`).
  The scans come from `tests/packs/people_scan.lua` and `armor_scan.lua`.
- Test copies, reports, films and old backups.

Some zombie skins are painted over the game's own textures. Zombieville USA 3D belongs to Mika Mobile; this is a fan project and not connected to them.

## License

[MIT](LICENSE): use and change it as you like, but keep the copyright notice. This covers our own work, not the parts that belong to the game.
