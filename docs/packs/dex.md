# Uncle Dex: fifteen guns that should not exist

A dealer with a folding table in town, between the Perks stall and the Play board. He sells fifteen absurd sci-fi guns for the game's money,
each a different show. The designs and the tone are in [docs/plans/weapons.md](../plans/weapons.md).

## Buying and carrying
Walk to the table and use it. Buy a gun, then choose which of the four slots carries it (a new one goes into slot 2, 1 or 4 by itself). It is in
your hand at once, and again at the start of every mission. Choosing "Leave it at home" hands your own gun back. The game's own saved loadout is
never changed, so removing the mod leaves your guns as they were. On a "Just a bat" night (the Play board) the guns stay home.

## The guns

| Gun | Price | Shots | What it does |
|---|---|---|---|
| Chrono Rifle | $30,000 | 12 | Zombies it hits moonwalk back to where they were four seconds ago. |
| Uncle Persuader | $35,000 | 15 | Lifts up to 8, swings them where you turn, slams them. A second pull slams early. |
| Space Catfish | $40,000 | 8 | A giant chrome catfish leaps out of a hole in space, swallows up to 5, burps. |
| Saturn Ring | $30,000 | 5 | A ring of fire around you for 8 seconds, with a phone call from Saturn. |
| Satellite Finger | $50,000 | 4 | A dotted line runs ahead (turn to bend it), then a beam from orbit burns along it. |
| Trapdoor Gun | $45,000 | 10 | Up to 6 drop through a hatch and fall out of the sky onto their friends. |
| Cousin Reducer | $25,000 | 12 | Shrinks up to 6 to knee height. Walk into one to punt it. |
| Poultry Converter | $30,000 | 14 | A zombie becomes a panicking chicken, then pops into feathers. |
| Penguin Dispenser | $35,000 | 16 | A penguin salutes, belly-slides after a zombie and explodes. |
| Pinball Howitzer | $35,000 | 14 | A meteor bounces through up to 9 of them and keeps score. |
| Pause Button | $50,000 | 3 | Freezes everyone around for 5 seconds; the damage arrives all at once. |
| Trash Compactor | $45,000 | 7 | A black hole folds 5 into a cube and throws it at the rest. |
| Angry Sun | $40,000 | 8 | A furious little sun drifts ahead, chomping and burning. |
| UFO Key Fob | $50,000 | 3 | A second-hand saucer arrives and beams up to 14 of them away. |
| Cosmic Backhand | $45,000 | 6 | The hand of the universe slaps the spot ahead, then gives a thumbs-up. |

Damage is counted in "one ordinary zombie's health right now", so the guns do not wear out as nights get harder. Mini-bosses and bosses take
damage but cannot be held, shrunk, swallowed or taken. Nothing hurts the player.

## How it is put together
- `packs/dex/core.lua`: the manual is at the top of it. A gun borrows one of the game's weapons (its hold, ammo counter, flash and sound) with its
  damage set to nothing; its model is hidden and ours hangs on the hand; the shot starts our effect. It also sets the HUD icon.
- `packs/dex/shop.lua`: the table and the menu. `packs/dex/guns/<id>.lua`: one file per gun.
- Art: `art/model_src/dex*.py` and `art/creature_src/dex_*.py` (catfish, chicken, penguin). Built with
  `sh tools/bl.sh art/model_src/dex_icons.py art/model_src/dex_<id>.py`, then copied into `packs/dex/art/`.
- Saved under `dex` in the mod's save: what you own and which slot carries what.
- Tests: `tests/dex_kit.lua` and `tests/packs/dex*.lua`. The `_show` ones take pictures and films (`--mode hidden`), the rest check behaviour.

Three things that are easy to get wrong:
- The game goes on while the mod loads, so a repeating timer made at load time is thrown away at the next level change unless it says
  `.stays = true`. `zc_load` in tests loads in one go and never shows this; only booting the whole mod (`--mod`) does.
- The game lays the replaced gun on the ground and will not let it be destroyed. The core hides it under the street and switches off its name tag.
- The game hands out a removed prop again. `run.keep` and `run.prop` make sure the end of one shot never takes away another shot's prop.

## Not checked yet
- Playing with a mouse or a pad: every shot in the tests is fired by script.
- Sounds (nobody has listened) and frame rate, above all with several big effects at once.
- Co-op: only the first player gets the guns, and nothing has been tried as a guest in somebody else's game.
- A real mission end or death in the middle of each effect (ending every effect early is tested).
