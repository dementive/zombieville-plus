-- Deep-Space Chrome Catfish Summoner with Heated Seats: a hole in space opens on the ground and drags whoever stands near
-- into the middle, something with two bucket seats circles in it, and then the catfish comes up under them, mouth first.
local zcore, pack, D = ...
local WHITE = zcore.root .. "/art/map/white.png"           -- for flat unlit colour (a "glow" washes out to white under the street lamps)
local gear, bus, fx, ui, hooks = zcore.gear, zcore.bus, zcore.fx, zcore.ui, zcore.hooks
local Quick = require("zcore.quick")
local sin, cos, rad, deg, atan, sqrt, min, max, pi, rnd = math.sin, math.cos, math.rad, math.deg, math.atan, math.sqrt, math.min, math.max, math.pi, math.random
local TEAL, CHROME = {.1, 1, .85}, {.8, .9, 1}
local MOST, RADIUS = 5, 235                                   -- how many it swallows, and how wide the hole is
local OPEN, WARN, RISE, HANG, DIVE, AFTER = .25, 1, .32, .62, .85, 1.1
local smooth = function(t) t = max(0, min(1, t)) return t * t * (3 - 2 * t) end

---------------------------------------------------------------- the swallowed leave no bodies behind
local unseen = {}                                             -- zombie address -> until when its corpse is not to be seen
local hidden, watched = {}, {}                                -- corpse address -> corpse we hid; classes we listen to
local eating                                                  -- set while we are doing the swallowing
local function corpse(self)
  local c = self:get()
  local a = c:GetAddress()
  if eating then
    hidden[a] = c
    c:SetActorHiddenInGame(true)
  elseif hidden[a] then
    hidden[a] = nil
    c:SetActorHiddenInGame(false)
  end
end
local function watch()
  for _, c in ipairs(FindAllOf("SkelMeshEffect") or {}) do
    if c:IsValid() then
      local n = c:GetClass():GetFullName():match("%S+$")
      if not watched[n] and not n:find("Erupt") then watched[n] = true hooks.on(n .. ":BlueprintSequence", corpse) end
    end
  end
end
bus.on("level", function() hidden = {} end)

local function swallow(run, e)                                -- it dies like any zombie (money, counts), but nobody sees it
  eating = true
  run.hit(e, 100, {style = "normal", from = {X = e.x, Y = e.y + 1, Z = e.h}, speed = 1, up = 0})
  eating = nil
end

---------------------------------------------------------------- the show
local function target(s)                                      -- the middle of the first bunch in the way
  local first = D.aim(s, 1000, 220)
  if not first then return D.point(s, 620) end
  local x, y, n = 0, 0, 0
  for _, e in ipairs(gear.near({X = first.x, Y = first.y, Z = first.h}, 220)) do
    if n < MOST then x, y, n = x + e.x, y + e.y, n + 1 end
  end
  return D.spot(x / n, y / n, first.h)
end

local BIG = 1.3                                              -- it is a GIANT space catfish

