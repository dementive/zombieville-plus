-- Mr. Snippy (beach): a hermit crab that moved into an ice cream truck. Learn: after the spin he is dizzy. Before the spin he is not.
local zcore, pack, S = ...
local fx, bosses, D = zcore.fx, zcore.bosses, zcore.danger
local SCOOPS = {S.art("scoop1", "scoop2", "scoop3")}
local TASTE = {{.78, .42, .48}, {.42, .70, .55}, {.80, .72, .50}} -- strawberry, mint, vanilla
local SAND = {shape = {"puff", "puff2"}, colors = {{.62,.52,.36}, {.48,.40,.28}}, count = 10, size = {30, 80}, speed = {160, 460}, gravity = 500, drag = 2, life = {.5, .9}}
local function sand(at, n) local o = {} for k, v in pairs(SAND) do o[k] = v end o.count = n or 10 fx.burst(at, o) end
local function splash(at, i, n) fx.burst(at, {shape = {"splat", "drop", "puff"}, colors = {TASTE[i], {.62, .54, .40}}, count = n or 14, size = {20, 58}, speed = {140, 460}, gravity = 950, life = {.5, .9}}) end

-- every ice cream truck plays this song. It is never far away
local SONG = {0, 0, 2, 2, 4, 7, 4, 0}
local function jingle(f, t0, step) for i, n in ipairs(SONG) do f.at(t0 + (i - 1) * step, function() f.sound("CoinPickup/CoinPickup_Meta", .9, .75 * 2 ^ (n / 12)) fx.burst(f.ahead(-60, 0, 330), {shape = "note", colors = {{1,.85,.3}, {1,.95,.7}}, glow = 2, count = 1, size = {34, 52}, speed = {60, 160}, up = 2, gravity = -80, life = {.7, 1}}) end) end end

