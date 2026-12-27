-- The helicopter leaves right after a map was picked: the map is finished in one go and we land on it. When it cannot be finished in time the
-- flight goes to the old map and says so (tests/core/flight_late.lua). Run with --mode null --start town
-- The beach, because it is light (109 parts), and nothing is built ahead, so finishing in one go has to do all of it. A heavy map on a busy
-- computer can miss the limit of 8 s: frost took 8.0 to 11.4 s of work here on December 27 and then went to the old map, as it should.
-- (The camera flight at the start of a mission has its own test: opening_flight.lua.)
local maps, ui, t0
local function fly() local c = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation() player():K2_SetActorLocation({X = c.X, Y = c.Y, Z = 62}, false, {}, true) end
local function phase() local g = UEHelpers.GetGameModeBase() return g:IsValid() and g.CurrentGamePhase end
step(function() zc_load({"beach"}) maps, ui = zcore.maps, zcore.ui end) wait(2)
step(function() maps.choose("beach") maps.hurry = function() return 0 end if LATE then maps.live.finish_now = function() return false end end t0 = os.clock() fly() end)
wait_for(function() return phase() == 1 end, 40, "mission begins")
step(function() note("flight after", string.format("%.1f s, map ready %s", os.clock() - t0, maps.live.ready)) end) wait(6)
step(function()
  local l = player():K2_GetActorLocation() note("landed", {l.X, l.Y, l.Z})
  check(not player().IsDead and l.Z > 0, "alive and on the ground", l.Z)
  if LATE then
    check(l.X < 40000, "too late: this flight goes to the old map", l.X)
    check(ui.last_toast and ui.last_toast.title.text:find("Bad weather", 1, true), "and the player is told", ui.last_toast and ui.last_toast.title.text)
    equal(zcore.coop.heard(), 0, "and so are the guests")
  else check(maps.live.ready and maps.live.frames > 0, "the map was finished in one go", maps.live.frames .. " frames before") check(l.X > 40000, "a quick start still lands on the new map", l.X) end
  equal(#zcore.bus.errors, 0, "no errors")
end)
