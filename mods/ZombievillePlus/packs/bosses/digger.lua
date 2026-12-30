-- Doug Graves (graves): undertaker, always looking for new customers. Learn: when he is gone, keep moving. He comes up where you were.
local zcore, pack, S = ...
local fx, bosses, D = zcore.fx, zcore.bosses, zcore.danger
local STONES, COFFIN = {S.art("stone1", "stone2")}, S.art("coffin")
local DIRT = {shape = {"puff", "shard", "puff2"}, colors = {{.30,.20,.12}, {.20,.13,.08}, {.38,.28,.17}}, count = 14, size = {22, 60}, speed = {220, 620}, up = 2, gravity = 1300, life = {.5, .9}}
local function dirt(at, n) local o = {} for k, v in pairs(DIRT) do o[k] = v end o.count = n or 14 fx.burst(at, o) end
local WOOD = {shape = "shard", colors = {{.45,.27,.13}, {.33,.19,.09}, {.55,.36,.18}}, count = 14, size = {24, 60}, speed = {260, 620}, gravity = 1200, life = {.6, 1.0}}

zcore.zombies.define("bosses_customer", {base = "Basic", health = .4, speed = 1.0, money = .3, chance = 0})

-- a gravestone comes up where the circle was. It stays for a while: good cover, bad omen.
local function grave(f, at, wait, r)
  f.warn({at = at, radius = r or 105}, wait, {damage = 2.2, push = 420, lift = 420, done = function()
    dirt(at, 12)
    f.sound("Grenade/GrenadeBounceMeta", .8, .8, at)
    zcore.camera.shake(.25, .2)
    f.prop{model = STONES[math.random(2)], at = at, yaw = zcore.camera.get().yaw + 180 + math.random(-22, 22), secs = 2.6, rise = .14, scale = 1.25, tall = 130}
  end})
end

