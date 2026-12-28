# Zombieville Plus: where things stand

- Every pack has its own page in `docs/packs/`, with what is tested and what is not. `packs/packs.txt` says which packs are loaded.
- `tests/core/soak_all.lua` plays one mission on each of the six maps with everything switched on: no errors. Memory for scripts stays around 80 to 120 MB.
- Frame rate (`tools/perf.py`, RTX 5060 Laptop, 2560x1440, 32 to 38 zombies, without the pack people): 115 to 120 fps, slowest 1 % 59 to 67. The game
  without the mod: 127. Our scripts take 1.6 to 2.2 ms of a frame.
- In progress: armor (five sets and a vendor in town).

Not tested
- Co-op with real people. Two copies on one PC worked; see docs/packs/options.md for what each player sees.
- A real gamepad (a pretend one works in the tests), long play, balance.
- Other versions of the game and of UE4SS than the ones used here (UE4SS 4.0.0, commit 30afe5ff).

Known flaws
- In co-op both computers roll the dice for special zombies by themselves, so players can see different ones.
- Building the map Thin Ice stops the picture for 0.5 to 1.1 seconds while the screen is black.
- Some corpses lie 13 to 27 units deep in the ground. One hand of a skinned corpse can keep the original green skin.
- Test copies without graphics sometimes crash while booting; ztest starts them again.

Facts worth knowing
- Zombie health comes from MaxHealthCurve (and BossHealthMod for bosses). MaxHealth and ScalingMaxHealth do nothing.
- Bullet hits call no hookable event; read DamageFlash on the zombie's material instead.
- The test player's Smart Gun shoots by itself: empty the guns (zc_guns(false)) before timing anything.
- Asking an empty object for its name or class (GetFName, GetClass, GetFullName) crashes the whole game, even inside pcall.
  Always check :IsValid() first.
- Zombies only climb out of actors tagged "Ground". Crates open from their front (+Y side) and have three stored positions.
- E also fires the gun. A menu takes the keys away, so the game never hears a key being let go: input.lua lets go for it.
- The "E" sign over a shop: let BP_PerkVendor_C:ChooseGlyph() pick the picture (stands.lua).
- Without graphics (null mode) effects are nil: check before using what fx or SpawnSystemAtLocation returns.
