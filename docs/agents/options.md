# options: camera, settings, shops, gamepad, co-op, the start-up crash

There is no pack `options`: everything is in the library (`mods/shared/zcore`), so every pack has it.
Pictures and films: `reports/show/options/`.

## What there is
**Camera** (`camera.lua`, `seethrough.lua`). The normal view is now "roomy": 35% further away and a little steeper than the original.
- V next view (roomy, wide, high, close, classic = the original). Ctrl + wheel or Page Up / Page Down zoom. Q and R turn. Hold the middle mouse button
  to turn and tilt. Gamepad: click the right stick for the next view, hold it down and push it to turn. Everything glides, and is remembered.
- Walking and aiming follow the turned camera, with mouse and gamepad. The arrow over the READY circle turns towards the camera.
- Houses, trees, tents and roofs between you and the camera turn to glass. Works for the old map, for all our maps and for everything built with
  `assets.building`. Other constructions: `seethrough.add`.

**Settings** (`settings.lua`). Button "Zombieville Plus" on the game's pause screen, or F10. Pages Camera, Extras (options of the packs), Keys (every named
control, new key by pressing it, swaps with the control that had it, refuses keys of the game), Packs (what is loaded, on and off from the next start).
Packs register options with `zcore.settings`; the top of the file explains it.

**Shops and lists** (`menu.lua`, called through `ui.menu` and `ui.shop`). Grid with info panel or list, tabs, prices (red when too expensive), owned, in use,
locked with a reason, level squares, switches, sliders, second button, scrolling, long texts. Mouse, keys and gamepad with the right button signs.

**Maps**: tags for fences and the co-op part (below). `docs/MAPS.md` has the fence facts.

**New for pack writers**: `bus.guest`, `bus.host()`, `bus.alone()`, `zcore.coop`, `ui.last_toast`, `tests/pad.lua` (pretend mouse and gamepad for tests),
`tests/packs/options.lua` (films), `tests/core/{menu,settings,gamepad,keys,seethrough,guest,parts}.lua`.

## Fixed because others reported it
- Long toasts: the box grows with the words, then the text gets smaller, then "...". Measured in tests/core/ui.lua.
- Level squares: as many as the item has levels (six at most), above the word "OWNED" or "IN USE" instead of under it.
- `input.rebind` changes only the key or only the gamepad button. (Was fixed before; now it has a test.)
- A key belongs to one control. If a second control asks for it, it comes without that key and `bus.errors` says so, so tests see it. F is out of the
  market's key list. All eleven packs loaded together: no quarrel.
- `ui.pop` numbers stay at their place in the world when the camera moves.
- tests/core/maps.lua in null mode: there is no keyboard there, so it picks the map directly and leaves the key check out.
- A button of the gamepad did nothing in a shop when the mouse had been moved last: the game uses that first press only to take hold of the mouse. A menu now
  counts the letting go. Checked in tests/core/gamepad.lua (three such presses, each buys exactly once).
- A map that was not finished when the helicopter left: it is finished in one go (the picture stands still, 8 seconds at most). If that is not enough, this
  flight goes to the old map with a message, and the next one to the new map. In co-op the guests are sent the same way (from the code, not tried).
  Tests: tests/core/flight.lua, flight_late.lua.
- Glass houses flashed as a flat grey wall for a moment when they turned back. Gone.

## The start-up crash
Short answer: it is not our mod, it was only ever seen in test games without graphics, and the player always has graphics.
- Counted at 13:25 over the test reports of December 26 and 27, all twelve of us: 481 runs without graphics, 33 of them crashed with this exact fingerprint (reading
  address 0x00007f0000000005, at +b1a9a9, while the game cleans up its memory). 501 runs with graphics: none with it.
- Without our library (only UE4SS and the test bridge) it came in 2 of 9 starts. So our library is not needed for it.
- Whether UE4SS is needed is NOT settled. With UE4SS switched off the test cannot press "play", so the town had to be the first level there. That way
  neither side showed this crash (13 starts without UE4SS, 12 with it). Both sides did crash once in another place (+15a5f1c), so the game alone,
  without graphics and without UE4SS, is not stable either.
- Not fixed, because the cause is not ours. `tools/ztest.py` starts a game again when it dies while booting (three goes) and says so in its report.
- Five runs with graphics crashed in other ways, none of them while starting: two on an empty object in a test script (UE4SS+2be6xx), two in an armor scan, one
  unexplained (`reports/1227-082945-capt-94ce`).

## Co-op
Tried with two test copies on this computer, connected over 127.0.0.1, without graphics. NOT tried: a real session over Steam, two real people, pictures.
| | What happens |
|---|---|
| Both have the mod | Camera, settings and shops work for both. The host picks the map; the guest's game builds the same one, crates in the same places, both land next to each other, positions stay in step (seen). |
| Only the host has it | On the old map: should work, not tried. On one of our maps the guest has no floor, falls and dies (seen with a guest who had no map). The board warns the host about this. |
| Only the guest has it | Camera, settings, own looks. The world is the host's. Not tried. |

