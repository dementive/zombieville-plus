# jobs: the JOBS board, 75 jobs, 17 challenges, a daily special

## What there is
- `mods/shared/zcore/missions.lua`: the engine. The top of the file is the manual (jobs, goals, challenges, daily, helpers such as `spot`, `thing`, `lure`,
  `horde`, `lend`, `photo`, `point`, `mark`). `market` already adds its own jobs and goal kinds with it.
- 17 goal kinds without code: kill, survive, run, earn, crates, barrels, level, reach, collect, carry, protect, target, photo, hunt, jobs, custom, and
  `jobs_gang` from the pack. Limits for all: once, level, unhurt, only, moving, quiet. Up to three jobs at once.
- The board: spot B in town, E opens it. Pages: Notes, My jobs, Wanted, Challenges, Done.
- 75 jobs by 14 people (Gus and his barbecue, Bunker Bob, director Rex, Granny Mabel and her 14 cats, Professor Quibble, the sheriff, ...), $800 to $50,000.
  7 of them need a map (carnevil 2, frost 2, graves, beach, area52) and stay hidden while no pack brings it.
- 8 WANTED notes with 8 named mini-bosses, plus Admiral Phlegm, Zombina and giants inside other jobs (`wanted.lua`), about 0.8 to 2.2 times the health of the game's own mini-boss.
- 17 challenges, any mix: Glass Jaw, Big Head Mode, Fast Food, Low Gravity, Lights Out, Double Trouble, The Floor Is Lava, Weapon Roulette, Slippery,
  Speed Freak, Boom Town, Tiny Terrors, No Crates, Extra Spicy, Boss Rush, Vampire, Disco. The extra cash is paid out back in town.
- Daily special: from the date, the same all day; days in a row pay more.
- In a mission the small tracker shows a job only when it moves (6 seconds). Jobs about a place or a named zombie stay visible.

## How to see it
- Switched on in `packs/packs.txt`, last in the list: best after the map packs.
- `tests/packs/jobs.lua` (null, mission), `jobs_flow.lua` (null, town), `jobs_town.lua` (hidden, town), `jobs_show.lua` (hidden, mission, films), `jobs_loan.lua`.

## Tested
- `jobs.lua` 1088/1088: real kills (fire, bat, two weapons in one frame, a real barrel) reach the jobs with the right weapon class; each limit counts and
  does not count wrongly; all 75 jobs taken, given up, taken again, finished once; 90 daily specials; progress after a restart of the library from the same
  save file; each challenge works and puts everything back, also all 17 together. No errors in any handler.
  HOW THE JOBS WERE FINISHED THERE: by the test telling the engine "this zombie died", "so many meters", or by moving the player to the place. That proves
  the counting, not that a job is fun or fair for a person.
  Map jobs were tested there with their map condition taken away.
- `jobs_flow.lua` 20/20: town, take, fly, play, die, home; bonus paid, weapons, speed and gravity back to normal.
- `jobs_town.lua` 14/14 with real keys. `jobs_show.lua`: 13 jobs and 5 challenge mixes filmed with a stand-in player that cannot die and shoots by script.
- `jobs_loan.lua` 3/3: the borrowed flamethrower lies there and is picked up by holding a slot key; the old gun drops, as usual. Other borrowed weapons: not tried.
- Places for flags, cats and so on: 30 tries on each of the five new maps, 0 or 1 bad (the maps as they were on 27 December).
- Cost of a frame: 0.05 ms without jobs, up to 0.5 ms per challenge, 1.15 ms with three heavy jobs and 31 zombies (null mode).

## NOT tested
- Nobody has played it. Difficulty, rewards and times are guesses. The hard jobs (Black Belt, The Whole Gang, Filthy Rich) were never done for real.
- Map jobs on their own maps. Co-op: jobs and challenges only run on the host's machine, a guest gets nothing.
- Gamepad. The photo key (F, D-pad up) as a real key press: the test calls the action itself.
- Tiny Tim, the twins, the ghost, Sir Loin, the Admiral, the giants and the gang were spawned and killed by the test, but not watched in a fight.
- Frame rate with graphics.

## Known flaws
- The board hides part of the Ready circle behind it. It turns to glass when the player walks there. A place further right would hide the console instead.
- On the game's own map, far places are the spots where crates can stand. Some are in fenced yards: the arrow points straight at them, not around the fence.
- Stinky Pete and Big Bertha are boomers: they can blow themselves up. That does not count, they come back after 4 seconds.
- The name of a wanted one covers the middle of the screen for about 2 seconds.
- The portraits in `art/faces/` were made with throw-away scripts that are not in the project: a new face means writing that again.

## For the library and the guide
- `zombies.kill(z)` with a bare zombie object does nothing and says nothing: `r.z or r` finds a made-up object, because reading an unknown field of an engine
  object is never nil. area52, frost, carnival and freaks work around it with `{z = z}`. Please check graves/shared.lua and beach/stage.lua.
  Fix: `local z = type(r) == "table" and r.z or r`.
- `aura = false` leaves bosses purple from head to toe. Fix: also set the number `BossMode` of `z.myDMI` to 0 (I do it in `wanted.lua`).
- `boss = true` multiplies `health` by the game's 17. Worth a line in the header of zombies.lua.
- `ui.toast` lets long lines run out of the box; `.fit()` on both texts would cure it.
- `zc_load` while spawning is off never sends "mission". Switch `SpawningEnabled` on first.
- `FindAllOf` still lists destroyed things until the garbage is collected; tests that count need `KismetSystemLibrary:CollectGarbage()`.
- `market/shop.lua` offers F as a gadget key. F is also the photo key.
- GAME.md: the game instance's `Total...Kills` go up right after the kill event, in the same frame. `Multicast_KillProp` comes before the kills it causes.
  There is no navigation mesh. Damage to `glow` parts: they are white underneath, so a lamp close to a big one burns it out (paint big ones instead).

## Pictures and clips: `reports/show/jobs/`
- `1_board.png`, `1_board_close.png`, `2_menu_film.mp4`, `2_menu_notes.png`, `2_menu_wanted.png`, `2_menu_challenges.png`
- Best clips: `job_save_the_ice_cream_truck.mp4`, `job_cool_guys_dont_look.mp4`, `job_wanted_big_bertha.mp4`, `job_here_kitty_kitty.mp4`,
  `job_her_good_side_photo.mp4`, `job_propane_run.mp4`, `challenge_big_heads.mp4`, `challenge_disco.mp4`, `challenge_lava_and_tiny.mp4`
