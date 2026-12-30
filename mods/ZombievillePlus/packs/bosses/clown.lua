-- Chuckles McCrash (carnevil): a very large clown in a very small car. Learn: make him drive into a wall.
local zcore, pack, S = ...
local fx, bosses = zcore.fx, zcore.bosses
local BOMB, PIE = S.art("bomb", "pie")
local CONFETTI = {shape = "confetti", colors = {{.95,.25,.20}, {.98,.80,.20}, {.25,.65,.85}, {.40,.75,.30}}, count = 24, clump = 4, size = {18, 34}, speed = {250, 620}, gravity = 500, drag = 1.5, life = {.9, 1.5}}
local NOTES = {shape = "note", colors = {{1,.85,.3}, {1,.95,.7}}, glow = 2, size = {34, 60}, gravity = 0, life = {.4, .7}}

zcore.zombies.define("bosses_passenger", {base = "Basic", wear = {{pack.art("bosses_nose"), "Head"}}, scale = .72, health = .3, speed = 1.35, damage = .6, money = .3, chance = 0,
  on_death = function(rec) fx.burst(rec.pos(), CONFETTI) end})

local function honk(f, v, p) f.sound("Interface/Interface_Fail_Meta", v * 1.4, p * .62) f.sound("Applause/NewRecord_Meta", v * .5, p * .7) end
-- one charge: engine howls, the lane shows where he goes, then you are not there any more
local function charge(f, left, t0)
  local yaw = f.aim(.15)
  f.at(t0, function() yaw = f.aim(.25) f.loop("rev") honk(f, .8, 1.2) f.warn({at = f.pos(), yaw = yaw, length = 1250, width = 250}, .95) end)
  f.during(t0, t0 + .5, function() f.turn(620, yaw) if zcore.bus.frame % 3 == 0 then fx.burst(f.ahead(-150, 0, 30), {preset = "dust", count = 1}) end end)
  f.at(t0 + .95, function() f.loop("charge") f.yaw = yaw
    f.dash{from = f.t, yaw = yaw, speed = 1250, dist = 1250, width = 250, damage = 3.5, push = 1150, after = .45,
      wall = function() f.boom(f.ahead(120), 1.8) fx.burst(f.ahead(100, 0, 120), CONFETTI) f.sound("BaseballBat/BaseballBat_Hit_Meta", 1, .6) f.stun(3.2) end,
      done = function(_, wall) if not wall then f.unloop() if left > 1 then charge(f, left - 1, f.t + .1) end end end}
  end)
  f.len = t0 + 3
end

bosses.define("bosses_clown", {
  name = "CHUCKLES McCRASH", line = "Tiny car. Huge problem.", bye = "He leaves behind a wife and 23 passengers",
  creature = pack.art("bosses_clown"), models = S.models("bomb", "pie"), maps = {"carnevil"}, size = {125, 300}, land = .75, speed = 1.05, color = {1, .45, .2}, cash = 3000,
  arrive = function(f) f.at(f.t + .15, function() honk(f, 1, 1) end) f.at(f.t + .85, function() fx.burst(f.ahead(0), {preset = "dust", count = 14, radius = 120}) end) f.at(f.t + 1.85, function() honk(f, 1, .8) fx.burst(f.ahead(0, 0, 240), CONFETTI) end) end,
  attacks = {
    {name = "demolition", min = 180, weight = 3, cool = 5, run = function(f) charge(f, f.phase, 0) end},
    -- bombs where you are going, a pie where you are. The pie is worse: it is sticky.
    {name = "juggle", min = 200, weight = 2.5, cool = 6, run = function(f)
      local n = 2 + f.phase
      for i = 0, n - 1 do
        local t = i * .72
        f.at(t, function() f.play("throw") f.sound("Grenade/GrenadeThrow_Meta", .8, .8) end)
        f.at(t + .47, function()
          local from, pie = f.part("glove R"), i % 2 == 1
          f.lob{from = from, to = f.target_pos(pie and .15 or .55), secs = 1.05, height = 330, model = pie and PIE or BOMB, size = pie and 1.25 or 1.15, spin = pie and 90 or 420, radius = pie and 120 or 165, damage = pie and 1 or 2.2, push = pie and 0 or 750,
            on_land = function(at) if pie then fx.burst(at, {shape = {"splat", "puff"}, colors = {{.95,.92,.80}, {.85,.80,.68}}, count = 14, size = {20, 60}, speed = {120, 420}, gravity = 900}) f.zone{at = at, radius = 165, secs = 6, slow = .45, color = {.82, .78, .66}} else S.bang(f, at, .8) end end}
        end)
      end
      f.during(0, n * .72, function() f.turn(220) end)
      return n * .72 + .5
    end},
    -- you hear it before you feel it
    {name = "honk", max = 520, weight = 3, cool = 5, run = function(f)
      local function blast(t0, wide)
        local yaw
        f.at(t0, function() f.play("honk") yaw = f.aim(.1) f.warn({at = f.pos(), yaw = yaw, radius = 560, degrees = wide}, .92, {damage = 1.6, push = 1500, done = function()
          honk(f, 1.4, .7) zcore.camera.shake(.8, .4)
          for a = -2, 2 do local r = math.rad(yaw + a * wide / 5.5) for k = 1, 3 do fx.burst(f.ahead(60, 0, 100), {preset = nil, shape = NOTES.shape, colors = NOTES.colors, glow = 2, size = NOTES.size, gravity = 0, life = NOTES.life, count = 1, speed = {350 * k, 420 * k}, dir = {X = math.cos(r), Y = math.sin(r), Z = .1}, spread = .15}) end end
        end}) end)
        f.during(t0, t0 + .3, function() f.turn(600, yaw) end)
      end
      blast(0, 110)
      if f.last then blast(1.25, 110) return 2.8 end
      return 1.6
    end},
    -- everybody out!
    {name = "passengers", weight = 2, cool = 16, run = function(f)
      f.play("pop")
      local n = 2 + f.phase
      for i = 1, n do f.at(.55 + i * .2, function() f.sound("Crossbow/CrossbowShot_Meta", .8, 1 + i * .06) fx.burst(f.ahead(0, 0, 130), {preset = "stars", count = 3}) f.helpers(1, {type = "bosses_passenger", where = function() return f.ahead(math.random(-40, 40), i % 2 == 0 and 190 or -190) end}) end) end
      f.at(1.75, function() honk(f, 1, 1.3) fx.burst(f.ahead(0, 0, 250), CONFETTI) end)
      return 2.4
    end},
  },
  on_phase = function(f) fx.burst(f.ahead(0, 0, 260), CONFETTI) end,
  on_die = function(f)
    for i = 0, 3 do f.at(.25 + i * .3, function() f.sound("Grenade/GrenadeBounceMeta", 1, .8) fx.burst(f.ahead(i < 2 and 80 or -80, i % 2 == 0 and -90 or 90, 40), {preset = "dust", count = 5}) end) end
    f.at(1.6, function() honk(f, .6, .6) end)
    f.at(3.2, function() f.boom(f.ahead(-150), .8) end)
  end,
})
