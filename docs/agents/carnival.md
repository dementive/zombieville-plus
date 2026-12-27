# The Carnevil (pack `carnival`, map `carnevil`)

STATUS: the Wheel is finished: moving parts, groups in every slice, light. The shape is the one the player approved.

## The Wheel
Idea: everything turns around a giant merry-go-round. You run in circles because the place is one.
Middle (9, 8); merry-go-round to 1.75 tiles, sawdust square to 3.25 with a candy-striped edge, five slices to 6.05, rails at 6.62, wall at 7.05.

| Slice (angle) | Floor | What stands there | What changes the fight |
|---|---|---|---|
| The disc (middle) | wooden plates, bulbs | merry-go-round | turns and carries everybody; every 40 to 54 s it warns (2.6 s), races and throws everybody off |
| Big top (-33 to 33) | wine-red carpet with stars | tent with queue ropes, artists' things, cannon, organ stage | the cannon, and the show (twice the crowd, twice the money) |
| Funhouse (39 to 105) | seasick purple | the clown's head, mirrors, toy blocks, 3 boxes | the tongue eats a lane; boxes with a clown on a spring go BOO and throw everybody around them |
| Bumper cars (111 to 177) | bolted blue steel | rink, cash booth, tires | four cars that ram zombies and you |
| Snack attack (183 to 249) | tablecloth | popcorn machine, tables with giant food, two kitchens, fries, ice cream | shoot the popcorn bullseye: zombies stop for 5.5 s to eat. Duck gallery along the upper edge |
| Freak wagons (255 to 321) | mud and straw | camp: caravan, three cages, fire, washing line | something reaches out of the cages (0.85 s warning) and throws whoever stands before them |
| The rails | gravel | ghost train, crossing lights at the gate | the train never stops (one lap in 30 s); bell and red lights at the gate, whistle if you stand on the rails |

Routes: the square is the safe way (warm light, wide, but the merry-go-round is in it). The ring along the rails is the fast way round and the
dangerous one, because the train runs there. Every slice is open to both along its whole width, and every spoke of stalls has its gap somewhere else.
Everybody lands in the lower half of the square. The opening flight shows the whole wheel first (`flight` in pack.lua).

## What there is
Map: choose "The Carnevil" on the MAPS board in town. In a test: `zc_load({"carnival"}) zcore.maps.build("carnevil") zcore.maps.enter(2)`.
Two signs tell the player everything: a bullseye means shoot me, a star on the ground means stand on me.

| Ride | How it starts | What it does |
|---|---|---|
| Disc | by itself every 40 to 54 s, or shoot the merry-go-round's bullseye | flings zombies (they die) and players (unhurt, onto the sawdust); after a shot the horses run away too and trample |
| Ghost train | always | runs over zombies, costs you 18 % health, never kills |
| Cannon | star: a zombie or you | fires whoever stands there at the bullseye in the ring |
| High striker | stand on its star or lure zombies onto it | launches zombies, the bell rings |
| Fireworks (4) | shoot them | rockets look for zombies |
| Duck gallery | shoot ten ducks | money, full ammo, full health |
| Funhouse | now and then | the tongue comes out and eats zombies |
| Showtime | star before the stage | 38 seconds of bigger crowd and double money |
| Bumper cars (4) | always | ram zombies, push you (5 %) |
| Popcorn | shoot its bullseye | 16 piles; zombies stop at them and eat, bosses do not |
| Cages (3) | somebody stands in front | paw or tentacle throws zombies, costs you 12 % |
| Boxes (3) | somebody comes close | 0.7 s of rattling, then BOO; costs you 6 % |

| Native | What it does |
|---|---|
| carnival_stilts | shot down, falls forward like a tree on whatever stands there |
| carnival_car, carnival_tiny | tiny clowns climb out one by one, the rest when the car breaks |
| carnival_mime | invisible wall stops shots from the front, six shots break it, comes back after 7 s |
| carnival_strongman | throws a barbell, which also hits zombies |
| carnival_dog | fast and weak balloon dog, deflates |
| carnival_sad | a Boomer who bursts into confetti |

