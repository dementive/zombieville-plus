-- Interdimensional Trapdoor Blunderbuss: a trapdoor opens under them, they hang in the air long enough to think about it,
-- and drop. Two seconds later another one opens in the sky, and they come out of it onto whoever is standing about.
local zcore, pack, D = ...
local gear, bus, fx, ui = zcore.gear, zcore.bus, zcore.fx, zcore.ui
local Quick = require("zcore.quick")
local sin, cos, rad, deg, atan, tan, sqrt, abs, min, max, pi, rnd = math.sin, math.cos, math.rad, math.deg, math.atan, math.tan, math.sqrt, math.abs, math.min, math.max, math.pi, math.random
local VOID, EDGE = {.55, .18, 1}, {.8, .5, 1}
local MOST, HALF = 6, 1.85                                    -- how many fit, and half the width of the hole (x 100)
local THINK, SHUT, SKY, OUT, GRAVITY = .55, 1.15, 1.75, 2.25, 2600
local smooth = function(t) t = max(0, min(1, t)) return t * t * (3 - 2 * t) end

local function camera()
  local cm = Quick.camera()
  if not cm then return 0, function() return 420 end end
  local c, r = cm:GetCameraLocation(), cm:GetCameraRotation()
  local x, y, down = cos(rad(r.Yaw)), sin(rad(r.Yaw)), tan(rad(-r.Pitch - 9))
  return r.Yaw, function(at) return c.Z - ((at.X - c.X) * x + (at.Y - c.Y) * y) * down - at.Z end
end

