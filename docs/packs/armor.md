# Armor (pack `armor`, library `zcore.armor`)

**Five sets of body armor for all 22 characters, sold by Granny Smithy in town.** The pack needs the line `armor` in `packs.txt`.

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
| 1 Oven Mitt Mail | 10% | two different oven mitts that stand up and wave, on wooden spoon handles | frying pan, eggs and bacon make a face |
| 2 Varsity Benchwarmer | 20% | tall football pads, stripes from front to back, on padded posts | blue foam hand, "#1" |
| 3 Riot Gear | 30% | stepped plates with a red and a blue police light side by side | bitten shield, "NO BITING" |
| 4 Sir Quacks-a-Lot | 40% | steel duck heads | knight's shield with a rubber duck in a helmet |
| 5 The Overcompensator | 50% | small reactors with fins | big reactor with two chimneys |

**Taken out for everybody:** chest plate, belt, straps, forearm guards. None of them stayed clean (belts were touched in 20% of poses and more).

## Where the shoulder pieces sit, and why not on the arm
Caps on the upper arm were built and measured. They cannot work with these bodies: the upper arm is about 12 units long and the heads are huge. **In the original game the head or hair is already inside the bare sleeve in 14 to 88% of poses** (Survivor 30 / 35%, Santa 53 / 40%, Princess 80 / 88%). A cap that is big enough to see has no free direction in 60 to 100% of poses.
So the pieces stand **behind and beside the shoulders**, each on a stout round leg that ends inside the back piece. Everything hangs on one bone, so no part ever moves against another and the arm cannot come through.
`settle` in `art/model_src/armor.py` finds the places. It weighs what touches in all recorded poses, how much of BOTH pieces is seen from the front past head, arms and clothes (`Seen`), how much of the back piece they hide from behind, how deep the back piece hangs in the floor, and how much the outline grows (`SHARE`): every rank has to be bigger than the one before.

## Measured (22 characters x 5 ranks, every 4th recorded pose, deeper than 1 unit)
| What touches | usual (median) | worst | above 2% |
|---|---|---|---|
| head, hair or hat in the mount of the back piece | 0.0% | 1.8% Pirate 2, 5 deep | 0 of 110 |
| own arm in the mount | 0.0% | 1.5% Karate Girl 5, 4 deep | 0 of 110 |
| a gun in the mount | 0.5% | 2.0% Karate Girl 5, 14 deep | 0 of 110 |
| head, hair or hat in the leg of a shoulder piece | 0.0% | 0.6% Ninja 5, 3 deep | 0 of 220 |
| own arm in the leg | 0.0% | 0.3% Santa 1, 2 deep | 0 of 220 |
| a gun in the leg | 0.2% | 0.8% Goth 4, 11 deep | 0 of 220 |
| head, hair or hat in the shoulder piece | 0.0% | 1.8% Princess 5, 10 deep | 0 of 220 |
| own arm in the shoulder piece | 0.2% | 1.7% Soldier 4, 3 deep | 0 of 220 |
| a gun in the shoulder piece | 0.5% | 2.0% Chef 5, 12 deep | 0 of 220 |
| head, hair or hat in the back piece | 0.2% | 2.0% Princess 5, 6 deep | 0 of 110 |
| own arm in the back piece | 0.0% | 1.2% Goth 5, 3 deep | 0 of 110 |
| a gun in the back piece | 0.6% | 1.9% Tycoon 2, 10 deep | 0 of 110 |

No set is above 2% anywhere. The outline grows from rank to rank on all 22 characters (average of behind and in front, game camera): 12%, 18%, 24%, 27%, 44%.
Not counted: the mount of the back piece ends inside the body on purpose; that is how it is held. When somebody bends, their trousers press against it.

**The floor** is measured apart from this. In the usual pose the back piece stays above it, or at most 2 units in it; Ninja 2 and 4 are 5 to 6 units in. When somebody leans back to shoot, the lower edge of the big pieces dips in deeper for a moment, 17 units at worst (Firefighter 3).

