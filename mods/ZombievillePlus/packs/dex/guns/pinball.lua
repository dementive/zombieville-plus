-- Hyper-Elastic Meteor Pinball Howitzer: a glowing meteor ricochets from zombie to zombie, scoring points like a pinball table.
local zcore, pack, D = ...
local gear, bus, fx, ui = zcore.gear, zcore.bus, zcore.fx, zcore.ui
local camera = require("zcore.camera")
local sqrt, atan, deg, rad, sin, cos, min, max, abs, rnd, pi, floor = math.sqrt, math.atan, math.deg, math.rad, math.sin, math.cos, math.min, math.max, math.abs, math.random, math.pi, math.floor
local DAMAGE, BOUNCES = 1.05, 9
local SPEED, REACH = 1500, 850                                -- units a second, how far it will jump to the next one
local NEON = {{1, .45, .08}, {1, .12, .6}, {.15, .85, 1}, {1, .85, .1}, {.4, 1, .2}}
local SCORE = {100, 250, 500, 1000, 2500, 5000, 10000, 25000, 50000}

local function points(n) local s = tostring(n) return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")) end

local function clear_way(x, y, z, tx, ty)
  local d = sqrt((tx - x) ^ 2 + (ty - y) ^ 2)
  if d < 80 then return true end
  return gear.wall({X = x, Y = y, Z = z}, deg(atan(ty - y, tx - x)), d) >= d - 50
end

-- the next one: somebody not hit yet first, then anybody but the one just left
local function next_one(b)
  local best, score
  for _, e in ipairs(gear.crowd()) do
    if e ~= b.last and not e.dex_gone then
      local d = sqrt((e.x - b.x) ^ 2 + (e.y - b.y) ^ 2)
      local v = d + (b.hit[e] or 0) * 2000 + (d < 140 and 250 or 0)
      if d < REACH and (not score or v < score) and clear_way(b.x, b.y, b.floor + 70, e.x, e.y) then best, score = e, v end
    end
  end
  return best
end