D.gun("catfish", {
  name = "Space Catfish", title = "Deep-Space Chrome Catfish Summoner with Heated Seats", price = 40000, ammo = 8, rate = .8, base = "Deagle",
  model = "dex_catfish", icon = "dex_catfish", color = TEAL,
  pitch = "This catfish been orbiting Neptune since before soup. He don't like nobody. He like you a little.",
  does = "Opens a hole in space. A giant catfish leaps out, swallows up to five and dives back in.",
  facts = {{"Heated seats", "Both"}, {"Swallows", "5"}},
  fire = function(run, s)
    watch()
    local c = target(s)
    local floor_z = c.Z
    local camyaw = s.yaw
    do local cm = Quick.camera() if cm then camyaw = cm:GetCameraRotation().Yaw end end
    local side = camyaw + 90                                   -- it dives across the screen, so that you see all of it
    if gear.wall({X = c.X, Y = c.Y, Z = floor_z + 80}, side, 420) < 400 then side = camyaw - 90 end
    local ux, uy = cos(rad(side)), sin(rad(side))
    local to = D.spot(c.X + ux * 280, c.Y + uy * 280, floor_z + 60)

    local function hole(at, size, turn)
      local h = {deep = run.prop("dex_catfish_deep", {at = {X = at.X, Y = at.Y, Z = at.Z + 4}, scale = .01}),
        swirl = run.prop("dex_catfish_swirl", {at = {X = at.X, Y = at.Y, Z = at.Z + 6}, picture = WHITE, tint = {.03, .55, .5, .9}, scale = .01}),
        rim = run.prop("dex_catfish_rim", {at = {X = at.X, Y = at.Y, Z = at.Z + 6}, picture = WHITE, tint = {.1, 1.5, 1.2, 1}, scale = .01}), size = size, turn = turn}
      function h.set(k, t)
        local r = max(.01, size * k)
        h.deep.s, h.swirl.s, h.rim.s = r, r, r * (1 + .03 * sin(t * 14))
        h.swirl.yaw = -t * turn
        h.deep.yaw = t * 20
      end
      return h
    end
    local first, second                                        -- the second one opens where it goes back in
    local caught, fish = {}, nil

    -- a ball of deep space flies from the gun to the spot
    local seed = run.prop("dex_catfish_rim", {at = s.from, picture = WHITE, tint = {.1, 1.8, 1.5, 1}, scale = .25})
    fx.flash(s.from, {color = TEAL, power = 1.2, reach = 400, seconds = .2})

    local function take()
      for _, e in ipairs(gear.near(c, RADIUS + 50)) do
        if not e.boss and #caught < MOST then
          local m = {e = e, i = #caught + 1}
          m.fn = function(_, h, dt)
            local t = run.t - OPEN
            if m.gone then                                      -- in the belly: far below, going where the fish goes
              h.vx, h.vy, h.lift = (c.X - e.x) * 4, (c.Y - e.y) * 4, -1500
            elseif m.up then                                    -- riding the lower jaw
              local a = m.i * 2.4
              local wx, wy = c.X + cos(a) * (m.i == 1 and 0 or 55), c.Y + sin(a) * (m.i == 1 and 0 or 55)
              h.vx, h.vy = (wx - e.x) * 6, (wy - e.y) * 6
              h.lift = m.up
              h.roll, h.pitch = sin(run.t * 17 + m.i) * 40, cos(run.t * 13 + m.i * 2) * 35
              h.yaw = m.i * 70 + run.t * 300
            else                                                -- dragged round and round, towards the middle
              local x, y = c.X - e.x, c.Y - e.y
              local d = max(1, sqrt(x * x + y * y))
              local pull = min(420, d * 3)
              local swirl = min(260, d * 2)
              h.vx, h.vy = x / d * pull - y / d * swirl, y / d * pull + x / d * swirl
              h.yaw = deg(atan(y, x)) + t * 420
              h.roll = sin(t * 11 + m.i) * 18
              h.lift = -26 * min(1, t * 2)                      -- and ankle deep in it
            end
          end
          local taken = false
          for _, o in ipairs(caught) do if o.e == e then taken = true end end
          if not taken and gear.hold(e, 12, m.fn) then caught[#caught+1] = m end
        end
      end
    end
    local function mine(m) return gear.alive(m.e) and m.e.hold and m.e.hold.fn == m.fn end

    -- the fish: `u` = which way it points (0 = straight up, then over towards `side`)
    local turned = side == camyaw + 90 and 1 or -1              -- which way is "a bit towards the camera"
    local function place(x, y, z, pitch, show)                 -- show 0..1: turned so that you can look into its mouth
      fish.x, fish.y, fish.z, fish.pitch, fish.yaw = x, y, z, pitch, side + turned * 40 * (show or 0)
    end
    local function splash(at, big)
      local g = {X = at.X, Y = at.Y, Z = at.Z + 12}
      fx.burst(g, {preset = "shock", color = TEAL, size = 160 * big, grow = 4, life = .5})
      fx.burst(g, {shape = {"drop", "puff"}, colors = {TEAL, {.5, 1, .95}, {.2, .5, .9}}, glow = 2, count = 36 * big, clump = 3, size = {26, 60}, speed = {350, 700}, up = 1.6, gravity = 1500, life = {.5, .9}, floor = at.Z})
      fx.burst(g, {preset = "stars", color = {.9, .95, 1}, count = 14 * big, size = {18, 34}, speed = {300, 650}})
      fx.burst(g, {mesh = {"Dirt1", "Dirt2", "Dirt3"}, count = 10 * big, size = {.5, 1.2}, speed = {300, 600}, up = 2, gravity = 1500, life = {.7, 1}, floor = at.Z})
      fx.flash({X = at.X, Y = at.Y, Z = at.Z + 150}, {color = TEAL, power = 2.5 * big, reach = 900, seconds = .3})
    end

    local stage, bubble, burped, chomped = "fly", 0, false, false
    run.tick = function(dt)
      local t = run.t
      if stage == "fly" then
        local k = min(1, t / OPEN)
        seed.x, seed.y, seed.z = s.from.X + (c.X - s.from.X) * k, s.from.Y + (c.Y - s.from.Y) * k, s.from.Z + (floor_z - s.from.Z) * k + 260 * 4 * k * (1 - k)
        seed.yaw, seed.roll, seed.pitch = t * 900, t * 1300, t * 700
        if k >= 1 then
          seed.s = .001
          stage = "warn"
          first = hole(c, RADIUS / 100, 420)
          take()
          splash(c, .5)
          D.sound("ProtectiveShield/ProtectiveShield_Meta", c, 1, .45)
          ui.pop({X = c.X, Y = c.Y, Z = floor_z + 130}, "Incoming catfish", {color = {R = .5, G = 1, B = .9, A = 1}, size = 34, seconds = WARN})
        end
        return
      end
      local u = t - OPEN                                       -- seconds since the hole opened
      if stage == "warn" then
        first.set(smooth(u / .3), u)
        if u < WARN * .7 then take() end
        bubble = bubble - dt
        if bubble <= 0 then
          bubble = .06
          local a, r = rnd() * 2 * pi, RADIUS * (.55 + rnd() * .7)
          fx.burst({X = c.X + cos(a) * r, Y = c.Y + sin(a) * r, Z = floor_z + 14}, {shape = "star5", color = TEAL, glow = 2.5, count = 2, size = {12, 24}, dir = {X = -cos(a), Y = -sin(a), Z = .25}, spread = .1, speed = r * 1.8, gravity = -60, drag = 0, life = .5, rank = .6})
        end
        if not fish and u > .22 then
          fish = run.puppet("dex_catfish_fish", {at = {X = c.X, Y = c.Y, Z = floor_z - 650}, scale = BIG})
          fish.loop = "idle" fish.rate = 1.6
          D.sound("Zombie/ZombieLungeLowPitch_meta", c, 1, .4)
        end
        if fish then                                            -- two heated seats and a fin, circling
          local a = (u - .22) * 7.2
          local r = 135
          local up = smooth((u - .22) / .25) * (1 - smooth((u - (WARN - .18)) / .18))
          fish.x, fish.y, fish.z = c.X + cos(a) * r, c.Y + sin(a) * r, floor_z - 440 + 300 * up
          fish.yaw, fish.pitch = deg(a) + 90, 0
          if rnd() < dt * 30 then fx.burst({X = fish.x, Y = fish.y, Z = floor_z + 14}, {shape = "ring", ground = true, color = TEAL, glow = 2, count = 1, size = 90, speed = 0, gravity = 0, life = .4, grow = 2, fade = true}) end
        end
        if u > WARN then
          stage = "rise"
          fish.loop = "open" fish.rate = 1
          place(c.X, c.Y, floor_z - 540, 80, 1)
          splash(c, 1)
          D.sound("BoomerExplosion/BoomerDeath", c, 1, .55)
          D.sound("Grenade/GrenadeBounceMeta", c, 1, .35)
          for _, e in ipairs(gear.near(c, RADIUS + 90)) do
            local m
            for _, o in ipairs(caught) do if o.e == e then m = o end end
            if e.boss then run.hit(e, 3, {from = c})
            elseif not m then gear.push(e, c, 640, {up = 480, spin = 420}) end      -- not on the menu today: splashed away
          end
          ui.pop({X = c.X, Y = c.Y, Z = floor_z + 260}, "SPLOOSH", {color = {R = .5, G = 1, B = .9, A = 1}, size = 52, seconds = .9})
        end
        return
      end
      local v = u - WARN                                       -- seconds since it came up
      local apex = floor_z + 105
      if v < RISE + HANG then
        first.set(1, u)
        local k = min(1, v / RISE)
        k = 1 - (1 - k) ^ 3
        local z = floor_z - 540 + (apex - floor_z + 540) * k + sin(max(0, v - RISE) * 6) * 16
        place(c.X - ux * 40, c.Y - uy * 40, z, 66 + 14 * (1 - k) - 6 * sin(v * 9), 1)
        -- the mouth is about 140 above the middle of the fish when it stands on its tail
        for _, m in ipairs(caught) do
          if mine(m) and not m.gone then m.up = max(-26, z + 125 + (m.i % 2) * 40 - floor_z) end
        end
        if not chomped and v > RISE + .12 then chomped = true fish.loop = "chew" fish.play("gulp") D.sound("Zombie/ZombieBite_Meta", c, 1, .45) end
        if chomped and not fish.ate and v > RISE + .12 + .17 then
          fish.ate = true
          local n = 0
          for _, m in ipairs(caught) do if mine(m) then m.gone = true n = n + 1 end end
          local mouth = {X = c.X, Y = c.Y, Z = z + 180 * BIG}
          fx.burst(mouth, {shape = {"drop", "puff"}, colors = {TEAL, {.6, 1, .95}}, glow = 2, count = 18, clump = 3, size = {22, 46}, speed = {200, 420}, gravity = 1300, life = {.4, .7}})
          if n > 0 then
            fx.burst(mouth, {preset = "stars", count = 10, size = {20, 34}})
            D.sound("BaseballBat/BaseballBat_Hit_Meta", c, 1, .45)
          end
          ui.pop({X = c.X, Y = c.Y, Z = z + 60}, n > 0 and "GULP" or "...nothing?", {color = ui.WHITE, size = 50, seconds = .9})
        end
        return
      end
      local d = (v - RISE - HANG) / DIVE                       -- over in a big arc, and back in head first
      if d < 1 then
        if not second then second = hole(to, 1.75, -420) end
        first.set(1 - smooth((d - .55) / .45), u)
        second.set(smooth(d / .35), u)
        local x = 280 * (d * .35 + .65 * smooth(d))
        local z = apex + 620 * d - 1300 * d * d
        place(c.X - ux * 40 + ux * x, c.Y - uy * 40 + uy * x, z, 66 - 156 * smooth(d * 1.05), 1 - smooth(d * 2))
        if d > .66 and not fish.in_ then fish.in_ = true splash(to, .8) D.sound("BoomerExplosion/BoomerDeath", to, .8, .8) end
        return
      end
      local a = v - RISE - HANG - DIVE                         -- gone. the holes close, and one of them has had a big meal
      if not burped then
        fish.z = floor_z - 1000
        first.set(0, u)
        second.set(1 - smooth((a - .35) / .5), u)
        if a > .42 then
          burped = true
          local g = {X = to.X, Y = to.Y, Z = to.Z + 30}
          local n = 0
          for _, m in ipairs(caught) do if mine(m) then n = n + 1 end end
          if n > 0 then
            fx.burst(g, {preset = "bones", count = 7 * n, size = {34, 56}, speed = {260, 560}, up = 2.2, floor = to.Z, bounce = .35, life = {1, 1.5}})
            fx.burst(g, {preset = "bubbles", count = 16, size = {26, 60}})
            fx.burst(g, {shape = "cloud", soft = true, fade = true, alpha = .7, color = {.35, .7, .3}, count = 8, size = {80, 150}, speed = {100, 220}, up = 1, gravity = -120, life = {.6, 1}})
            D.sound("ZombieSpit/ZombieGurgle_LowFrequency_Meta", g, 1, .55)
            ui.pop({X = to.X, Y = to.Y, Z = to.Z + 130}, "BURP.", {color = {R = .7, G = 1, B = .5, A = 1}, size = 46, seconds = 1.1})
          end
          for _, m in ipairs(caught) do
            if mine(m) then
              local e = m.e
              gear.free(e)                                     -- its body comes back for the moment of dying, unseen
              swallow(run, e)
            end
          end
        end
      else
        second.set(1 - smooth((a - .35) / .5), u)
        if a > AFTER then run.over() end
      end
    end

    run.ending = function()
      for _, m in ipairs(caught) do if mine(m) then gear.free(m.e) end end
    end
  end,
})
