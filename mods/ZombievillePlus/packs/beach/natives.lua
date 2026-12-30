-- Dead Beach, part 4: who lives here. Bodies and animations: art/creature_src/beach.py.
--   surfer    lies in wait at a distance, shows his lane, shoots along it, falls off his board
--   crab      wears a head for a house, runs sideways, comes in pairs; hides in the skull when you shoot it
--   tourist   takes your picture: step out of the cone or see nothing but white
--   floatie   bounces off bullets and bounces you; when it bursts, the ring flies around like a balloon and knocks zombies over
--   guard     runs in slow motion, and so does everybody near her, zombies too
--   gulls     (no zombies) a raid for your money every minute or so; shoot the thief and it drops more than it took
local zcore, pack, S = ...
local B, fx, ui, D, C, Z = zcore.bus, zcore.fx, zcore.ui, zcore.danger, zcore.creatures, zcore.zombies
local cam = zcore.camera
local sin, cos, min, max, abs, floor, sqrt, rad, deg, atan, rnd = math.sin, math.cos, math.min, math.max, math.abs, math.floor, math.sqrt, math.rad, math.deg, math.atan, math.random
local ease = S.ease
local N = {loose = {}, gulls = {}, zones = {}, auras = {}} S.natives = N
local ONLY = {"beach"}
local function up(p, h) return {X = p.X, Y = p.Y, Z = p.Z + (h or 0)} end
local function mine(r) return S.held(r.z, "dance") or S.held(r.z, "flash") end -- somebody else is playing with it
local function fit(r) return not (r.dead or r.gone) end       -- inside on_tick that is enough: zombies.lua has just looked at the rest
local function free(r) return not (r.dead or r.gone) and r.z:IsValid() and r.z.ZombieState == 2 end
local function face(r, yaw) r.z:K2_SetActorRotation({Pitch = 0, Yaw = yaw, Roll = 0}, true) end
local function target(r) local p = r.pos() local t, d = D.nearest(p) if not t then return nil end local l = t:K2_GetActorLocation() return {a = t, X = l.X, Y = l.Y, Z = l.Z}, d, p, deg(atan(l.Y - p.Y, l.X - p.X)) end
local function rest(r) S.hold(r.z, false) end
local function gone(r) for _, w in ipairs({"own", "dance", "flash"}) do S.hold(r.z, false, w) end end

local SANDY, WATER = {{.70, .52, .34}, {.60, .44, .30}}, {{.92, .88, .80}, {.62, .80, .80}}
-- floats(r): lifts the body of somebody with a ring or a board up to the top of the water, bobbing
local function floats(r, sink)
  local h = r.creature if not h or (B.frame + r.address) % (h.drop and 2 or 3) ~= 0 or S.held_at(r.address, "dance") then return end
  local w = S.wet(r.pos()) - sink
  h.drop = w > 1 and -(w + 3 * sin(B.now * 2.4 + r.age)) or nil
end

