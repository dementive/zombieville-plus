-- juice on a new map: fights, picture and streaks work there, its light and air stay its own.
--   python tools/ztest.py run tests/packs/juice_maps.lua --mode null --start mission --timeout 170     (hidden: also pictures)
local J, M, null = nil, nil, T.mode == "null"
local function errs() local e = {} for k, v in pairs(bus.errors) do e[#e+1] = k .. " x" .. v end return table.concat(e, " | ") end
local function sun() return FindFirstOf("DirectionalLight").LightComponent.Intensity end
local light
step(function()
  local r = zc_load({"juice", "carnival"}) check(r.loaded.juice and r.loaded.carnival, "both packs load", tostring(r.failed.juice) .. tostring(r.failed.carnival))
  M = zcore.maps J = r.loaded.juice.api J.set.weather = "snow" zc_quiet(true) zc_guns(false) god(true)
end)
wait(4)
step(function() equal(J.where(), "old", "first the old map") equal(J.weather.now, "snow", "it snows") M.build("carnevil") end)
wait_for(function() return M.live and M.live.ready end, 60, "the map is built")
step(function() M.enter(2) end) wait(6)
step(function() equal(J.where(), "carnevil", "now on the new map") equal(J.weather.now, nil, "no weather of ours there") light = sun() note("light", light) note("life", J.life.count()) note("pieces", fx.count()) end)
if not null then shot("carnevil_with_juice") end
step(function() local g = zc_ahead(330) J.fight.booms = 0 J.fight.boom({X = g.X, Y = g.Y, Z = g.Z - 48}, 1, "boom") zombies.define("juice_t", {base = "Basic", chance = 0}) for i = 1, 5 do local z = zombies.spawn("juice_t", zc_ahead(200 + i * 50, i * 60 - 180), {level = 1}) bus.after(2 + i * .2, function() if z and z.z:IsValid() then zombies.kill(z, "axe") end end) end end)
wait(2)
if null then wait(3) else clip("carnevil_fight", 3) end
step(function() check(J.fight.booms == 1, "explosions work", J.fight.booms) equal(sun(), light, "the map's light is untouched") equal(errs(), "", "no errors") end)
