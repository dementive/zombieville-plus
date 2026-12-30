# New weapons: Uncle Dex (design, 30 December 2026)

Approved: the tone is right, build fifteen. Current state: [docs/packs/dex.md](../packs/dex.md).

Replaces the first, down-to-earth lineup, which was turned down.

## The tone
Taken from the "Ray Ray's Weapons and Firearms" AI videos: a dealer in a small room shows off one impossible gun after another. The name
is a pile of science words and materials, it was made by somebody unlikely, it has one absurd number, one feature nobody asked for, and
he says it all completely straight. Ours is an original dealer with original guns and lines: nothing of theirs is copied into the mod.

**Uncle Dex** sells in town. His pitch is the shop text and pops up when you buy.

## The guns

### 1. Refurbished Triple-Tungsten Reverse-Tuesday Chrono Rifle
> Got that Chrono Rifle. Built by a watchmaker who ain't been born yet. Rewinds a man four whole seconds. Also it's a toaster.

Zombies it hits moonwalk back to where they were 4 s ago, and cannot bite on the way.

### 2. Moon-Certified Anti-Gravity Uncle Persuader
> Certified by the moon. Personally. Lifts forty tons, or one of your cousins. Do not point it at the ceiling fan.

Hold to lift a bunch of zombies off the ground, let go to slam them.

### 3. Deep-Space Chrome Catfish Summoner with Heated Seats
> This catfish been orbiting Neptune since before soup. He don't like nobody. He like you a little.

Fires a portal onto the ground. A giant space catfish leaps out, swallows what is there and dives back.

### 4. Genuine Saturn-Ring Hula Defense System
> Took that straight off Saturn. Saturn still calling me. Nine hundred degrees, dishwasher safe.

A plasma ring spins around you and cuts whatever comes close.

### 5. Gold-Dipped Satellite Finger 9000
> You point, the sky handles it. Satellite run by three retired astronauts and a raccoon. Comes with one free horoscope.

Drag a line across the ground with the laser. A beam from orbit follows it.

### 6. Interdimensional Trapdoor Blunderbuss
> Where do they go? Not my business. Where they come back? Straight up. Warranty void in Ohio.

Opens a hole under the crowd. They fall through, drop out of the sky two seconds later and land on whoever is there.

### 7. Family-Size Molecular Cousin Reducer
> Same zombie. Less of him. Science calls it a travel size. You can kick it, I won't tell.

Shrinks what it hits to knee height. Walk into a small one to punt it.

### 8. Grade-A Free-Range Poultry Converter
> Turns a whole grown man into a chicken. Organic. No hormones. He been a chicken the whole time, I just prove it.

A zombie becomes a panicking chicken, then pops into feathers and hurts its neighbors.

### 9. Semi-Automatic Tactical Penguin Dispenser
> Them penguins did two tours in Antarctica. Don't ask them about it. They will explode about it.

Penguins slide off on their bellies, chase zombies and blow up.

### 10. Hyper-Elastic Meteor Pinball Howitzer
> Real meteor. Bounces off nine people and apologizes to none. My cousin kept score till he got hit.

A glowing ball ricochets from zombie to zombie, scoring points.

### 11. Grandma's Atomic Pause Button
> Grandma paused the whole world to finish a crossword. I borrowed it. She don't know. She can't, she paused.

Every zombie around freezes mid-step. The damage you do arrives all at once when time starts again.

### 12. Industrial Black-Hole Trash Compactor Cannon
> Sucks up five dudes, folds them like a lawn chair, shoots the lawn chair at their friends.

Vacuums up zombies, presses them into a cube and fires the cube.

### 13. Certified Organic Angry Sun in a Jar
> It's a baby sun. He hungry. Do not make eye contact. I did, now I see purple.

A small furious sun drifts forward and fries whatever it passes.

### 14. Pre-Owned Mothership Key Fob
> Found it in a couch on Mars. Press it, somebody's UFO shows up. They still making payments.

A UFO flies in, sweeps the area with its beam and takes zombies away for good.

### 15. Heavyweight Cosmic Backhand Transmitter
> That is the actual hand of the universe. It owes me a favor. It slaps in all nine dimensions.

A giant glowing hand comes out of the sky and slaps the spot you point at.

## Numbers
Damage is counted in "one ordinary zombie's health at the current threat level" (`gear.unit()`), so the guns do not wear out as nights get harder.

| Gun | Price | Ammo | Effect size | Weakness |
|---|---|---|---|---|
| Chrono Rifle | $30,000 | 12 | each hit 0.5 | barely hurts |
| Anti-Gravity | $35,000 | 15 | up to 8 lifted, slam 1 | you stand still-ish while lifting |
| Catfish | $40,000 | 8 | swallows up to 5 | 1 s before the fish surfaces |
| Saturn Ring | $30,000 | 5 x 8 s | 1 per second within 250 | only close range |
| Satellite Finger | $50,000 | 4 | 2 along the line | 1.5 s delay, easy to miss with |
| Trapdoor | $45,000 | 10 | up to 6 fall, 1 on landing | wasted on a lone zombie |
| Cousin Reducer | $25,000 | 12 | small ones keep 0.25 health and cannot bite | you have to let them walk into you |
| Poultry Converter | $30,000 | 14 | that one dies, 0.6 around it | the chicken takes 3 s |
| Penguin Dispenser | $35,000 | 16 | 1.2 in the blast | they are slow to arrive |
| Pinball Howitzer | $35,000 | 14 | 1.05 a bounce, 9 bounces | poor against a lone zombie |
| Atomic Pause | $50,000 | 3 x 5 s | stops all within 900 | tiny ammo, no damage of its own |
| Trash Compactor | $45,000 | 7 | takes 5, cube does 2 | slow to reload itself |
| Angry Sun | $40,000 | 8 | 3 a second on its path | drifts slowly, straight only |
| UFO Key Fob | $50,000 | 3 | takes up to 14 | 2 s before it arrives, one at a time |
| Cosmic Backhand | $45,000 | 6 | 3 within 300 | 1 s warning before the slap |

Balance: huge show, very little ammo, top of the game's price ladder. Bosses take the damage and ignore the tricks.

## How they could work
The game's list of weapon kinds is fixed. Each gun borrows one of the game's weapons for how it is held, its firing flash and its ammo
counter, shows our own model, and does its trick in Lua. This works in the game and is built in `packs/dex` (see `docs/packs/dex.md`).
