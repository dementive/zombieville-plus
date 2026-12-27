# bosses: seven big fights

Files: `packs/bosses/` (pack.lua and one file for each boss, art/), engine `mods/shared/zcore/bosses.lua`, fair attacks for everybody
`mods/shared/zcore/danger.lua` (new) with its pictures in `mods/ZombievillePlus/art/danger/`, bodies `art/creature_src/bosses.py`, things they
throw `art/model_src/bosses.py` and `bosses_danger.py`, tests `tests/packs/bosses*.lua`.
Switched on in `packs/packs.txt`. Order does not matter.

## What there is
| id | name | map | attacks (from phase) | learn |
|---|---|---|---|---|
| bosses_clown | CHUCKLES McCRASH | carnevil | demolition (drives you over), juggle (bombs and pies), honk, passengers | let him hit a wall: he is dizzy |
| bosses_snowman | MR. AVALANCHE | frost | class (skiers in lanes), slam (icicles), avalanche, flop, breath (2) | stand between the lanes |
| bosses_digger | DOUG GRAVES | graves | row (headstones), sweep, burrow, delivery (coffins, somebody is in them), headstones (2) | keep running when he is under you |
| bosses_crab | MR. SNIPPY | beach | snip, scoops (sticky), scuttle, spin, jingle (2) | he runs sideways |
| bosses_brain | HEAD OF SECURITY | area52 | laser, rockets, stomp, think (2), guards (2) | run ahead of the beam |
| bosses_pumpkin | THE GREAT GOURDON | old | seeds, roots, whip, patch, roll (2) | do not stand still |
| bosses_mayor | MAYOR ROTTINGHAM | old | snip, speech (words with holes in it), donations, scissors, bump, voters (2) | stand in the gaps of his speech |

**A fight:** banner, the ground shakes and shows where it comes out, the camera leans over while nobody can be hurt (2.3 s), health bar. Three phases (at 66
and 33 percent) with a roar that pushes you back, each one faster; the last one is FURIOUS. Every attack is painted on the ground first. A wall in the way of
a charge makes it dizzy (half more damage). At the end its own death, then real money to pick up, 5000 for the first kill, a record in the save (`bosses`).
**When:** the first after 3 to 6 minutes of a mission, then every 4 to 6 minutes, from threat level 2 on, never two, never the same twice in a row if there
is another one, and not while one of the game's own purple bosses is alive (it waits up to 40 s). The game's own bosses are untouched. While a boss is here
fewer ordinary zombies come (at most about 7), it has at most 4 helpers, and it cannot be lost by running away.
**Any gun works:** damage above a limit counts only a fifth, so a rocket launcher does not end it in 3 seconds. Trains and traps (`zombies.kill`) take 5 percent.

## How to see it
`zcore.bosses.summon("bosses_mayor")`, `zcore.bosses.attack(f, "speech")` (f = what summon returned), `zcore.bosses.stop()`.
Settings: `bosses.on = false` (no visits), `bosses.every = {240, 360}` seconds. Header of bosses.lua: how to make one of your own.

## Tests
| file | mode | what |
|---|---|---|
| bosses.lua | null | who comes where, by itself, waits for the game's boss, never two, a whole fight, trap, taken away and back, player dies with helpers and warnings around, nothing left, back in town: 72 of 72 |
| bosses_fights.lua | null | all seven, whole fights against a test player who runs, dodges and shoots: 50 of 50 |
| bosses_maps.lua | hidden | one boss on its real map, comes by itself (MAP = {pack, id} picks it): carnevil, frost, graves, beach, area52 all pass (31 to 44 s, lost 0 to 126) |
| bosses_show.lua | hidden | the picture of all of them in a row |
Fights take 29 to 52 s for a test player who never misses, so roughly 45 to 70 s for a person. Who dodges loses 0 to about 155 of 250 health; who only
jogs in circles without looking loses up to 330, so may well die (this one was measured before the last balance changes).
Also run once with juice, freaks, market, armor and jobs loaded and ordinary zombies around: no errors. `tests/core/zombies.lua` 39 of 39 and `show.lua` 10 of 10.

