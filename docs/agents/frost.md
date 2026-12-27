# frost: Mount Kill-a-man-jaro, "Thin Ice"

State 27 Dec, 14:25: finished, shape as approved. See it: choose it on the MAPS board, or `python tools/ztest.py run tests/packs/frost.lua --mode hidden --start mission --timeout 600`.

## The map
A frozen lake in the middle with a market island, a ski run that ends on the ice, one big lodge at the top, a road at the bottom, dense forest and mountains around. Three ways across:
the shore (long, safe), the ice (short, fast, slippery, breaks), the ski lift (over everybody's heads, slow to board, you can jump off).

## Moving parts (files: ice.lua, slide.lua, features.lua)
- Ice: whoever stands or fights in one place cracks it; lines spread, a pale ring warns 1.15 s, then a hole for 11 s, then it freezes over. One player standing still: about 7 s. Zombies fall in and are gone, their money
  comes up at the rim. The player loses 25 health, gets cold and climbs out. Keep running and it holds.
- Avalanche down the whole S-run onto the lake: 5.5 s of siren, flags, powder and a red band, then it takes everybody along and breaks the ice at the end. By itself, or with the alpine horn (E).
- Snow plow on the road, by itself or with E. Ski lift: ride it with E from either end, E again to jump. Riders and lost luggage drop on marked spots.
- Blizzard (stay warm at fires, lodge, sauna, or buy cocoa), snow guns (E), snowmen that are not snowmen, slalom gates that bend.
- Natives: snowman, skier, penguin, gingerbread man, boney.

## Tested
- Life test: 64 of 64 in a rendered game (reports/1227-135440-frost-3471) and in null mode. No errors, 47 of 47 points reached, never held up or surrounded, no zombie beyond the wall.
- All 10 weapon crates open after a real landing: tests/packs/frost_crates.lua, 3 of 3.
- Opening flight: 11 of 11. In the first run "walks with W" failed; zombies were pressed against the player, without them it passes.
- Frame rate, tools/perf.py, 2560x1440, 14:20, with a few other games running: old map 109, old map with this pack 112, frost 126 fps (slowest 1 %: 62). Own places test: 110 to 138 at five places, 101 with 30 zombies alive.
  The blizzard costs 2 to 7 % (four pairs calm/storm).
- Lua, profile.lua on this map at about 20 fps with blizzard, avalanche and plow at once and 10 to 12 zombies: this pack's own tick 1.0 ms (was 2.4), ALL Lua together 3.2 ms. If the goal of 1.5 ms means all Lua, it is NOT reached.

## Not tested
- Co-op, not at all. Sounds: they play, nobody has listened to them. Controller. A whole mission played by a person; how hard it is. High levels with very large crowds.

## Known flaws
- On the first lift ride up to three messages stand under each other.
- Thin red lines show where the pieces of the avalanche band meet.
- Building the map takes about 13 s of work spread over 219 frames; the longest single stop was 1.1 s, in layout.lua (long curved outlines).

## Pictures and clips
reports/show/frost/: frost_wide_*.png (7), frost_opening_flight.mp4, frost_ice_*.mp4, frost_avalanche.mp4, frost_plow.mp4, frost_lift_*.mp4, frost_snow_gun.mp4, frost_blizzard.mp4, frost_snowmen_wake.mp4, frost_native_*.mp4 (5).

## Things I found that others can use
1. `zombies.kill(zombie)` with a bare zombie did nothing, silently (an unknown field of a game object is an EMPTY object, not nil). Reported here, FIXED in the library by its owner (10:50). The same trap waits
   wherever somebody writes `thing.field or other` with a game object. Tests should count the bus event `kill`, not their own calls: mine passed for an hour although nobody died.
2. The game sends zombies home (ZombieState 3, then 0) that are more than about 1500 units away from the player when they have climbed out (1525 and 1537 sent home, 1303 and 1450 stayed; reports/1227-105356-frost_probe9-9895).
   No kill, no event I know of. Spawn closer, in tests too.
3. `zombies.clear()` does not remove anybody, it turns custom zombies back into normal ones that stay alive. To empty a scene: kill them.
4. The game's lightning is a third light, `BP_Atmospherics_C.DirectionalLight`, 8.2 strong, fading in 1.3 s. `maps.light` does not touch it. On a white ground it makes the whole screen white. frost gives it a dim blue color
   on arrival and its own color back on leaving (features.lua, `bolt`). Suggestion for maps.lua: `look = {lightning = {r,g,b}}`.
5. `rec.set_hp(n)` does not count as a hit (`on_hit` is not called). To test hit reactions use real bullets: `zc_shoot`.
6. The bus event `map_enter` comes after `maps.enter()` returns: timers that a test sets in the same step are set again by the pack. Set them one step later.
7. tools/perf.py gives 1 to 2 fps when several games fill the graphics memory, even on the old map without any mod (14:07). Only trust a run whose "old map, no mod" line looks normal. It also calls maps.enter(2): a map with one
   arrival crashes there (maps.lua, `a` is nil). Suggestion: wrap the number around.
8. Weapon crates are moved only by maps.choose() and a real landing, not by maps.build() and maps.enter(). A crate test has to start in town.
9. A film longer than about 20 s can close the game on a busy computer (the bridge waits 60 s, the film is still being packed); the report then says GAME CRASHED. Film in short pieces.
10. Zombies climb out behind curved barriers too. features.lua, `fetch`, brings them inside; something like it would suit maps.lua.
11. Money of zombies killed below the ground stays down there and cannot be picked up. ice.lua, `wallets`, lifts it.
12. Moving many pieces with one nudged root moves ALL its children every frame. Separate roots for what stands still, nudged only after a change, were part of what brought this pack from 2.4 to 1.0 ms.
13. M_BasicParticle is not really see-through: light patches made with it look like orange mats. M_AddGlow (MainShape, Tint) works.
