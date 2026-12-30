# Guide for everyone who builds something for Zombieville Plus

Zombieville Plus is a big, fun mod for Zombieville USA 3D (Unreal 5.3, scripted in Lua through UE4SS). Read this file first, then
the parts of docs/GAME.md, docs/ART.md and docs/MAPS.md that your job needs. The library explains itself: the comment at the top of
each file in `mods/shared/zcore/` is its manual. `mods/ZombievillePlus/packs/example` and `packs/carnival` are finished examples.

## Design rules
1. NOTHING WORN MAY CLIP INTO A BODY, AND NOTHING MAY FLOAT. Hats, armor, clothes, straps, held things: they touch, they never cut in.
   The kits check this and refuse to export. Do not get around the check; fix the fit. Then look at it from the side and from behind.
2. MATCH THE GAME'S ART STYLE, closely: chunky shapes, painted-looking soft shading, muted colours, big readable silhouettes. Put your
   thing next to the game's own things in one picture and compare.
3. New enemies are ORIGINAL creatures with their own animation, not repainted zombies. As smooth as the game's own.
4. SIZE: ordinary enemies are about as big as the zombies around them (1.4 units tall, the brute 1.9). Only bosses are big.
5. MAPS HAVE A BOLD SHAPE OF THEIR OWN: neither scattered props nor a street grid like the original. docs/MAPS.md, "Level design".
6. No gold on yellow, and generally no colour on nearly the same colour. Parts must read at a glance from the game's high camera.
7. NEW SYSTEMS WORK LIKE THE GAME'S OWN. Things are bought at a stand or shop in town, in a shop-like menu, with the game's money.
   No looting systems, no extra permanent displays on the screen during a mission.
8. The goal is fun, humour and replay value. When in doubt, the funnier and more surprising idea wins.

