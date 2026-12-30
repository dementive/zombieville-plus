# Couch Co-op (pack `couch`)

Two to four players on one computer, one screen, a gamepad each. Off until switched on: Esc, "Zombieville Plus", "Couch Co-op", "Players".
The town reloads when the settings are closed. Not the same as `zcore/coop.lua`, which is **online** co-op.

## What there is
- **One view** that looks at the middle of the players (a downed one too, not a ghost) and backs away as they part. At its furthest they cannot walk
  further apart, which keeps everyone on the screen and out from behind the corner blocks. Someone thrown further (a boss, a map's gadget) is still
  followed, by backing away more.
- **HUD:** one block per player in a corner (P1 blue bottom left, P2 orange bottom right, P3 green top left, P4 purple top right): guns, health,
  money. A tag over each head, the difficulty skulls once. The blocks step aside while a shop or one of the mod's boards is up.
- **Money:** one pile, anyone picks it up, everyone is paid the full amount into their own wallet, with the game's "+ $" beside each.
- **Shops:** the three stalls. Players 2 to 4 get their own money, guns, perks and character, and drive the screen with their own gamepad.
- **Boards:** the mod's map and job boards answer whoever walks up and presses X, since those choices are everyone's.
- **Going down and reviving:** in a mission, a player who goes down lies there with a red bar that runs out in 30 seconds. Anyone still up can stand
  over them and hold A for 3 seconds (player 1 can also use E): they get up with half their health, their guns, and a moment of safety. Letting go
  starts the 3 seconds over, and the helper cannot shoot while holding. If nobody comes, or everyone is down, it is the game's own death: a ghost,
  and home once all are. Switch: "Reviving". The fade to black is left off the screen while someone still fights.

## How it works
- `pack.lua` joining and leaving, the fourth character, walking and aiming, the fade. `camera.lua`, `hud.lua`, `money.lua`, `shops.lua`,
  `stands.lua`, `revive.lua` the rest.
- **Joining:** the game is told how many players it has (`IsSoloGame` off, `ConnectedPlayers`), the other local players are made and the level is
  loaded again. Added to a running level, another player crashes the game on the first stick movement; without those flags no mission starts.
- **The fourth player:** levels hold three characters. A fourth is spawned while the level loads (`RegisterInitGameStatePostHook`), before the game
  lets anyone in, and each landing place (`ADeployZone.StartPositions`) gets a fourth spot. Made any later, the fourth player's first step crashes.
- A player's input system is asked of the engine (`SubsystemBlueprintLibrary`), not found with `FindAllOf`: after someone leaves, the old one is
  still about and feeding it crashes.
- **Reviving:** the game runs a death on one timer (`Timeline_0` on the character): guns destroyed at 8 s, ghost at 10 s. It is stopped at 1.4 s,
  before the death music, and set back to 0 on getting up. The HUD starts leaving at once (the screen's `RIP` animation), so that is stopped while
  they are down and played after all if nobody comes. A is also a gun button, taken on release: the helper is given back the gun they had.
  `bus.hold_death` keeps `player_died` from the other packs until player 1's death is real (their pet would leave, a gamble would be lost).
- **The camera and the boss fights:** `zcore/bosses.lua` leans the view and sets its own distance in the "tick" after our frame. Ours is set
  again after it (`last_word` in `camera.lua`), so their lean stays on top of our view.
- **Their saves** are real saves of the game in files beside player 1's (`<your save>_couch2`, `_couch3`, `_couch4`). One is loaded while that player
  is in a shop and when their character picks up its guns. Player 1's save is written just before and nothing is saved over it in between. Money is
  in the mod's save (`K.save.wallets`); the first time it equals player 1's, and their save starts as a copy.
- "The player" everywhere in the mod means player 1 (`UEHelpers.GetPlayerController` is replaced while others play).
- Places in the game or the mod that assumed one player: `zcore/camera.lua` and `zcore/input.lua` take player 1's input and device trackers, and
  `input.pads_live` makes player 1's gamepad count even when the game has not noticed it.

## Not there
- The mod's stalls that sell to one person (Granny Smithy's armor, the market) answer player 1 only.
- Player 1 on the keyboard while the only gamepad is player 2's. The engine's setting for that (`bOffsetPlayerGamepadIds`) does nothing here: the
  keyboard and the first gamepad are always the same player.

## Tested
`tests/packs/couch.lua` (two: play, shop, dying, leaving), `couch_four.lua` (three and four), `couch_revive.lua` (either player revived, too late,
both down, switched off), `couch_switch.lua` (the settings switch), `couch_boards.lua` (the boards) and `couch_places.lua` (four on Dead Beach, a
boss with someone revived mid-fight, leaving while in a shop). `couch.lua` and `couch_four.lua` also with every pack loaded.
In a hidden test window the pretend gamepad sometimes misbehaves. Twice in about ten runs of `couch.lua`, player 2 stood at the stall with the A
prompt lit and the first press did nothing; the test now presses again (it has not had to since, so that a second press works is not proven).
The perks and recruits stalls were tried once by hand; only the weapons stall is in the tests.

**Never tried with real gamepads:** the tests have one pretend gamepad and hand it from player to player, so two sticks have never moved at once.
Also not tried: PlayStation gamepads (the revive prompt takes player 1's button style), a mission ending some other way than by dying while one is
down, how 30 and 3 seconds feel in a real fight, a long session, the other mod maps and bosses with more than one player.
