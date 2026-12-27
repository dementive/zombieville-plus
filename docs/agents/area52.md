# Area 52 (pack `area52`, map id `area52`)

**STATUS: "the Crash" finished: moving parts, details, icon, films. Open points under "NOT tested" and "Known flaws".**

## The plan
**The saucer did not land here. It came in from the upper right, went through the hangar, tore the base open and stopped in its own crater. The army
stands round it and looks inward. The road ends where the crater begins, the truck driver has not heard yet, and the diner is still open.**

| Area | Where (column, row) | How it feels | How it changes the fight |
|---|---|---|---|
| The crater | round (6.6, 8.3), three uneven rings, darker towards the saucer | cold light, coolant puddles | open circle to run round the hull (3 tiles wide); three of the four searchlights cross it; the truck lands in it |
| The army ring | radius about 5.3 tiles | tents, sandbags, lamps | eleven short arcs of sandbags with wide gaps: you shoot over them and hop over them, zombies bite across; none right behind a tent |
| The scar | upper right corner to the saucer | violet, a green crack that glows, crystals | the fast straight way in and out; the crystals narrow it |
| The torn hangar | roof "5" at (11, 2.5), roof "2" at (13.8, 6.8) | dark insides, bent ribs | two big blocks on both sides of the scar, a passage round each |
| The end of the road | row 11.3, from the right to column 12.3 | diner, gas station, broken slabs | the truck races along it, flies off the end and blows up in the crater |
| The missile stand | upper left corner | sooty concrete | DO NOT STEP ON the button: behind the army's back |
| The crop circle | far right, (16, 5.3) | quiet corner behind the hangar | shrinks zombies, then you step on them |

**Routes:** once round the saucer inside the ring; once round outside the sandbags; through any gap between the arcs from one to the other; along the
scar; round each hangar half; along the road and over the broken slabs into the crater. No area has fewer than two ways out.
The place ends at a low step of rock (`rim`), which follows the shapes; the scar and the road break through it.

Groups: camp life between the tents (fire, kitchen, plan board, loo, two guns aimed at the saucer), hangar insides, diner terrace with menu board, burnt
cacti and a pole that lean away from the crater, soot round the saucer, desert and mesas out to the horizon. Telephone poles stand 2.5 tiles apart, or the wires do not reach.

## What there is
- `art/map_src/area52.py` (buildings), `area52_tex.py` (ground, sky, beams), `area52_copy.py` (copies the results into the pack: run it after every build)
- `packs/area52/pack.lua` the map. **`plan` at the top says where everything stands that moves, glows or bites.** Features and natives read only
  that table, so a new layout means new numbers there; the tower, transporter, button, crop circle, furrow and warning lamps are placed from it.
- `packs/area52/features.lua` and `crash.lua` (`zcore.area52 = F`; `F.auto = false` stops the clock, `F.call("visitor" | "truck" | "missile" | "crop" | "pulse" | "wake", at)` starts one, `F.count` counts what happened)

| Feature | Warning | For you | Against you |
|---|---|---|---|
| Visitor (UFO) | circle on the ground, 3.4 s, banner | beams zombies away; a ride heals 60 | they come back as natives; you land somewhere else |
| Moon Pies Express (truck) | lane on the road, blinking lamps, circle where it lands | runs zombies over, then explodes among them | 75 damage |
| DO NOT STEP ON (missile) | red circle, about 5 s | lands on the biggest crowd, pays for 5 or more | 85 damage; reloads for 75 s |
| Four searchlights | the cones themselves; the one that follows you turns red | kills in the light pay extra | zombies in it run 1.45 times as fast |
| Glow juice (puddles) | the zombie swells, then a circle | the burst hurts other zombies | the burst and the puddle hurt you |
| Crop circle | hums and glows for 2.6 s | zombies shrink for 13 s: SQUISH | none |
| Flying junk (cow, jeep, toilet, sign, barrels, Private Snooze) | you see it coming, shadow on the ground | knocks zombies over | knocks you over |
| The scar | glows | low gravity: long leaps; the pulse lifts zombies and drops them | the pulse throws you up |
| The saucer wakes (every fifth pulse) | hum, junk speeds up, red ring, 4.6 s | shock wave clears the crater | throws you too |
| Crystals | swell for .5 s | three shots, then they burst and take zombies along; grow back after 38 s | hurt you when you stand close |

- `packs/area52/natives.lua`: jockey (a grey riding a zombie: shoot the zombie and the grey looks for a new one), grey, cow (squirts milk), cactus (stands
  still like the real ones until you are near), hazmat (inflates, bursts, leaves goo), coyote (two heads, in pairs), tinfoil (immune to beam, light and circle).

