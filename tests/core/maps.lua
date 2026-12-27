-- The whole life of a map: choose it on the board in town, fly there, fight, open a crate, die, come home, choose the old town again.
-- Run with --mode hidden --start town. Null mode has no keyboard: there the board is opened and picked directly, and the two key checks are left out.
local maps
local function where() return player():K2_GetActorLocation().X end
local function put(x, y, z) player():K2_SetActorLocation({X = x, Y = y, Z = z or 62}, false, {}, true) end
step(function() zc_load({"carnival"}) maps = zcore.maps end)
wait_for(function() return zcore.stands.defs.maps.actor and zcore.bus.in_town end, 10, "the map board stands in town") wait(1.5) shot("board")
step(function() put(6640, -7750) end) wait(1) shot("prompt") step(function() check(zcore.stands.near and zcore.stands.near.id == "maps", "the E sign shows when close") end)
press("E", .15) wait(1) shot("menu") step(function() if T.mode ~= "null" then check(zcore.ui.open_menu, "E opens the board") end note("chosen0", tostring(maps.chosen)) end)
step(function() if not zcore.ui.open_menu then maps.open_board() end end)
press("Down", .1) wait(.4) shot("menu2") press("Enter", .1) wait(.5)
step(function()
  if T.mode == "null" then local m = zcore.ui.open_menu for i, e in ipairs(m.items) do if e.id == "carnevil" then m.at = i end end m.pick() check(maps.chosen == "carnevil", "picked on the board", tostring(maps.chosen))
  else check(maps.chosen == "carnevil", "picked with the keyboard", tostring(maps.chosen)) end
  if maps.chosen ~= "carnevil" then maps.choose("carnevil") end end)
wait_for(function() return maps.live and maps.live.ready end, 40, "map built") shot("picked")
step(deploy) wait_for(mission_ready, 40, "mission started")
step(function() check(where() > 40000, "landed at the carnival", where()) check(maps.on_map, "its own light is on") god(true) zc_guns(false) end) shot("landed") wait(9)
step(function() local n = 0 for _, z in ipairs(FindAllOf("ZombieCharacter")) do if z.ZombieState == 1 or z.ZombieState == 2 then n = n + 1 end end check(n > 0, "zombies come", n)
  local c = UEHelpers.GetGameModeBase().CrateArray[1] local s, l = c.TriggerSphere:K2_GetComponentLocation(), c:K2_GetActorLocation() put(l.X + (s.X - l.X) * 6, l.Y + (s.Y - l.Y) * 6, l.Z + 60)
  walk = LoopInGameThreadAfterFrames(1, function() local a = player():K2_GetActorLocation() player():AddMovementInput({X = l.X - a.X, Y = l.Y - a.Y, Z = 0}, 1, true) end) crate = c end)
wait_for(function() return crate.IsEmpty end, 8, "a crate opens") shot("crate") step(function() CancelDelayedAction(walk) end)
step(function() run_about(true, 8, 1) end) wait(12) step(function() run_about(false) local p = player():K2_GetActorLocation() check(p.Z > 0 and p.Z < 200, "nobody falls off the map", p.Z) end)
step(function() god(false) player().CurrentHealth = 1 end) wait_for(function() return player().IsDead end, 40, "died")
wait_for(function() return zcore.bus.in_town and town_ready() end, 40, "home again") wait(1)
step(function() check(where() < 20000, "in the real town", where()) check(not maps.on_map, "normal light again") maps.choose(nil) check(not maps.live, "the map is gone") end) shot("home")
step(deploy) wait_for(mission_ready, 40, "second mission") step(function() check(where() < 20000, "the old map works as before", where()) end) shot("old_map")
