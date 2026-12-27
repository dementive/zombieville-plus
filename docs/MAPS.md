# Building a map

## Level design (READ THIS FIRST; it beats everything else in this file)
Two verdicts of the player, both right:
1. On the first five maps: "they feel like props are just nonsensically scattered around the map in a thoughtless way". (One ground texture, things dropped on it.)
2. On the first redesign, a grid of streets and yards: "you took it too far now it feels WAY too much like the original map honestly and has an
   extremely boring and vanilla like layout!" (Tidy, square, and could be anywhere.)
So: a place with a STRONG SHAPE OF ITS OWN, in which everything has a reason. The sketches in docs/plans/*.svg (+ .png) are the agreed shapes.

### Rules
- ONE BIG IDEA gives the map its shape, and the idea is about how you fight there: a wheel around a turning disc, a lake of breaking ice, a skull, a bite
  out of the coast, a crash scar. Somebody who sees the plan for one second must know which map it is. If it could be a town, start again.
- NO STREET GRID. No blocks, no rows of yards, no sidewalks along everything, no rectangle inside a rectangle. Curves, rings, spokes, bays, cracks, diagonals.
  Roads only where the sketch has one. The game's own street tiles and houses: only as wreckage or far away.
- THE GROUND DRAWS THE SHAPE. You must recognise the idea with every prop switched off: strong, different grounds with clear edges (zcore/layout.lua).
- UNEVEN ON PURPOSE. Big next to small, open next to tight, calm next to crowded. One huge landmark, not eight middling ones. Areas differ in ground, light,
  width and danger, so that you can say "meet me at the ...".
- EVERYTHING BELONGS. In the original only 5% of the small things stand alone. Things follow the big idea: junk circles the saucer, graves follow the wrinkles,
  parasols follow the curve of the bay, trees lie the way the avalanche threw them. Every single thing answers "why is it here?".
  No random placement of anything with a height, no even sprinkling, no prop to fill a hole. Empty is allowed where you fight.
- THE SHAPE PLAYS. Each area changes the fight (slippery, narrow, turning, flooding, glowing); there is a safe slow way and a fast dangerous one; the map
  changes while you play (tide, cracking ice, turning disc, orbiting junk, train). At least two ways out of every area; no pockets where zombies hang.
- THE FIRST SECONDS SHOW THE IDEA: the arrival spot looks at the landmark, and the camera may start high and glide down so that the shape is seen once.
- In the normal camera you see only 5 x 3 tiles: every such view needs a piece of the big shape (a curve, an edge, the landmark), never just ground.

### Tools
`zcore/layout.lua` (read its header): surfaces of any shape with edges, `layout.curve / arc / blob`, `barriers` along any line, `along` and `set/put` for things that
follow a line or belong together, `check`. `sh tools/bl.sh pavingart` paints grounds; import it for your own. `tests/demos/layout_demo.lua` and `tests/demos/layout_skull.lua` are
examples of the TECHNIQUE only (the first one is a town square: do not copy its look).
`python tools/mapview.py <id>` photographs the plan and five places and prints complaints -> reports/plans/<id>.png. Zero complaints does not mean good: compare the
plan picture with the sketch, and ask whether you would want to run around in it.

### Two steps, with a stop in between
A. THE BLOCKOUT: the shape in the ground, areas, borders, landmarks and special features in their places. Measures from the sketch, better ideas welcome as long as the
   big shape stays. Run about in it with zombies: is it fun, does anybody get stuck? Then mapview, hand it in and stop. The player sees it before you go on.
B. THE DRESSING, after the OK: groups and details that belong to the idea. Then stop. If in doubt, take something away.

## What makes a map good
- A PLACE WITH A JOKE AND A MOOD: you know where you are within two seconds. Own light, fog and ground colour (`look`), own landmark buildings.
- Compact: 13 x 13 to 18 x 18 tiles is plenty (1 tile = 500 units = 5 m; the screen shows about 5 x 3 tiles). From every spot you see a street edge and a landmark.
- Room to run in circles: the player kites 10 to 15 zombies. Streets and squares at least 1.5 tiles wide, loops instead of dead ends.
- Things to use: explosive barrels in the way of crowds, crates in risky corners, narrow spots, something that MOVES or happens
  (rides, a train that runs over zombies, geysers, lightning, a cannon). At least one such special feature that changes how you fight.
- Roofs and tall things hide the player from the high camera: keep buildings at the top or the sides, low things in the middle.

## Facts
- Top of the drawing = up on the screen (with turn = 0). Buildings face +X in their file; yaw 180 turns the front towards the camera.
- `solid()` boxes in a building are the only thing that stops anyone. Fences of ours block nobody unless the model has solids.
- Zombies slide along walls but do not find their way around a deep U: avoid pockets where they get stuck.
- Crates open from the front (+Y side of the crate at yaw 0). Give 6 to 12. Give 3 to 5 arrival spots with free ground around them.
- Zombies climb out everywhere on the ground near the player, also in places you cannot reach: make those tiles `x`, `X` or space.
- `maps.build("id")`, wait for `maps.live.ready`, `maps.enter(1)` for tests; `run_about(true, 9, 1)` makes the test player run.
- Per-frame events of your own: `bus.on("map_enter"/"map_leave", fn)`, `maps.here() == "your id"`, `bus.on("tick", ...)`.
  Your own moving things must stop and vanish on map_leave and on `bus.on("stop")`.
- Zombie types only for your map: `maps = {"your_id"}` in zombies.define.
- Check: walls hold, no zombies stuck after 60 s of running about, crates reachable, `python tools/perf.py <id> --packs <pack>` above 100 fps.

## New: other colours for the game's parts, and fences that work (tests/core/parts.lua, looked at in the game)
- `{"House1A", c, r, yaw, paint = {ShingleColor = {.75, .8, .88}, SidingColor = {.2, .28, .36}}}` repaints one part. Houses, FenceA/B, garden paths
  and the police station: `ShingleColor` (roof) `SidingColor` `WoodSidingColor` `BrickColor` `DoorColor` `TrimColor`. Set both siding colours to be
  sure. `light = {.25, 1, .2}` colours a house's lamp and lit windows (green = haunted), `light = false` switches them off.
  `Slide`, `GraveyardFence`, `ShoppingCart`: `Param` (one colour). Shop signs: `Color1..4`, `Emissive1..4` (the neon). Colours are 0..1, muted:
  the game's own lie between .05 and .4. Example: snowy roof {.75, .8, .88}; haunted: roof {.12, .05, .16}, siding {.16, .2, .13}, green light.
- Parts with a plain picture (Hydrant, Bench, Grave1.., StatueStand, TirePile, Trashcan ...): `paint = {MainColor = pack.art("map/snowy_bench.png")}` = a new skin.
- FENCES now carry the game's tags by themselves. `PrivacyFence`: stops bullets AND bites. `GraveyardFence`, `ChainlinkFence`: bullets and bites go
  through, bodies do not. Fences of your OWN model: add `tag = "Fence"` (no bites through it) or `tag = "LightFence"` (bites through the bars) to the
  `fences` entry or the prop, and give the model a solid(). Without a tag a zombie standing at it lunges at the player THROUGH it.
  `solid()` boxes of ours stop bullets, so a low fence you should be able to shoot over needs its box lower than about 50 units, or none.
- `GraveyardFence` in `fences` is laid correctly now (2 m pieces with a post at both ends).

## The game's own parts (name, size in units: along X, along Y, height)
In the pictures up = +X and right = +Y, every part turned by yaw 180.

**reference/parts/large1.png** (left to right, top row first)

- row 1: `CityHall` 1410x887x667, `Facade3` 834x423x554, `FireHouse` 1236x818x558, `PoliceStation` 1321x655x506, `Pool` 1000x545x170, `Pool_Water` 823x591x0
- row 2: `Road_Curved` 1000x1000x1, `Sidewalk_Curved` 1501x1500x16, `StatuePark` 958x875x46, `StripMall_Roof` 1363x1349x0, `StripMall_RoofTrim` 17x1410x736, `library` 1115x887x667

**reference/parts/medium1.png** (left to right, top row first)

- row 1: `Car_Compact` 179x270x155, `Car_Compact1` 179x270x155, `Car_Compact2` 179x270x155, `Car_Compact3` 179x270x155, `Car_Jeep` 203x344x178, `Car_Jeep1` 203x344x178, `Car_Jeep2` 203x344x178
- row 2: `Car_Jeep3` 203x344x178, `Car_Jeep4` 203x344x178, `Car_SUV` 226x375x175, `Car_SUV1` 226x375x175, `Car_SUV2` 226x375x175, `Car_SUV3` 226x375x175, `Car_Sport` 200x364x151
- row 3: `Car_Sport1` 200x364x151, `Car_Sport2` 200x364x151, `Car_Sport3` 200x364x151, `Car_Truck` 214x368x172, `Car_Truck1` 214x368x172, `Car_Truck2` 214x368x172, `Car_Truck3` 214x368x172
- row 4: `Car_Van` 215x333x176, `Car_Van1` 215x333x176, `Car_Van2` 215x333x176, `Car_Van3` 215x333x176, `CityHallText_Long` 360x3x39, `Facade1` 622x408x554, `Facade2` 622x415x466

**reference/parts/medium2.png** (left to right, top row first)

- row 1: `Facade4` 622x415x466, `Facade5` 620x565x722, `Facade6` 620x565x722, `House1A` 527x481x403, `House1B` 527x481x403, `House1C` 527x481x403, `House1D` 527x481x403
- row 2: `House1E` 527x481x403, `House1F` 527x481x403, `House1G` 527x481x403, `House1H` 527x481x403, `House2A` 607x494x474, `House2B` 607x494x474, `House2C` 607x494x474
- row 3: `House2D` 607x494x474, `House2E` 607x494x474, `House2F` 607x494x474, `House2G` 607x494x474, `House2H` 607x494x474, `House3A` 675x574x556, `House3B` 675x574x556
- row 4: `House3C` 675x574x556, `House3D` 675x574x556, `House3E` 675x574x556, `House3G` 675x574x556, `House3H` 675x574x556, `ParkingLot_CornerA` 501x501x15, `ParkingLot_CornerToGrass` 501x500x15

**reference/parts/medium3.png** (left to right, top row first)

- row 1: `ParkingLot_CornerToGrassB` 500x500x14, `ParkingLot_CornerToGrassC` 501x500x15, `ParkingLot_EdgeToGrass` 500x500x14, `ParkingLot_Entrance` 501x500x14, `ParkingLot_Side` 501x500x15, `Paver5` 89x278x10, `PoliceStation_Text` 316x13x65
- row 2: `Sidewalk1` 500x501x15, `SidewalkCorner_Concave` 500x500x15, `SidewalkCorner_Convex` 501x501x15, `Stall` 469x264x367, `Stall1` 469x264x367, `Stall2` 469x264x367, `StripMall_Sidewalk` 300x300x1
- row 3: `StripMall_SidewalkCurb` 300x18x17, `crosswalk` 495x145x0, `grasstile` 500x500x0, `roadtile` 500x500x0, `stopline` 491x37x0

**reference/parts/small1.png** (left to right, top row first)

- row 1: `Barricade1` 163x102x128, `Barricade2` 163x102x128, `Barricade3` 67x69x72, `Bench` 169x74x87, `Bin_Recycle` 75x83x91, `Bin_Trash` 75x83x91, `Book` 35x47x16, `BurningTrashcan` 68x68x65, `ChainlinkFence` 54x213x236, `ChainlinkFence_End` 54x20x236
- row 2: `Clipboard` 38x53x5, `Crate` 91x91x91, `ExplosiveBarrel` 64x64x81, `FenceA` 151x16x84, `FenceB` 16x151x84, `Flamingo` 58x20x67, `Grave1` 81x40x102, `Grave2` 134x28x87, `Grave3` 58x19x82, `Grave4` 74x52x164
- row 3: `Grave5` 107x48x152, `Grave6` 61x28x27, `GraveyardFence` 43x43x145, `GraveyardFence_Post` 43x43x145, `Grill` 81x72x76, `Grill_STATIC` 81x72x76, `Hedge` 191x76x76, `Hydrant` 70x60x106, `LawnGnome` 39x33x84, `Mailbox` 31x43x100
- row 4: `MallSpotlight` 33x54x42, `MallTrashcan` 76x76x79, `MallTree` 146x158x197, `MallTree_NoPot` 146x158x197, `Mower` 95x152x90, `Paver` 89x50x10, `Paver2` 89x107x10, `Paver3` 89x164x10, `Paver4` 89x221x10, `PlaygroundBoard` 239x16x16
- row 5: `PrivacyFence` 197x16x181, `PublicMailbox` 55x50x85, `RoadFlare` 28x8x8, `ShoppingCart` 57x84x94, `Shrub2` 117x129x112, `Sign_Ameriguns` 128x6x19, `Sign_BeanStop` 200x5x37, `Sign_BoozeHound` 163x4x30, `Sign_CorpoZone` 93x6x39, `Sign_DeathByFitness` 173x6x24

**reference/parts/small2.png** (left to right, top row first)

- row 1: `Sign_Formerly21` 117x3x21, `Sign_FoulCravin` 121x5x61, `Sign_Fruitus` 186x15x53, `Sign_Glamptons` 142x4x40, `Sign_Gluten` 73x4x16, `Sign_Gorge` 115x8x27, `Sign_HotMess` 88x6x23, `Sign_IntrusiveThoughts` 132x3x19, `Sign_Laundry` 143x3x22, `Sign_MattressHell` 175x3x14
- row 2: `Sign_Meatsweats` 107x2x13, `Sign_Mootown` 142x5x23, `Sign_PhoneZilla` 138x5x23, `Sign_Pianos2` 116x1x10, `Sign_Pizza` 101x4x39, `Sign_Pops` 105x4x16, `Sign_PrepareToDine` 174x2x23, `Sign_Rent4Ever` 168x4x20, `Sign_RusticOnion` 104x4x27, `Sign_SaladDays` 144x5x28
- row 3: `Sign_Sandos` 196x4x17, `Sign_Trash` 103x7x39, `Sign_gosh` 84x7x33, `Sign_mumu` 77x4x15, `Slide` 75x219x128, `Soccerball` 44x43x45, `Soccerball_STATIC` 44x43x45, `StatueStand` 108x108x76, `StopSign` 76x12x179, `StreetLight` 32x129x295
- row 4: `StreetLightFancy` 37x37x239, `StreetLightParkingLot` 32x226x295, `StripMall_SidewalkCurbCorner` 18x18x18, `StripMall_StuccoFill` 200x0x400, `TirePile` 126x173x113, `TrafficCone` 50x50x63, `TrafficSignalLarge` 204x34x334, `TrafficSignalSmall` 32x34x246, `Trashcan` 68x68x65, `Tree` 253x246x307
- row 5: `library_text` 238x3x39, `manhole` 87x87x4, `stormdrain` 60x70x16
