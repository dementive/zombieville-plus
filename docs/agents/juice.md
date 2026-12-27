# juice: graphics, particles, weather and the small things

Files: `packs/juice/` (pack.lua, fight.lua, streaks.lua, weather.lua, life.lua, picture.lua, places.lua, art/), library `mods/shared/zcore/fx.lua`
(rewritten, old calls unchanged) and new `mods/shared/zcore/quick.lua`, shapes `tools/fxart.py` (50 now), models `art/model_src/juice.py`,
tests `tests/packs/juice.lua`, `juice_flow.lua`, `juice_show.lua`.

## What there is
**Weather, old map only, another one every mission** (never one of the last two): thunderstorm (real bolts strike the street, scorch it and light it),
clear night (fireflies, bats, moths), thick fog, golden evening, early morning, snow flurry (white lawns), windy autumn (leaves, newspapers), blood
moon (embers, bats). Each one changes sun, sky, fog, rain, the wetness and colour of roads and lawns, what flies in the air and the colours of the picture.
It is switched while the screen is black, about 10 s before the fight starts, stays until you wake up in town, and one line of forecast appears.
**Small life:** light cones and moths under the lamps, one lamp with a loose contact, one house where somebody watches TV, crows that peck and fly up when
you come near or shoot, bats, steam from drains, leaves and paper in gusts.
**Fight:** every weapon has its own hit (bullets, shotguns, comic stars and teeth for bat and hammer, a swoosh for blades, ice, fire, electricity),
ricochets spark, explosions have a wave on the ground, a fireball, smoke that stays, rubble and soot; each death style has its own show (skull flies high
for the axe, x-ray for energy, ice splinters ...); sometimes a small ghost leaves. Four kills at once or a boss: time stops for a blink. Coins and bills
bounce when money drops. Dust, splashes or snow at your feet.
**Kill streaks** (kills less than 4.5 s apart): 5 stars, 10 confetti, 25 fireworks, 50 disco, 100 it rains flamingos and garden gnomes, then every 50 one of
ducks, ghosts, cash, footballs, flamingos, disco. Only a show, no reward.
**Picture:** one post process component of our own on top of the game's: colours, contrast, highlights, bloom, vignette. Gliding between moods.

## How to see it
Switched on in `packs/packs.txt`. In a test: `zc_load({"juice"})`.
`zcore.packs.loaded.juice.api.weather.set("snow")` or `save.get("juice").weather = "snow"`; `...api.streaks.show(100)`; `...api.fight.boom(zc_ahead(500), 1, "boom")`.

## Settings
All in `zcore.save.get("juice")`, read each time they are used, so a change is visible at once. They are also registered with zcore.settings
(group "juice", label "Looks and Effects").
| name | range | default | what |
|---|---|---|---|
| weather | "change", "off", storm moon fog dusk dawn snow autumn blood | "change" | which weather; "off" = the game's own rain |
| weather_amount | 0 .. 1.5 | 1 | how much snow, leaves, fog banks |
| picture | 0 .. 1 | 1 | strength of our colours; 0 = exactly the game's own |
| particles | 0 .. 1.5 | 1 | number of flying bits of ALL packs (fx.amount) |
| shake | 0 .. 2 | 1 | camera kicks of this pack |
| hits, deaths, explosions, coins, dust, splats, flashes, freeze, streaks, life | true / false | true | see pack.lua |

## For the other packs
- `fx.burst` has new options: `clump` (many pictures fly as one piece: 6 times as rich for the same price), `soft` (soft edges, really see-through: smoke, ghosts,
  glows), `fade`, `alpha`, `sway`, `stay` (lies on the ground), `mesh` (the game's flamingos, gnomes, footballs, barrel bits, chunks), `rank`, `exact`. New: `fx.splat` (painted
  marks on the ground), `fx.flash` (light), `fx.warm` (get pieces ready early), `fx.count`. All explained at the top of the file.
- A zombie type may say `blood = {{r,g,b}, ...}`, `stain = {r,g,b}` and `bits = {"model/path", ...}` in zombies.define: then hits and deaths splash slime,
  oil or snow instead of blood and bones.
- A map may say `weather = "snow"` (or another mood): then the falling things and the fog of that mood come along; its own light is never touched.
  Without it we add nothing to the air of new maps. Hits, deaths, streaks and the picture work everywhere.
- bus events: `juice_kill(pos, style, rec)`, `juice_streak(n, name)`, `juice_crows(flock)` for whoever makes sounds.

## Facts found (for GAME.md)
- Weapon blueprint events CAN be hooked, with exact place and direction of every hit, on every zombie:
  `<weapon class path>_C:WeaponHitEvent(place, direction, first, ice)`, `:RicochetEvent(place, direction)`, `:WeaponFiringEvent`, `:DelayedWeaponHitEvent` (crossbow).
  For things that fly (rockets, grenades, ice, plasma) WeaponHitEvent comes when and where they go off. Blueprint functions only call the FIRST callback of
  hooks.on. The class exists only while somebody holds the weapon. They do not come in null mode.