bosses.define("bosses_digger", {
  name = "DOUG GRAVES", line = "He dug yours already.", bye = "He finally took his own advice",
  creature = pack.art("bosses_digger"), models = S.models("stone1", "stone2", "coffin"), maps = {"graves"}, size = {105, 320}, land = 1.2, speed = 1.05, color = {.62, .80, .45}, cash = 3000,
  arrive = function(f)
    f.during(f.t + .1, f.t + 1.1, function() if zcore.bus.frame % 5 == 0 then dirt(f.ahead(70, -50, 10), 3) end end)
    f.at(f.t + 1.25, function() dirt(f.pos(), 26) f.boom(f.pos(), 1.7) f.sound("Weather/Thunder_Meta", 1, 1.1) end)
  end,
  attacks = {
    -- one stab with the shovel, and a row of gravestones runs at you
    {name = "row", min = 160, weight = 3, cool = 5, run = function(f)
      local n = f.phase == 1 and 1 or 3
      local yaw = f.aim(.2)
      f.play("dig")
      f.during(0, .5, function() f.turn(420, yaw) end)
      f.at(.35, function() yaw = f.aim(.25) end)
      f.at(.68, function()
        local tip = f.ahead(150)
        f.boom(tip, 1.1) dirt(tip, 12)
        for k = 1, n do
          local a = math.rad(yaw + (k == 1 and 0 or k == 2 and 27 or -27))
          for i = 1, 7 do f.at(.68 + i * .12, function() grave(f, {X = tip.X + math.cos(a) * i * 135, Y = tip.Y + math.sin(a) * i * 135, Z = tip.Z}, .75, 95) end) end
        end
      end)
      return 2.4
    end},
    -- he likes a clean grave
    {name = "sweep", max = 430, weight = 3, cool = 4, run = function(f)
      local yaw = f.aim()
      local function swing(t0)
        f.at(t0, function() f.play("sweep") yaw = f.aim() f.warn({at = f.pos(), yaw = yaw, radius = 400, degrees = 200}, 1.0, {damage = 2.8, push = 1100, done = function() f.sound("BaseballBat/BaseballBat_Hit_Meta", .9, .7) fx.burst(f.ahead(200), {preset = "dust", count = 8, radius = 120}) end}) end)
        f.during(t0, t0 + .35, function() f.turn(500, yaw) end)
      end
      swing(0)
      if f.last then swing(1.15) return 2.6 end
      return 1.5
    end},
    -- down he goes. The mound follows you, stops, and then he is back.
    {name = "burrow", min = 120, weight = 2.5, cool = 9, run = function(f)
      f.play("burrow")
      f.during(.35, 1.3, function() if zcore.bus.frame % 3 == 0 then dirt(f.pos(), 3) end end)
      f.at(.4, function() f.shield = true end)
      local times = f.last and 2 or 1
      local function hunt(t0, left)
        f.during(t0, t0 + 1.25, function(k, dt) -- under the lawn, a little slower than you run
          local p, q = f.target_pos(), f.pos()
          local x, y = p.X - q.X, p.Y - q.Y
          local l = math.max(1, math.sqrt(x * x + y * y))
          local s = math.min(l, 620 * dt)
          local g = D.ground({X = q.X + x / l * s, Y = q.Y + y / l * s, Z = f.floor + 60})
          if g and math.abs(g - f.floor) < 70 then f.floor = g end
          f.place(q.X + x / l * s, q.Y + y / l * s, -430)
          if zcore.bus.frame % 3 == 0 then dirt({X = f.x, Y = f.y, Z = f.floor + 8}, 3) end
        end)
        f.at(t0 + 1.25, function()
          local at = {X = f.x, Y = f.y, Z = f.floor + 55}
          f.sound("Grenade/GrenadeBounceMeta", 1, .5, at)
          f.warn({at = at, radius = 235}, 1.0, {damage = 3.3, push = 700, lift = 560})
          f.at(t0 + 1.25 + .66, function() f.place(f.x, f.y, 0) f.play("emerge") end)
          f.at(t0 + 1.25 + 1.02, function() f.shield = false dirt(at, 26) f.boom(at, 1.8) if f.phase > 1 then for i = 0, 5 do local a = i * 1.047 grave(f, {X = at.X + math.cos(a) * 330, Y = at.Y + math.sin(a) * 330, Z = at.Z}, .6) end end end)
          if left > 1 then f.at(t0 + 3.2, function() f.play("burrow") f.at(t0 + 3.6, function() f.shield = true end) hunt(t0 + 4.45, left - 1) end) end
        end)
        f.len = t0 + (left > 1 and 8 or 3.1)
      end
      f.at(1.25, function() f.place(f.x, f.y, -430) hunt(1.3, times) end)
      return times > 1 and 9 or 4.6
    end},
    -- the coffin was never empty
    {name = "delivery", min = 200, weight = 2.2, cool = 13, run = function(f)
      f.play("lend")
      local n = 1 + f.phase
      f.during(0, .5, function() f.turn(300) end)
      for i = 0, n - 1 do f.at(.75 + i * .22, function()
        local p = f.target_pos(.3)
        p.a0 = i * 2
        f.sound("Grenade/GrenadeThrow_Meta", .8, .6)
        f.lob{from = f.ahead(-20, 0, 330), to = S.around(p, i, n - 1, 240), secs = 1.2, height = 420, model = COFFIN, size = .85, spin = 300, radius = 170, damage = 2.4, push = 650, on_land = function(at)
          fx.burst(at, WOOD) fx.burst(at, {preset = "dust", count = 8}) f.sound("BaseballBat/BaseballBat_Hit_Meta", .7, .6, at) zcore.camera.shake(.4, .25)
          f.helpers(1, {type = "bosses_customer", where = function() return at end})
        end}
      end) end
      return 2.4
    end},
    -- special offer: headstone, engraving included
    {name = "headstones", min = 300, weight = 2, cool = 6, phase = 2, run = function(f)
      local n = f.phase
      for i = 0, n - 1 do
        local t = i * 1.0
        f.at(t, function() f.play("dig") end)
        f.at(t + .92, function() for k = 0, 1 do f.lob{from = f.ahead(170, k * 60 - 30, 120), to = S.around(f.target_pos(k == 0 and .1 or .7), k, 1, 60), secs = 1.0, height = 380, model = STONES[k + 1], size = 1.1, spin = 420, radius = 135, damage = 2.4, push = 600, on_land = function(at) dirt(at, 10) f.boom(at, .7) end} end end)
      end
      f.during(0, n, function() f.turn(240) end)
      return n * 1.0 + .7
    end},
  },
  on_end = function(f) if f.ok() then f.up = 0 end end,
  on_die = function(f)
    f.at(2.6, function() f.boom(f.ahead(-128), .9) f.sound("BaseballBat/BaseballBat_Hit_Meta", 1, .5) end)
    f.at(3.15, function() dirt(f.ahead(-286), 14) end)
  end,
})