## Checked for clipping in motion (after the look by the coordinator)
Every moving part of all seven against every other one, in 130 to 210 poses each. Changed: the clown's steering wheel, hands and shoes stand in front of the belly now
(they were 20 to 30 units inside), the undertaker's spade and arms go round coat, face and thighs, his coat is flat under the coffin, the mayor's scissors stay clear
of belly and sash (the rings no longer spread with the blades), his balloons do not overlap, the ice cream truck's doors open all the way so that the claws have room,
the snowman drums on his chest and not in it. The mayor's monocle is dark red with a black chain; nobody else has gold next to yellow eyes.

## NOT tested
Co-op (the code only runs on the host, more players give it more health; never seen with two). A person has not played it. Fights with perks or upgraded weapons. Screens that are not 16:9. The feel of the sounds: I can only check that they exist, not hear them.

## Known flaws
- Behind a tall building that the game does not make see-through, boss and warnings are as hidden as any zombie.
- On long grass some blades poke through the warnings.
- Upper arms are sunk into the shoulders and thighs into the hips by a hand's width, like on the game's own zombies. Forearms may press up to 15 units into
  a sleeve or coat of the same color near the elbow (mayor, undertaker, snowman), and the undertaker's raised arm touches his chin. Short moments that are left:
  the undertaker drops through the coffin's lining just before the lid shuts,
  the vine brushes the pumpkin for a tenth of a second at the end of a lash, the clown's hands while he ducks into the car, the snowman's rolled up fists.
- The pumpkin's vine and the mayor's coat may swing through a wall or a car when he stands right next to it.

## Changes in shared files
- **zombies.lua**: `kill(zombie)` with a bare zombie now really kills (it did nothing, silently: found by frost). Everybody who called it that way (area52, graves,
  jobs) now gets real deaths. New: `hitbox`, `lazy`, `on_hit` with real damage, `rec.hp()`, `rec.set_hp()`, `on_gone`, `on_kill`. The loose hand of a skinned zombie that
  explodes now has the skin too (it was the one piece with the game's plain material).
- **creatures.lua**: `rate`, `soft`, `tough`, `drop`, "spawn" animation; `blush` (weaker red flash: with the full one a boss under fire was plain red all the time).
- **danger.lua**: circles, slices, lanes, lobbed and flying things, puddles, props, for every pack. The warning colour is a real red now, because the old orange
  could not be seen on the sunny boardwalk of the beach.
- **creaturekit.py**: `--still` (quick pictures). **fitkit.py**: `o["hidden"]`; `clear()`: how far a thing in a hand has to move so that it does not cut into a body (see `Big.free` in art/creature_src/bosses.py).

- **zombies.spawn** is slower now (coordinator): bosses use `hurry = 1` and walk at 285 to 315 as planned, helpers jog with .4 (option `hurry` of `f.helpers`), the mayor's fast voters with .27.

## For the guide
- `dofile` in a test runs in the wrong environment: use `loadfile(path, "t", _ENV)()`.
- Wait for `bus.in_mission` BEFORE `zc_quiet(true)`: the library knows that a mission runs because spawning is on. The other way round it never notices.
- `r.z or r` never works for the game's objects: an unknown field is an empty object, not nil. Ask `type(r) == "table"`.

## Best pictures and clips
All in `reports/show/bosses/`: `all_bosses_in_a_row.png`, then for each boss `<name>_close.png`, `<name>_1_arrives.mp4`, `<name>_2_<attack>.mp4` ..., `<name>_9_death.mp4`,
`<name>_8_dizzy.mp4` and `<name>_on_<map>_arrive/fight/death.mp4` for the five with a map of their own.