- `SR_SpawnWeaponBP(enum, slot, rarity, ammo, max, 0)` gives a weapon; `SR_SetWeaponEnum` does not.
- UEHelpers.GetPlayer and friends cost 75 microseconds EACH TIME (they search all objects). zcore/quick.lua remembers the controller; all packs gain.
- M_BasicParticle and M_AddGlow cut pictures out with a hard edge. M_MYWIDGE (SlateUI, TintColorAndOpacity, OpacityFromTexture = 1) is soft and see-through.
- The phase turns to 0 at the moment of death, about 10 s before the player is back in town (bus "town").
- The game fades to black with ColorGain of a post process: never override that one.
- Boss flag of the game's own bosses: `IsMiniBoss`.
- A picture that faces the camera needs `lift = size / 2 / cos(camera pitch)` to stand with its foot on the ground (the camera looks down 36 degrees).

## Speed
All numbers at the player's settings, 2560x1440, taken while up to ten other test games were running on the same machine, so they are only good for comparing
(quiet machine: NOT measured; the first thing to do before a release is `python tools/perf.py carnevil --packs juice,carnival` with nothing else open).
Six rounds, every case next to the untouched game, middle value:
| case | frame | our Lua |
|---|---|---|
| game alone | 14.7 ms | |
| picture | 12.4 ms | .09 ms |
| animals and lamps | 14.9 ms | .36 ms |
| thunderstorm / fog / snow | 13.9 / 13.5 / 12.8 ms | .19 / .25 / .26 ms |
| made-up huge fight: 6 deaths a second, a bomb and 8 coins every second | 14.8 ms | 1.0 ms |
| the same with snow or fog and everything on | 12.5 / 13.0 ms | 1.2 to 2.3 ms |

The differences in the average frame are smaller than the noise. A second run compared the fastest tenth of all frames, which other programs disturb least
(the clock only counts whole milliseconds): alone 7 ms, with animals or snow 7 ms, in a big fight (3 deaths a second, snow, everything on) 8 ms, in an absurd one
(6 deaths a second) 8 ms. So: hardly anything while walking, about 1 ms in a big fight, up to 2 ms in the worst seconds. From the player's 127 fps (7.9 ms) that
CALCULATES to about 112 fps in a big fight and just above 100 in the very worst second, which is under the wish of 105. The slider "Flying bits" lowers that part
(F.MAX in fx.lua is the hard limit). This is worked out, not seen on a quiet machine.
No FindAllOf runs per frame. All pieces come from pools (about 430 made after a full test), lamps, drains and trees were counted once and are in places.lua.

## Tested
- `tests/packs/juice.lua` null and hidden with real settings: all moods and back, lightning, six deaths, rocket, sledgehammer, boss, coins, streaks, all off, stop. No errors.
- `juice_flow.lua` (null): town, helicopter, mission with weather, death, town; the light of the town comes back.
- `juice_maps.lua` (hidden): Carnevil keeps its own light, fights and streaks work there.
- `tests/core/show.lua` and `tests/core/zombies.lua` pass with the new fx.lua. luacheck clean.
- Looked at from the normal camera: everything in the list of pictures below, plus pistol, shotgun, bat, axe and freeze hits.

## NOT tested
- Two players. Effects are made on each computer by itself; weather is chosen by each computer, so two players may see different weather. Time stops only alone.
- A quiet machine (see Speed), a long session of an hour, the packs of the others all together with this one.
- New maps other than Carnevil. Nobody uses `weather = ` in a map, `blood = ` or `bits = ` in a zombie type yet: written, not tried in a game.
- The settings screen with my group: registered without errors, never looked at.
- Laser, plasma, crossbow and minigun hits were only checked by events, not looked at closely.

## Known flaws
- Storm, clear night, fog and blood moon are darker than the game's own picture, most of all on the big parking lots. Zombies stayed readable in the filmed fights
  (storm, clear night and snow; no fight was filmed in fog or blood moon). To brighten one: `light.sky.strength` of that mood in weather.lua.
- "5 in a row" and "10 in a row" can float up close together when ten zombies die within a second.
- Snow lies on lawns only, not on roofs, cars and trees. Grass blades keep their green in all moods (their material has no colour setting).
- Lightning can strike a house or a car. It does no damage. We call that weather.
- Long lines run out of the box of ui.toast (more than about 38 letters), see library notes.

## For the library and the guide
- ui.toast: the box is too narrow for long lines ("They came to eat. They stayed to dance."). Suggest measuring with the real font or wrapping.
- GUIDE: say that Blueprint functions only call the first callback of hooks.on, and that `note` in tests takes a name AND a value.
- GUIDE: in null mode `clip` returns at once, so times in a test change; carnival and juice both wrote the same small helper. Suggest: ztest waits `seconds` in null mode.
- `tests/parts_sheet.lua` has Python's `//` in it and fails luacheck (not mine).

## Pictures and films (reports/show/juice)
- `moods_all_on_one_page.png` (first one: without the mod), `moods_1_storm.png` ... `moods_8_blood.png`, `moods_film.mp4`
- `fight_1_before.mp4` against `fight_2_after_storm.mp4`, `fight_3_after_moon.mp4`, `fight_4_after_snow.mp4`: same place, same zombies, same guns
- `explosion_rocket.mp4`, `hit_sledgehammer.mp4`, `deaths_six_ways.mp4`, `boss_goes_down.mp4`, `lightning.mp4`, `coins.mp4`
- `streak_5_stars.mp4`, `streak_25_fireworks.mp4`, `streak_50_disco.mp4`, `streak_100_flamingos.mp4`, `on_the_carnival_map.mp4`
