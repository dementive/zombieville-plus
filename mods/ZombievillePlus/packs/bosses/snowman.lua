-- Mr. Avalanche (frost): he ate the whole ski class, and he does not chew. Learn: when he rolls, stand in front of a house and step aside.
local zcore, pack, S = ...
local fx, bosses, D = zcore.fx, zcore.bosses, zcore.danger
local SKIER, ICICLE = S.art("skier", "icicle")
local SNOW = {shape = {"puff", "puff2", "flake"}, colors = {{.78,.84,.90}, {.60,.70,.80}, {.92,.95,.97}}, count = 14, size = {30, 80}, speed = {180, 520}, gravity = 500, drag = 2, life = {.5, 1.0}}
local BREATH = {shape = {"puff", "flake", "puff2"}, colors = {{.62,.85,1}, {.85,.96,1}}, glow = 1.3, count = 3, size = {40, 90}, speed = {900, 1300}, spread = .16, gravity = 0, drag = .8, life = {.35, .6}, grow = .8}
local ICE = {shape = {"shard", "spark"}, colors = {{.62,.85,1}, {.85,.96,1}}, glow = 1.6, count = 10, size = {18, 40}, speed = {200, 480}, gravity = 1000, life = {.4, .8}}
local function snow(at, n) local o = {} for k, v in pairs(SNOW) do o[k] = v end o.count = n or 14 fx.burst(at, o) end

local function icicles(f, t0, n)
  for i = 0, n - 1 do f.at(t0 + i * .13, function()
    local p = f.target_pos(.35)
    p.a0 = i * 1.7
    local at = S.around(p, i, n - 1, 150 + 90 * (i % 3))
    f.warn({at = at, radius = 115}, 1.0, {damage = 2, push = 350, done = function() fx.burst(at, ICE) f.sound("Cryogun/Shatter_Meta", .7, 1.1, at) end})
    f.at(f.t + .72, function() f.prop{model = ICICLE, at = at, secs = 1.5, rise = .28, fall = 1000, scale = 1.25, tall = 160} end)
  end) end
end