---------------------------------------------------------------- surfer
Z.define("beach_surfer", {base = "Fast", creature = pack.art("creatures/beach_surfer"), chance = .22, maps = ONLY, health = 1.1, speed = .95, money = 1.3,
  on_spawn = function(r) r.data.next = r.age + .8 + rnd() * 1.5 end,
  on_tick = function(r, dt)
    local d = r.data
    if not fit(r) then return end
    if not d.state and r.age < d.next then floats(r, 8) return end
    floats(r, 8)
    if d.state == "aim" then
      face(r, d.yaw)
    elseif d.state == "ride" then
      d.t = d.t + dt
      local k = 1650 * dt local a = rad(d.yaw)
      local p = r.pos()
      local open = D.wall(up(p, -20), d.yaw, 110)
      if open > 90 then local x, y = p.X + cos(a) * k, p.Y + sin(a) * k r.z:K2_SetActorLocation({X = x, Y = y, Z = max(p.Z, S.surface(x, y) + 56)}, true, {}, false) end -- never downwards: that stops dead in the sand. Walking sets it down
      face(r, d.yaw)
      if B.frame % 2 == 0 then fx.burst({X = p.X - cos(a) * 60, Y = p.Y - sin(a) * 60, Z = p.Z - 40}, {shape = "puff", colors = S.depth(p.X, p.Y) > 2 and WATER or SANDY, count = 4, clump = 2, size = {24, 52}, speed = {60, 190}, up = 1.2, gravity = 500, life = {.35, .6}, rank = .7}) end
      for _, q in ipairs(S.people()) do if (q.X - p.X) ^ 2 + (q.Y - p.Y) ^ 2 < 95 * 95 and not d.hit then d.hit = true D.hurt(q.a, 24, {by = r, push = 760, from = {X = p.X - cos(a) * 100, Y = p.Y - sin(a) * 100}}) cam.shake(.8, .25) end end
      if d.t > .62 or open <= 90 then d.state, d.t = "down", 0 C.stop(r.creature) C.play(r.creature, "wipeout") fx.burst(up(p, 0), {preset = "dust", count = 12}) end
    elseif d.state == "down" then
      d.t = d.t + dt
      if d.t > .4 and rnd() < dt * 5 then local p = r.pos() local a = rad(d.yaw) fx.burst({X = p.X + cos(a) * 110, Y = p.Y + sin(a) * 110, Z = p.Z}, {preset = "stars", count = 2}) end
      if d.t > 2 then d.state, d.next = nil, r.age + 4 + rnd() * 3 rest(r) end
    elseif r.age > d.next and not mine(r) then
      local t, far, p, yaw = target(r)
      if t and far > 90 and far < 850 and D.wall(up(p, -20), yaw, far) >= far - 60 and D.turn(p, 2.4) then
        d.state, d.yaw, d.hit = "aim", yaw, nil S.hold(r.z, true) C.play(r.creature, "charge")
        D.warn({at = {X = p.X, Y = p.Y, Z = p.Z}, yaw = yaw, length = 1080, width = 170}, 1.25, {owner = r, aim = function(s, h) if h.t < .45 and free(r) then local _, _, q, y = target(r) if y then s.at, s.yaw, d.yaw = q, y, y end end end,
          done = function() if free(r) then d.state, d.t = "ride", 0 S.sound("Thunder_Meta", r.pos(), .35, 2) end end})
      else d.next = r.age + .4 end
    end
  end,
  on_death = function(r) D.clear(r) end, on_gone = function(r) gone(r) D.clear(r) end})

---------------------------------------------------------------- skull crab
Z.define("beach_crab", {base = "Basic", creature = pack.art("creatures/beach_crab"), chance = .30, maps = ONLY, health = .8, speed = 1.25, damage = .8,
  on_spawn = function(r) if not r.def.alone then local p = r.pos() B.after(.5, function() if S.on() and S.host() then Z.spawn("beach_crab", {X = p.X + rnd(-90, 90), Y = p.Y + (rnd() < .5 and -120 or 120), Z = p.Z}, {alone = true, level = r.level}) end end) end end,
  on_hit = function(r)
    local d = r.data
    if d.shut and r.age < d.shut then -- the skull is hard
      if d.hp then r.set_hp(d.hp) end fx.burst(up(r.pos(), 20), {preset = "sparks", count = 5}) S.sound("CoinPickup_Meta", r.pos(), .4, 1.8)
    elseif not d.shut and rnd() < .45 then d.shut, d.hp = r.age + 1.15, r.hp() C.play(r.creature, "hide") S.hold(r.z, true) end
  end,
  on_tick = function(r) local d = r.data if d.shut and not d.out and r.age > d.shut + .2 then d.out = true rest(r) end end,
  on_gone = gone})

---------------------------------------------------------------- sunburnt tourist
local white
local function flash_eyes(secs)
  if not (white and white.ok) then local g = ui.group({x = 0, y = 0, w = 4000, h = 2400, anchor = "center", z = 60}) white = {ok = true, g = g, box = ui.box(g, {x = 0, y = 0, w = 4000, h = 2400, color = {1, .985, .95}, radius = 0})} end
  white.t, white.secs = secs, secs white.box.show(true) white.box.alpha(1) N.blinded = (N.blinded or 0) + 1
