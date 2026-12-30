-- The Great Gourdon (old town): first prize at the county fair, then the pie contest came up. Learn: walk between the seeds, and mind the vine.
local zcore, pack, S = ...
local fx, bosses, D = zcore.fx, zcore.bosses, zcore.danger
local SEED, MINE, ROOT, PIE = S.art("seed", "pump", "root", "ppie")
local GUTS = {shape = {"splat", "drop", "puff"}, colors = {{.90, .42, .08}, {.75, .30, .05}, {.95, .70, .30}}, count = 16, size = {22, 70}, speed = {200, 620}, up = 1.5, gravity = 1100, life = {.5, 1}}
local DIRT = {shape = {"puff", "shard"}, colors = {{.30,.20,.12}, {.20,.13,.08}}, count = 8, size = {20, 54}, speed = {180, 480}, up = 2, gravity = 1200, life = {.4, .8}}
local function guts(at, n) local o = {} for k, v in pairs(GUTS) do o[k] = v end o.count = n or 16 fx.burst(at, o) end

local function root(f, at, wait, r)
  f.warn({at = at, radius = r or 110}, wait, {damage = 2.2, push = 380, lift = 480, done = function()
    fx.burst(at, DIRT) f.sound("Zombie/newEmerge2", .9, .8, at)
    f.prop{model = ROOT, at = at, yaw = math.random(360), secs = 1.5, rise = .12, scale = 1.5, tall = 190}
  end})
end
-- a pumpkin that waits. Then it does not
local function mine(f, at)
  local fuse = 2.4
  f.prop{model = MINE, at = at, yaw = zcore.camera.get().yaw + 180, secs = fuse, scale = 1.35, tall = 1, lift = 26, step = function(e, t)
    local k = t / fuse
    local q = 1.35 * (1 + .12 * k * math.sin(t * (8 + 22 * k)))
    e.sx, e.sy, e.sz = q, q, 2.7 - q
  end}
  f.warn({at = at, radius = 185}, fuse, {damage = 2.4, push = 700, done = function() S.bang(f, at, .7) guts(at, 12) fx.splat(at, {shape = "splat", color = {.60, .26, .05}, size = 170, life = 8}) end})
end

