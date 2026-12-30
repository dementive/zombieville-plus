-- Pre-Owned Mothership Key Fob: two chirps, and somebody's UFO shows up (rust, duct tape, fuzzy dice, the owner leaning out).
-- Its beam sweeps the street and takes zombies up into the sky for good. It does not want your flamingo.
local zcore, pack, D = ...
local gear, bus, fx, assets = zcore.gear, zcore.bus, zcore.fx, require("zcore.assets")
local Quick = require("zcore.quick")
local min, max, floor, sqrt, sin, cos, atan, asin, rad, deg, tan, abs, rnd, pi = math.min, math.max, math.floor, math.sqrt, math.sin, math.cos, math.atan, math.asin, math.rad, math.deg, math.tan, math.abs, math.random, math.pi
local CYAN, RED, LIME = {0, .55, 1}, {1, .05, .02}, {.3, 1, .1}
local TAKES, GRAB, RISE = 14, 230, 1.35                      -- how many it takes, the width of the beam's foot, seconds going up
local ARRIVE, LEAVE, GONE = 2.0, 7.4, 8.9                    -- seconds: the beam comes on, the beam goes off, it is away
local S = .84                                                -- the saucer's size: 1 = 600 across
local function clamp(v, a, b) return max(a, min(b, v)) end
local function ease(k) k = clamp(k, 0, 1) return k * k * (3 - 2 * k) end
local function pop(k) k = clamp(k, 0, 1) local q = k - 1 return 1 + 2.7 * q ^ 3 + 1.7 * q ^ 2 end
-- take a prop away before the shot is over. It must also leave the shot's list: props are used again, and at the end
-- the shot would otherwise take away whatever somebody else has made of it by then
local function drop(run, p)
  p.remove()
  for i, x in ipairs(run.kept) do if x == p then table.remove(run.kept, i) break end end
end
local function camera()
  local c = Quick.camera()
  if not c then return 0, -36 end
  local r = c:GetCameraRotation()
  return r.Yaw, r.Pitch
end
-- where a point of the world is on the screen: -1..1 from the left edge to the right, and from the bottom to the top
local function on_screen(x, y, z)
  local c = Quick.camera()
  if not c then return 0, 0 end
  local l, r = c:GetCameraLocation(), c:GetCameraRotation()
  local yaw, pit = rad(r.Yaw), rad(r.Pitch)
  local dx, dy, dz = x - l.X, y - l.Y, z - l.Z
  local depth = max(1, dx * cos(pit) * cos(yaw) + dy * cos(pit) * sin(yaw) + dz * sin(pit))
  local t = tan(rad(c:GetFOVAngle() / 2))
  return (dy * cos(yaw) - dx * sin(yaw)) / (depth * t), (dz * cos(pit) - (dx * cos(yaw) + dy * sin(yaw)) * sin(pit)) / (depth * t * 9 / 16)
end
local function glow(run, model, color, power, o)             -- a shining prop that keeps its colour (on white, lamps bleach it)
  o.glow, o.power = color, power
  local p = run.prop(model, o)
  if p.m and p.m:IsValid() then p.m:SetTextureParameterValue(FName("MainColor"), assets.texture(zcore.root .. "/art/map/glow.png")) end
  return p
