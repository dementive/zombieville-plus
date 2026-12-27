# Armor (pack `armor`, library `zcore.armor`)

**STATUS: finished with the vendor in town. Not in `packs.txt` (the coordinator adds the line `armor`), not installed.**

## Granny Smithy, spot A in town (6600, -8470)
A forge with a pie in the coals. Granny (the game's own Granny) wears her frying pan herself; the dress form next to her always wears the set you can buy next.
- Walk up, E or X on the gamepad: the game's usual shop window. The camera swings along the fence, your character stands left of the window, turns, and wears whatever is selected. Closing takes it off again.
- Five ranks, in order, each replaces the one before: $2,500 / 8,000 / 20,000 / 45,000 / 100,000. The money goes through `zcore.money`.
- Sixth tile: show or hide. Hidden armor protects just the same.
- Remembered in the save file under `armor` (`rank`, `hidden`).
- No new displays in missions, nothing to loot.
- **Prices:** a good mission brings $5,000 to 20,000, the market asks 12,000 to 95,000, late guns over 100,000. They fit. Rank 1 is bought after the first mission.

## The five sets
| Rank | Stops | Shoulders | On the back |
|---|---|---|---|
| 1 Oven Mitt Mail | 10% | two different oven mitts | frying pan, eggs and bacon make a face |
| 2 Varsity Benchwarmer | 20% | football pads | blue foam hand, "#1" |
| 3 Riot Gear | 30% | stepped plates with police lights | bitten shield, "NO BITING" |
| 4 Sir Quacks-a-Lot | 40% | steel duck heads | knight's shield with a rubber duck in a helmet |
| 5 The Overcompensator | 50% | small reactors with fins | big reactor with two chimneys |

**Taken out for everybody:** chest plate, belt, straps, forearm guards. None of them stayed clean (belts were touched in 20% of poses and more).

## Where the shoulder pieces sit, and why not on the arm
Caps on the upper arm were built and measured. They cannot work with these bodies: the upper arm is about 12 units long and the heads are huge. **In the original game the head or hair is already inside the bare sleeve in 14 to 88% of poses** (Survivor 30 / 35%, Santa 53 / 40%, Princess 80 / 88%). A cap that is big enough to see has no free direction in 60 to 100% of poses.
So the pieces sit **behind the shoulder**, on a stout foot that ends inside the back piece. Everything hangs on one bone, so no part ever moves against another and the arm cannot come through.

## Measured (22 characters x 5 ranks, every 4th recorded pose, deeper than 1 unit)
@@TABLE@@
Not counted: the mount of the back piece ends inside the body on purpose; that is how it is held. When somebody bends, their trousers press against it.

## Use
`armor.wear(3)`, `armor.wear(nil)`, `armor.wear(3, true)` (not saved), `armor.try_on(4)` / `armor.try_on(nil)` (looks only), `armor.hide(true)`, `armor.dress(actor, 1, {mesh =, skin =})` or `{at =, yaw =}` for shopkeepers and dress forms, `armor.title(n)`, `armor.block(n)`, `armor.soften(damage)`.

Files: `mods/shared/zcore/armor.lua`, `packs/armor/` (`shop.lua` = stand and window), `art/model_src/armor.py`, `art/model_src/armor_places/`, `art/map_src/armor.py` (the forge), `tools/bodykit.py`.
After a change of the art: `design`, `settle <Name>`, `fit <Name>`, `join`, `icons`. `settle Name 3 pad size=.7` makes one shoulder piece smaller, `backs Name 5` lists places for the back piece. Never run two `show` commands at once.

## Tested
@@TESTS@@

## NOT tested
- **Co-op with a second player.** Each player sees only their own armor.
- A real restart of the game program: the test throws the memory away and reads the save file again.
- Every gun in the real game (only as recorded poses in the measurement), a long session, the frame rate.
- The back piece flying off next to a wall when you die: it does not look for walls.

## Known flaws
@@FLAWS@@
- From behind, rank 4 is about as wide as rank 3 on some characters; from the front it is clearly bigger. To get there the riot plates were made smaller on eleven characters.
- Explosions and spit are softened only when playing alone. Packs that change health directly must call `armor.soften`.

## Pictures, `reports/show/armor/`
`0_game_camera.png` (all ranks from the game's camera), `1_five_ranks.png`, `2_all_22_characters.png`, `2b_all_22_in_riot_gear.png`, `6_town.png`, `7_window.png`, `fight_rank_1..5.mp4`.

## Problems found in library and guide
- **A pack that puts something on the player in the moment the mod starts gets the "level" event afterwards.** Whoever just empties its list there leaves the first parts on the body forever (this happened here, fixed). Suggestion: say so in the guide.
- `SR_SpawnWeaponBP` drops the old gun with its big label at the player's feet. For pictures: swap guns far away.
- `CurrentHealth` of a zombie is not a number that Lua can compare. Use `ZombieState`.
- `KMath` is not a global in tests. `SetSkinEnum` changes the number at once and the body later.
- Smoke, rain and lightning differ from picture to picture: hide Niagara and particle components before joining pictures.
- `ztest.py` waits for a free slot without a fixed order. Put no time limit around it, or the test dies while waiting.