## Where things go
- `mods/ZombievillePlus/packs/<pack>/pack.lua` + `art/`: the content. Everything it loads while playing must be inside the mod
  (the kits write to `art/creatures`, `art/models`, `art/map`: copy the finished .lua .png .zan files into the pack's `art/`).
- `art/creature_src/<pack>.py`, `art/model_src/<pack>.py`, `art/map_src/<pack>.py`: Blender sources.
- `tests/packs/<pack>.lua`: the test that proves it works and films it. The command to run it stands at its top.
- `docs/packs/<pack>.md`: what there is, how to see it, what is tested and what is not, known flaws.
- Start every name with the pack's name (files, creature ids, zombie types, jobs, save keys), so that packs cannot get in each other's way.
- New library modules `zcore/<name>.lua` start themselves when first required (`bus.on(...)` at the bottom of the file) and clean up on
  `bus.on("stop", ...)`.

## Working in the shell
Git Bash. Start in this folder (`<game>/ZombievilleMods`) and quote paths: there are spaces in them.
`python tools/luacheck.py mods` checks all Lua files; it also refuses `//` and bit operators (use math.floor).
Blender kits: `sh tools/bl.sh <kit> <source.py> [name ...] --preview art/previews/<pack>`, then look at the preview.

## Testing in the real game
`tools/ztest.py` starts a fresh copy of the game, runs a test, writes a report and closes the game. Its docstring is the manual.
    python tools/ztest.py run tests/packs/foo.lua --mode null --start mission --timeout 90        logic; cheap, no pictures
    python tools/ztest.py run tests/packs/foo.lua --mode hidden --start mission --timeout 90      pictures and films
A run takes 40 to 100 seconds. In a test (see tests/harness.lua, zc.lua, studio.lua, kit.lua and the examples in tests/core/):
    step(function() zc_load({"foo"}) end)      loads the library and the pack straight from this folder, no install needed
    zc_quiet(true)                             no natural zombies;  zc_guns(false) empties the guns (the test gun shoots by itself!)
    zcore.zombies.spawn("foo_ghost", zc_ahead(600, 100), {level = 3})
    look(where, {dist=, yaw=, pitch=, fov=})   free camera; hud(false) for clean pictures; look_normal() back to the game's view
    shot("name")   clip("name", 6)             a sheet of 12 frames and an .mp4
    check(...)  equal(...)  note(...)          and check at the end that zcore.bus.errors is empty
Pictures land in `reports/<run>/`. Judge size and look in the game's normal camera, not only in close-ups.
If a run says "never picked up" or the game crashed while starting (before the test began), that is a known fault of copies without graphics: run it again.

## Lua rules that prevent crashes
- NEVER call :GetFName(), :GetClass(), :GetFullName() or anything else on an object that may be empty: the whole game crashes, even inside
  pcall. Check `x and x:IsValid()` first. Always, for everything the engine hands you.
- Never use coroutines.
- Never keep engine objects across a map or level change. Checking IsValid is NOT enough: it stays true for some destroyed mesh components, and
  touching one ends the game. Drop what you hold yourself, in `bus.on("level", ...)` and, for map things, `bus.on("map_gone", ...)`.
- Everything runs on the game thread every frame: no FindAllOf in a tick handler (it is slow); cache, or do it every half second.
- Without graphics (null mode) effects and some components are nil. Check before using what fx.play returns.
- Use bus.on / bus.every / bus.after and hooks.on, never RegisterHook, LoopAsync or ExecuteWithDelay in pack code.
- One of our errors must never break the game: library callbacks are guarded, your own hooks are too if you use hooks.on.
- Co-op: only change the world when `UEHelpers.GetGameModeBase():IsValid()` (= this machine is the host). Never assume there is one player.
- Text in the game: short, funny, simple American English.

## Things that changed in the library, and what they mean for a pack (newest first)
- 2026-12-30 FAIR ATTACKS. Health is precious and the game itself has no ranged enemies, so: ask `danger.turn(at, seconds)` before every attack aimed at a player (two at a time, never from off screen). After a warning stops following, leave 0.45 s plus the walk out of it (600 a second). A hit zone is never wider than what is painted. `danger.hurt` now takes at most a fifth of the player's health and waits 1 s between hits. Check with `tests/packs/fair.lua` (add your enemy to its list).
- 2026-12-27 19:00 FIGURES NOBODY CONTROLS. In the first ~40 s of a mission two spare BP_PlayerCharacter_C stand at 0,0,0. Hurting one crashes the game. `danger.players()`, `nearest`, `strike` and `hurt` now leave them out. If you look for players yourself, use `danger.players()`, never
  FindAllOf, or check `p.Controller:IsValid()`. Test: tests/core/nobody.lua.
- 2026-12-27 17:12 THINGS HANGING ON A CREATURE: set `rec.creature.undress = function(h) ... end` and the library calls it once, right before it hides the body (blown up, shattered)
  or puts it away for the next zombie. Detach your things there. `on_gone` is too late when the creature code sees the empty zombie first. Used by the pack people, so call an older function you find there.
- 2026-12-27 16:25 SPEED ROUND. What it means for your code:
  - A MAP THAT IS TORN DOWN says so: `bus.on("map_gone", function(map) if map.def.id == "mine" then forget everything you hold of it end end)`. This is a must for every map
    pack. The town and all missions are ONE level, so "level" does not come between two maps, and `:IsValid()` can be true for a dead object whose address
    somebody else has now. That crashed the game when two of our maps were played one after the other.
  - CREATURE BODIES ARE USED AGAIN. After `on_gone` the handle's parts are empty and its root is invalid. Take your own things off a body in `on_gone`; a body that still has
    something hanging on it is destroyed instead of used again. Bodies belong to an actor of ours, not to the zombie: hiding the zombie does not hide them.
  - If you write into `h.parts` yourself (see swell in freaks), set `h.pure, h.last = nil, nil` so that the library writes the whole pose again.
  - Creatures are made ready ahead of time by themselves; `creatures.stock(path, n)` does it for one that only you know about.
  - `bus.on("tick", fn, owner, true)`: for decoration. Runs on every second frame while the game is fast, with the time added up.
  - `assets.move(part, location, rotation)`: a third of the price of K2_SetWorldLocationAndRotation, for loose parts only.
  - `rec.pos()` asks the engine once per frame; `rec.pos(true)` asks again (after you moved the zombie yourself).
  - No coroutines for anything that touches the game: the mod loader cannot reach it from one.
  - `tools/perf.py ... --crowd 28 --kinds` shows who uses the time. Check first that no Blender and no other test game is running: they cost a third of the frame rate.
- 2026-12-27 15:30 MODELS LET GO OF THEIR POINTS: after the first build of a model its m.v, m.n, m.uv, m.t are gone from memory. Reading them still works but loads
  the whole file again: use m.box (lowest x y z, highest x y z) and m.points (how many) instead.
- 2026-12-27 15:22 zombies.lua: `zombies.look_of = function(z) return {skin = texture, def = {scale = 1}} end` gives the corpse, head and pieces of one of the GAME'S OWN
  zombies the same picture and size (used by the pack people). Nothing changes for your own types, and the "kill" event of plain zombies stays `vanilla = true`.
- 2026-12-27 13:55 GLOWING PARTS KEEP THEIR COLOUR: assets.building now puts a dark picture under them (art/map/glow.png) instead of a white one, so lamps no
  longer bleach them. If you had made colours stronger, or painted around it, look at your map once. `assets.glow_base = path` changes the picture.
- 2026-12-27 13:55 MONEY: `money = 8` in zombies.define now really pays 8 times a normal zombie of that level on average (before: far less at high levels).
- 2026-12-27 12:40 OPENING FLIGHT: on landing the camera shows every new map from above, then glides down to the player. It is there without doing anything;
  tune it with `flight = {at = {col, row}, tiles = 17, pitch = -84, hold = 1.4, secs = 3}` in maps.define (header of maps.lua). Off in tests unless you set
  zcore.maps.no_flight = false; tests/core/opening_flight.lua shows how to film it (put your map in MAP and PACK in a copy). Your welcome notice may show meanwhile.
- 2026-12-27 12:10 zombies.spawn: placed zombies now walk like natural ones (47-107 units a second); before, they ran at 500. Want a sprinter: options.hurry = 1.
- 2026-12-27 12:00 creatures.lua: three times cheaper; only parts that moved are written. Measure your own fights with tests/core/profile.lua (put your pack in PACKS).
- zombies.kill takes a record or a bare zombie. layout.lua: curve, arc, blob, wall, barriers.