bosses.define("bosses_pumpkin", {
  name = "THE GREAT GOURDON", line = "Blue ribbon. Red everything.", bye = "Dessert is served",
  creature = pack.art("bosses_pumpkin"), models = S.models("seed", "pump", "root", "ppie"), maps = {"old"}, size = {128, 280}, land = 1.9, speed = 1.0, color = {1, .62, .20}, cash = 3000,
  arrive = function(f)
    local t = f.t
    for i, q in ipairs({.70, 1.25, 1.78}) do f.at(t + q, function() f.sound("Crossbow/CrossbowShot_Meta", 1, .9 - .15 * i) fx.burst(f.ahead(0, 0, 40 * i), {preset = "dust", count = 4 + 3 * i, radius = 40 * i}) zcore.camera.shake(.2 * i, .2) end) end
    f.at(t + 2.2, function() f.boom(f.pos(), 1.7) f.sound("Zombie/ZombieLungeLowPitch_meta", 1.2, .6) guts(f.ahead(0, 0, 270), 14) end)
  end,
  attacks = {
    -- the seeds fly in a fan with gaps. The second fan covers the gaps of the first
    {name = "seeds", min = 180, weight = 3, cool = 4, run = function(f)
      local yaw = f.aim()
      local function fan(t0, n, shift)
        f.at(t0, function() f.play("spit") yaw = f.aim(.1) end)
        f.during(t0, t0 + .42, function() f.turn(420, yaw) end)
        f.at(t0 + .5, function()
          f.sound("ZombieSpit/ZombieSpit_Launch_Meta", 1.1, .8) guts(f.ahead(120, 0, 160), 8)
          for i = 0, n - 1 do f.bolt{from = f.ahead(110, 0, 105), yaw = f.yaw + (i - (n - 1) / 2) * 15 + shift, model = SEED, size = 1.5, tumble = true, speed = 560, range = 1300, radius = 34, damage = 1.7, push = 260} end
        end)
      end
      local n = f.phase + 1
      for i = 0, n - 1 do fan(i * .98, i % 2 == 0 and 7 or 6, 0) end
      return n * .98 + .35
    end},
    -- something grabs from below, right where you stand. So do not stand
    {name = "roots", weight = 2.8, cool = 6, run = function(f)
      f.play("roots")
      f.at(.5, function() f.boom(f.ahead(120), 1.2) f.sound("Grenade/GrenadeBounceMeta", 1, .5) end)
      local n = 4 + 2 * f.phase
      for i = 0, n - 1 do f.at(.55 + i * .23, function() root(f, f.target_pos(.12), .75) if f.last and i % 3 == 0 then local p = f.target_pos(.7) root(f, p, .85) end end) end
      return .55 + n * .23 + .7
    end},
    -- the vine comes round once, all the way in front of him
    {name = "whip", max = 560, weight = 3, cool = 4, run = function(f)
      local function crack(t0)
        local yaw
        f.at(t0, function() f.play("whip") yaw = f.aim(.05) f.warn({at = f.pos(), yaw = yaw, radius = 520, degrees = 170}, 1.0, {damage = 2.6, push = 900, done = function()
          f.sound("SilencedPistol/SilencedPistolShot_Meta", 1.5, .8) fx.burst(f.ahead(330), {preset = "leaves", count = 14, radius = 180}) zcore.camera.shake(.45, .2)
        end}) end)
        f.during(t0, t0 + .4, function() f.turn(420, yaw) end)
      end
      crack(0)
      if f.last then crack(1.4) return 3 end
      return 1.6
    end},
    -- the kids are going out tonight
    {name = "patch", min = 0, weight = 2.4, cool = 10, run = function(f)
      f.play("mines")
      local n = 3 + 2 * f.phase
      f.at(.4, function() f.sound("GrenadeLauncher/GrenadeLauncherFire_Meta", 1, .8) guts(f.ahead(0, 0, 280), 8)
        local c = f.target_pos(.2)
        c.a0 = math.random() * 6
        for i = 0, n - 1 do f.at(.4 + i * .07, function()
          local to = S.around(c, i, n - 1, 250 + 90 * (i % 2))
          if D.wall(c, math.deg(math.atan(to.Y - c.Y, to.X - c.X)), 330) < 200 then to = {X = (to.X + c.X) / 2, Y = (to.Y + c.Y) / 2, Z = to.Z} end
          f.lob{from = f.ahead(0, 0, 300), to = to, secs = .95, height = 420, model = MINE, size = 1.35, spin = 420, radius = 70, damage = 1, push = 200, on_land = function(at) f.sound("Grenade/GrenadeBounceMeta", .6, .9, at) mine(f, at) end}
        end) end
      end)
      return 1.7
    end},
    -- no brakes
    {name = "roll", min = 260, weight = 2.4, cool = 8, phase = 2, run = function(f)
      local function go(t0, left)
        local yaw
        f.at(t0, function() yaw = f.aim(.25) f.loop("roll") f.sound("Minigun/MinigunSpindown_Meta", .8, .7) f.warn({at = f.pos(), yaw = yaw, length = 1300, width = 260}, .9) end)
        f.during(t0, t0 + .7, function() f.turn(520, yaw) if zcore.bus.frame % 3 == 0 then fx.burst(f.ahead(-110, 0, 20), {preset = "dust", count = 1}) end end)
        f.at(t0 + .9, function()
          f.dash{from = f.t, yaw = yaw, speed = 1100, dist = 1300, width = 250, damage = 3.4, push = 1150, steer = 12, after = .4,
            wall = function() f.boom(f.ahead(110), 1.9) guts(f.ahead(100, 0, 120), 20) f.sound("BaseballBat/BaseballBat_Hit_Meta", 1, .6) f.stun(3.2) end,
            done = function(_, wall) if not wall then f.unloop() if left > 1 then go(f.t + .1, left - 1) end end end}
        end)
        f.len = t0 + 3
      end
      go(0, f.phase - 1)
    end},
  },
  on_die = function(f)
    for i = 0, 5 do f.at(.3 + i * .28, function() f.sound("Crossbow/CrossbowShot_Meta", .7, .5 + .12 * i) guts(f.ahead(0, 0, 280), 4 + i) end) end
    f.at(2.12, function()
      local at = f.ahead(0, 0, 170)
      S.bang(f, at, 1.5) guts(at, 34) guts(at, 30)
      fx.burst(at, {shape = "drop", colors = {{.85, .76, .50}}, count = 26, size = {20, 34}, speed = {400, 900}, gravity = 1300, life = {.7, 1.2}})
      for i = 0, 6 do fx.splat(S.around(f.pos(), i, 6, 190), {shape = "splat", color = {.62, .27, .05}, size = 150 + 60 * (i % 3), life = 14}) end
      zcore.camera.shake(1.6, .6)
    end)
    f.at(2.75, function() f.prop{model = PIE, at = f.pos(), yaw = f.yaw, secs = 2.8, fall = 700, rise = .5, scale = 1.5, on_land = function(at) f.sound("Applause/Applause_Meta", .9, 1) fx.burst(at, {preset = "stars", count = 14}) end} end)
  end,
})