bosses.define("bosses_snowman", {
  name = "MR. AVALANCHE", line = "He ate the whole ski class.", bye = "The ski class would like a refund",
  creature = pack.art("bosses_snowman"), models = S.models("skier", "icicle"), maps = {"frost"}, size = {130, 300}, land = 1.0, speed = .95, color = {.55, .82, 1}, cash = 3000,
  arrive = function(f)
    f.during(f.t, f.t + .9, function() if zcore.bus.frame % 4 == 0 then snow(f.ahead(math.random(-90, 90), math.random(-90, 90), 20), 4) end end)
    f.at(f.t + 1.0, function() snow(f.ahead(0, 0, 60), 30) f.boom(f.pos(), 1.8) end)
  end,
  attacks = {
    -- skiers come out the way they went in. The lanes show where they will go.
    {name = "class", min = 220, weight = 3, cool = 5, run = function(f)
      local function volley(t0, n, turn)
        f.at(t0, function()
          f.play("spit")
          local yaw = f.aim(.2)
          f.data.yaw = yaw
          for i = 0, n - 1 do f.warn({at = f.pos(), yaw = yaw + (i - (n - 1) / 2) * 21 + turn, length = 1100, width = 95}, .82) end
          f.at(t0 + .82, function()
            f.sound("ZombieSpit/ZombieSpit_Launch_Meta", 1, .7)
            snow(f.ahead(110, 0, 170), 12)
            for i = 0, n - 1 do
              f.bolt{from = f.ahead(90, 0, 40), yaw = yaw + (i - (n - 1) / 2) * 21 + turn, model = SKIER, slide = 4, speed = 880, range = 1350, radius = 42, damage = 2, push = 500, trail = "dust",
                on_end = function(at, hit) snow(at, 8) if not hit and math.random() < .3 then f.helpers(1, {where = function() return at end}) end end}
            end
          end)
        end)
        f.during(t0, t0 + .5, function() f.turn(500, f.data.yaw) end)
      end
      volley(0, 3, 0)
      if f.phase == 1 then return 1.7 end
      volley(1.45, 4, 0)
      if not f.last then return 3.1 end
      volley(2.9, 5, 0)
      return 4.6
    end},
    -- two fists on the ground, and everything that hangs on the roofs comes down
    {name = "slam", weight = 2.5, cool = 6, run = function(f)
      f.play("slam")
      local yaw = f.aim()
      f.during(0, .45, function() f.turn(420, yaw) end)
      f.at(.3, function() local at = f.ahead(165) f.warn({at = at, radius = 270}, .95, {damage = 3, push = 900, done = function() f.boom(at, 2) snow(at, 20) end}) end)
      icicles(f, 1.0, 2 + 2 * f.phase)
      return 2.4
    end},
    -- he becomes the thing he is named after
    {name = "avalanche", min = 260, weight = 2.5, cool = 8, run = function(f)
      local yaw = f.aim(.2)
      f.play("roar")
      f.at(.45, function() yaw = f.aim(.25) f.loop("roll") f.warn({at = f.pos(), yaw = yaw, length = 1400, width = 270}, 1.0) end)
      f.during(.45, 1.45, function() f.turn(500, yaw) if zcore.bus.frame % 4 == 0 then snow(f.ahead(-90, 0, 20), 4) end end)
      f.dash{from = 1.45, speed = 1050, dist = 1400, width = 260, damage = 3.5, push = 1200, steer = f.last and 32 or 14, after = .5, yaw = function() return yaw end,
        wall = function() f.boom(f.ahead(100), 2) snow(f.ahead(60, 0, 100), 30) f.stun(3.4) end, done = function(_, wall) if not wall then f.unloop() end end}
      return f.len
    end},
    -- a belly flop
    {name = "flop", min = 200, max = 950, weight = 2, cool = 7, run = function(f)
      f.play("jump")
      local to
      f.at(.1, function() to = f.fit(f.target_pos(.35)) f.warn({at = to, radius = 330}, 1.12, {damage = 3.5, push = 950, done = function() f.boom(to, 2.4) snow(to, 34) end}) end)
      f.leap{from = .4, to = function() return to end, secs = .8, height = 380}
      f.during(0, .4, function() f.turn(500) end)
      if f.phase > 1 then icicles(f, 1.3, 2 * f.phase) end
      return 2.2
    end},
    -- bad breath, minus forty degrees of it
    {name = "breath", max = 620, weight = 2.5, cool = 9, phase = 2, run = function(f)
      f.play("breath")
      local yaw, side, hurt = f.aim(), math.random() < .5 and 1 or -1, 0
      f.during(0, .4, function() f.turn(420, yaw) end)
      f.at(.05, function() f.warn({at = f.pos(), yaw = yaw, radius = 640, degrees = 104}, .75) end)
      f.during(.8, 1.9, function(k, dt)
        local a = yaw + side * (-38 + 76 * k)
        f.turn(260, yaw + side * (-20 + 40 * k))
        local b = {} for n, v in pairs(BREATH) do b[n] = v end
        b.dir = {X = math.cos(math.rad(a)), Y = math.sin(math.rad(a)), Z = -.12}
        fx.burst(f.ahead(95, 0, 165), b)
        for _, p in ipairs(D.players()) do
          if D.inside({at = f.pos(), yaw = a, radius = 640, degrees = 34}, p:K2_GetActorLocation()) then
            D.slow(p, .35, dt)
            if zcore.bus.now - hurt > .42 then hurt = zcore.bus.now D.hurt(p, f.power(.9), {by = f.rec}) fx.burst(p, ICE) end
          end
        end
      end)
      return 2.3
    end},
  },
  on_phase = function(f) icicles(f, f.t, 3 + f.phase) end,
  on_die = function(f)
    f.during(.6, 2.6, function() if zcore.bus.frame % 6 == 0 then fx.burst(f.ahead(math.random(-120, 120), math.random(-120, 120), 60), {shape = "drop", colors = {{.45,.65,.85}, {.7,.85,.95}}, count = 3, size = {14, 26}, speed = {80, 240}, gravity = 900}) end end)
    f.at(1.6, function() f.zone{at = f.pos(), radius = 260, secs = 3.9, color = {.22, .36, .50}} end)   -- melts away before the fight is cleared up
  end,
})
