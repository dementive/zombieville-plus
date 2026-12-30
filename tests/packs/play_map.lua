-- Pack play on one of the mod's own maps: the ring is somewhere you can walk, the chopper takes you home, and the town is the town again.
--   python tools/ztest.py run tests/packs/play_map.lua --mode null --start town --timeout 300
local P, C
local function stand(at) player():K2_SetActorLocation({X = at.X, Y = at.Y, Z = (at.Z or 0) + 90}, false, {}, true) end

step(function()
  zc_load({"frost", "play"})
  P = zcore.packs.loaded.play.api C = P.chopper
  C.minutes, C.hold = .1, 8
  P.powers.chance, P.powers.soda_chance, P.powers.flavor_chance = 0, 0, 0
  zc_guns(false) god(true)
end)
wait_for(function() return town_ready() end, 60, "town")
wait(3)
step(function()
  zcore.maps.choose("frost")
  local c = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation() stand({X = c.X, Y = c.Y, Z = 0})
end)
wait_for(function() return mission_ready() end, 60, "mission")
step(function() god(true) zc_quiet(true) zombies.natural = false end)
wait_for(function() return zcore.maps.here() == "frost" end, 60, "on the snow map")
wait_for(function() return C.state() and C.state().phase == "ready" end, 40, "the ring")
step(function()
  note("ring height", C.state().at.Z)
  check(zcore.missions.inside(C.state().at.X, C.state().at.Y), "the ring is inside the map's walls")
  stand(C.state().at)
end)
wait_for(function() return C.state() and C.state().phase == "boarding" end, 30, "the chopper")
wait_for(function()
  if C.state() and C.state().phase == "boarding" then
    for _, z in ipairs(zcore.missions.living()) do zcore.zombies.kill(z, "normal") end
    stand(C.state().at)
  end
  return C.state() and C.state().phase == "leaving"
end, 8, "boarding")
wait_for(function() return C.state() == nil end, 30, "home")
wait(5)
step(function()
  local p = player()
  equal(UEHelpers.GetGameModeBase().CurrentGamePhase, 0, "the mission is over")
  check(not p.IsDead and p:GetDistanceTo(FindFirstOf("BP_MissionStartCircle_C")) < 4000, "alive in town")
  check(zcore.maps.here() == "old", "and the map is put away", zcore.maps.here())
  check(#bus.errors == 0, "no errors", bus.errors[1])
end)
