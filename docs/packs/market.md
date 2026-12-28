# market: the Black Market (pack `market`, library `zcore.gear`)

A van without plates at spot C, "TOTALLY LEGAL" on the sign, and Rigor Morty in front of it: a zombie who quit biting (mostly) and went into sales.
Everything is paid with the game's money and saved with zcore.save under "market".

## How to see it
- Town, next to RECRUITS, press E. Four tabs: Gadgets, Trinkets, Pets, Glory.
- Gadgets: G and C in a mission (gamepad: D-pad left and right). Shop, "Carry" on a gadget: which pocket, and other keys.
- Films and pictures: `reports/show/market/`.
- Tests: `tests/packs/market.lua` (null, mission: buying, all gadgets, trinkets, pets, saving, death), `market_ticket.lua` (null, town: Golden Ticket from the shop
  to the pay-out), `market_town.lua` (hidden, town: pictures of everything in town), `market_clips.lua` (hidden, mission: films; `reports/market_show.lua` with
  `return {"cow3", "goose"}` picks which ones, the digit is the level).

## What there is
- **13 gadgets**, 3 levels each (the Moon has one): leaf blower turret, dance boombox, freezing gnome, cow air strike, possessed mower, flight on a can of beans,
  tornado in a jar, laser mirror ball, cash magnet, bubble gum shield, bowling ball, exploding pinata. $12,000 to $55,000, upgrades up to $95,000.
  The Moon costs $250,000, comes down once per mission and afterwards floats over town on a leash.
- **12 trinkets**, two at a time, each with a good and a bad side ($15,000 to $60,000).
- **2 pets** with 3 levels: Stabby (robot vacuum with a knife) and Sir Honksalot (goose with a knife). They fight along and cannot die.
- **Glory:** 5 trophies for the town, each needs a deed first (Wavy Gary, goose statue, disco pole, brain fountain, Porcelain Throne: sit down and flush).
  Retirement: up to 10 times, you keep everything, +3% cash and gadget power each time, a star in the pavement and a brighter ring around the gadget icons.
  Golden Ticket ($7,500): one minute is a night, each night is meaner and pays more, after each night take the pot or stay. Death leaves a quarter of it.
- **6 jobs** from Rigor Morty on the JOBS board, they appear when you own what they need.
- In a mission only two small icons left of the guns, and only when you carry something.

## How long does it take?
Measured: about $41 a kill at threat level 5 to 7, which fits $12 + $4.50 x level. My estimate from that, at 25 to 40 kills a minute: $1,000 to $1,600 a minute at
level 5 to 7, $2,500 to $3,000 at level 15 to 20. So a first gadget is about 10 minutes, a favorite one at level 3 one to two hours, the Moon
one and a half to four hours. Everything for sale adds up to $2.7 million, plus $2.1 million for ten retirements: roughly 25 to 80 hours. The kills per
minute are a guess, nobody has played it that long.

## Tested
All runs ended with `zcore.bus.errors` empty.
- `market.lua` 132 of 132 (null, run after the last change of all): buying and upgrading in the menu, money taken, pockets, keys, cooldown, every gadget
  hurts / holds / pushes / freezes as its text says and tidies up after itself, trinkets, both pets, jobs count, saving, clean-up at death.
  For the bean can the test puts four zombies at the landing place; before that it was luck whether anybody stood there.
- `market_ticket.lua` 25 of 25 (null): ticket bought in town, nights 1 and 2 (shortened to 14 seconds each), pay-out, dying keeps a quarter, back in town.
- `market_town.lua` 12 of 12 (hidden): shop pages, keys menu, all trophies, stars, retirement. Pictures looked at from the normal camera and close up.
- `market_board.lua` 3 of 3 (hidden): together with the pack `jobs`; my six jobs show on the board and can be taken.
- `market_clips.lua` (hidden): every gadget and both pets filmed from the normal camera and looked at.

## NOT tested
- Co-op. In the code only the host's gadgets work and a guest who presses the key reads "No signal"; nobody has tried it, and what a guest sees of the host's gadgets is unknown.
- A real gamepad. The D-pad is bound, nobody has pressed it.
- A full length ticket (60 seconds a night) and nights above 2. Prices and strength over hours of play.
- Frame rate: not measured. Smoothness of the pets and gadgets in motion: I judged it from single frames of the films, not by watching them run.
- Together with all other packs at once (only with `jobs`).
- Sound: the calls run without errors, nobody has listened to them.

## Known flaws
- Fixed on the last day: a pet ignored a zombie that stood still just out of its reach (for example while biting you). The test now covers it.
- The pets are small. In a crowd of more than about ten they are hard to see.
- Aimed gadgets (bowling ball, mower, beans, blower) go where the player looks. Beans go where the player runs, if they are running.
- The bowling ball looks for walls about half a meter above the ground, so it rolls through low hedges and benches (seen in the film).
- The shop draws 5 level squares, my things have 3 levels: level 1, 2, 3 light up 1, 3 and 5 squares.
- When the shop opens while a message is on screen, the message shines through behind the title (seen with the JOBS board).

## For the library and the guide
- `zombies.kill(zombie)` with a bare zombie does nothing, without an error: `r.z or r` gets an empty object for the unknown field `z`.
  Suggestion: `local z = type(r) == "table" and r.z or r`. I pass `{z = zombie}`. (frost.md reports it too.)
- `danger.grace` lets about one bite in a hundred through: health drops without DamageMyTarget being called (431 calls, 2 drops without one).
  My way around it: `run.safe()` in pack.lua gives the health back every frame.
- `input.rebind` drops the gamepad key of the action. `input.grab` does not report letter keys, so my keys menu is a list.
- `ui.shop`: number of level squares should be a setting; "Owned" / "In use" is written over the squares.
- `ui.pop` stays at its place on the screen when the camera moves.
- `bus.guard` gives no sign whether the call worked.
- New in the library, free for everybody: `zcore.gear` (props on one actor, holding, pushing and hurting crowds, `gear.wall`, `gear.ground`).
  Careful: `gear.wall` gives the full distance when nothing is in the way; the second value is nil then.

## Best pictures and films (in `reports/show/market/`)
- `gadget_*.mp4` (13) with a sheet of 12 frames each as `.png`; `pet_stabby.mp4`, `pet_goose.mp4`
- `town_everything_bought.png`, `town_normal_camera.png`, `van_and_dealer_close.png`, `van_hello.mp4`, `dealer.mp4`
- `trophy_*.mp4` / `.png`, `retirement.mp4`, `shop_*.png`, `jobs_board.png`
