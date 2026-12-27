# Facts about the game (all tried out in the running game unless marked "seen in the headers")

Class headers: `reference/headers/*.hpp` (Exodus.hpp = the game's native classes, Exodus_enums.hpp = weapons, perks, traits, death styles).
Player: `UEHelpers.GetPlayer()` (BP_PlayerCharacter_C). Mode: `UEHelpers.GetGameModeBase()` (BP_MyGameMode_C, host only). Progress:
`FindFirstOf("BP_MyGameInstance_Steam_C")`: Money, PerkRanks, WeaponPurchases, LifetimeKills, KillsThisRun, MoneyThisRun, HighestDifficultyReached ...

## The course of a game
- One level (`/Game/Levels/NewWorld`), never reloaded. Town and all missions are in it. `CurrentGamePhase` 0 = town, 1 = mission.
- Town: standing in the READY circle (7092, -7362) starts a mission. Dying: about 10 s "RIP", then the same player stands in town again.
- There is no "mission complete": a mission lasts until everybody is dead. Threat level = `GameMode.DifficultyLevel` (skulls at the top
  right), rises with time. The player has 10,000 to 100,000+ dollars in the late game and nothing left to do with it: give them reasons.
- bus events (zcore/bus.lua): town, mission, mission_end, difficulty, player_died, map_enter, map_leave, and from zcore.zombies:
  spawn, hit, attack, bite, kill (kill comes for EVERY zombie, the others only for our own types).

## Zombies (AZombieCharacter)
- Pools per base: `GameMode.BasicZombies / FastZombies / SlowZombies / SpitterZombies / BoomerZombies`. About 10-15 are alive at once.
- `ZombieState`: 0 in the pool, 1 climbing out of the ground, 2 chasing, 3 dead. Living = 1 or 2.
- No path finding: they walk straight at the player and slide along things. They climb only out of actors tagged "Ground".
- Health comes from MaxHealthCurve, damage from BaseAttackPowerCurve, speed from SpeedCurve, money from MoneyRange/MoneyDropChance, all by level.
  zcore.zombies sets these for you as multiples. MaxHealth/ScalingMaxHealth do nothing. Bosses of the game have 17x health.
- Bullet hits call no function we can listen to; zcore.zombies reads DamageFlash instead and gives you on_hit.
- Kill: `zombies.kill(rec, style, push)`; styles normal burn explode axe freeze energy volleygun.
- Functions that can be hooked with hooks.on: `/Script/Exodus.ZombieCharacter:Spawn`, `:Multicast_Lunge`, `:Multicast_DamageMyTarget(damage)`
  (change damage in `before` to protect the player), `/Script/Exodus.PlayerCharacter:Multicast_KillZombie(zombie, style, push)`,
  `:Multicast_FireWeapon(slot, rotation)`, `:SR_DropWeapon`, `:SR_BeginMelee`, `:Multicast_VolatileAOE`.
- Zombie material M_ZombieMaterial: texture MainColor; numbers DamageFlash, BaselineEmissive. creatures.look(handle, name, value) for our own bodies.

## Player (APlayerCharacter)
- CurrentHealth, MaxHealth, CurrentStamina, moveSpeedMult, sprintBonus, staminaRegen, autoAimRange, IsDead, allInputLocked, firingLocked.
- Four weapon slots: EquippedWeapons[1..4] (ABaseWeapon: CurrentAmmo, MaxAmmo). `SR_SetWeaponEnum(EBaseWeapon, slot0-3)`,
  `SR_SetWeaponRarity(level, slot0-3)` change weapons (seen in the headers). Slot 3 is often a medkit.
- 22 characters (ESkin 1-22): Survivor Cop Clown Doctor Foreman Tycoon Chef Convict KarateGirl Princess Disco Goth Soldier Hazmat Ninja Granny
  Cheerleader Santa Firefighter Pirate Cowboy Hitman. Shown mesh: `player().CustomMesh`. `player():SetSkinEnum(i)` switches.
  Other skeleton (girls): 9, 10, 12, 17, 20. Bones: UpperChest, Head, L_/R_Shoulder, L_/R_Elbow, L_/R_Wrist ...
- E = use, and also fires; LeftShift and Space are taken by the game too; 1-4 and mouse wheel = weapons; Q, R, V, Ctrl+wheel, PageUp/Down, middle mouse = our camera.
- Weapon crates: 73 `BP_WeaponCrate_C` in `GameMode.CrateArray`; filled at mission start, again after 300 s; opened by walking to the front.

## Town (all coordinates are world X, Y; +X = up on the screen, +Y = right; picture from above: reference/town_top.png)
- Player arrives at (6955, -8138). WEAPONS (7356, -8627), PERKS (7623, -8129), CHARACTERS (6902, -9017), RECORDS board (7533, -7679),
  helicopter circle (7092, -7362) radius 180, difficulty kiosk (6884, -7086), our MAPS board (6770, -7740).
- Use zcore.stands to put something there; see its header. The camera looks from below (-X): stands face yaw ~180. The fence hides what is
  below X 6350, and a 3 m high stand hides 3 m of ground behind it. FREE SPOTS, given out by job, so nobody collides:
  A armor (6600, -8470), clear = {{6400, -8450, 260}};  B jobs board (6650, -7330);  C black market (6560, -8820), clear = {{6480, -8850, 220}}.
- Shops of the game: grid of icons, info panel at the right, green Exit button. zcore.ui.menu is our common menu; keep to it or extend it.
- Money: zcore.money only. Prices: first perk rank about $500, later ranks and good weapons $5,000 to $100,000.

## Light, sound, engine
- Sun DirectionalLight 1.1 (pitch -60, yaw -60), sky light 8 (192,210,255), fog .03, rain NS_Rain; lightning in BP_Atmospherics.
- Only meshes and materials the game has already loaded can be used (StaticFindObject). `/Engine/BasicShapes/Plane` is loaded, Cube and Sphere are not.
- The game's own effects: reference/niagara_systems.txt, pictures reference/fx/*.png, played with fx.play("NS_...").
- Sounds: `StaticFindObject("/Script/Engine.Default__GameplayStatics"):PlaySound2D / PlaySoundAtLocation` with a USoundBase the game has loaded
  (list them with FindAllOf("SoundWave"), FindAllOf("SoundCue"), FindAllOf("MetaSoundSource")); test copies run with -nosound, so only check that nothing fails.
- Frame rate on the player's machine: 127 fps on the old map, 141 at the carnival (2560x1440). Stay above 100: `python tools/perf.py <map>`.
  Real lamps are expensive: under 25 on a map, and only where people are.
