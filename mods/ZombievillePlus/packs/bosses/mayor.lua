-- Mayor Rottingham (old town): died in office and kept the office. Learn: his promises are empty, so walk through the gaps. He runs with scissors: use that.
local zcore, pack, S = ...
local fx, bosses, U = zcore.fx, zcore.bosses, zcore.ui
local WORDS, BAG = {S.art("bla", "tax", "vote")}, S.art("moneybag")
local CONFETTI = {shape = "confetti", colors = {{.90,.20,.16}, {.95,.93,.85}, {.20,.40,.85}}, count = 26, clump = 4, size = {18, 34}, speed = {250, 640}, gravity = 480, drag = 1.5, life = {1, 1.6}}
local CASH = {shape = {"bill", "coin"}, colors = {{.55,.80,.45}, {1,.80,.25}}, count = 12, size = {26, 44}, speed = {260, 620}, up = 1.6, gravity = 700, drag = 1, life = {.8, 1.3}}

zcore.zombies.define("bosses_voter", {base = "Basic", health = .45, speed = 1.15, money = .5, chance = 0})

local function run(f, t0, left)
  local yaw
  f.at(t0, function() yaw = f.aim(.25) f.loop("run") f.sound("Katana/KatanaReady_Meta", 1, .8) f.warn({at = f.pos(), yaw = yaw, length = 1250, width = 230}, .85) end)
  f.during(t0, t0 + .6, function() f.turn(560, yaw) end)
  f.at(t0 + .85, function()
    local clip = 0
    f.dash{from = f.t, yaw = yaw, speed = 1150, dist = 1250, width = 230, damage = 3.2, push = 1000, after = .4, on_hit = function() f.sound("VolleyGun/VolleyGun_SnapShut_Meta", 1.2, .8) end,
      wall = function() f.boom(f.ahead(120), 1.8) f.sound("BaseballBat/BaseballBat_Hit_Meta", 1, .6) f.stun(3.2) end,
      done = function(_, wall) if not wall then f.unloop() if left > 1 then run(f, f.t + .1, left - 1) end end end}
    f.during(f.t, f.t + 1.1, function() clip = clip + 1 if clip % 9 == 0 then f.sound("VolleyGun/VolleyGun_SnapShut_Meta", .5, 1.5) end end)
  end)
  f.len = t0 + 3
end

