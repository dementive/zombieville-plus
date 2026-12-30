-- Moon-Certified Anti-Gravity Uncle Persuader: up to eight of them leave the ground and hang there, going round, while you
-- swing the whole bunch about by turning. Then the Moon comes over to certify the landing. Pull again to certify early.
local zcore, pack, D = ...
local WHITE = zcore.root .. "/art/map/white.png"           -- for flat unlit colour (a "glow" washes out to white under the street lamps)
local gear, bus, fx, ui = zcore.gear, zcore.bus, zcore.fx, zcore.ui
local Quick = require("zcore.quick")
local UEHelpers = require("UEHelpers")
local sin, cos, rad, deg, atan, tan, sqrt, min, max, pi, rnd = math.sin, math.cos, math.rad, math.deg, math.atan, math.tan, math.sqrt, math.min, math.max, math.pi, math.random
local CYAN, VIOLET = {.25, .9, 1}, {.6, .35, 1}
local MOST, RISE, HANG, WIND = 8, .55, 1.9, .28               -- how many, getting up there, hanging, the breath before the drop
local SLOW = .45                                             -- how fast you walk while you are persuading
local lifting = setmetatable({}, {__mode = "k"})              -- player address -> the run that has something in the air

local function camera()                                       -- its yaw, and how high above a spot the screen still shows
  local cm = Quick.camera()
  if not cm then return 0, function() return 420 end end
  local c, r = cm:GetCameraLocation(), cm:GetCameraRotation()
  local x, y, down = cos(rad(r.Yaw)), sin(rad(r.Yaw)), tan(rad(-r.Pitch - 9))
  return r.Yaw, function(at) return c.Z - ((at.X - c.X) * x + (at.Y - c.Y) * y) * down - at.Z end
end

local function refund(s)
  local address = s.player:GetAddress()
  for _, rec in pairs(D.live) do
    if rec.def.id == "gravity" and rec.p:IsValid() and rec.p:GetAddress() == address then
      local w = rec.p.EquippedWeapons[rec.slot + 1]
      if w and w:IsValid() then w.CurrentAmmo = min(w.MaxAmmo, w.CurrentAmmo + 1) end
    end
  end
end

local function bunch(s)                                       -- who goes up: the first one in the way and its friends
  local first
  for _, e in ipairs(D.lane(s, 950, 230)) do if not e.hold then first = e break end end
  local at = first and {X = first.x, Y = first.y, Z = s.floor} or D.point(s, 600)
  local ups, big = {}, false
  for _, e in ipairs(gear.near(at, 330)) do
    if e.boss then big = true
    elseif #ups < MOST then ups[#ups+1] = e end
  end
  return ups, big, at
end

