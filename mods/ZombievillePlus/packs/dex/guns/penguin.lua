-- Semi-Automatic Tactical Penguin Dispenser: a penguin flies out, salutes, drops on its belly, slides after a zombie and blows up.
local zcore, pack, D = ...
local gear, bus, fx, ui = zcore.gear, zcore.bus, zcore.fx, zcore.ui
local camera = require("zcore.camera")
local sqrt, atan, deg, rad, sin, cos, min, max, abs, rnd, pi = math.sqrt, math.atan, math.deg, math.rad, math.sin, math.cos, math.min, math.max, math.abs, math.random, math.pi
local DAMAGE, RADIUS = 1.2, 220
local OUT, SALUTE = .42, .5                                  -- out of the tube, and a salute before he goes
local TOP, PATIENCE = 430, 5                                -- top sliding speed, seconds before he gives up and goes off where he is
local ICE = {.65, .9, 1}

local claimed = setmetatable({}, {__mode = "k"})              -- zombie -> penguins after it, so that they spread out
local function choose(x, y, yaw)
  local best, score
  for _, e in ipairs(gear.crowd()) do
    if not e.dex_gone then
      local dx, dy = e.x - x, e.y - y
      local d = sqrt(dx * dx + dy * dy)
      local turn = abs((deg(atan(dy, dx)) - yaw + 180) % 360 - 180)
      local v = d + turn * 3 + (claimed[e] or 0) * 500
      if d < 1500 and (not score or v < score) then best, score = e, v end
    end
  end
  return best
end
local function claim(b, e)
  if b.target then claimed[b.target] = max(0, (claimed[b.target] or 1) - 1) end
  b.target = e
  if e then claimed[e] = (claimed[e] or 0) + 1 end
end

local function boom(run, b)
  local p = b.p
  local at = {X = p.x, Y = p.y, Z = b.floor + 60}
  claim(b, nil)
  p.remove()
  if b.mark then b.mark.remove() end
  b.done = true
  fx.play("NS_Explosion", at, {scale = .75})
  fx.burst(at, {shape = "pow", color = {1, .75, .2}, glow = 3, count = 1, size = 320, speed = 0, gravity = 0, spin = 0, life = .2, grow = .9})
  fx.burst(at, {shape = {"cloud", "puff2"}, soft = true, fade = true, color = {.92, .96, 1}, count = 14, clump = 2, size = {90, 150}, speed = {220, 520}, up = .4, gravity = -40, drag = 4.5, life = {.45, .9}, grow = .8})
  fx.burst(at, {shape = "flake", colors = {ICE, {1, 1, 1}}, glow = 3, count = 18, clump = 2, size = {18, 34}, speed = {300, 700}, gravity = 500, life = {.5, 1}})
  fx.burst(at, {shape = "feather", colors = {{.06, .07, .10}, {.10, .11, .15}, {.9, .9, .9}}, count = 12, size = {22, 34}, speed = {160, 480}, up = 1.6, gravity = 260, drag = 2.4, life = {1, 1.8}, sway = 100, floor = b.floor + 3})
  fx.burst({X = at.X, Y = at.Y, Z = b.floor + 8}, {shape = "ring", ground = true, color = {.75, .92, 1}, glow = 5, count = 1, size = 90, speed = 0, gravity = 0, life = .4, grow = RADIUS * 2.2 / 90 - 1, spin = 0})
  -- the helmet survives him
  fx.burst({X = at.X, Y = at.Y, Z = b.floor + 90}, {shape = "star5", color = {1, .8, .2}, glow = 3, count = 6, size = {20, 34}, speed = {250, 450}, up = 2, gravity = 900, life = {.6, 1}})
  fx.flash(at, {color = {1, .65, .3}, power = 3, seconds = .28, reach = 900})
  fx.splat({X = at.X, Y = at.Y, Z = b.floor}, {shape = "scorch", color = {.05, .05, .07}, size = 190, life = 9, wet = 0})
  camera.shake(.55, .22)
  D.sound("RocketLauncher/RPG_Explosion_Meta", at, .75, 1.25)
  ui.pop(at, "NOOT!", {color = {.75, .93, 1}, size = 36, seconds = .9})
  for _, e in ipairs(gear.near(at, RADIUS)) do
    if not e.dex_gone then run.hit(e, DAMAGE, {from = at, speed = 750, up = 480, fly = 430}) end
  end
  run.booms = run.booms + 1
end

