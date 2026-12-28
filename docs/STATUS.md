# Zombieville Plus: where things stand (2026-12-27)

Folders: `mods/ZombievillePlus` the mod and its content packs, `mods/shared/zcore*` the shared library, `art` models and
textures, `tools` the art and test tools, `tests`, `docs`. `labs` holds throwaway test copies (made on demand).
Nothing here is loaded by the real game until it is installed: `python tools/release.py install <ue4ss folder>` (and `remove`).
Install into the player's own game only when the player asked for it.
GIT: private repo github.com/dementive/zombieville-plus, branch main (since 2026-12-27). Only the coordinator commits and pushes, never a pack's agent. What stays out is in .gitignore.

Library modules
- done and tested: bus, hooks, zombies, creatures, assets, fx, packs (tests/core/zombies.lua, show.lua), ui and input
  (tests/core/ui.lua), camera (tests/core/camera.lua), maps (tests/core/maps.lua), stands (tests/core/stands.lua)
- save: writes, and is read back after a restart (map choice; seen in the installed mod)
- written by the swarm: layout (shapes on the ground), missions (jobs), gear (gadgets), settings, coop

Maps (mods/shared/zcore/maps.lua explains how to write one)
- Works: drawing a map with letters, own buildings (art/map_src/*.py -> tools/modelkit.py), turning rides, lamps, crates, landing
  spots, own light and ground, the MAPS board in town, dying and coming home, going back to the old map.
- First real map: packs/carnival ("The Carnevil").
- Checked 2026-12-27: installed by itself without test tools, played with key presses; 48 rounds in 14 test games (without graphics) without a crash;
  141 fps at 2560x1440 on the player's settings (old map: 127), see tools/perf.py.
- To do: ground detail between buildings, fences do not carry the game's "Fence" tag, co-op and gamepad never tried.

## The swarm (2026-12-27): who is where
Every pack has its own report in docs/agents/<pack>.md and pictures in reports/show/<pack>/. What is switched on stands in packs.txt.
- FINISHED by its agent, pictures seen by the coordinator: juice (weather, hits, streaks), jobs (75 jobs, 17 challenges, board in town), market (Black Market:
  13 gadgets, 12 trinkets, 2 pets, 5 trophies). All together: tests/core/soak.lua.
- FINISHED too: options (settings, gamepad), freaks (8 zombie types), bosses (7), and three maps: carnival (the Wheel), graves (the Skull), beach (Dead Beach).
  The player has seen the pictures of all three (reports/show/maps_finished).
- FINISHED as well: frost (Thin Ice) and area52 (the Crash). All five maps are done and shown to the player.
- TOGETHER (27 Dec, 15:30): tests/core/soak_all.lua plays a mission on all six maps with 11 packs: 22/22, no errors, script memory 62 MB (was 670: assets.lua lets go
  of a model's points once the engine has them; never read m.v of a model in a loop). packs.txt holds these 11 packs. INSTALLED in the player's game 27 Dec 16:46 (backup of the version before: backups/installed_before_*; save: %LOCALAPPDATA%/Exodus/SaveGames_backup_*).
- FRAME RATE after the speed round (perf.py, 2560x1440, 32 to 38 zombies, everything on): 115 to 120 fps, slowest 1 % 59 to 67; without the mod 127. Our scripts 1.6 to 2.2 ms a frame.
- STILL AT WORK: armor (ranks 1 to 3 have to show from the front; vendor is done). `people` and the crash fix of 19:00 are installed (27 Dec 19:27).
- NEW WISH of the player (27 Dec): every zombie, the game's own and ours, looks like its own person (outfit, skin tone, hat, face, build). Pack `people`; the
  first crowd picture goes to the player before all bodies are done.
- After that: packs.txt, all core tests, soak with everything, frame rate on a quiet machine (juice alone is calculated at about 112 fps in a big fight), install.

Known flaws
- Skinned zombies: one corpse chunk (a hand) keeps the original green skin (only the lava king, who does not appear by himself).
- crown_* and horns_* were rebuilt and pass the fit check; not looked at in the game yet.
- Test copies sometimes crash while booting or on the first mission start (all without graphics). Cause unknown; ztest retries once.

Facts worth knowing
- Zombie health comes from MaxHealthCurve (and BossHealthMod for bosses). MaxHealth and ScalingMaxHealth do nothing.
- Bullet hits call no hookable event; read DamageFlash on the zombie's material instead.
- The test player's Smart Gun shoots by itself: empty the guns (zc_guns(false)) before timing anything.
- Asking an empty object for its name or class (GetFName, GetClass, GetFullName) crashes the whole game, even inside pcall.
  Always check :IsValid() first.
- Zombies only climb out of actors tagged "Ground". Crates open from their front (+Y side) and have three stored positions.
- E also fires the gun. A menu takes the keys away, so the game never hears a key being let go: input.lua lets go for it.
- The "E" sign over a shop: let BP_PerkVendor_C:ChooseGlyph() pick the picture (stands.lua).
- Without graphics (null mode) effects are nil: check before using what fx or SpawnSystemAtLocation returns.