D.gun("gravity", {
  name = "Uncle Persuader", title = "Moon-Certified Anti-Gravity Uncle Persuader", price = 35000, ammo = 15, rate = 1.6, base = "Railgun",
  model = "dex_gravity", icon = "dex_gravity", color = CYAN,
  pitch = "Certified by the moon. Personally. Lifts forty tons, or one of your cousins. Do not point it at the ceiling fan.",
  does = "Lifts a bunch of zombies and swings them where you turn, then slams them. Fire again to slam early.",
  facts = {{"Lifts", "8 cousins"}, {"Certified", "By the moon"}},
  fire = function(run, s)
    local key = s.player:GetAddress()
    local busy = lifting[key]
    if busy and not busy.done then                            -- the second pull: drop them now
      refund(s)
      busy.drop()
      return
    end
    local ups, big, at = bunch(s)
    if #ups == 0 and not big then
      refund(s)
      ui.pop(s.at, "Nothing to persuade.", {color = ui.WHITE, size = 26, seconds = 1})
      return
    end
    local camyaw, headroom = camera()
    local floor_z = s.floor
    local c = {X = at.X, Y = at.Y, Z = floor_z}
    local dx, dy = at.X - s.at.X, at.Y - s.at.Y
    local reach = max(380, min(sqrt(dx * dx + dy * dy), 750))
    local high = max(130, min(195, headroom(c) - 200))
    local phase, t = "up", 0
    local height = 0                                          -- how far off the floor the bunch hangs right now
    lifting[key] = run

    local movement = s.player.CharacterMovement               -- the weakness: hard to walk while the moon is on the line
    local walk = movement.MaxWalkSpeed
    movement.MaxWalkSpeed = walk * SLOW

    local held = {}
    for i, e in ipairs(ups) do
      local m = {e = e, i = i, seed = rnd() * 6}
      m.fn = function(_, h, dt)
        local r = i == 1 and 0 or 74 * sqrt(i - 1) + 14        -- a lazy wheel of cousins
        local a = i * 2.39996 + run.t * .9
        local wx, wy = c.X + cos(a) * r, c.Y + sin(a) * r
        h.vx, h.vy = (wx - e.x) * 5, (wy - e.y) * 5
        local v = sqrt(h.vx * h.vx + h.vy * h.vy)
        if v > 900 then h.vx, h.vy = h.vx / v * 900, h.vy / v * 900 end
        h.lift = max(0, height + (phase == "up" and sin(run.t * 3.1 + m.seed) * 26 * min(1, run.t) or 0))
        h.yaw = i * 47 + run.t * (90 + i * 13)
        if phase == "slam" then h.roll, h.pitch = h.roll * (1 - 6 * dt), h.pitch * (1 - 6 * dt) - 40 * dt
        else local k = min(1, run.t * 2) h.roll, h.pitch = sin(run.t * 2.2 + m.seed) * 38 * k, cos(run.t * 1.7 + m.seed) * 30 * k end
      end
      if gear.hold(e, 9, m.fn) then
        m.ring = run.prop("dex_gravity_ring", {at = D.spot(e.x, e.y, e.h), picture = WHITE, tint = {.05, .75, .95, .75}, scale = .6})
        m.lift_ring = run.prop("dex_gravity_ring", {at = D.spot(e.x, e.y, e.h), picture = WHITE, tint = {.55, .2, 1, .7}, scale = .4})
        held[#held+1] = m
      end
    end
    local function mine(m) return gear.alive(m.e) and m.e.hold and m.e.hold.fn == m.fn end

    local patch = run.keep(D.patch({X = c.X, Y = c.Y, Z = floor_z + 4}, VIOLET, .55))
    local beam = run.keep(D.light(s.from, CYAN, .5))
    local moon = run.prop("dex_gravity_moon", {at = {X = c.X, Y = c.Y, Z = floor_z - 200}, scale = .05})
    local moon_a = atan(dy, dx)

    fx.flash(s.from, {color = CYAN, power = 1.5, reach = 500, seconds = .2})
    fx.burst(s.from, {shape = "ring", soft = true, color = CYAN, glow = 3, count = 3, size = {50, 90}, speed = 500, dir = {X = s.dir.X, Y = s.dir.Y, Z = 0}, spread = .05, gravity = 0, life = .45, grow = 2, fade = true})
    for _, m in ipairs(held) do
      fx.burst({X = m.e.x, Y = m.e.y, Z = floor_z + 8}, {preset = "dust", count = 6, clump = 3, size = {40, 70}})
    end
    D.sound("ProtectiveShield/ProtectiveShield_Meta", s.at, 1, .55)

    function run.drop()
      if phase ~= "up" or run.t < .45 then return end
      phase, t = "wind", 0
    end

    local mote = 0
    local function follow(dt)                                  -- the bunch goes where you look
      local p = s.player
      if not p:IsValid() then return end
      local l, yaw = p:K2_GetActorLocation(), rad(p:K2_GetActorRotation().Yaw)
      local free = gear.wall(l, deg(yaw), reach + 120) - 120
      local d = max(200, min(reach, free))
      local wx, wy = l.X + cos(yaw) * d, l.Y + sin(yaw) * d
      local k = min(1, dt * 3.5)
      c.X, c.Y = c.X + (wx - c.X) * k, c.Y + (wy - c.Y) * k
    end

    local function looks(dt)
      patch.x, patch.y, patch.sx, patch.sy = c.X, c.Y, 4.6, 4.6
      local p = s.player
      if p:IsValid() and phase ~= "slam" then
        local l, yaw = p:K2_GetActorLocation(), rad(p:K2_GetActorRotation().Yaw)
        local fx0, fy0, fz0 = l.X + cos(yaw) * 100, l.Y + sin(yaw) * 100, l.Z + 10
        local ex, ey, ez = c.X - fx0, c.Y - fy0, floor_z + height + 60 - fz0
        local flat = sqrt(ex * ex + ey * ey)
        beam.x, beam.y, beam.z, beam.yaw, beam.pitch = fx0, fy0, fz0, deg(atan(ey, ex)), deg(atan(ez, flat))
        beam.sx = sqrt(flat * flat + ez * ez) / 100
        beam.sy = .45 + sin(run.t * 40) * .1 beam.sz = beam.sy
      else beam.sx = .001 end
      for _, m in ipairs(held) do
        if mine(m) then
          local lift = m.e.hold.lift
          m.ring.x, m.ring.y, m.ring.z = m.e.x, m.e.y, floor_z + 7
          m.ring.yaw, m.ring.s = run.t * 160 + m.i * 40, .62 + .06 * sin(run.t * 9 + m.i)
          local f = (run.t * 1.6 + m.i * .23) % 1             -- a ring climbs from the floor up to each cousin
          m.lift_ring.x, m.lift_ring.y, m.lift_ring.z = m.e.x, m.e.y, floor_z + 10 + f * (lift + 40)
          m.lift_ring.s = lift > 30 and .55 * (1 - .5 * f) or .001
        else m.ring.s, m.lift_ring.s = .001, .001 end
      end
      mote = mote - dt
      if mote <= 0 and phase ~= "slam" then
        mote = .1
        local a, r = rnd() * 2 * pi, rnd() * 230
        fx.burst({X = c.X + cos(a) * r, Y = c.Y + sin(a) * r, Z = floor_z + 8}, {shape = "star5", color = rnd() < .5 and CYAN or VIOLET, glow = 2.5, count = 2, size = {10, 20}, speed = 40, up = 2, gravity = -420, life = .8, rank = .6})
      end
    end

    local function land()
      local hit = {}
      for _, m in ipairs(held) do
        local ours = mine(m)
        if ours then
          local e = m.e
          gear.free(e)
          hit[e] = true
          fx.burst({X = e.x, Y = e.y, Z = floor_z + 14}, {preset = "dust", count = 8, clump = 4, size = {50, 90}})
          fx.burst({X = e.x, Y = e.y, Z = floor_z + 90}, {preset = "stars", count = 4, size = {20, 32}})
          run.hit(e, 1, {from = c, speed = 250, up = 500})
        end
      end
      for _, e in ipairs(gear.near(c, 380)) do                  -- the big ones stay standing and take it on the head
        if e.boss then run.hit(e, 1, {from = c}) end
      end
      for _, e in ipairs(gear.near(c, 430)) do                 -- whoever stood by is blown off their feet, unhurt
        if not hit[e] and not e.boss and not e.hold then gear.push(e, c, 520, {up = 420, spin = 360}) end
      end
      local ground = {X = c.X, Y = c.Y, Z = floor_z + 8}
      fx.burst(ground, {preset = "shock", color = CYAN, size = 140, grow = 5, life = .5})
      fx.burst(ground, {preset = "shock", color = {1, 1, 1}, size = 80, grow = 6, life = .35})
      fx.burst({X = c.X, Y = c.Y, Z = floor_z + 30}, {preset = "dust", count = 30, clump = 5, size = {90, 160}, speed = {300, 520}, up = .15, life = {.7, 1.2}})
      fx.burst(ground, {mesh = {"Dirt1", "Dirt2", "Dirt3"}, count = 12, size = {.5, 1.1}, speed = {250, 520}, up = 2, gravity = 1500, life = {.7, 1}, floor = floor_z})
      fx.splat({X = c.X, Y = c.Y, Z = floor_z}, {shape = "cracks", color = {.04, .03, .05}, size = 460, life = 8, wet = 0})
      fx.flash({X = c.X, Y = c.Y, Z = floor_z + 120}, {color = CYAN, power = 3, reach = 900, seconds = .3})
      D.sound("RocketLauncher/RPG_Explosion_Meta", ground, 1, .7)
      D.sound("BaseballBat/BaseballBat_Hit_Meta", ground, 1, .5)
      ui.pop({X = c.X, Y = c.Y, Z = floor_z + 160}, "CERTIFIED", {color = {R = .4, G = 1, B = 1, A = 1}, size = 46, seconds = 1.2})
    end

    local landed_t, fall, moon_z, moon_v
    run.tick = function(dt)
      t = t + dt
      local cyaw = camyaw
      if phase ~= "slam" and phase ~= "after" then follow(dt) end
      if phase == "up" then
        local k = min(1, run.t / RISE)
        height = high * (1 - (1 - k) * (1 - k)) + (k >= 1 and sin(run.t * 2) * 8 or 0)
        if t > RISE + HANG then phase, t = "wind", 0 end
      elseif phase == "wind" then                              -- up a little more, everyone holds their breath
        height = high + 60 * min(1, t / WIND)
        if t > WIND then phase, t, fall = "slam", 0, 500 D.sound("GrenadeLauncher/GrenadeLauncherFire_Meta", c, 1, .5) end
      elseif phase == "slam" then
        fall = fall + 5200 * dt
        height = height - fall * dt
        if height <= 0 then
          height = 0
          land()
          if movement:IsValid() and math.abs(movement.MaxWalkSpeed - walk * SLOW) < 1 then movement.MaxWalkSpeed = walk end
          phase, t = "after", 0
          moon_v = 700
        end
      elseif t > .9 then run.over() return end

      looks(dt)
      moon_a = moon_a + dt * 2.4
      if phase == "up" or phase == "wind" then                 -- the Moon goes round them, then lines itself up overhead
        local k = min(1, run.t / .6)
        local over = phase == "wind" and min(1, t / WIND) or 0
        local r = 290 * (1 - over)
        moon.x, moon.y = c.X + cos(moon_a) * r, c.Y + sin(moon_a) * r
        moon_z = floor_z + (height + 40 + 90 * over) * k - 100 * (1 - k)
        moon.z, moon.s, moon.yaw, moon.roll = moon_z, .9 * k, cyaw + 180, sin(run.t * 3) * 10
      elseif phase == "slam" then
        moon.x, moon.y, moon.z = c.X, c.Y, floor_z + height + 130
        moon.s, moon.yaw, moon.roll = 1.15, cyaw + 180, 0
      else                                                     -- it bounces off the pile and goes home
        moon_v = moon_v - 1900 * dt
        if t < .5 then moon.z = max(floor_z + 110, moon.z + moon_v * dt) if moon.z <= floor_z + 110 then moon_v = math.abs(moon_v) * .6 end
        else moon.z = moon.z + (t - .5) * 3000 * dt moon.s = max(.01, 1.15 * (1 - (t - .5) * 2.4)) end
        moon.sz = moon.s * (moon.z < floor_z + 150 and .75 or 1)
        patch.sx, patch.sy = max(.01, 4.6 * (1 - t)), max(.01, 4.6 * (1 - t))
      end
    end

    run.ending = function()
      if lifting[key] == run then lifting[key] = nil end
      for _, m in ipairs(held) do if mine(m) then gear.free(m.e) end end
      if s.player:IsValid() and movement:IsValid() and math.abs(movement.MaxWalkSpeed - walk * SLOW) < 1 then movement.MaxWalkSpeed = walk end
    end
  end,
})
