-- Heavyweight Cosmic Backhand Transmitter: the actual hand of the universe reaches out of a hole in the sky (suit, shirt cuff,
-- gold watch), raises itself over the spot you point at, and slaps it. Then it wipes the street, gives a thumbs up and leaves.
local zcore, pack, D = ...
local gear, bus, fx, assets = zcore.gear, zcore.bus, zcore.fx, require("zcore.assets")
local Quick = require("zcore.quick")
local min, max, floor, sqrt, sin, cos, atan, rad, deg, abs, rnd, pi = math.min, math.max, math.floor, math.sqrt, math.sin, math.cos, math.atan, math.rad, math.deg, math.abs, math.random, math.pi
local VIOLET, PINK, CYAN = {.55, .18, 1}, {1, .2, .7}, {.2, .75, 1}
local REACH, DOES = 300, 3                                   -- how wide the slap is, what it does
local S = 1.18                                               -- the hand's size: 1 = 520 from wrist to finger tips
local SLAP = 1.12                                            -- seconds: it lands. The second before is the warning.
local SWEEP, LIFT, THUMB, BYE, GONE = 1.6, 2.05, 2.3, 3.15, 3.6
local function clamp(v, a, b) return max(a, min(b, v)) end
local function ease(k) k = clamp(k, 0, 1) return k * k * (3 - 2 * k) end
local function pop(k) k = clamp(k, 0, 1) local q = k - 1 return 1 + 2.7 * q ^ 3 + 1.7 * q ^ 2 end
local function mix(a, b, k) return a + (b - a) * k end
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
local function glow(run, model, color, power, o)             -- a shining prop that keeps its colour (on white, lamps bleach it)
  o.glow, o.power = color, power
  local p = run.prop(model, o)
  if p.m and p.m:IsValid() then p.m:SetTextureParameterValue(FName("MainColor"), assets.texture(zcore.root .. "/art/map/glow.png")) end
  return p
end
-- the shape of the hand, flat on the floor, 100 wide; the picture's top (the wrist) is at -X
local flat = {name = "dex_hand_flat", v = {{X = -50, Y = -50, Z = 0}, {X = -50, Y = 50, Z = 0}, {X = 50, Y = 50, Z = 0}, {X = 50, Y = -50, Z = 0}},
  uv = {{X = 0, Y = 0}, {X = 1, Y = 0}, {X = 1, Y = 1}, {X = 0, Y = 1}}, n = {}, t = {0, 1, 2, 0, 2, 3, 0, 2, 1, 0, 3, 2}}
for i = 1, 4 do flat.n[i] = {X = 0, Y = 0, Z = 1} end
local PRINT = 6.8 * S                                        -- the picture shows 680 units of the model

-- the spot with the most company, among those ahead
local function crowded(s)
  local best, most
  for i, e in ipairs(D.lane(s, 1100, 330)) do
    if i > 12 then break end
    local n = #gear.near({X = e.x, Y = e.y}, REACH * .8)
    if e.boss then n = n + 3 end
    if not most or n > most then best, most = e, n end
  end
  if not best then return D.point(s, 500) end
  local x, y, n = 0, 0, 0                                     -- the middle of that bunch
  for _, e in ipairs(gear.near({X = best.x, Y = best.y}, REACH * .8)) do x, y, n = x + e.x, y + e.y, n + 1 end
  if n == 0 then return D.spot(best.x, best.y, s.at.Z) end
  return D.spot(x / n, y / n, s.at.Z)
end