## How to see it (`python tools/ztest.py run tests/packs/<name>.lua --mode hidden --start mission`)
`area52` whole life (`--start town`) | `area52_moving` moving parts | `area52_show1` visitor, button, truck, searchlight, hop | `area52_show2` natives |
`area52_details` pictures | `area52_flight` opening flight (`--start town`) | `area52_run` does anybody get stuck (null) | `area52_profile` Lua time (null)

## Tested on the finished map
- Whole life, hidden, everything on: the last four runs were 2 x 57 of 57 (reports/1227-143045-area52-c1db, 1227-143448-area52-c538), and 2 that stopped at one check.
  One: the circle had just hummed by itself when the test called it (test fixed). Two: a zombie swollen by glow juice did not pop; I think the flying junk killed it first, not proven.
- Moving parts 30 of 30 (1227-140503-area52_moving-d1ce), features 4 of 4 (1227-141116-area52_show1-ce3d), flight 11 of 11, natives and details without errors.
- Getting away from 7 of each native at once except hazmat and cactus, in the open and over the sandbags: works. Dying on the map: alive in town after 10 s, no errors.
- `perf.py` at 2560x1440: 131 fps (old map without the mod 119), slowest 1% 62, only 3 zombies alive while measuring. An earlier run with other games open: 79 against 83.
- Lua with 16 zombies: this map 0.86 ms a frame, everything together 3.6 ms (creatures 1.3). The total is above the 1.5 ms goal. One run in null mode; busy machine: 2 to 3 times that.

## NOT tested
- Two players. The boss together with the features. A frame rate with a big crowd.
- Never filmed: abducted zombies coming back down (the counter `changed` says they do).
- After the last films two things changed: sandbags and MESS tent (new pictures taken), and the owner of milk and goo puddles (life test only).

## Known flaws
- `area52_run` fails now and then (last two runs: one passed, one failed with 7 of 34 zombies waiting for 4 s or more). They queue at the MESS tent when you stand right behind it: they walk straight at you.
- A crowd can hold a player who never shoots (41 s once). The original map does that too: 100 of 120 s in one of three runs. Alone, nothing on the map holds you.
- Seven hazmats at once killed a full-health player; three may be enough.
- White streaks like rain in the pictures from high up, although `rain = false`. Cause not found.
- The road has to run in from the right: the truck only knows that direction.
- A few death poses reach 13 to 27 units into the ground (jockey, cow, hazmat, coyote).

## Pictures
`reports/show/area52/`: `.mp4` clips with a `.png` overview each, wide pictures, natives. `old_bare_shape/` is the earlier step, out of date.

## Problems in the library and the guide
1. `zombies.kill(z)` with a bare zombie object does nothing and says nothing: `z.z` of an engine object is an empty object, not nil, so `r.z or r` picks
   the wrong one. Fix in zcore/zombies.lua: `local z = type(r) == "table" and r.z or r`. The same call stands in packs graves and jobs
   (shared.lua, challenges.lua, wanted.lua); I only read those lines, I did not test them.
2. When a Boomer blows ITSELF up the game sends no `Multicast_KillZombie`: `rec.dead` stays empty, `on_death` never runs and a creature body stands in its
   idle pose for about 5 seconds. Seen with my hazmat (state 3, `dead` nil). I look for state 3 myself. carnival's `carnival_sad` has the same base
   and may have the same fault (not tested). Better fixed once in zcore/zombies.lua.
3. Glowing parts (`lit()` in modelkit) get a WHITE picture under the glow, so a lamp nearby bleaches them: red and green turn white. Paint big areas
   and use `lit()` only for small bulbs, or let assets.building use a dark picture there.
4. The game takes away zombies farther than `GameMode.ZombieDespawnRange` (1350 here) from the player. Belongs in docs/GAME.md: it breaks tests and
   everything that places zombies far away.
5. `bus.every` / `bus.after` made while a pack loads are thrown away at the next change of level (read in bus.lua). Use `bus.on("tick")` for things that last.
6. The guide told us to break up bare ground with props and said nothing about planning a place. That is how the scattered layout came about.
7. layout.lua measures the exact distance to every outline at every ground point; slow on big maps. pack.lua has its own cache for it.
8. Zombies that climb out behind `barriers` stay locked out. features.lua lets them through.
9. `hud(false)` in tests hides the text of toasts but not their frame.
(1 and 3 are fixed in the library since.)