-- a neon line where it has been, so that the whole zigzag can be read from above
local function line(run, b, x, y)
  local dx, dy = x - b.sx, y - b.sy
  local d = sqrt(dx * dx + dy * dy)
  if d < 30 then return end
  local c = NEON[(b.n % #NEON) + 1]
  local p = D.light({X = b.sx, Y = b.sy, Z = b.floor + 14}, c, .95)
  run.keep(p)
  p.yaw, p.sx, p.sy, p.sz = deg(atan(dy, dx)), d / 100, .85, .05
  b.lines[#b.lines+1] = {p = p, t = 0}
end

local function bumper(b, at, c, k)
  fx.burst({X = at.X, Y = at.Y, Z = b.floor + 8}, {shape = "ring", ground = true, color = c, glow = 7, count = 1, size = 110, speed = 0, gravity = 0, spin = 0, life = .45, grow = 2.4 + k * .12})
  fx.burst(at, {shape = "star5", colors = {c, {1, 1, .8}}, glow = 4, count = 10, size = {20, 40}, speed = {260, 560}, gravity = 700, life = {.4, .7}})
  fx.burst(at, {shape = "pow", color = c, glow = 2.5, count = 1, size = 150 + k * 14, speed = 0, gravity = 0, spin = 0, life = .18, grow = .6})
  fx.flash(at, {color = c, power = 1.8, seconds = .2})
end

local function finish(run, b)
  b.done = true
  local at = {X = b.x, Y = b.y, Z = b.floor + 90}
  if b.n >= 3 then
    local big = b.n >= BOUNCES
    fx.burst(at, {shape = "coin", colors = {{1, .82, .2}, {1, .93, .5}}, glow = 2.2, count = big and 48 or 18, clump = 3, size = {22, 36}, speed = {250, 700}, up = 2, gravity = 1100, life = {.9, 1.6}, floor = b.floor + 4, bounce = .4, spin = {-500, 500}})
    fx.burst(at, {shape = "confetti", colors = NEON, glow = 2, count = big and 36 or 12, clump = 3, size = {18, 30}, speed = {200, 620}, up = 2, gravity = 500, drag = 2, life = {1, 1.8}, sway = 80})
    ui.pop({X = b.x, Y = b.y, Z = b.floor + 150}, (big and "JACKPOT!  " or "SCORE  ") .. points(b.total), {color = {1, .82, .15}, size = big and 54 or 36, seconds = big and 1.8 or 1.2, up = 60})
    D.sound(big and "Money/Money_Large_Meta" or "Money/Money_Medium_Meta", at, 1, 1.1)
    if big then D.sound("Applause/Applause_Meta", at, .7, 1) camera.shake(.6, .25) end
  else
    ui.pop(at, "TILT", {color = {1, .3, .2}, size = 34, seconds = 1})
    D.sound("Buzzer/Buzzer_Meta", at, .6, 1.2)
  end
  fx.burst(at, {preset = "sparks", count = 20, clump = 2})
  b.ball.remove()
  b.spot.remove()
end

local function smash(run, b, e)
  b.n = b.n + 1
  local n = b.n
  local c = NEON[(n % #NEON) + 1]
  local at = {X = e.x, Y = e.y, Z = b.floor + 80}
  line(run, b, e.x, e.y)
  b.sx, b.sy = e.x, e.y
  b.hit[e], b.last = (b.hit[e] or 0) + 1, e
  local from = {X = b.fx, Y = b.fy, Z = b.floor}                 -- thrown on along the ball's way
  run.hit(e, DAMAGE, {from = from, speed = 560, up = 380, fly = 340})
  local add = SCORE[n] or SCORE[#SCORE]
  b.total = b.total + add
  ui.pop(at, points(add), {color = c, size = 26 + n * 3, seconds = .9, up = 110})
  bumper(b, at, c, n)
  D.sound("Interface/Interface_Confirm_Meta", at, 1, .75 + n * .12)
  D.sound("CoinPickup/CoinPickup_Meta", at, .6, .8 + n * .1)
  camera.shake(.12 + n * .025, .12)
  b.ball.tint(c, 2.4)
  b.spot.look("TintColorAndOpacity", 1)
end

-- where the next jump goes: a zombie, or a skip along the ground
local function aim(run, b)
  b.from = {x = b.x, y = b.y, z = b.z}
  b.fx, b.fy, b.t = b.x, b.y, 0
  b.target = next_one(b)
  if b.target then
    b.skips = 0
    local d = sqrt((b.target.x - b.x) ^ 2 + (b.target.y - b.y) ^ 2)
    b.long, b.arc = max(.17, d / SPEED), 90 + min(130, d * .25)
    b.yaw = deg(atan(b.target.y - b.y, b.target.x - b.x))
  else
    b.skips = b.skips + 1
    local free = gear.wall({X = b.x, Y = b.y, Z = b.floor + 60}, b.yaw, 330)
    if free < 300 then b.yaw = b.yaw + 180 + rnd(-50, 50) free = gear.wall({X = b.x, Y = b.y, Z = b.floor + 60}, b.yaw, 330) end
    local d = max(40, min(280, free - 40))
    b.goal = {x = b.x + cos(rad(b.yaw)) * d, y = b.y + sin(rad(b.yaw)) * d}
    b.long, b.arc = .27, 120
  end
end

local function step(run, b, dt)
  b.t = b.t + dt
  local k = min(1, b.t / b.long)
  local e = b.target
  if e and (not gear.alive(e) or e.dex_gone) then b.goal, b.target, e = {x = e.x, y = e.y}, nil, nil end
  local tx, ty = e and e.x or b.goal.x, e and e.y or b.goal.y
  local tz = e and b.floor + 70 or b.floor + 30
  b.x, b.y = b.from.x + (tx - b.from.x) * k, b.from.y + (ty - b.from.y) * k
  b.z = b.from.z + (tz - b.from.z) * k + sin(pi * k) * b.arc
  local ball = b.ball
  ball.x, ball.y, ball.z = b.x, b.y, b.z
  ball.yaw, ball.pitch, ball.roll = ball.yaw + 500 * dt, ball.pitch - 800 * dt, ball.roll + 300 * dt
  ball.s = 1.6 + .18 * sin(run.t * 30)
  b.spot.x, b.spot.y = b.x, b.y
  b.trail = b.trail - dt
  if b.trail <= 0 then
    b.trail = .022
    local c = NEON[(b.n % #NEON) + 1]
    fx.burst({X = b.x, Y = b.y, Z = b.z}, {shape = "glow", soft = true, fade = true, color = c, glow = 2.4, count = 1, size = 125, speed = 0, gravity = 0, spin = 0, life = .28})
    fx.burst({X = b.x, Y = b.y, Z = b.z}, {shape = "ember", color = {1, .65, .15}, glow = 8, count = 1, size = {14, 26}, speed = {40, 140}, gravity = 300, life = {.3, .6}, rank = .7})
  end
  if k >= 1 then
    if e then smash(run, b, e)
    else
      line(run, b, b.x, b.y)
      b.sx, b.sy = b.x, b.y
      fx.burst({X = b.x, Y = b.y, Z = b.floor + 8}, {preset = "shock", color = {1, .8, .4}})
      D.sound("Grenade/GrenadeBounceMeta", {X = b.x, Y = b.y, Z = b.z}, 1, 1.3)
    end
    if b.n >= BOUNCES or b.skips >= 2 or run.t > 7 then finish(run, b) else aim(run, b) end
  end
end

D.gun("pinball", {
  name = "Pinball Howitzer", title = "Hyper-Elastic Meteor Pinball Howitzer", price = 35000, ammo = 14, rate = 1, base = "Deagle",
  model = "dex_pinball", icon = "dex_pinball", color = {1, .4, .1},
  pitch = "Real meteor. Bounces off nine people and apologizes to none. My cousin kept score till he got hit.",
  does = "A glowing ball ricochets from zombie to zombie, scoring points.",
  facts = {{"Bounces", "9"}, {"Apologies", "0"}},
  fire = function(run, s)
    local from = {X = s.from.X, Y = s.from.Y, Z = s.floor + 90}
    local ball = run.prop("dex_pinball_ball", {at = from, glow = NEON[1], power = 2.4})
    local spot = D.patch({X = from.X, Y = from.Y, Z = s.floor + 9}, {1, .55, .15}, .7)
    run.keep(spot)
    spot.s = 2.4
    local b = {ball = ball, spot = spot, x = from.X, y = from.Y, z = from.Z, sx = from.X, sy = from.Y, floor = s.floor, yaw = s.yaw, n = 0, total = 0, skips = 0, trail = 0, hit = {}, lines = {}}
    local first = D.aim(s, 1000, 200)
    b.from, b.fx, b.fy, b.t = {x = from.X, y = from.Y, z = from.Z}, from.X, from.Y, 0
    if first and not first.dex_gone and clear_way(from.X, from.Y, s.floor + 70, first.x, first.y) then
      b.target = first
      b.long, b.arc = max(.15, first.d / SPEED), 70
    else
      local p = D.point(s, 700)
      b.goal, b.long, b.arc = {x = p.X, y = p.Y}, .45, 100
    end
    fx.burst(from, {preset = "sparks", count = 16})
    fx.flash(from, {color = {1, .55, .15}, power = 2, seconds = .2})
    D.sound("RocketLauncher/RPG_Fire_Meta", s.at, .5, 1.5)
    run.ball = b
    run.tick = function(dt)
      gear.crowd()                                                -- puts e.x and e.y where the zombies are now
      if not b.done then step(run, b, dt) end
      local left = false
      for i = #b.lines, 1, -1 do
        local l = b.lines[i]
        l.t = l.t + dt
        local k = l.t / 2
        if k >= 1 then l.p.remove() table.remove(b.lines, i)
        else left = true l.p.sy = .85 * (1 - k * k) * (1 + .5 * max(0, 1 - l.t * 8)) end
      end
      if b.done and not left then run.over() end
    end
  end,
})