end
N.flash_eyes = flash_eyes
for _, e in ipairs({"level", "town", "map_leave", "stop"}) do B.on(e, function() if white and white.ok then pcall(function() white.g.remove() end) end white = nil end) end
S.step("eyes", function(dt)
  if white and white.t then white.t = white.t - dt
    if white.t <= 0 then white.t = nil white.box.show(false) else white.box.alpha(min(1, (white.t / white.secs) * 1.25) ^ 1.4) end end
end)
Z.define("beach_tourist", {base = "Slow", creature = pack.art("creatures/beach_tourist"), chance = .22, maps = ONLY, health = .9, speed = 1.05, money = 1.5,
  on_spawn = function(r) r.data.next = r.age + 1 + rnd() * 2 end,
  on_tick = function(r)
    local d = r.data
    if not d.busy and r.age < d.next or not fit(r) then return end
    if d.busy then if r.age > d.busy then d.busy = nil rest(r) end face(r, d.yaw) return end
    if r.age < d.next or mine(r) then return end
    local t, far, p, yaw = target(r)
    if not t or far > 600 or not D.turn(p, 2) then d.next = r.age + .5 return end
    d.busy, d.next, d.yaw = r.age + 1.85, r.age + 7.5 + rnd() * 3, yaw
    S.hold(r.z, true) C.play(r.creature, "photo") ui.pop(up(p, 130), "Say cheese!", {color = {1, .92, .7}})
    D.warn({at = {X = p.X, Y = p.Y, Z = p.Z - 30}, yaw = yaw, radius = 700, degrees = 58}, 1.45, {owner = r, color = {1, .85, .45}, aim = function(s, h) if h.t < .35 and free(r) then local _, _, _, y = target(r) if y then s.yaw, d.yaw = y, y end end end,
      done = function(s)
        if not free(r) then return end
        local a = rad(s.yaw) local q = {X = s.at.X + cos(a) * 60, Y = s.at.Y + sin(a) * 60, Z = p.Z + 60}
        fx.flash(q, {color = {1, .96, .85}, size = 1500, power = 6}) fx.burst(q, {shape = "spark", color = {1, 1, .9}, glow = 12, count = 3, size = {120, 200}, speed = {1, 2}, life = {.10, .18}})
        S.sound("CountdownBeep_Meta", q, .8, 2)
        for _, m in ipairs(S.people()) do if D.inside(s, m) then
          local me = S.me() if me and me.a:GetAddress() == m.a:GetAddress() then flash_eyes(.9) end
        end end
        if S.host() then local n = 0 for _, z in ipairs(S.zombies()) do if n < 6 and D.inside(s, z) and z.a:GetAddress() ~= r.z:GetAddress() then n = n + 1 S.hold(z.a, true, "flash") local w = z.a B.after(1.6, function() if w:IsValid() then S.hold(w, false, "flash") end end) fx.burst(up(z, 90), {preset = "stars", count = 2}) end end end
      end})
  end,
  on_death = function(r) D.clear(r) end, on_gone = function(r) gone(r) D.clear(r) end})