end
-- the tractor beam: a cone 100 long along X, 34 wide at the start and 100 at the far end, painted with soft light
local cone
do
  local n, m = 22, {name = "dex_ufo_cone", v = {}, n = {}, uv = {}, t = {}}
  for i = 0, n do
    local a = i / n * 2 * pi
    for _, e in ipairs({{0, 26, 0}, {100, 100, 1}}) do
      local k = #m.v + 1
      m.v[k] = {X = e[1], Y = cos(a) * e[2], Z = sin(a) * e[2]}
      m.n[k] = {X = 0, Y = cos(a), Z = sin(a)}
      m.uv[k] = {X = i / n, Y = e[3]}
    end
  end
  for i = 0, n - 1 do
    local b = i * 2
    for _, k in ipairs({0, 1, 3, 0, 3, 2, 0, 3, 1, 0, 2, 3}) do m.t[#m.t+1] = b + k end
  end
  cone = m
end

---------------------------------------------------------------- zombies going up
local function shrink(run, e, k)
  if e.rec and e.rec.creature then return end
  local m = e.z:IsValid() and e.z.Mesh
  if not (m and m:IsValid()) then return end
  if not run.small[e] then run.small[e] = m.RelativeScale3D.X end
  local s = run.small[e] * k
  m:SetRelativeScale3D({X = s, Y = s, Z = s})
end
local function unshrink(run, e)
  local s = run.small[e]
  if not s then return end
  run.small[e] = nil
  local m = e.z:IsValid() and e.z.Mesh
  if m and m:IsValid() then m:SetRelativeScale3D({X = s, Y = s, Z = s}) end
end
-- gone for good, and no body left behind: it dies far under the street (and still counts, for money and for jobs)
local function away(run, e)
  gear.free(e)
  unshrink(run, e)
  if not gear.alive(e) then return false end
  local l = e.z:K2_GetActorLocation()
  local x, y, z = l.X, l.Y, l.Z
  e.z:K2_SetActorLocation({X = x, Y = y, Z = -20000}, false, {}, true)
  if run.hit(e, 1000, {}) then return true end
  if gear.alive(e) then e.z:K2_SetActorLocation({X = x, Y = y, Z = z}, false, {}, true) end
  return false
end
local function coins(run, at)                                     -- their pocket change did not fit in the saucer
  run.pool = run.pool or FindFirstOf("BP_MoneyPool_C")
  local pool = run.pool
  if not (pool and pool:IsValid()) then return end
  local n = 0
  pool.PoolArray:ForEach(function(_, el)
    local m = el:get()
    if m:IsValid() and m.IsLive and m:K2_GetActorLocation().Z < -5000 then
      n = n + 1
      m:K2_SetActorLocation({X = at.X + cos(n * 2.4) * (50 + n * 18), Y = at.Y + sin(n * 2.4) * (50 + n * 18), Z = at.Z + 45}, false, {}, true)
    end
  end)
end

local function chirp(at, pitch) D.sound("Interface/Interface_Confirm_Meta", at, 1, pitch) end
local function refund(p)
  for _, rec in pairs(D.live) do
    if rec.def.id == "ufo" and rec.p:IsValid() and rec.p:GetAddress() == p:GetAddress() then
      local w = rec.p.EquippedWeapons[rec.slot + 1]
      if w and w:IsValid() then w.CurrentAmmo = min(w.MaxAmmo, w.CurrentAmmo + 1) end
    end
  end
end

local function fire(run, s)
  for _, r in ipairs(D.runs) do
    if r ~= run and r.id == "ufo" and not r.done and r.t < GONE then           -- one at a time: the money comes back
      refund(s.player)
      D.sound("Interface/Interface_Fail_Meta", s.at, 1, 1.3)
      return
    end
  end
  local floor_at = s.floor
  local first = D.aim(s, 1100, 320)
  local C = D.spot(first and first.x or s.at.X + s.dir.X * 480, first and first.y or s.at.Y + s.dir.Y * 480, s.at.Z)
  if not first then C = D.point(s, 480) end
  run.small = {}
  local risers, taken, going = {}, 0, 0
  local spot = {X = C.X, Y = C.Y}
  local side, hh = 1, 330
  do local sx = on_screen(C.X, C.Y, floor_at) side = sx >= 0 and 1 or -1 if abs(sx + side * .36) > .66 then side = -side end end
  local cyaw = camera()
  local rx, ry = -sin(rad(cyaw)), cos(rad(cyaw))              -- screen right
  local off = 420
  local hov = {X = spot.X + rx * side * off, Y = spot.Y + ry * side * off, Z = floor_at + hh}
  local pos = {X = hov.X + rx * side * 1800, Y = hov.Y + ry * side * 1800, Z = hov.Z + 250}

  local shadow = run.keep(D.patch({X = pos.X, Y = pos.Y, Z = floor_at + 6}, {0, 0, 0}, .55))
  local ship = run.prop("dex_ufo_saucer", {at = pos, scale = S})
  local lamps = {glow(run, "dex_ufo_lights", CYAN, 1.8, {at = pos, scale = S}), glow(run, "dex_ufo_lights", RED, 1.8, {at = pos, scale = S})}
  local dice = run.prop("dex_ufo_dice", {at = pos, scale = S * .95})
  local beam, foot
  local hum
  local blink, rings, swirl, grab, hurt_at, spin = 0, 0, 0, 0, 0, 0
  local last_x = pos.X

  chirp(s.from, 1.6)
  bus.after(.18, function() chirp(s.from, 1.6) end)
  fx.burst(s.from, {shape = "ring", color = LIME, glow = 4, count = 2, exact = true, size = 90, speed = 0, gravity = 0, life = .4, grow = 2.5, fade = true, every = .18})
  fx.flash(s.from, {color = LIME, power = 1.5, reach = 500, seconds = .3})

  run.ending = function()
    if hum then hum.stop() end
    for e in pairs(risers) do gear.free(e) unshrink(run, e) end
    for e in pairs(run.small) do unshrink(run, e) end
  end

  -- the hatch is under the edge that faces the beam's foot, so that whoever rides up stays in sight
  local function hatch()
    local dx, dy = spot.X - pos.X, spot.Y - pos.Y
    local d = max(1, sqrt(dx * dx + dy * dy))
    local k = min(255 * S, d) / d                             -- at the very rim, where the camera can see under it
    return pos.X + dx * k, pos.Y + dy * k
  end
  -- where the middle of the beam is at a height, from the street to the hatch
  local function along(k) local hx, hy = hatch() return spot.X + (hx - spot.X) * k, spot.Y + (hy - spot.Y) * k end

  local function beam_step(t, dt, belly)
    ---------------------------------------------------------- the beam
    local on = t >= ARRIVE and t < LEAVE + .15
    if on and not beam then
      beam = run.prop(cone, {at = pos, picture = pack.art("models/dex_ufo_beam.png"), tint = {.35, 1, .7, .17}, shadow = false})
      foot = run.keep(D.patch({X = spot.X, Y = spot.Y, Z = floor_at + 8}, {.35, 1, .6}, .5))
      hum = run.keep(gear.loop("Minigun/MinigunSpinLoop_Meta", spot, .9, .35))
      D.sound("ProtectiveShield/ProtectiveShield_Meta", spot, 1, .7)
      fx.flash({X = spot.X, Y = spot.Y, Z = floor_at + 90}, {color = {.4, 1, .7}, power = 3, reach = 900, seconds = .4})
      zcore.camera.shake(.6, .4)
    end
    if beam then
      local open = pop((t - ARRIVE) / .3) * (1 - ease((t - LEAVE) / .15))
      local hx, hy = hatch()
      local dx, dy, dz = spot.X - hx, spot.Y - hy, floor_at - belly
      local len = max(1, sqrt(dx * dx + dy * dy + dz * dz))
      beam.x, beam.y, beam.z = hx, hy, belly
      beam.yaw, beam.pitch = deg(atan(dy, dx)), deg(asin(dz / len))
      local wide = GRAB / 100 * open * (1 + .05 * sin(t * 23)) + .001
      beam.sx, beam.sy, beam.sz = len / 100, wide, wide
      foot.x, foot.y, foot.s = spot.X, spot.Y, 5.4 * open * (1 + .07 * sin(t * 17)) + .001
      rings = rings - dt
      if rings <= 0 and t < LEAVE then                         -- hoops of light running up it
        rings = .3
        local up = {X = -dx / len, Y = -dy / len, Z = -dz / len}
        fx.burst({X = spot.X, Y = spot.Y, Z = floor_at + 14}, {shape = "ring", ground = true, soft = true, fade = true, color = {.45, 1, .65}, glow = 2, alpha = .32, count = 1, exact = true, size = GRAB * 1.7, speed = len / .62, dir = up, spread = 0, gravity = 0, drag = 0, life = .58, grow = -.55, spin = 0})
        fx.flash({X = spot.X, Y = spot.Y, Z = floor_at + 80}, {color = {.35, 1, .65}, power = 1.2, reach = 700, seconds = .35})
      end
      swirl = swirl - dt
      if swirl <= 0 and t < LEAVE then                         -- litter going up with everybody
        swirl = .1
        local k, a = rnd() * .35, rnd() * 6.28
        local bx, by = along(k)
        fx.burst({X = bx + cos(a) * 140, Y = by + sin(a) * 140, Z = floor_at + 20 + (belly - floor_at) * k}, {shape = {"leaf", "paper", "spark"}, colors = {{.5, .9, .6}, {.9, .95, .8}, {.4, 1, .9}}, glow = 2.5, count = 3, clump = 3,
          dir = {X = -dx / len, Y = -dy / len, Z = -dz / len}, spread = .12, speed = {320, 520}, gravity = 0, drag = .3, life = {.4, .7}, size = {16, 32}, spin = {-600, 600}, rank = .7})
      end
      if not on then drop(run, beam) drop(run, foot) hum.stop() beam = nil end
    end
  end

  local function abduct(t, dt, belly)
    ---------------------------------------------------------- who it takes
    if t >= ARRIVE + .15 and t < LEAVE and taken < TAKES then
      grab = grab - dt
      if grab <= 0 then
        for _, e in ipairs(gear.near(spot, GRAB)) do
          if not risers[e] and not e.boss and gear.hold(e, RISE + 1.5) then
            risers[e] = {t = 0, turn = rnd() < .5 and -1 or 1}
            taken, grab = taken + 1, .2                       -- one after another: a queue for the sky
            D.sound("Zombie/ZombieLungeLowPitch_meta", {X = e.x, Y = e.y, Z = e.h}, .8, 1.3 + rnd() * .3)
            fx.burst({X = e.x, Y = e.y, Z = floor_at + 20}, {shape = "ring", ground = true, color = {.5, 1, .7}, glow = 4, count = 1, exact = true, size = 110, speed = 0, gravity = 0, life = .3, grow = 1.2, spin = 0, fade = true})
            break
          end
        end
      end
    end
    hurt_at = hurt_at - dt
    if hurt_at <= 0 and t >= ARRIVE and t < LEAVE then           -- too big to carry: it only gets cooked
      hurt_at = .25
      for _, e in ipairs(gear.near(spot, GRAB)) do
        if e.boss then
          run.hit(e, .25, {style = "energy"})
          fx.burst({X = e.x, Y = e.y, Z = e.h + 60}, {preset = "zap", colors = {{.4, 1, .7}, {.9, 1, .9}}, count = 6})
        end
      end
    end
    for e, r in pairs(risers) do
      if not gear.alive(e) then unshrink(run, e) risers[e] = nil
      else
        r.t = r.t + dt * (t >= LEAVE and 4 or 1)               -- leaving: hurry up
        local k = clamp(r.t / RISE, 0, 1)
        local up = k * k * (1.6 - .6 * k)
        local h = e.hold
        if h then
          local top = max(230, belly - floor_at - 40)            -- yanked clear of everybody's heads first, then the long ride
          h.lift = 200 * ease(r.t * 2.6) + (top - 200) * up + 8 * sin(t * 9 + r.turn)
          local tx, ty = along(clamp(h.lift / top, 0, 1) * (.75 + .25 * up))   -- as far along the beam as they are high: inside it all the way
          h.vx, h.vy = clamp((tx - e.x) * 9, -1500, 1500), clamp((ty - e.y) * 9, -1500, 1500)
          h.yaw = (h.yaw or 0) + r.turn * (160 + 620 * k) * dt
          h.roll, h.pitch = r.turn * (70 * k + 35 * sin(r.t * 11)), 30 * sin(r.t * 8)
          r.halo = (r.halo or 0) - dt
          if r.halo <= 0 then                                    -- a ring of light round each, so you see who is going
            r.halo = .11
            fx.burst({X = e.x, Y = e.y, Z = floor_at + h.lift + 25}, {shape = "ring", ground = true, color = {.6, 1, .25}, glow = 2.5, count = 1, exact = true, size = 105, speed = 0, gravity = 0, life = .14, grow = -.3, spin = 0, fade = true, rank = .8})
          end
          shrink(run, e, 1 - .45 * ease((k - .55) / .45))
        end
        if k >= 1 then
          local at = {X = e.x, Y = e.y, Z = belly - 30}
          risers[e] = nil
          if away(run, e) then run.coins = t + .12 end
          run.bloop = (run.bloop or 0) + 1
          D.sound("CoinPickup/CoinPickup_Meta", at, 1, .55 + run.bloop * .06)
          fx.burst(at, {preset = "stars", colors = {{.4, 1, .7}, {.9, 1, .9}}, count = 7, speed = {200, 420}})
          fx.burst(at, {shape = "ring", color = {.5, 1, .75}, glow = 4, count = 1, exact = true, size = 170, speed = 0, gravity = 0, life = .25, grow = -.6, spin = 0, fade = true})
        end
      end
    end
    if run.coins and t > run.coins then run.coins = nil coins(run, D.spot(spot.X, spot.Y, floor_at + 60)) end
  end

  run.tick = function(dt)
    local t = run.t
    local belly = pos.Z - 45 * S
    ---------------------------------------------------------- where the beam goes
    if t >= ARRIVE and t < LEAVE then
      local best, bd
      for _, e in ipairs(gear.crowd()) do
        if not risers[e] and not e.boss and (e.x - C.X) ^ 2 + (e.y - C.Y) ^ 2 < 750 ^ 2 then
          local d = (e.x - spot.X) ^ 2 + (e.y - spot.Y) ^ 2
          if not bd or d < bd then best, bd = e, d end
        end
      end
      if not best then for _, e in ipairs(gear.crowd()) do if e.boss and (e.x - C.X) ^ 2 + (e.y - C.Y) ^ 2 < 750 ^ 2 then best = e bd = (e.x - spot.X) ^ 2 + (e.y - spot.Y) ^ 2 break end end end
      local tx, ty
      if best and taken < TAKES then tx, ty = best.x, best.y
      else tx, ty = C.X + cos(t * 1.7) * 260, C.Y + sin(t * 2.3) * 200 end
      local dx, dy = tx - spot.X, ty - spot.Y
      local d = sqrt(dx * dx + dy * dy)
      local step = min(d, 330 * dt)
      if d > 1 then spot.X, spot.Y = spot.X + dx / d * step, spot.Y + dy / d * step end
    end

    ---------------------------------------------------------- where the saucer goes: up and beside its beam, on the screen
    local sx = on_screen(spot.X, spot.Y, floor_at)
    if abs(sx + side * .36) > .72 then side = -side end
    local _, sy = on_screen(hov.X, hov.Y, hov.Z)
    hh = clamp(hh + (sy > .56 and -250 or sy < .46 and 180 or 0) * dt, 250, 400)
    local ease_to = min(1, 2.4 * dt)
    hov.X = hov.X + (spot.X + rx * side * off - hov.X) * ease_to
    hov.Y = hov.Y + (spot.Y + ry * side * off - hov.Y) * ease_to
    hov.Z = floor_at + hh
    local stretch = 1
    if t < ARRIVE then                                          -- swoops in, overshoots, settles
      local k = clamp((t - .35) / (ARRIVE - .35), 0, 1)
      local q = k - 1
      local back = -(1.6 * q ^ 3 + .6 * q ^ 2)                -- 1 at the start, a little past 0, then 0
      pos.X, pos.Y, pos.Z = hov.X + rx * side * 1800 * back, hov.Y + ry * side * 1800 * back, hov.Z + 320 * back * back + 30 * sin(k * pi * 3) * (1 - k)
      stretch = 1 + .45 * max(0, back)
    elseif t < LEAVE + .7 then
      pos.X, pos.Y, pos.Z = hov.X, hov.Y, hov.Z + 14 * sin(t * 3.1)
    else                                                        -- and it is off
      local k = t - LEAVE - .7
      going = going + (600 + 5200 * k) * dt
      pos.X, pos.Y, pos.Z = hov.X - rx * side * going * .9, hov.Y - ry * side * going * .9, hov.Z + going * .45
      stretch = 1 + min(1.1, k * 2.4)
    end
    local side_speed = (rx * (pos.X - last_x) + ry * ((pos.Y - (run.last_y or pos.Y)))) / max(dt, .001)
    run.tilt = (run.tilt or 0) + (clamp(side_speed * .02, -16, 16) - (run.tilt or 0)) * min(1, 4 * dt)
    last_x, run.last_y = pos.X, pos.Y
    local yaw = cyaw + 180 + 16 * sin(t * 1.3) - side * 12
    ship.x, ship.y, ship.z, ship.yaw = pos.X, pos.Y, pos.Z, yaw
    ship.roll, ship.pitch = run.tilt + 3 * sin(t * 2.6), 3 * sin(t * 2.1)
    ship.sx, ship.sy, ship.sz = S, S * stretch, S / sqrt(stretch)
    spin = spin + (t < ARRIVE and 420 or 110) * dt
    for i, p in ipairs(lamps) do
      p.x, p.y, p.z, p.s = pos.X, pos.Y, pos.Z, S
      p.yaw, p.roll, p.pitch = yaw + spin + i * 25.7, ship.roll, ship.pitch
    end
    blink = blink - dt
    if blink <= 0 then
      blink = .22
      run.flip = not run.flip
      if lamps[1].tint then lamps[1].tint(run.flip and CYAN or LIME, 1.8) lamps[2].tint(run.flip and RED or {1, .6, 0}, 1.8) end
    end
    local ya = rad(yaw)
    dice.x, dice.y, dice.z = pos.X + cos(ya) * 292 * S, pos.Y + sin(ya) * 292 * S, pos.Z - 2
    dice.yaw, dice.roll = yaw, sin(t * 4.3) * 17 - side_speed * .03
    shadow.x, shadow.y = pos.X, pos.Y
    shadow.s = 6.6 * S * clamp(1.4 - (pos.Z - floor_at) / 1000, .3, 1)
    if t < .35 then return end
    if not run.heard then run.heard = true D.sound("Helicopter/Helicopter_Dropoff_Meta", C, 1, 1.7) end

    beam_step(t, dt, belly)
    abduct(t, dt, belly)

    ---------------------------------------------------------- what they do not want
    if t >= LEAVE + .15 and not run.flamingo then
      run.flamingo = true
      D.sound("Grenade/GrenadeThrow_Meta", spot, 1, .6)
      fx.burst({X = pos.X, Y = pos.Y, Z = belly}, {mesh = "Flamingo", count = 1, exact = true, size = 2.3, speed = {200, 240}, up = .9, gravity = 1100, floor = floor_at + 4, bounce = .4, stay = 3.5, life = {1.6, 1.6}, spin = {300, 420}})
      fx.burst({X = pos.X, Y = pos.Y, Z = belly}, {preset = "dust", count = 8, color = {.3, .3, .3}, colors = {{.3, .3, .3}}, gravity = -90, size = {60, 110}})
    end
    if t >= LEAVE + .45 and not run.honk then run.honk = true chirp(pos, .55) chirp(pos, .55) end
    if t >= LEAVE + .7 then
      run.trail = (run.trail or 0) - dt
      if run.trail <= 0 then
        run.trail = .03
        fx.burst({X = pos.X, Y = pos.Y, Z = pos.Z}, {shape = "streak", soft = true, fade = true, color = {.5, 1, .9}, glow = 3, count = 3, clump = 3, wide = 2, size = {120, 220}, speed = 60, gravity = 0, life = .25, spin = 0})
        if not run.zoom then run.zoom = true D.sound("Helicopter/HelicopterTakeoff_Meta", spot, 1, 1.9) end
      end
    end
    if t >= GONE then return run.over() end
  end
end

D.gun("ufo", {
  name = "UFO Key Fob", title = "Pre-Owned Mothership Key Fob", price = 50000, ammo = 3, rate = .6, base = "Pistol", scale = 1.2,
  model = "dex_ufo", icon = "dex_ufo", color = LIME,
  pitch = "Found it in a couch on Mars. Press it, somebody's UFO shows up. They still making payments.",
  does = "A UFO flies in, sweeps the area with its beam and takes zombies away for good.",
  facts = {{"Takes", "14 zombies"}, {"Owners", "Three"}},
  fire = fire,
})
