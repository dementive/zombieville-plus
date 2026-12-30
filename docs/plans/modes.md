# Game modes and setup

From the picks on the idea board (30 December 2026). The picks themselves: https://claude.ai/artifact/JVGpgLYKdNofyLog2sr1C6

## One place to set up a run

The MAPS board in town becomes the PLAY board, in the mod's usual menu (`zcore.ui.menu`), with four tabs. The last setup is remembered.
The mission still starts in the READY circle, and difficulty stays on the game's own kiosk.

| Tab | What you set |
|---|---|
| Mode | Classic, Mutation run, Sandbag defense, One-type madness (and which creature) |
| Map | the six maps, each with its medals |
| Rules | Way out: till you drop / chopper. Start: your guns / just a bat. Power-ups: on / off. Sodas: off / found / machines. Ultimate move: off / stomp / air horn / turbo burp. Ammo flavors, wonder guns: on / off. The 17 challenges could move here from the jobs board. |
| Team | Players 1 / 2 (couch). Buddy: none / survivor / dog. Friendly fire: off / slapstick. |

## Modes

- **Classic:** the game as it is now.
- **Mutation run:** at kill milestones the game pauses and you pick 1 of 3 wild upgrades. No numbered rounds (round mode was a "no").
- **Sandbag defense:** hold a spot; short breaks between waves to buy fences and turrets.
- **One-type madness:** the whole mission is one kind of creature.

Later, same board: Defend the diner, Ice cream convoy, Bounty night, Road trip ("maybe" picks).

## Rules in more detail

- **Chopper (Last Chopper Out):** after a while you can call it, survive the rush, climb in, get a cash bonus.
- **Just a bat (From Nothing):** no free weapon crates; a supply van near the landing spot sells guns for money made in the run.
- **Wonder guns** (ray gun, bubble blaster, fish slapper): rarely found in a golden crate. (Claw machine was a "no".)

## Always on, nothing to set

Gun mastery, map medals, pet evolution, the new zombies (three kids in a coat, mole man).

## Build order

1. **Done.** Prove that a mission can end while the player is alive. The game has no function for it that we know of; the mission only ends by death.
2. PLAY board, chopper, power-ups. **Built** (2026-12-30): [docs/packs/play.md](../packs/play.md).
3. Just a bat, sodas, ultimate moves, ammo flavors. **Built** (2026-12-30): [docs/packs/play.md](../packs/play.md).
4. Mutation run. **Built** (2026-12-30): [docs/packs/play.md](../packs/play.md).
5. Sandbag defense, One-type madness. **Built** (2026-12-30): [docs/packs/play.md](../packs/play.md).
6. Buddy and dog, wonder guns, progression. **Built** (2026-12-30): [docs/packs/play.md](../packs/play.md).
7. Online reviving, four on the couch (needs tests in the game first).
