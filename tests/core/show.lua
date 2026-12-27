-- Films custom zombies from the example pack walking up, being shot and dying each way. Run with --mode hidden.
local r = {}
step(function() local l = zc_load({"example"}) check(next(l.failed) == nil, "example pack loads") end)
wait_for(function() return bus.in_mission end, 5, "bus to notice the mission")
step(function() zc_quiet(true) zc_guns(false) hud(false) end)
wait(1)
step(function()
  for i, n in ipairs({"gentleman_spider", "slime", "lava_king", "gentleman_spider"}) do r[i] = zombies.spawn(n, zc_ahead(620, (i - 2.5) * 210), {level = 1, speed = .4}) check(r[i], "spawned " .. n) end
  look(zc_ahead(420), {dist = 1050, yaw = 0, pitch = 32, fov = 55})
  bus.after(2.6, function() for i = 1, 4 do bus.every(.35, function() if r[i].dead then return false end zc_shoot(1, r[i].z) r[i].data.n = (r[i].data.n or 0) + 1 return r[i].data.n < 3 end) end end)
  for i, s in ipairs({"normal", "freeze", "explode", "burn"}) do bus.after(3.8 + i * .7, function() zombies.kill(r[i], s, {X = 250, Y = 0, Z = 150}) end) end
end)
clip("deaths", 10)
step(function()
  for i = 1, 4 do check(r[i].dead, "dead " .. i) end
  local e = {} for k, v in pairs(bus.errors) do e[#e+1] = k .. " x" .. v end
  equal(#e, 0, "no errors inside the library: " .. table.concat(e, " | "))
end)
