# beach: Dead Beach, Spring Break Forever

The big idea: **something huge took a bite out of the coast** (sketch: `docs/plans/beach.svg`). A boardwalk bends around a bay with tooth marks; three sandbars lead to an island;
the sea belongs to the map and moves. Safe slow way: the boardwalk. Fast dangerous way: over the bars.

## Files
| File | What |
|---|---|
| `packs/beach/plan.lua` | every position (column, row; one unit = one tile). No feature knows a place by itself. `S.ring(angle, radius)` = a place on the curve |
| `packs/beach/pack.lua` | the props, the double wall behind the boardwalk, crates, light, opening flight |
| `packs/beach/stage.lua` | helpers: `S.piece/put/sheet/puppet`, `S.people/zombies`, `S.near` (is it in the picture? decoration stands still otherwise), `S.wide = true` for films from afar |
| `packs/beach/sea.lua` | the ground itself (`S.terrain`), water, tide, current, shark, clams |
| `packs/beach/bite.lua` | what happens at the ship, the castle and the island |
| `packs/beach/toys.lua`, `natives.lua` | what you can use, who lives here |
| `art/map_src/beach_coast.py` | bakes the ground and the water's edges from the numbers of the sketch into `coast.lua` and `art/map/coast_*.lua` |
| `art/map_src/beach.py`, `beach_paint.py` | own pieces, own pictures. Pieces the map does not use were taken out of the pack; build them again with `tools/bl.sh modelkit` |

## What happens
| Feature | Warning | For you | Against you |
|---|---|---|---|
| High tide, about every 80 to 110 s, 23 s long | horn, toast, bubbles along the water line, lamps on the LOW TIDE ONLY signs (8 s), then one big wave | washes zombies off the bars, leaves clams (cash or health) | bars gone, current pulls you out to sea, the shark swims through the bay |
| Island | the same | hold it through a high tide: the chest opens ($750 and half your health) | three groups of zombies that can float come aboard |
| Shark | fin, red ring | eats zombies in deep water | about 58 damage |
| Ship | MIND THE GAP, creaking, red lane for 1.45 s | crushes every zombie between its halves | 42 damage and it throws you out. 14 s rest |
| Castle | stand in the ring at the pole for 1.8 s, the flag goes up; a ring for every shot | ten seconds of sand balls at zombies | they hit you as well (16). 30 s rest |
| Hot tub | "Something nibbles..." | heals | piranhas after about 5 s |
| Boom box | music, lights | everybody dances, nobody bites | afterwards they are faster for a while |
| Tiki torches (6 around the hut) | the torch tips over slowly | a wall of fire along the spilled rum | burns you too |
| Beach balls, harpoon | none / toast | flatten zombies / shoot through a whole line | you stand in the open |

Natives (only here): surfer (rides at you, over water as well), crab, tourist (flash), floatie (swims, ring flies off), lifeguard (slow motion around her), gull raids (steal cash; shoot them, get double).

## Good to know
- Tall things turn to glass as a whole. Hut and roof, tower and seat are separate pieces for that reason: what you bump into stays visible. The ship's moving end brings its own box (`K.glass_box`).
- Never give the same parts to `seethrough.add` twice: they swap each other's materials.
- The exporter turns the faces of open sheets by itself; make cloth a closed thin shape (`cloth_` in beach.py) or it can be invisible from one side.
- `S.zombies()` is refreshed every third frame; kill only through `S.kill`, it takes the dead off the list at once.
- `M_BasicParticle` (picture in `Shape`, cut hard by RED) for marks on ground and water; `M_MYWIDGE` shines through bodies.
- The game sends zombies home that are more than about 15 m away: keep test scenes close.

## Tests
- `python tools/ztest.py run tests/packs/beach.lua --mode null|hidden --start town --timeout 900`: the whole life of the map (57 checks)
- `python tools/ztest.py run tests/packs/beach_run.lua --mode null --start mission --timeout 420`: every way through the bay on foot, then a minute with zombies: who hangs, who gets outside

## State on 2026-12-27
- Passed on the finished code: life test hidden 57/57 (`reports/1227-145040-beach-996d`); walking test null 9/9, see the newest `reports/*-beach_run-*`.
- Speed round, `tests/core/map_profile.lua`, 15 zombies, best comparable runs before / after: `beach tick` .99 / .42 to .47 ms per frame (up to .8 while the DJ plays, balls roll or the machine is busy), guard 191 to 225 / 14 to 30 us per call (40 to 90 on a busy machine), gulls 177 to 244 / 30 to 60, sea 209 to 237 / 110 to 165, tub 100 / 10 to 60, dj 75 / 12 to 45 (about 300 during a party), surfer 44 to 66 / 30 to 50, tourist 27 / 19 to 30. The aim of .4 for `beach tick` is just missed.
- What made the difference: the engine's K2_SetWorld... calls fill in a hit result (20 us, the move itself 5): use `S.move` / `S.put`. `S.zombies(old)` when an older list will do. The guard's ring hangs on her. Gulls above the camera (`S.over_camera`) only move their place. `S.move` does nothing for a player's capsule, use danger.slow there.
- Several lifeguards no longer add up: before, two of them nearly stopped you.
- Frame rate: one run, 109 fps with 2 zombies, slowest 1% 27 fps. Other games ran during part of it (the old map got 2 and 45 fps in the same run), so measure again on a quiet machine, and in a fight.
- Not tested: co-op, gamepad, sound (test copies are silent). The chest opening is only in the life test, not on film.
