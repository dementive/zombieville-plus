-- What the library does when this player is a guest in somebody else's game (co-op). A guest's machine has no game mode, so that is what we pretend.
local bus, town, seen, real
step(function()
  zc_load() bus = zcore.bus seen = {}
  for _, e in ipairs({"level", "ready", "town", "mission", "mission_end", "difficulty"}) do bus.on(e, function() seen[e] = (seen[e] or 0) + 1 end) end
end) wait(1)
step(function()
  check(bus.host() and not bus.guest, "we are the host first")
  real = UEHelpers.GetGameModeBase
  UEHelpers.GetGameModeBase = function() return CreateInvalidObject() end
end) wait(1.5)
step(function()
  check(bus.guest and not bus.host(), "a guest is noticed")
  check(seen.ready and seen.town, "ready and town still come", seen)
  check(not seen.mission and not seen.mission_end and not seen.difficulty, "no mission events", seen)
  local n = 0 for k in pairs(bus.errors) do n = n + 1 note("error" .. n, k) end
  check(n == 0, "no errors as a guest")
end)
local m
step(function() m = require("zcore.settings").open() check(m and zcore.ui.open_menu, "the settings open for a guest too") check(not StaticFindObject("/Script/Engine.Default__GameplayStatics"):IsGamePaused(player()), "a guest never stops the time") end) wait(.5) step(function() m.close() end) wait(.8)
step(function() UEHelpers.GetGameModeBase = real end) wait(1.5)
step(function()
  check(bus.host() and not bus.guest, "and back to being the host")
  local n = 0 for k in pairs(bus.errors) do n = n + 1 note("late" .. n, k) end
  check(n == 0, "still no errors")
end)
