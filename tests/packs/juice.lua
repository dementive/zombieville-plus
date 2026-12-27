-- juice: hits, deaths, explosions, coins, streaks, weather, small life, picture. Checks everything, and films the best of it.
-- Run with --mode hidden --start mission --quality real --timeout 170   (null mode works too: logic only, no weapon events there)
local J, Z, c0
local GS = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local null = T.mode == "null"
local function film(name, s) clip(name, s) if null then wait(s) end end -- without graphics a clip takes no time
local function errors() local l = {} for k, v in pairs(zcore.bus.errors) do l[#l+1] = k .. " x" .. v end return table.concat(l, " | ") end
local function sun() return FindFirstOf("DirectionalLight").LightComponent.Intensity end
local function crew(n, d, o) Z = {} for i = 1, n do Z[i] = zcore.zombies.spawn("juice_t", zc_ahead(d or 420, (i - (n + 1) / 2) * 190), o or {level = 1}) end end

step(function()
  local r = zc_load({"juice"})
  check(r.loaded.juice, "the pack loads", r.failed.juice)
  J = r.loaded.juice.api
  J.set.weather, J.set.life, J.set.picture = "off", false, 0 -- the game as it was, for the first picture
  zcore.zombies.define("juice_t", {base = "Basic", chance = 0, speed = .12})
  zcore.zombies.define("juice_boss", {base = "Slow", chance = 0, speed = .3, boss = true, health = 3, scale = 1.4})
  zc_quiet(true) god(true) zc_guns(false) hud(false)
  c0 = sun()
end)
wait(4)
shot("before_moods")
step(function() J.set.life, J.set.picture = true, 1 end)

-- weather: every mood, and all the way back
for _, m in ipairs({"storm", "moon", "fog", "dusk", "dawn", "snow", "autumn", "blood"}) do
  step(function() J.set.weather = m end)
  wait(2.4)
  step(function() J.picture.snap = true end) wait(.3)
  step(function() equal(J.weather.now, m, "weather " .. m) end)
  shot("mood_" .. m)
end
step(function() check(J.weather.ground_ready, "the ground tiles are ready") local _, n = J.weather.kinds() note("tiles", n) check(n > 500, "many ground tiles", n) note("life", J.life.count()) end)
step(function() J.set.weather = "off" end) wait(.5)
step(function() equal(J.weather.now, nil, "weather off again") check(math.abs(sun() - c0) < .01, "the game's own light is back", sun() .. " / " .. c0) end)
step(function() J.set.weather = "storm" end) wait(.6)
step(function() bus.after(.4, function() J.weather.strike() end) end)
film("lightning", 1.6)

-- the fight
step(function() J.set.weather = "moon" J.set.streaks = false crew(4) end) wait(2.4)
step(function() local k = J.fight.kills for i, s in ipairs({"normal", "explode", "freeze", "burn"}) do bus.after(i * .4, function() zcore.zombies.kill(Z[i], s) end) end bus.after(2, function() equal(J.fight.kills - k, 4, "four deaths seen") end) end)
film("deaths", 2.2)
step(function()                                           -- a real rocket: the game itself says where it goes off
  player():SR_SpawnWeaponBP(18, 0, 3, 50, 50, 0) crew(3, 520) J.fight.booms = 0
end) wait(2.2)
step(function() local p, a, b = player(), zc_ahead(60), zc_ahead(520) p:SR_LaunchProjectile(a, b, .5, 0) end)
film("rocket", 1.8)
step(function() note("rocket", J.fight.last_blast or "none") if not null then check(J.fight.booms >= 1, "the rocket made an explosion", J.fight.booms) end end)
step(function() player():SR_SpawnWeaponBP(11, 0, 3, 50, 50, 0) Z = {zcore.zombies.spawn("juice_t", zc_ahead(110), {level = 1, health = 4})} J.fight.hits = 0 end) wait(2.2)
step(function() for i = 0, 2 do bus.after(.1 + i * .5, function() if Z[1].z.ZombieState == 2 then zc_shoot(0, Z[1].z) end end) end end)
film("sledge", 1.6)
step(function() zc_guns(false) if not null then check(J.fight.hits > 0, "hits of the hammer seen", J.fight.hits) end end)

-- a boss: time stops and comes back
step(function() Z = {zcore.zombies.spawn("juice_boss", zc_ahead(360), {level = 1})} J.fight.stops = 0 end) wait(2.6)
step(function() zcore.zombies.kill(Z[1], "explode") end)
film("boss_down", 2.4)
step(function() check(J.fight.stops == 1, "time stopped once", J.fight.stops) check(math.abs(GS:GetGlobalTimeDilation(player()) - 1) < .001, "time runs normally again", GS:GetGlobalTimeDilation(player())) end)

-- coins, sprint
step(function() local p = zc_ahead(200) J.fight.coins(p, p.Z - 48, 12, true) end) wait(.35) shot("coins") wait(.6)

-- streaks: counted from real kills, then the shows
step(function() J.set.streaks = true J.streaks.count = 0 J.streaks.last = nil crew(5, 420) end) wait(2.4)
step(function() for i = 1, 5 do bus.after(i * .2, function() zcore.zombies.kill(Z[i], "normal") end) end end)
film("streak5", 2)
step(function() equal(J.streaks.last, "stars", "five kills in a row") end)
for _, n in ipairs({25, 50, 100}) do
  step(function() J.streaks.show(n) end)
  film("streak" .. n, 3.4) wait(n >= 50 and 3.2 or 1)
end
step(function() local c = fx.count() note("pieces", c) check(c.live <= fx.MAX, "never too many pieces", c.live) end)

-- the options: everything off really is off
step(function()
  for k, v in pairs(J.set) do if v == true then J.set[k] = false end end
  J.set.weather, J.set.picture, J.set.particles, J.set.shake = "off", 0, 0, 0
  crew(2)
end) wait(2.4)
step(function() fx.clear() for i = 1, 2 do zcore.zombies.kill(Z[i], "explode") end end) wait(.4)
step(function() local c = fx.count() check(c.live == 0 and c.marks == 0, "all switched off: nothing flies", c.live .. " " .. c.marks) equal(errors(), "", "no errors") end)
shot("all_off")
step(function() zcore.stop() end) wait(.5)
step(function() check(math.abs(sun() - c0) < .01, "stopping puts the light back", sun()) equal(GS:GetGlobalTimeDilation(player()), 1.0, "and the time") equal(errors(), "", "no errors while stopping") end)
