-- What the animation of our creatures costs in Lua, per creature and frame. --mode null --start mission     (numbers compare versions, they are not frame rates)
local IDS = {"freaks.mower", "freaks.gnome", "freaks.grill", "freaks.couch", "freaks.baby", "freaks.paperboy", "freaks.vacuum", "freaks.mailbox"}
local C
step(function() zc_load({"freaks"}) C = zcore.creatures end)
wait_for(function() return bus.in_mission end, 8, "mission")
step(function() zc_quiet(true) zc_guns(false) god(true)
  local n = 0 for id in pairs(zcore.zombies.types) do if id:find("^freaks") then n = n + 1 note("type" .. n, id) end end
  local k = 0 for id in pairs(zcore.zombies.types) do if id:find("^freaks") then for i = 1, 2 do k = k + 1 zcore.zombies.spawn(id, zc_ahead(400 + 120 * (k % 5), -700 + 90 * k)) end end end
end)
wait(4)
step(function()
  local parts = 0 for _, h in ipairs(C.live) do parts = parts + #h.parts end
  note("alive", #C.live) note("parts", parts) check(#C.live >= 8, "a crowd is there", #C.live)
  local N = 400 local t = os.clock() for i = 1, N do C.step(1 / 120) end t = os.clock() - t
  note("ms_per_frame", string.format("%.2f", t / N * 1000)) note("us_per_part", string.format("%.2f", t / N / parts * 1e6))
  local s = os.clock() for i = 1, N do for _, h in ipairs(C.live) do C.show(h) end end s = os.clock() - s note("ms_show_only", string.format("%.2f", s / N * 1000))
  local c, loc = C.live[1].parts[1], {X = 0, Y = 0, Z = 0} t = os.clock() for i = 1, 40000 do c.RelativeLocation = loc end note("us_one_write", string.format("%.2f", (os.clock() - t) / 40000 * 1e6))
  t = os.clock() for i = 1, 40000 do local x = c.RelativeLocation end note("us_one_read", string.format("%.2f", (os.clock() - t) / 40000 * 1e6))
  local v = c.RelativeLocation t = os.clock() for i = 1, 40000 do v.X = 1.5 end note("us_one_number", string.format("%.2f", (os.clock() - t) / 40000 * 1e6))
  t = os.clock() for i = 1, 20000 do c:WasRecentlyRendered(.2) end note("us_seen_call", string.format("%.2f", (os.clock() - t) / 20000 * 1e6))
  local z = C.live[1].z t = os.clock() for i = 1, 20000 do local a = z.ZombieState end note("us_state", string.format("%.2f", (os.clock() - t) / 20000 * 1e6))
  t = os.clock() for i = 1, 20000 do local a = z:GetVelocity() end note("us_velocity", string.format("%.2f", (os.clock() - t) / 20000 * 1e6))
  t = os.clock() for i = 1, 20000 do local a = z:GetActorScale3D() end note("us_scale", string.format("%.2f", (os.clock() - t) / 20000 * 1e6))
end)
