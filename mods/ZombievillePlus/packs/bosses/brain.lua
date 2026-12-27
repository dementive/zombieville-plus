-- The Head of Security (area52): a general of whom only the head is left. Learn: run ahead of the beam, and stand in the gaps when he thinks.
local zcore, pack, S = ...
local fx, bosses, D = zcore.fx, zcore.bosses, zcore.danger
local ROCKET = S.art("rocket")
local ZAP = {shape = {"spark", "puff"}, colors = {{1, .35, .15}, {1, .75, .35}}, glow = 2.2, count = 3, size = {16, 40}, speed = {120, 420}, up = 1.4, gravity = 600, life = {.2, .45}}
local MIND = {shape = "ring", colors = {{.95, .45, .85}, {.65, .50, 1}}, glow = 1.8, count = 1, size = {60, 90}, gravity = 0, life = {.35, .5}, grow = 1.5}

zcore.zombies.define("bosses_guard", {base = "Basic", health = .5, speed = 1.05, money = .4, chance = 0})

-- the beam starts at the left arm and burns a line on the ground
local function beam(f, t0, from, to, secs)
  local hurt, hiss = 0, 0
  f.during(t0, t0 + secs, function(k, dt)
    f.yaw = from + (to - from) * k
    f.turn(0)
    local a = f.ahead(150, -98, 20)
    local far = math.min(740, (D.wall({X = a.X, Y = a.Y, Z = f.floor + 60}, f.yaw + 7.5, 740)))
    local r = math.rad(f.yaw + 7.5)
    local tip = {X = a.X + math.cos(r) * far, Y = a.Y + math.sin(r) * far, Z = f.floor + 14}
    fx.burst(tip, ZAP)
    if f.t - hiss > .11 then hiss = f.t fx.splat(tip, {shape = "scorch", color = {.06, .04, .04}, size = 80, life = 5}) f.sound("EnergyRifle/EnergyRifle_Shot", .35, .6, tip) end
    for _, p in ipairs(D.players()) do
      if D.inside({at = a, yaw = f.yaw + 7.5, length = far + 40, width = 62}, p:K2_GetActorLocation()) and zcore.bus.now - hurt > 2 then -- it burns once, also when you run along with it
        hurt = zcore.bus.now
        D.hurt(p, f.power(2.4), {by = f.rec, push = 420, from = f.pos()})
        fx.burst(p, ZAP)
      end
    end
  end)
end