- Seen only by the player whose computer made it (from the code, not tried): hats, armor, special zombie bodies, rides, particles, jobs, gadgets, pets.
- Both computers roll the dice for special zombies by themselves: the host fights a clown where the guest sees a plain zombie, and the other way round (seen:
  5 special ones on one side, 1 on the other). A cure would be to roll with a number made from the zombie's name and place in `zombies.choose` (also go
  through the types in sorted order). Not done, the file is not mine.
- Money and purchases belong to each player's own game (from the code).
- When we are the guest, `mission`, `mission_end` and `difficulty` are never sent, so packs that wait for them stay quiet, and our menus do not stop time.

## Tested
Last run of each file in tests/core on December 27. "hidden" = with graphics, "null" = without.
| Test | Result |
|---|---|
| camera (hidden, mission) | 41/41 at 12:55. The run at 12:39 had 39/41, see Known flaws. |
| gamepad (hidden) | 29/29, four times in a row from 12:56 on. The run at 12:38 had 24/26, see Known flaws. |
| menu (hidden) | 32/32 |
| maps (hidden / null) | 11/11 / 10/10 |
| flight, flight_late (null) | 4/4, 5/5 |
| seethrough (hidden) | 3/3 |
| settings, stands (hidden) | 23/23, 12/12 |
| ui (hidden, mission) | 16/16 |
| keys, guest (null) | 19/19, 9/9 |
| opening_flight (hidden, the coordinator's) | 11/11 |
| parts (null) | 10/10 |
| tests/packs/options.lua (hidden) | 2/2, the films |
- All eleven packs loaded together: no two controls want the same key, no errors.
- Marks made with `ui.screen` sit exactly on their place in the world in six camera views.

## NOT tested
- A real gamepad (only a pretend one, fed in where Windows would answer). PlayStation signs were never seen on screen.
- Nobody has played with the camera for an hour. How it feels is judged from films and numbers.
- Frame rate with a quiet computer. The library without packs costs about 0.27 ms of Lua per frame (without graphics, busy computer).
- Unusual screen shapes (ultrawide, 4:3) and other game languages.

## Known flaws
- The arrow that points at a friend behind a turned camera can sit in the wrong corner. It is the game's own calculation; not compared with the unmodded game.
- For the first seconds of a level the houses are not known yet and do not turn to glass.
- The view keeps the direction it was turned to, there is no "north" on the screen. V goes back to straight.
- A banner covers the third toast when three toasts are up.
- With a gamepad the game often turns A into a mouse click and swallows the left stick while a menu is open. Our menus understand both. A pack that asks
  `input.pressed("Gamepad_FaceButton_Bottom")` by itself inside a menu would miss it: use `ui.menu` or `input.grab`.
- Once (`reports/1227-123815-gamepad-15fa`) TWO presses of A in a row did nothing. I could only reproduce the loss of the first one, and that is fixed. Since
  then the gamepad test passed four times out of four; it now writes down what arrives, so a next failure can be explained.
- Once (`reports/1227-123927-camera-1314`) the mouse wheel did not change the weapon and the right stick did not aim during a mission, with no menu of ours
  opened. The next run was fine. Not explained; maybe the same thing with the mouse.
- Heavy maps: with everybody testing at once, frost needed 6 to 12 seconds of building work, area52 5 to 8, graves 2 to 4. Who picks frost and runs straight
  to the helicopter can see a still picture or land on the old map. Not measured on a quiet computer.
- During the opening flight the controls are locked. Only the host's game keeps the player from being hurt then, so a guest in co-op could be (from the code).

## For the guide and other files
- `layout.lua`: a shortcut for its row loop looked much faster but changes the ground of graves and area52, so it is NOT in. Do not try it again without
  comparing the pieces.
- A test that says "GAME CRASHED OR CLOSED" is not always a crash: at 12:50 the whole computer stood still for over a minute, five test games of several people
  stopped, and the bridge closed them ("idle for 60s, closing" in UE4SS.log).
- `FindFirstOf` returns an INVALID object, not nil: write `x and x:IsValid()`. Calling a function on an empty object crashes the whole game (seen five times in
  other people's tests as UE4SS+2be647).
- Everything on the screen is wiped when a level loads, and `zc_load` counts as one: build ui one step later.
- Timers of `bus.every` and `bus.after` end when a level loads.
- Null mode has no keyboard and no mouse; the gamepad works there.
- Co-op rule for packs: change the world only when `bus.host()`; never stop time unless `bus.alone()`.
- `tests/harness.lua` (not mine): I added one line, `mouse = T.mouse` in T.poll, for the pretend mouse. `tests/parts_sheet.lua` fails luacheck (Python's `//`), not mine.
