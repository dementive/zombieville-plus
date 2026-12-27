# graves: Rest In Pieces Memorial Park

STATUS: finished (shape, moving parts, details, icon). The shape is exactly the one the player chose.

## Results (2026-12-27, other test games open on the same machine)
- Life test tests/packs/graves.lua: 73/73 hidden (real quality) and 73/73 null, no errors. Ten walks on the empty map: the map never holds the player.
- Opening flight: 11/11 with a real landing. mapview: passes, 0 orphans.
- Frame rate (tools/perf.py): graves 119 fps, slowest 1 % 59; old map + mod in the same run 99 / 37. Only 3 zombies were walking when it counted, so this is NOT a crowd number.
- Lua in a fight (copy of tests/core/profile.lua, 15 alive): 3.3 ms a frame in all, so the goal of 1.5 ms is NOT reached here. This pack's own tick is 0.73 ms (was 2.15);
  the biggest part is the library's creatures tick, 1.8 ms. The same test with freaks gave 11.2 ms at a busier moment, so the numbers depend a lot on what else runs. Measure again on a quiet machine.

## The shape
A grinning skull, 13 tiles wide and 15 tall, in a dark forest. You land in its mouth and fight your way up into its head.
- MOUTH: dark gum between two rows of teeth, every tooth a tombstone 3 m wide with its own joke. CHIN: gate, two crates, two pumpkins, three days without a shave.
- NOSE: the crypt "The Stiffs". EYES: two glowing ponds. CHEEKBONES: gravedigger's hut and the angel. FOREHEAD: graves in three wrinkles on each side, the crack in the middle.
- HAT: the chapel on a violet brim. OUTSIDE at the chin: the road, funeral home and coffin showroom, only to look at.
The bone is ONE painted picture (art/map_src/graves_skull.py), so nothing repeats. Zombies that climb out just beyond the curved wall are put back inside (`fetch` in shared.lua).

## The skull is alive (skull.lua). Every big thing warns first, and only one of them happens at a time (`G.big`)
- EYES follow the nearest player, blink, squint when you come close and go cross-eyed before a sneeze.
- TEARS, every 60 to 95 s: the eye sobs, green lane for 2.6 s, then a wave of swamp. Washes zombies away (+cash), pushes you (9 damage), leaves slow puddles for 10 s.
- CRACK, every 26 to 42 s while somebody is near: pulses 3.2 s, opens .8 s and swallows up to 12 zombies and every player on it. That tickles: "AH... AAAH... CHOO", the nose
  sneezes everybody into the mouth. The green cone below the nose kills zombies that stand in it. Splinters stand just outside of what it swallows.
- JAW, every 130 to 190 s: the teeth chatter 3.8 s over orange lanes, then bite shut. Zombies between them burst, you lose 36 health and are spat out over the teeth.
- OLD GRAVES near you open now and then (1.5 s circle), somebody climbs out. HEARSE: drives by outside, throws two coffins over the gate, they get up and run.

## Details, each with a reason
Every wrinkle starts with candles at the crack and ends in a piece of iron fence with a skull post. 17 epitaphs, placed so that equal ones are far apart; wreaths on some graves.
Spiders in the corners of the eyes, moss and glowing mushrooms where the water laps, a lamp beside every crate on the head, a pumpkin patch at the gravedigger's hut
(that is where the bombs come from), candles for the angel.

## What there is
- `packs/graves/pack.lua` the plan (table `G.map` = where the special things stand and which way they look), light, crates.
- `packs/graves/shared.lua` sound, who is where, walking speed with several reasons that multiply and are always put back, flights through the air.
- `packs/graves/natives.lua` six creatures, only on this map:
  - `graves_bones` falls to pieces, puts himself together again (twice). Run through the pile: scattered, +$15. Fire, ice, blasts and lightning finish him.
  - `graves_ghost` see-through and slow while a player looks at him, and bullets only do half; look away and he is solid and fast. His sneakers and eyes never vanish.
  - `graves_hand` packs of 3 or 4, they jump at you.
  - `graves_coffin` runs with his feet sticking out; a red lane, then he charges. A wall makes him dizzy.
  - `graves_scarecrow` hops on a spring; his head rolls off and explodes (circle first). Hurts zombies too.
  - `graves_bog` big, wears a flamingo ring, spits puddles that hold you. The swamp heals him.
- `packs/graves/features.lua`, everything with a warning:
  - open graves glow green: you fall in and fly out of another one. Zombies too, and a quarter of them stay down there (+cash).
  - midnight: clock hand and bell on the chapel, six tolls, 7 s of dancing, then 23 s of ghosts, faster zombies and extra cash for every kill.
  - swamp slows everybody; bubbles, then an arm grabs you or a zombie.
  - pumpkins with a fuse are the game's barrels in disguise, grow back after a minute.
  - lightning rod: blue circle for 3.6 s, then up to 14 zombies fry.
  - the angel's head follows you.
  - The Stiffs: stand on the doormat of the crypt for 1.6 s, put 12 back to bed, the gate opens: crate and cash.
- `packs/graves/skull.lua` the living skull (above). `packs/graves/ground.lua` a fast version of layout.solve, see Library.
- `art/map_src/graves.py` more than 90 own pieces (landmarks: tombstone teeth, glowing eyes, chapel with a hat brim, crypt).

## Good to know
- Everything special stands in `G.map` in pack.lua as {column, row, yaw, scale =}. `swamps` is a list of closed lines of any shape, as many as you like.
- A weapon crate opens at the side `yaw + 90`, so give it (direction of the open side - 90).
- The lines of the skull stand in three files with the same numbers: pack.lua, graves_skull.py (paint) and graves.py (eyes, crack). Change all three.

## Library
- Loading packs twice in the same game (zc_load) can mix up creature bodies and crash: assets.lua starts its `copies` counter again and object names
  clash. Only matters for tests: use a fresh game. Fix: keep the counter in a global.
- A.building puts a white picture under glowing parts, so they burn out; this pack swaps in `graves_dark.png` (see `tone` in features.lua).
- layout.solve takes about 70 s for a map made of long curves. `packs/graves/ground.lua` gives the same answer (200,000 comparisons, 0 different) in about 5 s. It could move into the library.
- danger.players() searches the whole game (FindAllOf) twice a second, that is about 3 ms each time. A list kept by a hook would be free.
- For everybody who changes zombies for a while (speed, bite range): look up all zombies rarely, and hook ZombieCharacter:Spawn for the newcomers (see shared.lua). FindAllOf costs about 3 ms.

## About the test
"kept moving" is only a note now: a crowd can hold the unarmed test player. Instead ten walks on the EMPTY map check that the map itself never holds him (longest halt under 2.5 s).

## NOT tested
- Co-op (only the host decides the world; guests see the map, not what packs make). Sounds by ear. A long mission played by a person, and whether 36 damage from the jaw feels fair.
- Frame rate with a big crowd. The jaw or crack with more than about 10 zombies.
- From the chin the hearse itself is below the edge of the picture: you see its text, the red circles and the coffins flying in.