bosses.define("bosses_brain", {
  name = "HEAD OF SECURITY", line = "All brain. No pants.", bye = "He had a lot on his mind",
  creature = pack.art("bosses_brain"), models = S.models("rocket"), maps = {"area52"}, size = {115, 330}, land = .82, speed = 1.0, color = {.62, 1, .45}, cash = 3200,
  arrive = function(f)
    local t = f.t
    f.at(t + .82, function() f.boom(f.pos(), 2.4) S.bang(f, f.ahead(0, 0, 20), .7) end)
    f.at(t + 1.45, function() f.sound("SMG/SMGReady_Meta", 1, .7) end) f.at(t + 1.72, function() f.sound("SMG/SMGReady_Meta", 1, .8) end)
    f.at(t + 1.98, function() f.sound("ZombieSpit/ZombieSpit_Impact_Meta", 1, .7) fx.burst(f.ahead(0, 0, 250), {preset = "slime", count = 16}) end)
  end,
  attacks = {
    -- the red line. It always sweeps the whole slice, from one side to the other
    {name = "laser", max = 800, weight = 3, cool = 6, run = function(f)
      local yaw, side = f.aim(), math.random() < .5 and 1 or -1
      f.play("laser")
      f.sound("ArcRifle/ArcRiflePowerUp_Meta", 1.1, .8)
      f.at(.05, function() yaw = f.aim() f.warn({at = f.pos(), yaw = yaw, radius = 800, degrees = 98}, .9) end)
      f.during(0, .85, function() f.turn(420, yaw - side * 41 - 7.5) end)
      f.during(.2, .85, function(k) if zcore.bus.frame % 4 == 0 then fx.burst(f.ahead(210, -98, 180), {shape = "spark", colors = {{1, .4, .2}}, glow = 2, count = 2, size = {14, 30 + 30 * k}, speed = {30, 120}, gravity = 0, life = {.15, .3}}) end end)
      beam(f, .95, yaw - side * 41 - 7.5, yaw + side * 41 - 7.5, 1.36)
      return 2.7
    end},
    -- post for you
    {name = "rockets", min = 220, weight = 3, cool = 6, run = function(f)
      f.play("rockets")
      f.during(0, 1.4, function() f.turn(160) end)
      for i = 0, 3 do f.at(.5 + i * .24, function()
        f.sound("RocketLauncher/RPG_Fire_Meta", .8, 1.1)
        fx.burst(f.ahead(40, 95, 270), {preset = "dust", count = 4})
        local each = f.phase == 1 and 1 or 2
        for k = 0, each - 1 do
          local p = f.target_pos(.25 + .25 * k + .1 * i)
          p.a0 = i * 1.9 + k * 2.6
          f.lob{from = f.ahead(60, 95, 300), to = S.around(p, i + k, 5, 170), secs = 1.35, height = 900, model = ROCKET, size = 1.2, face = true, radius = 165, damage = 2.4, push = 650, trail = "dust", on_land = function(at) S.bang(f, at, .85) end}
        end
      end) end
      return 2.2
    end},
    -- size 58 boots
    {name = "stomp", max = 520, weight = 3, cool = 4, run = function(f)
      local n = f.phase + 1
      for i = 0, n - 1 do
        local t = i * .98
        local at
        f.at(t, function() f.play("stomp") at = f.ahead(math.min(f.dist() * .55, 150), -30) f.warn({at = at, radius = 265 + 25 * i}, .63, {damage = 2.6, push = 850, lift = 300, done = function() f.boom(at, 1.8) end}) end)
        f.during(t, t + .45, function(_, dt) f.turn(320) if f.dist() > 210 then f.slide(math.cos(math.rad(f.yaw)) * 330 * dt, math.sin(math.rad(f.yaw)) * 330 * dt) end end)
      end
      return n * .98 + .4
    end},
    -- he thinks, and it hurts. But there is a lot of space between his thoughts
    {name = "think", max = 900, weight = 2.6, cool = 10, phase = 2, run = function(f)
      local n = f.last and 7 or 6
      local gap = 360 / n
      local a0 = f.aim() + (math.random() < .5 and 0 or gap / 2)
      local function pulse(t0, turn)
        f.at(t0, function() for i = 0, n - 1 do f.warn({at = f.pos(), yaw = a0 + turn + i * gap, radius = 820, degrees = gap * .52}, .92, {damage = 2, push = 500, color = {.75, .16, .62}}) end end)
        f.at(t0 + .92, function()
          f.sound("ArcRifle/ArcRifleShot_Meta", 1.1, .6) zcore.camera.shake(.6, .35)
          for i = 0, n - 1 do for k = 1, 4 do local q = {} for a, b in pairs(MIND) do q[a] = b end local r = math.rad(a0 + turn + i * gap) q.dir, q.spread, q.speed = {X = math.cos(r), Y = math.sin(r), Z = 0}, .02, {k * 260, k * 280} fx.burst(f.ahead(0, 0, 70), q) end end
        end)
      end
      f.play("think")
      pulse(0, 0)
      pulse(.80, gap / 2)
      if f.last then f.at(1.75, function() f.play("think") end) pulse(1.75, 0) pulse(2.55, gap / 2) return 3.8 end
      return 2.1
    end},
    -- security!
    {name = "guards", weight = 1.8, cool = 18, phase = 2, run = function(f)
      f.play("roar")
      f.at(.3, function() for i = 0, 2 do f.at(.3 + i * .22, function() f.sound("CountdownBeep/CountdownBeep_Meta", 1, i % 2 == 0 and 1.3 or 1) end) end end)
      f.at(.7, function() f.helpers(1 + f.phase, {type = "bosses_guard", radius = 320}) end)
      return 1.8
    end},
  },
  on_die = function(f)
    for i = 0, 4 do f.at(.15 + i * .2, function() S.bang(f, f.ahead(math.random(-90, 90), math.random(-90, 90), 90 + math.random(0, 120)), .55) end) end
    f.at(1.12, function() f.boom(f.pos(), 2) end)
    f.at(1.24, function() f.sound("Crossbow/CrossbowShot_Meta", 1, .6) fx.burst(f.ahead(0, 0, 130), {preset = "slime", count = 20}) end)
    for i = 0, 3 do f.at(1.86 + i * .4, function() f.sound("ZombieSpit/ZombieSpit_Impact_Meta", .7, 1.3) fx.splat(f.ahead(155 + 42 * i), {shape = "splat", color = {.30, .75, .22}, size = 90, life = 9}) end) end
    f.at(3.8, function() local at = f.ahead(285, 0, 60) f.sound("BoomerExplosion/BoomerDeath", 1, 1.2) fx.burst(at, {preset = "gore", count = 22}) fx.burst(at, {preset = "slime", count = 14}) fx.splat(at, {shape = "splat", color = {.45, .12, .16}, size = 240, life = 12}) end)
  end,
})