## Use
`armor.wear(3)`, `armor.wear(nil)`, `armor.wear(3, true)` (not saved), `armor.try_on(4)` / `armor.try_on(nil)` (looks only), `armor.hide(true)`, `armor.dress(actor, 1, {mesh =, skin =})` or `{at =, yaw =}` for shopkeepers and dress forms, `armor.title(n)`, `armor.block(n)`, `armor.soften(damage)`.

Files: `mods/shared/zcore/armor.lua`, `packs/armor/` (`shop.lua` = stand and window), `art/model_src/armor.py`, `art/model_src/armor_places/`, `art/map_src/armor.py` (the forge), `tools/bodykit.py`.
After a change of the art: `design`, `settle <Name>`, `fit <Name>`, `join`, `icons`. `settle Name 3 pad size=.7` makes the shoulder pieces of rank 3 smaller, `3 pad from strict` starts from the present place and minds every touch more, `3 feet` moves only the legs, `5 back tune strict` the back piece. `seen` prints how much shows from the front, `backs Name 5` lists places for the back piece. Never run two `show` commands at once, nor two `settle` for the same character.

## Tested
- `tests/packs/armor.lua` (null, mission): 111 of 111. All ranks and characters, bites, explosion, tank guns, dying, back to town, next mission, mod stop.
- `armor_shop.lua` (null, town, with juice, jobs and market): 108 of 108. A dollar short, exact money, the order, nobody pays twice, trying on, hiding, save file read again, other characters, a mission and back, neighbours and READY keep their distance.
- `armor_town.lua` (hidden, same packs): 40 of 40, started by itself. Keys, mouse, pretend gamepad, pictures. Run it alone: next to other test games the pretend X button is sometimes lost (5 of 11 earlier runs), so the test presses up to three times. The cause in the test tool is not known.
- `armor_ranks.lua`, `armor_show.lua`, `armor_fight.lua` (hidden): these take the pictures and check for errors only.
- The dress form was looked at with all five sets, from the front and from above: none touches Granny.

## NOT tested
- **Co-op with a second player.** Each player sees only their own armor.
- A real restart of the game program: the test throws the memory away and reads the save file again.
- Every gun in the real game (only as recorded poses in the measurement), a long session, the frame rate.
- The back piece flying off next to a wall when you die: it does not look for walls.

## Known flaws
- **With a two-handed gun** the chest turns sideways, so from straight in front one shoulder piece goes behind the head. That is true for all five ranks (rank 5 still shows both chimneys). With empty hands, and from behind, both are always seen.
- **Ninja** is the hardest: the headband tails swing through the space behind. The back pieces are small there (55 to 80%), so the shoulder pieces stand on long legs.
- **With a tank gun** (Arc Rifle, Cryogun, Flamethrower) the whole armor is hidden, because the tank sits in the same place. It protects all the same.
- Some neighbours are close in size: Ninja 1 and 2, and ranks 3 and 4 on Princess, Convict, Disco, Cowboy and Firefighter are only 1 to 2 points apart.
- On most characters the ducks of rank 4 stand higher than in the first design; before, the far one was hardly seen from the front.
- Explosions and spit are softened only when playing alone. Packs that change health directly must call `armor.soften`.

## Pictures, `reports/show/armor/`
`0_game_camera.png` (all ranks from the game's camera), `1_five_ranks.png`, `2_all_22_characters.png`, `2b_all_22_in_riot_gear.png`, `3_close_up_fight_a/b.png`, `4_rank5_running_and_shooting.mp4`, `5_dying.png`, `6_town.png`, `6b_at_the_stand.png`, `7_window.png`, `7b`, `7c`, `fight_rank_1..5.mp4`.

## Problems found in library and guide
- **A pack that puts something on the player in the moment the mod starts gets the "level" event afterwards.** Whoever just empties its list there leaves the first parts on the body forever (this happened here, fixed). 
- `SR_SpawnWeaponBP` drops the old gun with its big label at the player's feet. For pictures: swap guns far away.
- `CurrentHealth` of a zombie is not a number that Lua can compare. Use `ZombieState`.
- `KMath` is not a global in tests. `SetSkinEnum` changes the number at once and the body later.
- Smoke, rain and lightning differ from picture to picture: hide Niagara and particle components before joining pictures.
- `ztest.py` waits for a free slot without a fixed order. Put no time limit around it, or the test dies while waiting.