bosses.define("bosses_crab", {
  name = "MR. SNIPPY", line = "Two scoops. No survivors.", bye = "The beach is out of ice cream",
  creature = pack.art("bosses_crab"), models = S.models("scoop1", "scoop2", "scoop3"), maps = {"beach"}, size = {135, 270}, land = 1.0, speed = 1.0, color = {1, .55, .42}, cash = 3000,
  arrive = function(f)
    local t = f.t
    jingle(f, t + .1, .17)
    f.during(t + .1, t + 1.0, function(k) if zcore.bus.frame % 4 == 0 then sand(f.ahead(-1100 * (1 - k) ^ 1.5, 0, 15), 2) end end)
    f.at(t + 1.95, function() f.boom(f.pos(), 1.5) f.sound("WeaponCrate/WeaponCrateOpen_Meta", 1, .7) end)
    f.at(t + 2.3, function() f.sound("Zombie/ZombieLungeLowPitch_meta", 1, .7) end)
  end,
  attacks = {
    -- one haircut, please
    {name = "snip", max = 480, weight = 3, cool = 4, run = function(f)
      local function snip(t0)
        local yaw
        f.at(t0, function() f.play("snap") yaw = f.aim(.1) f.warn({at = f.pos(), yaw = yaw, radius = 440, degrees = 80}, .73, {damage = 3, push = 850, done = function()
          f.sound("VolleyGun/VolleyGun_SnapShut_Meta", 1.2, .7) fx.burst(f.ahead(290, -40, 60), {preset = "sparks", count = 10}) zcore.camera.shake(.5, .25)
        end}) end)
        f.during(t0, t0 + .4, function() f.turn(480, yaw) end)
      end
      local n = f.last and 3 or f.phase
      for i = 0, n - 1 do snip(i * 1.12) end
      return n * 1.12 + .3
    end},
    -- the cone on the roof is loaded. What misses you stays on the floor, and it is sticky
    {name = "scoops", min = 200, weight = 2.8, cool = 6, run = function(f)
      local n = f.last and 3 or 2
      for i = 0, n - 1 do
        local t = i * .95
        f.at(t, function() f.play("scoop") end)
        f.at(t + .42, function()
          f.sound("GrenadeLauncher/GrenadeLauncherFire_Meta", .9, .7)
          local p = f.target_pos(.45)
          p.a0 = math.random() * 6
          for k = 0, f.phase do
            local taste = (i + k) % 3 + 1
            f.at(t + .42 + k * .06, function() f.lob{from = f.ahead(-35, 0, 400), to = S.around(p, k, f.phase, 270), secs = 1.25, height = 560, model = SCOOPS[taste], size = 1.25, spin = 80, radius = 150, damage = 2, push = 400, on_land = function(at)
              splash(at, taste) f.sound("ZombieSpit/ZombieSpit_Impact_Meta", .8, .8, at)
              f.zone{at = at, radius = 150, secs = 5.5, slow = .5, color = TASTE[taste]}
            end} end)
          end
        end)
      end
      f.during(0, n * .95, function() f.turn(200) end)
      return n * .95 + .6
    end},
    -- crabs attack sideways. It is a matter of pride
    {name = "scuttle", min = 220, weight = 2.8, cool = 5, run = function(f)
      local function go(t0, left)
        local yaw, side = f.aim(.15), left % 2 == 0 and 90 or -90
        f.at(t0, function() yaw = f.aim(.25) f.loop("scuttle") f.warn({at = f.pos(), yaw = yaw, length = 1150, width = 300}, .95) end)
        f.during(t0, t0 + .7, function() f.turn(520, yaw + side) if zcore.bus.frame % 4 == 0 then sand(f.ahead(0, -side, 10), 1) end end)
        f.at(t0 + .95, function()
          f.dash{from = f.t, yaw = yaw, sideways = true, speed = 1050, dist = 1150, width = 280, damage = 3, push = 1000, after = .4,
            wall = function() f.boom(f.pos(), 1.6) f.sound("BaseballBat/BaseballBat_Hit_Meta", 1, .6) f.stun(2.8) end,
            done = function(_, wall) if not wall then f.unloop() if left > 1 then go(f.t + .1, left - 1) end end end}
        end)
        f.len = t0 + 3
      end
      go(0, f.phase)
    end},
    -- everybody inside, close the doors, and round we go
    {name = "spin", weight = 2, cool = 14, run = function(f)
      f.at(0, function() f.loop("spin") f.sound("Minigun/MinigunSpindown_Meta", 1, 1.2) end)
      f.warn({at = f.pos(), radius = 260}, .95, {damage = 2.5, push = 900})
      local function go(t0, left)
        local yaw
        f.at(t0, function() yaw = f.aim(.2) f.warn({at = f.pos(), yaw = yaw, length = 1000, width = 290}, .62) end)
        f.at(t0 + .62, function()
          f.sound("SawedOff/SawedOffSpinMeta", 1, .7)
          f.dash{from = f.t, yaw = yaw, spin = true, speed = 1150, dist = 1000, width = 290, damage = 3, push = 1100, after = .4,
            done = function(_, wall)
              if wall then f.boom(f.pos(), 1.3) f.sound("Grenade/GrenadeBounceMeta", 1, .6) end
              if left > 1 then go(f.t + .05, left - 1) else f.stun(3) end
            end}
        end)
        f.len = t0 + 3
      end
      go(.95, 2 + f.phase)
    end},
    -- the song. They come running
    {name = "jingle", weight = 2, cool = 18, phase = 2, run = function(f)
      f.play("roar")
      jingle(f, .1, .17)
      f.at(.7, function() f.helpers(1 + f.phase, {radius = 330}) end)
      return 1.9
    end},
  },
  on_die = function(f)
    for i = 0, 5 do f.at(.2 + i * .15, function() sand(f.ahead(60 - 60 * (i % 3), i < 3 and 130 or -130, 15), 3) end) end
    f.at(1.25, function() f.boom(f.pos(), 2) f.sound("RocketLauncher/RPG_Explosion_Meta", .6, .7) end)
    f.at(2.66, function() for i = 1, 3 do splash(f.ahead(100, 0, 150), i, 8) end f.sound("ZombieSpit/ZombieSpit_Impact_Meta", 1.2, .7) fx.splat(f.ahead(130), {shape = "splat", color = TASTE[1], size = 260, life = 12}) end)
    for i = 0, 2 do f.at(3.25 + i * .22, function() f.sound("CoinPickup/CoinPickup_Meta", .7, .5 - .08 * i) end) end
  end,
})
