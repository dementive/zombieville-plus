-- juice, the whole way: town, helicopter, mission with a new weather, death, town again.
-- Run with --mode null --start town --timeout 170   (or hidden, for pictures of the forecast)
local J, c0, seen
local function sun() return FindFirstOf("DirectionalLight").LightComponent.Intensity end
local log = {}
local function L(s) log[#log+1] = string.format("%.1f %s", bus.now, s) end
step(function()
  local r = zc_load({"juice"})
  check(r.loaded.juice, "the pack loads", r.failed.juice)
  J = r.loaded.juice.api
  c0 = sun()
  local phase, dead, mood
  bus.on("frame", function()
    local g, p = UEHelpers.GetGameModeBase(), player()
    if g.CurrentGamePhase ~= phase then phase = g.CurrentGamePhase L("phase " .. phase) end
    if p.IsDead ~= dead then dead = p.IsDead L("dead " .. tostring(dead)) end
    if J.weather.now ~= mood then mood = J.weather.now L("weather " .. tostring(mood)) end
  end)
  for _, e in ipairs({"town", "mission", "mission_end", "player_died"}) do bus.on(e, function() L("event " .. e) end) end
end)
wait_for(function() return J.weather.ground_ready end, 40, "the ground gets ready in town")
wait(3)
step(function() equal(J.weather.now, nil, "no weather in town") note("warm", fx.count().made) deploy() end)
wait_for(function() return J.weather.now ~= nil end, 40, "weather when the mission begins")
step(function() L("weather is on, screen? spawning " .. tostring(UEHelpers.GetGameModeBase().SpawningEnabled)) seen = J.weather.now god(true) end)
wait_for(mission_ready, 40, "mission")
wait(2.6)
shot("forecast")
step(function() check(J.weather.MOODS[seen], "a mood was chosen", seen) equal(J.where(), "old", "on the old map") end)
wait(3)
step(function() god(false) player().CurrentHealth = 1 player():K2_GetActorLocation() local z = zcore.zombies.near(player():K2_GetActorLocation(), 1e6) note("zombies", #z) end)
wait_for(function() if not player().IsDead then player().CurrentHealth = math.min(player().CurrentHealth, 1) end return player().IsDead end, 45, "death")
wait_for(function() return bus.in_town end, 40, "back in town")
wait(1)
step(function() equal(J.weather.now, nil, "no weather in town again") check(math.abs(sun() - c0) < .01, "light of the town is back", sun()) for i, s in ipairs(log) do note(string.format("t%02d", i), s) end
  local l = {} for k, v in pairs(bus.errors) do l[#l+1] = k .. " x" .. v end equal(table.concat(l, " | "), "", "no errors") end)