local function square(half)                                   -- the black of the hole
  local m = {name = "dex_trapdoor_black", v = {}, n = {}, uv = {}, t = {}}
  for i, c in ipairs({{-half, -half}, {-half, half}, {half, half}, {half, -half}}) do
    m.v[i] = {X = c[1], Y = c[2], Z = 0} m.n[i] = {X = 0, Y = 0, Z = 1} m.uv[i] = {X = (i == 1 or i == 4) and 0 or 1, Y = i < 3 and 0 or 1}
  end
  for _, k in ipairs({0, 1, 2, 0, 2, 3, 0, 2, 1, 0, 3, 2}) do m.t[#m.t+1] = k end
  return m
end
local BLACK = square(100)
local TARGET = square(100)
TARGET.name = "dex_trapdoor_target"

local function target(s)
  local first
  for _, e in ipairs(D.lane(s, 900, 220)) do if not e.boss then first = e break end end
  if not first then return D.point(s, 560) end
  local x, y, n = 0, 0, 0
  for _, e in ipairs(gear.near({X = first.x, Y = first.y, Z = first.h}, 200)) do
    if not e.boss and n < MOST then x, y, n = x + e.x, y + e.y, n + 1 end
  end
  return D.spot(x / n, y / n, first.h)
end

-- a trapdoor lying flat at `at` (its middle): the black, the frame, two doors hinged left and right of the screen
local function hatch(run, at, yaw)
  local h = {at = at, yaw = yaw}
  local ux, uy = cos(rad(yaw)), sin(rad(yaw))
  h.black = run.keep(gear.prop(BLACK, {at = {X = at.X, Y = at.Y, Z = at.Z}, yaw = yaw, scale = .01, picture = zcore.root .. "/art/map/white.png", tint = {.012, .004, .03, 1}, shadow = false}))
  h.glow = run.keep(D.patch({X = at.X, Y = at.Y, Z = at.Z + 2}, VOID, .28))
  h.frame = run.prop("dex_trapdoor_frame", {at = {X = at.X, Y = at.Y, Z = at.Z + 2}, yaw = yaw, scale = .01})
  h.doors = {run.prop("dex_trapdoor_door", {at = at, scale = .01}), run.prop("dex_trapdoor_door", {at = at, scale = .01})}
  -- size 0..1, open 0..1 (how far the doors have swung), dir 1 = doors swing up, -1 = down
  function h.set(size, open, swing)
    local k = max(.01, HALF * size)
    h.black.s, h.frame.s = k, k
    h.black.x, h.black.y, h.black.z = at.X, at.Y, at.Z
    h.frame.x, h.frame.y, h.frame.z = at.X, at.Y, at.Z + 2
    h.glow.sx, h.glow.sy = k * 3.4 * open + .01, k * 3.4 * open + .01
    for i, d in ipairs(h.doors) do
      local side = i == 1 and -1 or 1                          -- hinge on that side, the door reaching to the middle
      d.x, d.y, d.z = at.X + ux * side * k * 100, at.Y + uy * side * k * 100, at.Z + 9
      d.yaw, d.pitch = i == 1 and yaw or yaw + 180, open * swing
      d.sx, d.sy, d.sz = k, k, k
    end
  end
  h.set(0, 0, 0)
  return h
end

D.gun("trapdoor", {
  name = "Trapdoor Gun", title = "Interdimensional Trapdoor Blunderbuss", price = 45000, ammo = 10, rate = .7, base = "SawedOff",
  model = "dex_trapdoor", icon = "dex_trapdoor", color = VOID,
  pitch = "Where do they go? Not my business. Where they come back? Straight up. Warranty void in Ohio.",
  does = "A trapdoor opens under them. Two seconds later they fall out of the sky onto whoever is there.",
  facts = {{"Warranty", "Void in Ohio"}, {"Holds", "6"}},
  fire = function(run, s)
    local camyaw, headroom = camera()
    local c = target(s)
    local floor_z = c.Z
    local yaw = camyaw + 90                                     -- the doors open to the left and right of the screen
    local ux, uy = cos(rad(yaw)), sin(rad(yaw))
    local vx, vy = -uy, ux
    local ground = hatch(run, {X = c.X, Y = c.Y, Z = floor_z + 5}, yaw)
    local high = max(260, min(400, headroom(c) - 90))
    local sky
    local gone = {}

    fx.flash(s.from, {color = EDGE, power = 2, reach = 500, seconds = .2})
    fx.burst(s.from, {shape = {"puff", "cloud"}, soft = true, fade = true, color = VOID, alpha = .8, glow = 1.6, count = 10, size = {40, 80}, dir = {X = s.dir.X, Y = s.dir.Y, Z = .15}, spread = .35, speed = {250, 600}, gravity = 0, drag = 5, life = {.3, .6}})
    fx.burst({X = c.X, Y = c.Y, Z = floor_z + 14}, {preset = "shock", color = EDGE, size = 100, grow = 5, life = .4})
    D.sound("WeaponCrate/WeaponCrateOpen_Meta", c, 1, .7)
    D.sound("Grenade/GrenadeBounceMeta", c, 1, .5)

    local function mine(m) return gear.alive(m.e) and m.e.hold and m.e.hold.fn == m.fn end
    do                                                          -- who is standing on it
      local on = {}
      for _, e in ipairs(gear.near(c, HALF * 170)) do
        local a, b = (e.x - c.X) * ux + (e.y - c.Y) * uy, (e.x - c.X) * vx + (e.y - c.Y) * vy
        if not e.boss and abs(a) < HALF * 100 + 55 and abs(b) < HALF * 100 + 55 and #on < MOST then on[#on+1] = e end
      end
      for i, e in ipairs(on) do
        local m = {e = e, i = i, x = e.x, y = e.y, lift = 0, fall = 0, stage = "think"}
        m.fn = function(_, h, dt)
          if m.stage == "think" then                             -- nothing under you. don't look down
            h.vx, h.vy = (m.x - e.x) * 4, (m.y - e.y) * 4
            h.lift = 14 * sin(min(1, run.t / .25) * pi / 2)
            h.roll, h.yaw = sin(run.t * 24 + m.i) * 9, camyaw + 180
          elseif m.stage == "drop" then
            h.vx, h.vy = (m.x - e.x) * 4, (m.y - e.y) * 4
            m.fall = m.fall + GRAVITY * dt
            m.lift = max(-520, (m.lift == 0 and 14 or m.lift) - m.fall * dt)
            h.lift = m.lift
            h.roll, h.pitch = h.roll + 260 * dt * (m.i % 2 == 0 and 1 or -1), h.pitch + 130 * dt
          elseif m.stage == "away" then                          -- wherever they go
            h.vx, h.vy, h.lift = 0, 0, -1500
          else                                                   -- out of the sky
            h.vx, h.vy = m.vx, m.vy
            m.fall = m.fall + GRAVITY * dt
            m.lift = m.lift - m.fall * dt
            h.lift = max(0, m.lift)
            h.roll, h.pitch = h.roll + m.spin * dt, h.pitch + m.spin * .4 * dt
            h.yaw = m.i * 60 + run.t * 400
          end
        end
        if gear.hold(e, 12, m.fn) then gone[#gone+1] = m end
      end
    end

    local bystanders = {}
    local function choose()                                      -- where each one comes down: on somebody, if anybody is near
      local marked, list = {}, {}
      for _, m in ipairs(gone) do marked[m.e] = true end
      local near = gear.near(c, 460)
      for _, e in ipairs(near) do if e.boss and not marked[e] then list[#list+1] = e end end
      for _, e in ipairs(near) do if not e.boss and not marked[e] then list[#list+1] = e end end
      local n = 0
      for _, m in ipairs(gone) do
        if mine(m) then
          n = n + 1
          local e = list[n]
          if e then m.tx, m.ty = e.x + rnd() * 30 - 15, e.y + rnd() * 30 - 15
          else m.tx, m.ty = m.x, m.y end
          m.shadow = run.keep(D.patch({X = m.tx, Y = m.ty, Z = floor_z + 8}, {0, 0, 0}, .75))
          m.shadow.sx, m.shadow.sy = .01, .01
          m.mark = run.keep(gear.prop(TARGET, {at = {X = m.tx, Y = m.ty, Z = floor_z + 9}, picture = fx.art .. "/ring.png", tint = {1.3, .5, 2.2, 1}, scale = .01, shadow = false}))
        end
      end
    end

    local function come_out(m, n)
      local e = m.e
      local a, b = ((m.i - 1) % 3 - 1) * 85, ((m.i <= 3) and -1 or 1) * 48
      local x, y = c.X + ux * a + vx * b, c.Y + uy * a + vy * b
      local l = e.z:K2_GetActorLocation()
      e.z:K2_SetActorLocation({X = x, Y = y, Z = l.Z}, false, {}, true)
      m.lift, m.fall = high - 60, 150 + n * 40
      local secs = (-m.fall + sqrt(m.fall * m.fall + 2 * GRAVITY * m.lift)) / GRAVITY
      m.vx, m.vy = (m.tx - x) / secs, (m.ty - y) / secs
      m.secs, m.air, m.spin = secs, 0, (n % 2 == 0 and 1 or -1) * (360 + rnd() * 240)
      m.stage = "sky"
      fx.burst({X = x, Y = y, Z = floor_z + high - 20}, {preset = "dust", color = VOID, colors = false, count = 5, clump = 2, size = {50, 80}, speed = {60, 160}})
    end

    local struck = setmetatable({}, {__mode = "k"})
    local function impact(m)
      local e = m.e
      local at = {X = m.tx, Y = m.ty, Z = floor_z + 14}
      gear.free(e)
      fx.burst(at, {preset = "shock", color = EDGE, size = 90, grow = 4, life = .35})
      fx.burst(at, {preset = "dust", count = 10, clump = 5, size = {60, 110}, speed = {220, 380}, up = .15})
      fx.burst({X = at.X, Y = at.Y, Z = floor_z + 110}, {preset = "stars", count = 6, size = {22, 36}})
      fx.splat({X = at.X, Y = at.Y, Z = floor_z}, {shape = "cracks", color = {.06, .03, .08}, size = 190, life = 6, wet = 0})
      D.sound("BaseballBat/BaseballBat_Hit_Meta", at, 1, .4 + rnd() * .25)
      D.sound("Grenade/GrenadeBounceMeta", at, 1, .6)
      local hits = {e}
      for _, o in ipairs(gear.near(at, 140)) do hits[#hits+1] = o end
      for _, o in ipairs(hits) do
        if not struck[o] and gear.alive(o) and not (o.hold and o ~= e) then
          struck[o] = true
          run.hit(o, 1, {from = {X = m.tx - (o == e and 1 or 0), Y = m.ty, Z = floor_z}, speed = 300, up = 420})
        end
      end
      if not m.first then ui.pop({X = at.X, Y = at.Y, Z = floor_z + 150}, ({"THUD", "BONK", "OOF", "SPLAT"})[rnd(4)], {color = ui.WHITE, size = 38, seconds = .8}) end
    end

    local thought, dropped, warned, released, landed_at, n_out = false, false, false, 0, nil, 0
    run.tick = function(dt)
      local t = run.t
      -- the trapdoor in the ground
      local open = smooth((t - .14) / .24) - smooth((t - SHUT) / .2)
      local size = smooth(t / .16) - smooth((t - SHUT - .35) / .3)
      ground.set(size, open, 104)                              -- thrown open, standing beside the hole
      if not thought and t > .2 then
        thought = true
        if #gone > 0 then
          ui.pop({X = c.X, Y = c.Y, Z = floor_z + 190}, "?!", {color = ui.WHITE, size = 56, seconds = .45})
          D.sound("Interface/Interface_Fail_Meta", c, .7, .8)
        end
      end
      if not dropped and t > THINK then
        dropped = true
        for _, m in ipairs(gone) do if mine(m) then m.stage = "drop" m.e.hold.roll = 0 end end
        D.sound("GrenadeLauncher/GrenadeLauncherFire_Meta", c, 1, .55)
        for _ = 1, 8 do
          local a, b = (rnd() * 2 - 1) * 140, (rnd() * 2 - 1) * 140
          fx.burst({X = c.X + ux * a + vx * b, Y = c.Y + uy * a + vy * b, Z = floor_z + 20}, {shape = "streak", color = EDGE, glow = 3, count = 1, size = {40, 70}, speed = 40, up = 2, gravity = 900, spin = 0, life = .35, fade = true})
        end
      end
      if dropped and not warned and t > SHUT - .15 then
        warned = true
        for _, m in ipairs(gone) do if mine(m) and m.stage == "drop" then m.stage = "away" end end
      end
      -- the one in the sky
      if not sky and t > SKY - .1 and #gone > 0 then
        choose()
        sky = hatch(run, {X = c.X, Y = c.Y, Z = floor_z + high}, yaw)
        D.sound("WeaponCrate/WeaponCrateOpen_Meta", c, 1, 1.1)
      end
      if sky then
        local so = smooth((t - SKY - .1) / .22) - smooth((t - OUT - .7) / .2)
        sky.set(smooth((t - SKY + .1) / .2) - smooth((t - OUT - .95) / .25), so, -96)     -- these hang down, so that things can fall past
        if t < OUT + .9 and rnd() < dt * 14 then
          local a, b = (rnd() * 2 - 1) * 150, (rnd() * 2 - 1) * 150
          fx.burst({X = c.X + ux * a + vx * b, Y = c.Y + uy * a + vy * b, Z = floor_z + high}, {shape = "star5", color = EDGE, glow = 3, count = 1, size = {14, 26}, speed = 60, gravity = 300, life = .7, rank = .6})
        end
        for _, m in ipairs(gone) do
          if m.shadow and mine(m) then
            local k = smooth((t - SKY) / .9)
            m.shadow.sx, m.shadow.sy = .2 + 1.3 * k, .2 + 1.3 * k
            m.mark.s = .75 * (1.3 - .5 * k) * (1 + .08 * sin(t * 18))
            m.mark.yaw = t * 200
          end
        end
      end
      for i, m in ipairs(gone) do
        if mine(m) and m.stage == "away" and t > OUT + (i - 1) * .09 then
          n_out = n_out + 1
          come_out(m, n_out)
        elseif m.stage == "sky" and mine(m) then
          m.air = m.air + dt
          if m.air >= m.secs then
            m.stage = "down"
            impact(m)
            m.shadow.sx, m.shadow.sy, m.mark.s = .001, .001, .001
            released = released + 1
            landed_at = t
          end
        end
      end
      local left = false
      for _, m in ipairs(gone) do if mine(m) and m.stage ~= "down" then left = true end end
      if #gone == 0 then if t > SHUT + .75 then run.over() end
      elseif not left and t > OUT and t > (landed_at or t) + .7 and t > OUT + 1.2 then run.over()
      elseif t > 9 then run.over() end
    end

    run.ending = function()
      for _, m in ipairs(gone) do if mine(m) then gear.free(m.e) end end
    end
  end,
})
