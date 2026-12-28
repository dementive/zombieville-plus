# Somebody's Neighbors (pack `people`)

Every zombie looks like its own person: the five bodies of the game and our own creatures. **Looks only**: hit box, health, speed and money are never touched.
Not in packs.txt yet (the coordinator switches it on). Put it after all packs that define zombies.

## What there is
| Who | Clothes or colors | Things to wear | Where |
|---|---|---|---|
| Basic | 12 outfits | 20 for the head, 6 for the face, 4 for the body | `who.lua` |
| Fast | 8 (jogger, skater, pizza, scout, soccer, waiter, punk, nerd) | 20 + 6 + 3 | |
| Slow | 7 (boss, trucker, coach, butcher, fisher, mechanic, uncle) | 17 + 4 + 2 | |
| Boomer | 7 (bbq, wrestler, sailor, bowler, patient, fan, love) | 0 + 5 + 4 (its tiny cap stays) | |
| Spitter | 7 (professor, golfer, gent, cardigan, gambler, angler, tropic) | 3 on his hat + 4 + 3 (hat and cane stay) | |
| 37 kinds of our creatures | the old look and 4 more each | 3 or 4 small things each, 147 in all, fixed to one part | `b_*` files |

- About one in three is a matching set ("from work"), the rest is mixed. Up to 6 % bigger or smaller (creatures 4.5 %), feet stay on the ground.
- Every thing exists once: one chef hat walks around, never two. Penguins, hands and tiny clowns come in groups, so they have three of each thing (`COPIES`), always on another color. The same clothes only come twice when everybody else is in use, and then with something on.
- Our types on the game's bodies (tinfoil hat, clown passengers) get clothes and a bag, nothing on the head. Bosses, mini bosses and types with their own skin are left alone.
- At a kill hats, glasses and bags fly off, bounce and are gone after 2 s. Plasters, patches, badges and stars stay on the body, but not when it burns, melts or freezes.
- Names: 1 kill in 12, never two within 8 s, silent in boss fights, over other messages and near the edge of the screen. Switch in the settings. Creatures have no name. The old names and lines are unchanged; each new outfit got 4 or 5 lines of its own.

## How it works
- `pack.lua` all code, `who.lua` all tables (who may wear what), `names.lua` the words, `art/` pictures and models.
- **Loading:** in small bites on every second frame in town (every eighth in a mission). Town and freaks at the start, the natives of a map when that map is built (`map_built`), and away again at `map_gone`.
- **Pictures nobody wears are thrown away by the engine**, so a hidden part (`keeper`) wears them all.
- **At a spawn:** one texture, at most two things attached to a bone or a creature part. After that nothing runs for a living zombie. Three times a second a short look at who went home, and at creatures that hid a part (ghost that fades, bone pile): what hangs there hides too. The snowman throws its head, so nothing sits on it.
- **Creature bodies are used again.** `rec.creature.undress` (new small hook in `zcore/creatures.lua`) takes the thing off before the body is hidden or stored.
- `pack.people`: `on`, `wearers`, `kinds`, `beasts`, `loaded()`, `load(map id)`, `dress`, `undress`, `who`, `hurry` (load on every frame, for tests).

## How to make or change things
`sh tools/bl.sh <file> ...` for all of these:
- clothes: `art/recipes/people_skins.py`; hats and so on: `modelkit art/model_src/people.py people_<thing>_<Body>`
- check: `peoplekit fit <Body> [thing]` puts the thing on and plays 1504 recorded poses. Then `peoplekit atlas <Body>` and `peoplekit pairs <Body>` (which hat goes with which glasses).
- creatures: colors `art/recipes/people_beasts.py`, things `art/model_src/people_beasts.py`, then `peoplebeast fit`, `peoplebeast wear` (pictures) and `peoplebeast atlas`.
- `who.lua` says what is really used. A model that is not in that table is left out on purpose.

## Tests
`python tools/ztest.py run tests/packs/<name>.lua --mode null --start town --timeout 1200` (people: `--start mission`; names, life and gallery: `--mode hidden`).

| Test | What | Last result (27 Dec) |
|---|---|---|
| people | five bodies, all ways to die | 20/20 |
| people_beasts | every creature on every map, no two alike | 20/20 |
| people_names | silence in a boss fight, bullets | 12/12 |
| people_life | town loading, 3 missions of natural spawning | 14/14, the run before 13/14, see below |
| people_soak | 6 missions with all packs | 23/23 |

- Dressing: 0.1 to 0.2 ms on average, the slowest about 1 ms (the clock only counts whole ms).
- Loading in town: 1.4 to 2.5 s of work in 653 pieces. The slowest piece was 19 to 87 ms in most runs, but with six test games at once two pictures took 265 and 218 ms.
- Soak: Lua memory 107 to 68 MB, objects 9008 to 8177, pictures 740 to 800 (893 at the most).
- Boss fight: 0 of 6 kills named; without a boss 6 of 6. Body size .94, 1 and 1.06: the same test lines hit.

- Speed: see below.

## Clipping, worst over all recorded poses (game units)
Basic 2.3 (moustache), Fast 2.7 (ear inside the headphones) and 2.2 (moustache), Slow 1.8 (chef hat 2.5, inside the hat), Boomer 1.7, Spitter 2.4 (bag), creatures 2.0.
Left out because they clipped, floated or let hair stick out: party hat and cone on Basic; cone, cowboy, sunhat, shower cap, eyepatch, moustache, headphones and big fanny pack on Slow; eyepatch on Boomer; clown nose, fanny pack and moustache on Spitter; everything on the snowman's head.

## Known flaws
- people_life once found 4 zombies still dressed 2 s after coming home. Five more runs (15 missions) found none. The soak saw 4 once and 1 once, gone by the next mission. Cause not found.
- What hangs on a part that disappears hides up to a third of a second later.
- With more of one kind alive than there are looks, two can be alike (most kinds: about 8).

## Not tested
Co-op, a long play by a person, swelling and other poses outside the recorded animations. Real shots prove little about the hit box, because the game aims by itself.

## Pictures
`reports/show/people/`: 5 mixed crowds at the game camera, 6 all five bodies front and back, 7 to 12 the creatures, 1 to 4 from the first stop.

## Speed
`tools/perf.py frost --crowd 28 --kinds` at 2560x1440, with people: old map 116 fps with 35 zombies, frost 100 fps with 40 (no mod: 129 fps with 7).
The pack took 0.27 and 0.37 ms a frame, and all of it was loading, which ends. **No fair comparison without the pack:** other agents' Blender jobs ran during that half (86 and 85 fps) and began before the end of the first half.

## A crash that is not from this pack (`zcore/danger.lua`)
Example, freaks and graves with a crowd of 28 crash in `D.hurt`: 4 of 6 runs with people, 4 of 6 without. One logged crash (without people) shows why: the player figure it hurts has no controller, and `Multicast_DamageMyTarget` then reads from nothing.
Suggestion, not tested: `D.hurt` returns false when `p.Controller` is not valid. With `D.hurt` switched off, 6 of 6 runs with people were clean, kills included.
The first crash (in the speed run, with people) had another address and stopped inside a hook. It never came back, so its cause is not proven.