local function step(run, b, dt)
  local p = b.p
  b.t = b.t + dt
  if b.state == "out" then                                      -- an arc out of the tube, flapping
    local k = min(1, b.t / OUT)
    p.x, p.y = b.from.X + (b.to.X - b.from.X) * k, b.from.Y + (b.to.Y - b.from.Y) * k
    p.z = b.from.Z + (b.floor - b.from.Z) * k + sin(pi * k) * 150
    p.yaw = b.yaw + 360 * k * b.spin
    if k >= 1 then
      b.state, b.t = "salute", 0
      p.yaw, p.z, p.loop = b.yaw, b.floor, "idle"
      p.play("salute")
      fx.burst({X = p.x, Y = p.y, Z = b.floor + 10}, {preset = "dust", color = {.8, .88, .95}, count = 8, clump = 2})
      D.sound("Zombie/HeadPop3", {X = p.x, Y = p.y, Z = b.floor}, .5, 1.9)
      if rnd() < .5 then ui.pop({X = p.x, Y = p.y, Z = b.floor + 80}, ({"Sir!", "Yes, sir!", "For Antarctica!", "Two tours.", "Locked in."})[rnd(5)], {color = {.85, .95, 1}, size = 30, up = 40}) end
    end
    return
  end
  if b.state == "salute" then
    if b.t >= SALUTE then
      b.state, b.t, p.loop = "slide", 0, "slide"
      claim(b, choose(p.x, p.y, b.yaw))
      D.sound("IceSword/IceSwordSwing_Meta", {X = p.x, Y = p.y, Z = b.floor}, .8, .8)
    end
    return
  end
  -- slide
  local e = b.target
  if not e or not gear.alive(e) or e.dex_gone then
    claim(b, choose(p.x, p.y, b.yaw))
    e = b.target
  end
  local speed = min(TOP, 120 + b.t * 420)
  local d
  if e then
    local dx, dy = e.x - p.x, e.y - p.y
    d = sqrt(dx * dx + dy * dy)
    local turn = (deg(atan(dy, dx)) - b.yaw + 180) % 360 - 180
    local rate = (d < 250 and 540 or 300) * dt
    b.yaw = b.yaw + max(-rate, min(rate, turn))
  end
  local weave = sin(b.t * 7 + b.phase) * (e and d > 250 and 16 or 0)
  local yaw = b.yaw + weave
  local free = gear.wall({X = p.x, Y = p.y, Z = b.floor + 40}, yaw, 70)
  if free < 60 then b.yaw = b.yaw + 140 + rnd() * 80 yaw = b.yaw b.bumps = b.bumps + 1
  else p.x, p.y = p.x + cos(rad(yaw)) * speed * dt, p.y + sin(rad(yaw)) * speed * dt end
  p.yaw = yaw
  p.speed = speed
  if not b.mark then b.mark = D.patch({X = p.x, Y = p.y, Z = b.floor + 8}, {.35, .8, 1}, .85) run.keep(b.mark) b.mark.s = 1.7 end
  b.mark.x, b.mark.y = p.x, p.y
  -- a wake of snow behind him
  b.wake = b.wake - dt
  if b.wake <= 0 then
    b.wake = .045
    local back = {X = p.x - cos(rad(yaw)) * 55, Y = p.y - sin(rad(yaw)) * 55, Z = b.floor + 6}
    fx.burst(back, {shape = "glow", soft = true, fade = true, ground = true, color = ICE, glow = 1.6, alpha = .8, count = 1, size = 80, speed = 0, gravity = 0, spin = 0, life = .7, rank = .8})
    fx.burst(back, {shape = "flake", color = {.92, .97, 1}, glow = 2, count = 2, size = {12, 22}, speed = {60, 160}, up = 1.6, gravity = 500, life = {.3, .6}, rank = .6})
  end
  b.spark = b.spark - dt
  if b.spark <= 0 then                                          -- the fuse
    b.spark = .08
    fx.burst({X = p.x - cos(rad(yaw)) * 34, Y = p.y - sin(rad(yaw)) * 34, Z = b.floor + 62}, {shape = "spark", color = {1, .75, .2}, glow = 12, count = 2, size = {12, 22}, speed = {60, 180}, up = 1.5, gravity = 600, life = {.15, .3}, rank = .7})
  end
  if e and d < 90 then boom(run, b)
  elseif b.t > PATIENCE or (not e and b.t > 1.8) or b.bumps > 4 then boom(run, b) end
end

D.gun("penguin", {
  name = "Penguin Dispenser", title = "Semi-Automatic Tactical Penguin Dispenser", price = 35000, ammo = 16, rate = 2.2, base = "Shotgun",
  model = "dex_penguin", icon = "dex_penguin", color = ICE,
  pitch = "Them penguins did two tours in Antarctica. Don't ask them about it. They will explode about it.",
  does = "Penguins slide off on their bellies, chase zombies and blow up.",
  facts = {{"Tours", "2"}, {"Feelings", "Explosive"}},
  fire = function(run, s)
    local from = {X = s.from.X, Y = s.from.Y, Z = s.floor + 90}
    local to = D.point(s, 250)
    local p = run.puppet("dex_penguin", {at = from, yaw = s.yaw, scale = 1.35})
    p.loop = "fly"
    local b = {p = p, t = 0, state = "out", from = from, to = to, yaw = s.yaw, floor = s.floor, wake = 0, spark = 0, bumps = 0, phase = rnd() * 6, spin = rnd() < .5 and -1 or 1}
    run.booms = 0
    fx.burst(from, {shape = {"flake", "puff"}, colors = {ICE, {1, 1, 1}}, count = 12, size = {18, 36}, dir = {X = s.dir.X, Y = s.dir.Y, Z = .2}, spread = .4, speed = {200, 520}, gravity = 200, life = {.3, .6}})
    D.sound("GrenadeLauncher/GrenadeLauncherFire_Meta", s.at, .6, 1.4)
    run.tick = function(dt)
      gear.crowd()                                                -- puts e.x and e.y where the zombies are now
      if not b.done then step(run, b, dt) end
      if b.done then run.over() end
    end
    run.ending = function() claim(b, nil) end
  end,
})