## Files
`layout.lua` holds every place (angle and radius), `rides.lua` the rides and the round floors, `natives.lua` the natives, `pack.lua` the map. Sources: `art/map_src/carnival.py`,
`art/creature_src/carnival.py`, floors `art/map_src/carnival_paving.py`. After copying new pieces into the pack run `art/map_src/carnival_textures.py` (makes the pictures smaller).
New things for the player's eye go into `layout.lua` in groups, `group("snack bar", {...})`. Big ones also need a line in `WIDE` (rides.lua), or zombies hang behind them.
A ride that nobody is near takes a nap (`C.nap` seconds) and makes up for it when it wakes.

## Tested
- `tests/packs/carnival.lua` (hidden, all filmed): every ride, every slice, every native once. 45/45, no errors, with the final version.
- `tests/packs/carnival_life.lua` (hidden, from town, with juice, market and jobs): two evenings with a real landing, the opening flight, over a minute of walking and
  fighting through every slice each, natives in every wave, home again. 13/13: no errors, no zombie stuck, the player gets everywhere, nobody outside the wall,
  memory and number of things the same after the second evening, the town is as it was.
- 100 seconds of the same walk alone, plus the wall in eight directions (null): 12/12. Eight zombies from the far corners of every slice: all arrive or are caught by a ride, none hangs (11/11).
- `tests/core/maps.lua` (hidden, from town): 11/11. `tests/core/opening_flight.lua` with this map: 11/11.
- Gaps between all solid things, crates and landing spots calculated from their collision boxes: nothing overlaps, no gap that a player could get caught in.
- Every picture and every clip looked at.

## Cost (Lua)
`tests/core/profile.lua` with this map, 5 to 8 other test games running at the same time, so the numbers are too high and swing by a factor of two:
- 15 alive, a quarter of them natives: 3 ms a frame in the middle, 2 ms for the fastest tenth. All rides, floors and natives of this pack together: 2.1 of 6.0 ms on average
  (carousel .43, train .26, cars .25, ducks .12). The rest is mostly the library posing creatures.
- Only natives (17 alive, never happens in play): 14 ms, two thirds of it the library posing them.
- Before the naps and the merged zombie check the pack's share was 32 % of the Lua time, now 18 %. The goal of 1.5 ms is NOT proven; it needs a quiet machine. The natives have 8 to 18 parts
  each; merging parts (sad clown 18, strongman 16, mime and tiny clown 15) is the next thing that would help.

## NOT tested
- Frame rate. `tools/perf.py carnevil --packs carnival` ran twice, but with up to eight other test games beside it: even the old map without any mod
  showed 1 fps, my map 44 and 7. That says nothing. Please run it once when nothing else is running; the goal is more than 100.
- Two players, gamepad, and a person playing it. Everything that changes the world runs on the host only, but nobody has tried it.
- Sounds by ear: test games are silent. I only used sounds that exist in the game.
- Balance: the rides kill many zombies without you. The tests ran with god mode.
- Many shots at once against the mime (shotgun, volley), explosions against his wall: his wall only knows ordinary shots.

## Known flaws
- Big glowing parts burn out to white in the game (letters on the stalls, eyes and nose of the funhouse), whatever colour they have: see library note 1.
- Text above enemies can leave the top of the screen when they stand far up.
- The balloon dog's flight after death stays close to the ground and is hard to read from the normal camera.

## Problems in the library and the guide
1. `assets.building` lays a white picture under every glowing part, so its colour hardly counts. A small picture in the colour of the part would keep it.
2. `danger.warn`: the search for the floor starts 260 above the given height, so a warning around something solid (a box, a carousel) is painted on its roof or in the air.
   Workaround in rides.lua: `UNDER` = a height of -243. Fix: an option `floor = z`.
3. `layout.lua` surfaces are very slow with polygons (five slices took 30 s): `own()` works out every shape for every point. A bounding box check first would do.
4. The empty yellow notice box in test pictures: `hud(false)` in tests/studio.lua makes widgets see-through, but the outline of `ui.box` stays. Players never see it.
5. `clip()` takes no time in null mode, so a test that relies on it for waiting fails there. tests/packs/carnival.lua has a small wrapper.
6. A Boomer who blows himself up goes to state 3 without `Multicast_KillZombie`: no on_death, and a creature body stays standing for five seconds. natives.lua handles its own clown.
7. creaturekit `settle()` moves parts that keep an object location (hats float). Apply the transform first.
8. Missing in GAME.md: `ZombieDespawnRange` = 1350. Zombies farther than that from every player go back to the pool. The cannon raises it while busy.
9. packs/beach still has a copy of the OLD Carnevil icon as its own icon.png.
