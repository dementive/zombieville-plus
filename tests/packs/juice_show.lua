-- juice, for showing: the same fight without and with it, all moods in one film. Run with --mode hidden --start mission --quality real --timeout 170
local J
local function all(on) for k, v in pairs(J.set) do if type(v) == "boolean" then J.set[k] = on end end J.set.particles, J.set.picture, J.set.shake = on and 1 or 0, on and 1 or 0, on and 1 or 0 end
step(function() local r = zc_load({"juice"}) check(r.loaded.juice, "loads", r.failed.juice) J = r.loaded.juice.api all(false) J.set.weather = "off" god(true) hud(false) end)
wait(5)
-- the same staged fight each time: the same start, the same zombies, the same weapons, a shot at the nearest zombie every .28 s
local home, shooting
local function brawl(name, mood)
  step(function()
    run_about(false) zc_quiet(true)
    home = home or player():K2_GetActorLocation()
    player():K2_SetActorLocation({X = home.X + 1500, Y = home.Y + 1500, Z = home.Z}, false, {}, false) -- the old guns are dropped somewhere else
    J.set.weather = mood J.picture.snap = true
    for i, e in ipairs({14, 5}) do player():SR_SpawnWeaponBP(e, i - 1, 3, 90, 90, 0) end
  end)
  wait(1.2)
  step(function() player():K2_SetActorLocation(home, false, {}, false) J.picture.snap = true end)
  wait(2)
  step(function()
    for i = 0, 17 do
      local a = i / 18 * 2 * math.pi
      bus.after(i * .3, function() local q = {X = home.X + math.cos(a * 5) * 560, Y = home.Y + math.sin(a * 5) * 560, Z = home.Z} zcore.zombies.spawn("juice_show", q, {level = 1, health = i % 6 == 5 and 6 or 1}) end)
    end
    local n = 0
    shooting = bus.every(.28, function()
      local p, best, d = player():K2_GetActorLocation(), nil, 1e12
      for _, r in ipairs(zcore.zombies.live) do if r.z:IsValid() and r.z.ZombieState == 2 then local q = r.z:K2_GetActorLocation() local k = (q.X - p.X) ^ 2 + (q.Y - p.Y) ^ 2 if k < d then best, d = r.z, k end end end
      n = n + 1
      if best and d < 700 * 700 then zc_shoot(d < 170 * 170 and 1 or 0, best) end
      if n == 12 or n == 22 then local z = best and best:K2_GetActorLocation() if z then for _, e in ipairs(zcore.zombies.near(z, 280)) do zcore.zombies.kill(e.rec or e.z, "explode", {X = 0, Y = 0, Z = 400}) end if J.set.explosions then J.fight.boom({X = z.X, Y = z.Y, Z = z.Z - 40}, 1, "boom") end end end
    end)
  end)
  wait(.7)
  clip(name, 8)
  step(function() shooting.off() zc_guns(false) end)
  wait(1)
end
step(function() zcore.zombies.define("juice_show", {base = "Basic", chance = 0, health = 1}) end)
brawl("fight_before", "off")
step(function() all(true) end) wait(.5)
brawl("fight_after_storm", "storm")
brawl("fight_after_moon", "moon")
brawl("fight_after_snow", "snow")
step(function() zc_quiet(true) run_about(true, 14, .55) J.set.streaks = false for i, m in ipairs({"storm", "moon", "fog", "dusk", "dawn", "snow", "autumn", "blood"}) do bus.after((i - 1) * 2.5, function() J.set.weather = m J.picture.snap = true end) end end)
clip("all_moods", 20)
step(function() local l = {} for k, v in pairs(bus.errors) do l[#l+1] = k .. " x" .. v end equal(table.concat(l, " | "), "", "no errors") note("pieces", fx.count()) end)