local function fire(run, s)
  local C = crowded(s)
  local floor_at = s.floor
  local at = {X = C.X, Y = C.Y, Z = floor_at}
  local cyaw, cpitch = camera()
  local rx, ry = -sin(rad(cyaw)), cos(rad(cyaw))              -- screen right
  local fwd_x, fwd_y = cos(rad(cyaw)), sin(rad(cyaw))         -- up the screen
  -- the arm comes in from the side and from the top of the screen: from your far side, unless that is off the screen
  local across = (C.X - s.at.X) * rx + (C.Y - s.at.Y) * ry
  local side = across >= -40 and 1 or -1
  if abs(across) > 300 then side = -side end
  local fx_, fy_ = -rx * side - fwd_x * .55, -ry * side - fwd_y * .55              -- where the fingers point
  local yaw = deg(atan(fy_, fx_))
  local function from(out, up, back) return {X = at.X + rx * side * out + fwd_x * (back or 0), Y = at.Y + ry * side * out + fwd_y * (back or 0), Z = floor_at + up} end
  local door = from(500, 250, 300)

  local portal = glow(run, "dex_hand_ring", VIOLET, 1.15, {at = door, yaw = yaw, pitch = 66, scale = .01})
  local portal2 = glow(run, "dex_hand_ring", CYAN, 1.0, {at = door, yaw = yaw, pitch = 66, scale = .01})
  local shadow = run.prop(flat, {at = {X = at.X, Y = at.Y, Z = floor_at + 7}, yaw = yaw, scale = .1, picture = pack.art("models/dex_hand_print.png"), tint = {.03, 0, .08, .3}, shadow = false})
  local hand, thumb
  local landed, swept, sparkle, ticks = false, false, 0, 0
  local flicked = {}

  D.sound("ArcRifle/ArcRiflePowerUp_Meta", at, 1, .45)
  fx.burst(s.from, {shape = "ring", color = PINK, glow = 4, count = 3, exact = true, size = 80, speed = 900, dir = {X = s.dir.X, Y = s.dir.Y, Z = .35}, spread = .02, gravity = 0, drag = 1, life = .45, grow = 2, spin = 200, every = .07, fade = true})
  fx.flash(s.from, {color = PINK, power = 1.5, reach = 500, seconds = .3})

  local function slap()
    landed = true
    local hit_at = {X = at.X, Y = at.Y, Z = floor_at + 60}
    zcore.camera.shake(3, .8)
    D.sound("BaseballBat/BaseballBat_Hit_Meta", hit_at, 1, .4)
    D.sound("Weather/Thunder_Meta", hit_at, 1, 1.5)
    D.sound("RocketLauncher/RPG_Explosion_Meta", hit_at, .9, .8)
    fx.flash(hit_at, {color = {.75, .4, 1}, power = 6, reach = 1600, seconds = .5})
    -- everybody under it
    local dead_or_flung = 0
    for _, e in ipairs(gear.near(at, REACH)) do
      local ox, oy = e.x - at.X, e.y - at.Y
      local l = max(sqrt(ox * ox + oy * oy), 1)
      local dx, dy = ox / l - rx * side * .7, oy / l - ry * side * .7              -- out, and the way the hand is going
      local k = max(sqrt(dx * dx + dy * dy), .2)
      run.hit(e, DOES, {from = {X = e.x - dx / k * 100, Y = e.y - dy / k * 100}, speed = 1100, fly = 600, up = 650})
      fx.burst({X = e.x, Y = e.y, Z = floor_at + 120}, {preset = "stars", count = 4, speed = {300, 560}})
      dead_or_flung = dead_or_flung + 1
    end
    fx.burst({X = at.X, Y = at.Y, Z = floor_at + 14}, {preset = "shock", color = {1, .9, 1}, glow = 5, size = 260, grow = 3.6, life = .4})
    fx.burst({X = at.X, Y = at.Y, Z = floor_at + 20}, {preset = "shock", color = VIOLET, glow = 6, size = 160, grow = 6, life = .6})
    for i = 0, 21 do                                            -- a wall of dust all the way round
      local a = i / 22 * 2 * pi
      fx.burst({X = at.X + cos(a) * 240, Y = at.Y + sin(a) * 240, Z = floor_at + 40}, {preset = "dust", count = 3, clump = 3, exact = true, alpha = .45, dir = {X = cos(a), Y = sin(a), Z = .25}, spread = .2, speed = {380, 640}, drag = 3.5, size = {90, 160}, life = {.55, 1}})
    end
    fx.burst(hit_at, {shape = {"star5", "spark"}, colors = {{1, .95, .5}, PINK, CYAN, {1, 1, 1}}, glow = 5, count = 27, clump = 3, radius = 270, speed = {380, 900}, up = .9, gravity = 900, life = {.5, 1}, size = {20, 44}})
    fx.burst({X = at.X, Y = at.Y, Z = floor_at + 260}, {shape = "pow", color = {1, .85, .2}, glow = 2, count = 1, exact = true, size = 310, speed = 0, gravity = 0, life = .22, spin = 0, grow = .35})
    fx.splat({X = at.X, Y = at.Y, Z = floor_at + 4}, {shape = "cracks", color = {.04, .02, .06}, size = 720, life = 12, wet = .1})
    fx.splat({X = at.X, Y = at.Y, Z = floor_at + 6}, {shape = pack.art("models/dex_hand_print.png"), color = {.075, .012, .17}, size = 100 * PRINT, turn = yaw, alpha = .85, life = 11, wet = .5})
  end

  run.tick = function(dt)
    local t = run.t
    ---------------------------------------------------------- the hole it comes out of
    local open = pop(t / .25) * (1 - ease((t - GONE + .3) / .3))
    portal.s, portal2.s = max(.01, .66 * open), max(.01, .48 * open)
    portal.roll, portal2.roll = 0, 0
    portal.yaw, portal2.yaw = yaw + sin(t * 7) * 5, yaw - sin(t * 9) * 8
    portal.pitch, portal2.pitch = 66 + sin(t * 5) * 4, 66 - sin(t * 6) * 6
    sparkle = sparkle - dt
    if sparkle <= 0 and t < GONE - .3 then
      sparkle = .08
      local a = rnd() * 6.28
      fx.burst({X = door.X + rx * cos(a) * 190, Y = door.Y + ry * cos(a) * 190, Z = door.Z + sin(a) * 180}, {shape = {"star5", "spark"}, colors = {{1, 1, 1}, PINK, CYAN, VIOLET}, glow = 5, count = 3, clump = 3, wide = 1.5, speed = {30, 90}, gravity = 0, life = {.35, .7}, size = {18, 40}, rank = .7})
    end

    ---------------------------------------------------------- the hand
    local p, pitch, roll, size, squash = nil, 0, 0, S, 1
    local wind = from(190, 300, 140)
    if t < .18 then p = door size = .01
    elseif t < .7 then                                          -- out of the hole and up
      local k = ease((t - .18) / .52)
      p = {X = mix(door.X, wind.X, k), Y = mix(door.Y, wind.Y, k), Z = mix(door.Z, wind.Z, k) + sin(k * pi) * 60}
      size = mix(.25, S, pop((t - .18) / .45))
      pitch = mix(5, 30, k)
    elseif t < SLAP - .14 then                                  -- hold it... hold it
      local k = (t - .7) / (SLAP - .84)
      p = {X = wind.X + rx * side * 50 * ease(k) + (rnd() - .5) * 8, Y = wind.Y + ry * side * 50 * ease(k) + (rnd() - .5) * 8, Z = wind.Z + 50 * ease(k)}
      pitch, roll = 30 + 14 * ease(k), side * 6 * sin(t * 40)
    elseif t < SLAP then                                        -- SLAP
      local k = ((t - SLAP + .14) / .14) ^ 2
      local top = from(220, 350, 160)
      p = {X = mix(top.X, at.X, k), Y = mix(top.Y, at.Y, k), Z = mix(top.Z, floor_at - 4, k)}
      pitch = mix(44, 0, k)
    elseif t < SWEEP then                                       -- presses, grinds a little
      local a = t - SLAP
      p = {X = at.X + sin(a * 46) * 9 * max(0, 1 - a * 3), Y = at.Y + cos(a * 39) * 9 * max(0, 1 - a * 3), Z = floor_at - 4}
      squash = 1 - .38 * max(0, 1 - a / .22) + .06 * sin(a * 30) * max(0, 1 - a * 2.2)
      size = S * (1 + .08 * max(0, 1 - a / .2))
    elseif t < LIFT then                                        -- the backhand: wipes the street on its way back
      local k = ease((t - SWEEP) / (LIFT - SWEEP))
      p = from(280 * k, 30 + 40 * sin(k * pi), 160 * k)
      roll = side * 26 * sin(k * pi)
      pitch = -8 * sin(k * pi)
      if not swept then swept = true D.sound("IceSword/IceSwordSwing_Meta", p, 1, .45) end
    elseif t < THUMB then
      local k = ease((t - LIFT) / (THUMB - LIFT))
      local up = from(40, 165, 30)
      local a = from(280, 30, 160)
      p = {X = mix(a.X, up.X, k), Y = mix(a.Y, up.Y, k), Z = mix(a.Z, up.Z, k)}
      size = S * (1 - .45 * k)
      pitch = 20 * k
    end

    if p then
      if not hand then hand = run.prop("dex_hand_slap", {at = p, scale = .01, yaw = yaw}) end
      hand.x, hand.y, hand.z, hand.yaw, hand.pitch, hand.roll = p.X, p.Y, p.Z, yaw, pitch, roll
      hand.sx, hand.sy, hand.sz = size, size, size * squash
    elseif hand then
      drop(run, hand) hand = nil
    end

    ---------------------------------------------------------- the warning: its shadow grows where it will land
    if t < SLAP then
      local k = ease(t / (SLAP - .1))
      shadow.s = PRINT * (.35 + .65 * k)
      ticks = ticks - dt
      if ticks <= 0 then
        ticks = .26
        D.sound("CountdownBeep/CountdownBeep_Meta", at, .7, .6 + t * .7)
        fx.burst({X = at.X, Y = at.Y, Z = floor_at + 12}, {shape = "ring", ground = true, color = PINK, glow = 1.2, alpha = .3, count = 1, exact = true, size = REACH * 2.2, speed = 0, gravity = 0, life = .26, grow = -.45, spin = 0, fade = true, soft = true})
      end
      if shadow.m and shadow.m:IsValid() then shadow.m:SetVectorParameterValue(FName("TintColorAndOpacity"), {R = .05, G = 0, B = .12, A = .25 + .45 * k}) end
    elseif not landed then
      drop(run, shadow)
      slap()
    end

    if t >= SWEEP and t < LIFT and hand then                    -- whoever is still in the way of the wipe
      for _, e in ipairs(gear.near({X = hand.x, Y = hand.y}, 270)) do
        if not flicked[e] then
          flicked[e] = true
          gear.push(e, {X = rx * side, Y = ry * side}, 900, {dir = true, up = 380, spin = 600})
          fx.burst({X = e.x, Y = e.y, Z = e.h + 40}, {preset = "stars", count = 4})
          D.sound("BaseballBat/BaseballBat_Hit_Meta", {X = e.x, Y = e.y, Z = e.h}, .9, 1.1)
        end
      end
    end

    ---------------------------------------------------------- the universe approves
    if t >= THUMB - .05 and t < GONE - .25 then
      local up = from(40, 165, 30)
      if not thumb then
        thumb = run.prop("dex_hand_thumb", {at = up, scale = .01})
        fx.burst(up, {preset = "stars", colors = {{1, .9, .4}, {1, 1, 1}}, count = 16, clump = 2, speed = {400, 700}, gravity = 300})
        D.sound("Applause/NewRecord_Meta", up, .8, 1.2)
      end
      local k = ease((t - BYE) / (GONE - .25 - BYE))
      thumb.x, thumb.y, thumb.z = mix(up.X, door.X, k), mix(up.Y, door.Y, k), mix(up.Z, door.Z, k) + 14 * sin(t * 6)
      thumb.s = max(.01, .95 * S * pop((t - THUMB + .05) / .3) * (1 - .8 * k))
      thumb.yaw, thumb.pitch, thumb.roll = cyaw + 180 - side * 32, 6, sin(t * 5) * 7 * side   -- knuckles to you, thumb up
    elseif thumb then drop(run, thumb) thumb = nil end
    if t >= GONE then
      fx.burst(door, {preset = "stars", colors = {PINK, CYAN, {1, 1, 1}}, count = 14, clump = 2, speed = {260, 520}, gravity = 0, drag = 3})
      D.sound("Interface/Interface_Next_Meta", door, .8, .7)
      return run.over()
    end
  end
end

D.gun("hand", {
  name = "Cosmic Backhand", title = "Heavyweight Cosmic Backhand Transmitter", price = 45000, ammo = 6, rate = .65, base = "Revolver",
  model = "dex_hand", icon = "dex_hand", color = VIOLET,
  pitch = "That is the actual hand of the universe. It owes me a favor. It slaps in all nine dimensions.",
  does = "A giant glowing hand comes out of the sky and slaps the spot you point at.",
  facts = {{"Dimensions", "All nine"}, {"Hands", "One. Big."}},
  fire = fire,
})