bosses.define("bosses_mayor", {
  name = "MAYOR ROTTINGHAM", line = "Running for re-infection.", bye = "The town will vote for a new one",
  creature = pack.art("bosses_mayor"), models = S.models("bla", "tax", "vote", "moneybag"), maps = {"old"}, size = {120, 310}, land = 1.75, speed = .95, color = {1, .42, .36}, cash = 3400,
  arrive = function(f)
    local t = f.t
    for i, q in ipairs({1.04, 1.36, 1.68}) do f.at(t + q, function() f.sound("SilencedPistol/SilencedPistolShot_Meta", 1.4, 1.1 + .15 * i) fx.burst(f.ahead(0, 0, 640 - 150 * i), CONFETTI) end) end
    f.at(t + 1.76, function() f.boom(f.pos(), 2.2) end)
    f.at(t + 2.2, function() f.sound("Applause/Applause_Meta", .9, .8) end)
  end,
  attacks = {
    -- this building is now open
    {name = "snip", max = 500, weight = 3, cool = 4, run = function(f)
      local function snip(t0)
        local yaw
        f.at(t0, function() f.play("snip") yaw = f.aim(.1) f.warn({at = f.pos(), yaw = yaw, radius = 470, degrees = 72}, .92, {damage = 3, push = 850, done = function()
          f.sound("VolleyGun/VolleyGun_SnapShut_Meta", 1.3, .6) fx.burst(f.ahead(310, 20, 90), {preset = "sparks", count = 12}) zcore.camera.shake(.5, .25)
        end}) end)
        f.during(t0, t0 + .4, function() f.turn(460, yaw) end)
      end
      local n = f.last and 3 or f.phase
      for i = 0, n - 1 do snip(i * 1.14) end
      return n * 1.14 + .3
    end},
    -- a long speech. Every sentence has holes in it
    {name = "speech", min = 160, weight = 3, cool = 6, run = function(f)
      local function talk(t0)
        f.at(t0, function() f.play("speech") f.sound("Interface/Interface_Fail_Meta", .8, .5) end)
        f.during(t0, t0 + 1.7, function() f.turn(110) end)
        for i = 0, 3 do f.at(t0 + .47 + i * .34, function()
          f.sound("ZombieSpit/ZombieGurgle_Meta", 1.2, .8 + .1 * i)
          local n = f.phase + 1 + i % 2
          for k = 0, n - 1 do f.bolt{from = f.ahead(150, -20, 85), yaw = f.yaw + (k - (n - 1) / 2) * 24, model = WORDS[(i + k) % 3 + 1], size = 1.3, face = true, speed = 520, range = 1250, radius = 46, damage = 1.8, push = 420, trail = false} end
        end) end
      end
      talk(0)
      if f.last then talk(1.9) return 4 end
      return 2.1
    end},
    -- not a bribe. A donation, with a fuse
    {name = "donations", min = 200, weight = 2.6, cool = 6, run = function(f)
      local n = f.phase + 1
      for i = 0, n - 1 do
        local t = i * .82
        f.at(t, function() f.play("toss") end)
        f.at(t + .48, function()
          f.sound("Grenade/GrenadeThrow_Meta", .9, .8)
          for k = 0, 1 do
            local p = f.target_pos(k == 0 and .15 or .75)
            f.lob{from = f.ahead(100, -60, 220), to = S.around(p, k, 1, 50), secs = 1.1, height = 380, model = BAG, size = 1.35, spin = 300, radius = 165, damage = 2.4, push = 700, on_land = function(at) S.bang(f, at, .75) fx.burst(at, CASH) f.sound("Money/Money_Medium_Meta", .6, 1, at) end}
          end
        end)
      end
      f.during(0, n * .82, function() f.turn(220) end)
      return n * .82 + .5
    end},
    -- do not run with scissors, kids
    {name = "scissors", min = 240, weight = 2.6, cool = 7, run = function(f) run(f, 0, f.phase) end},
    -- a hands-on politician. Belly-on
    {name = "bump", min = 0, max = 800, weight = 2.4, cool = 8, run = function(f)
      local n = f.phase + 1
      for i = 0, n - 1 do
        local t = i * 1.22
        local to
        f.at(t, function() f.play("jump") f.sound("Zombie/ZombieLungeLowPitch_meta", .9, .8) to = f.fit(f.target_pos(.3)) f.warn({at = to, radius = 250}, 1.12, {damage = 2.8, push = 1000, lift = 420, done = function() f.boom(to, 2) fx.burst(to, CASH) end}) end)
        f.leap{from = t + .36, to = function() return to end, secs = .78, height = 300}
        f.during(t, t + .36, function() f.turn(500) end)
      end
      return n * 1.22 + .5
    end},
    -- the party base
    {name = "voters", weight = 1.8, cool = 18, phase = 2, run = function(f)
      f.play("roar")
      f.at(.4, function() f.sound("Applause/Applause_Meta", 1, .9) fx.burst(f.ahead(0, 0, 300), CONFETTI) end)
      f.at(.7, function() f.helpers(1 + f.phase, {type = "bosses_voter", radius = 320, hurry = .27}) end)
      return 1.8
    end},
  },
  on_die = function(f)
    f.at(.3, function() U.pop(f.ahead(0, 0, 330), "MY FELLOW CITIZENS,", {size = 34, seconds = .8}) end)
    f.at(1.35, function() U.pop(f.ahead(0, 0, 330), "I WILL BE BR...", {size = 34, seconds = .9}) end)
    f.at(1.36, function() f.sound("Katana/KatanaHit_Meta", .8, .8) end)
    f.at(2.42, function() f.boom(f.ahead(-190), 2.4) f.sound("Grenade/GrenadeBounceMeta", 1.4, .4) fx.burst(f.ahead(-190, 0, 60), CASH) end)
    f.at(3.1, function() f.sound("Applause/Applause_Meta", 1, 1) fx.burst(f.ahead(-150, 0, 260), CONFETTI) end)
  end,
})