---------------------------------------------------------------- floatie
local function let_go(p) -- the ring flies off, whistling
  local q = S.piece("donut", up(p, 10), 0)
  N.loose[#N.loose+1] = {piece = q, x = p.X, y = p.Y, z = p.Z + 10, yaw = rnd() * 360, t = 0, n = 0, bend = (rnd() < .5 and -1 or 1), ground = p.Z - 50}
end
Z.define("beach_floatie", {base = "Basic", creature = pack.art("creatures/beach_floatie"), chance = .28, maps = ONLY, health = 1.25, speed = .95,
  on_tick = function(r) if fit(r) then floats(r, 34) end end,
  on_hit = function(r)
    local d = r.data
    if r.age - (d.boing or -9) < .35 or not free(r) or mine(r) then return end
    d.boing = r.age
    local t, _, p = target(r)
    if t then local x, y = p.X - t.X, p.Y - t.Y local l = max(1, sqrt(x * x + y * y)) r.z:LaunchCharacter({X = x / l * 520, Y = y / l * 520, Z = 210}, true, true) end
    S.sound("CoinPickup_Meta", p, .4, .4)
  end,
  on_bite = function(r) local t, _, p = target(r) if t then D.hurt(t.a, 0, {push = 820, from = p, dot = true}) fx.burst(up(t, 0), {preset = "stars", count = 5}) end end,
  on_death = function(r, style) if S.on() and #N.loose < 5 and style ~= "freeze" then let_go(r.pos()) end end})
S.step("rings", function(dt)
  for i = #N.loose, 1, -1 do local f = N.loose[i]
    f.t = f.t + dt
    local k = min(1, f.t / 2.1)
    if k < 1 then
      f.yaw = f.yaw + f.bend * (150 + 420 * sin(f.t * 5) ^ 2) * dt
      local v = 900 * (1 - k * .55) local a = rad(f.yaw)
      f.x, f.y = f.x + cos(a) * v * dt, f.y + sin(a) * v * dt
      f.z = f.ground + 40 + 75 * abs(sin(f.t * 6)) + 60 * sin(k * 3.14)
      if B.frame % 3 == 0 then fx.burst({X = f.x - cos(a) * 40, Y = f.y - sin(a) * 40, Z = f.z}, {shape = "puff", color = {.95, .75, .78}, count = 1, size = {16, 34}, speed = {60, 120}, life = {.3, .5}, rank = .6}) end
      if S.host() and f.n < 4 then for _, z in ipairs(S.zombies()) do if (z.X - f.x) ^ 2 + (z.Y - f.y) ^ 2 < 85 * 85 then f.n = f.n + 1 f.bend = -f.bend S.kill(z, "normal", {X = cos(a) * 500, Y = sin(a) * 500, Z = 320}) fx.burst(up(z, 40), {preset = "stars", count = 5}) break end end end
      local s = 1.04 * (1 - .45 * k) S.put(f.piece, {X = f.x, Y = f.y, Z = f.z}, {Pitch = 35 * sin(f.t * 17), Yaw = f.t * 900 % 360, Roll = 35 * cos(f.t * 15)}, {X = s * (1 + .15 * sin(f.t * 40)), Y = s * (1 - .15 * sin(f.t * 40)), Z = s})
    elseif not f.flat then f.flat = true S.put(f.piece, {X = f.x, Y = f.y, Z = f.ground + 4}, {Pitch = 0, Yaw = f.yaw, Roll = 0}, {X = .62, Y = .70, Z = .16})
    elseif f.t > 8 then S.drop(f.piece) table.remove(N.loose, i) end
  end
end)

---------------------------------------------------------------- slow-motion lifeguard
local AURA = 430
-- the ring hangs on her as soon as it is grown (the engine carries it along); it keeps its own turn and size
local function hang(q, z) local c = q.parts[1] if q.hung or not c:IsValid() then return end q.hung = true c:SetAbsolute(false, true, true) c:K2_AttachToComponent(z.CapsuleComponent, FName("None"), 1, 1, 1, false) end
local function loosen(q) local c = q.parts[1] if not q.hung then return end q.hung = nil if c:IsValid() then c:K2_DetachFromComponent(1, 1, 1, true) end end
local TURN = {Pitch = 0, Yaw = 0, Roll = 0}
Z.define("beach_guard", {base = "Basic", creature = pack.art("creatures/beach_guard"), chance = .10, maps = ONLY, min_level = 2, health = 3.2, speed = .60, damage = 1.3, money = 2,
  on_spawn = function(r) r.data.ring = table.remove(N.zones) or S.on() and S.sheet(S.quad("slowring", 100, 100), S.paint("ringfoam", {1, .50, .42, .34}, 1.1), up(r.pos(), -2000), 0) or nil end,
  on_gone = function(r) N.auras[r.address] = nil local q = r.data.ring if q then r.data.ring = nil if q.parts[1]:IsValid() then loosen(q) S.put(q, {X = 0, Y = 0, Z = -5000}) N.zones[#N.zones+1] = q end end end,
  on_death = function(r) N.auras[r.address] = nil if r.data.ring then loosen(r.data.ring) end end,
  on_tick = function(r, dt)
    local d = r.data local q, p = d.ring, d.at
    if q and not q.hung then                                      -- grows once, after that it hangs on her
      p = r.pos() d.at = p
      local s = ease(r.age / 1.2) S.put(q, {X = p.X, Y = p.Y, Z = p.Z - 49}, 0, max(.01, AURA / 38 * s))
      if s >= 1 then hang(q, r.z) end
    elseif q and (B.frame + r.address) % 2 == 0 and S.near(p, AURA) then TURN.Yaw = B.now * 14 % 360 local c = q.parts[1] c.RelativeRotation = TURN c:SetAbsolute(false, true, true) end
    if not fit(r) then return end
    if not p or r.age > (d.look or 0) then                        -- who is near? Every .3 seconds; she is slow
      d.look = r.age + .3 p = r.pos() d.at = p N.auras[r.address] = {at = p, t = B.now + .5}
      for _, z in ipairs(S.zombies(.3)) do if S.dist(z, p) < AURA and z.a:IsValid() then local a = z.a:GetAddress() if a ~= r.address then N.slowed = N.slowed or {} N.slowed[a] = {z = z.a, t = B.now + .6} if z.a.CustomTimeDilation == 1 then z.a.CustomTimeDilation = .45 end end end end
    end
  end})
S.step("slowed", function(dt)
  if next(N.auras) then for _, m in ipairs(S.people()) do for k, e in pairs(N.auras) do                 -- once for everybody, however many guards stand around
    if B.now > e.t then N.auras[k] = nil elseif S.dist(m, e.at) < AURA then D.slow(m.a, .52, dt) break end end end end
  for k, e in pairs(N.slowed or {}) do if B.now > e.t then N.slowed[k] = nil if e.z:IsValid() and e.z.CustomTimeDilation < .5 then e.z.CustomTimeDilation = 1 end end end end)
S.stops[#S.stops+1] = function() for _, e in pairs(N.slowed or {}) do if e.z:IsValid() then e.z.CustomTimeDilation = 1 end end N.slowed, N.auras = nil, {} end

---------------------------------------------------------------- gulls
S.builders[#S.builders+1] = function(job)
  N.middle = nil N.loose, N.gulls, N.zones, N.auras, N.slowed, N.raid = {}, {}, {}, {}, nil, 0
  for i = 1, 6 do job(function() local h = S.puppet("beach_gull", S.at(S.plan.middle[1], S.plan.middle[2], 900), 0, 1) h.loop = "glide"
    N.gulls[i] = {h = h, i = i, state = "circle", t = 0, x = 0, y = 0, z = 0, shade = S.sheet(S.quad("gullshade", 190, 190), S.paint("gullshade", {.05, .03, .06, .42}), S.at(7, 6, 2), 0)} end) end
end
function N.start_raid() N.raid = -1 ui.toast("Seagulls!", "They want your money", {seconds = 3}) for i, g in ipairs(N.gulls) do if i <= 4 then g.state, g.t = "come", -i * .9 end end end
local function shoo(g) g.state, g.t, g.h.loop = "leave", 0, g.loot and "loot" or "fly" end
S.shots[#S.shots+1] = function(f, dx, dy)
  for _, g in ipairs(N.gulls) do if g.state == "dive" or g.state == "leave" and g.t < 2.4 then
    if S.hits(f, dx, dy, {X = g.x, Y = g.y}, 60) then
      local at = {X = g.x, Y = g.y, Z = g.z}
      fx.burst(at, {shape = "puff", colors = {{.92, .90, .85}, {.6, .63, .68}}, count = 14, clump = 2, size = {14, 34}, speed = {90, 260}, gravity = 180, life = {.6, 1.2}, sway = 60})
      if g.loot and S.host() then local n = g.loot * 2 zcore.money.add(n) ui.pop(at, "+" .. zcore.money.text(n), {color = ui.GOLD}) S.sound("CoinPickup_Meta", at) end
      g.loot, g.state, g.t, g.h.loop = nil, "fall", 0, "dive"
      return
    end
  end end
end
S.stops[#S.stops+1] = function()
  for _, g in ipairs(N.gulls or {}) do g.loot = nil g.state, g.t, g.h.loop = "circle", 0, "glide" end
  N.raid = 0
end
S.step("gulls", function(dt)
  if N.raid == 0 and B.in_mission then N.raid = B.now + 35 end       -- counted from landing, not from when the map was made
  if N.raid > 0 and B.now > N.raid then N.start_raid() end
  local me, busy = S.me(), false local c = N.middle or S.at(S.plan.middle[1], S.plan.middle[2]) N.middle = c
  for _, g in ipairs(N.gulls) do local h = g.h
    g.t = g.t + dt
    local t, i = B.now, g.i
    if g.state == "circle" then              -- higher than the camera, round and round; only their shadows cross the sand
      local a, r = t * (.22 + .02 * i) * (i % 2 == 0 and 1 or -1) + i * 1.05, 900 + 260 * (i % 3)
      g.x, g.y, g.z = c.X + cos(a) * r * .8, c.Y + sin(a) * r * 1.5, c.Z + 1850 + 90 * (i % 4)
      h.yaw, h.pitch, h.roll, h.loop = deg(atan(cos(a) * 1.5, -sin(a) * .8)) + (i % 2 == 0 and 0 or 180), 0, i % 2 == 0 and 14 or -14, (t + i) % 7 < 2 and "fly" or "glide"
    elseif g.state == "come" then
      busy = true
      if g.t > 0 and me then g.fx, g.fy, g.fz = g.fx or g.x, g.fy or g.y, g.fz or g.z
        local k = ease(g.t / 1.6) g.x, g.y, g.z = g.fx + (me.X - 420 - g.fx) * k, g.fy + (me.Y - 200 + 130 * i - g.fy) * k, g.fz + (me.Z + 430 - g.fz) * k
        h.loop, h.yaw, h.roll = "fly", deg(atan(me.Y - g.y, me.X - g.x)), 0
        if k >= 1 then
          g.state, g.t, g.fx, g.fy, g.fz = "dive", 0, nil, nil, nil g.tx, g.ty, g.sx, g.sy, g.sz, g.hit = me.X, me.Y, g.x, g.y, g.z, nil h.loop = "dive"
          D.warn({at = {X = me.X, Y = me.Y, Z = me.Z}, radius = 95}, .85, {owner = "beach_gulls", color = {1, .8, .3}})
        end
      end
    elseif g.state == "dive" then
      busy = true
      local k = g.t / .85
      local e = k < 1 and k ^ 1.7 or 1
      g.x, g.y, g.z = g.sx + (g.tx - g.sx) * e, g.sy + (g.ty - g.sy) * e, g.sz + ((me and me.Z or 60) + 25 - g.sz) * e
      h.yaw, h.pitch = deg(atan(g.ty - g.sy, g.tx - g.sx)), -48
      if k >= 1 then
        if me and (me.X - g.tx) ^ 2 + (me.Y - g.ty) ^ 2 < 105 * 105 then
          local n = min(zcore.money.get(), 100 + 50 * rnd(0, 3))
          if n > 0 and zcore.money.spend(n) then g.loot = n ui.pop(up(me, 120), "-" .. zcore.money.text(n), {color = {1, .3, .25}}) S.sound("CoinPickup_Meta", me, 1, .6) fx.burst(up(me, 60), {shape = "puff", color = {.35, .62, .30}, count = 6, size = {10, 22}, speed = {80, 200}, life = {.5, .9}}) end
        end
        g.ux, g.uy = cos(rad(h.yaw)), sin(rad(h.yaw)) shoo(g)
      end
    elseif g.state == "leave" then
      busy = true
      local v = 260 + 190 * g.t g.x, g.y, g.z = g.x + g.ux * v * dt, g.y + g.uy * v * dt, g.z + (90 + 130 * g.t) * dt
      h.pitch, h.roll = 14, 8 * sin(g.t * 3)
      if g.t > 4.2 then g.state, g.loot, h.pitch = "circle", nil, 0 end
    elseif g.state == "fall" then
      busy = true
      g.z = g.z - (200 + 900 * g.t) * dt h.pitch, h.roll, h.yaw = -80, g.t * 700, h.yaw + 500 * dt
      if g.z < S.at(1, 1).Z + 10 then fx.burst({X = g.x, Y = g.y, Z = g.z + 10}, {preset = "dust", count = 8}) g.state, g.t, g.z = "gone", 0, -3000 h.show(false) end
    elseif g.state == "gone" and g.t > 14 then g.state, h.pitch, h.roll = "circle", 0, 0 h.show(true) end
    h.at = {X = g.x, Y = g.y, Z = g.z} h.far = not S.near(h.at) h.high = not h.far and g.state == "circle" and S.over_camera(g.z)
    if h.far or h.high and (B.frame + i) % 2 == 0 then goto on end
    do local low = max(0, 1 - (g.z - 60) / 1100)
    S.put(g.shade, {X = g.x, Y = g.y, Z = S.surface(g.x, g.y) + 3}, h.yaw, .7 + .5 * (1 - low)) end
    ::on::
  end
  if N.raid < 0 and not busy then N.raid = B.now + rnd(50, 80) end
end)
