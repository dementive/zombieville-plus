-- Genuine Saturn-Ring Hula Defense System: eight seconds of Saturn's own ring hula-hooping round your middle, teeth and
-- all, with the planet still attached and complaining. Whatever it touches gets sliced.
local zcore, pack, D = ...
local WHITE = zcore.root .. "/art/map/white.png"           -- for flat unlit colour (a "glow" washes out to white under the street lamps)
local gear, bus, fx, ui = zcore.gear, zcore.bus, zcore.fx, zcore.ui
local sin, cos, rad, sqrt, min, max, pi, rnd = math.sin, math.cos, math.rad, math.sqrt, math.min, math.max, math.pi, math.random
local ORANGE, CREAM, PINK, AMBER = {1, .42, .06}, {1, .78, .45}, {1, .2, .5}, {1, .66, .12}
local SECS, REACH, RING = 8, 250, 228                        -- how long, how far it cuts, how wide the ring is drawn
local BEAT = .2                                              -- it cuts this often: 1 unit a second
local smooth = function(t) t = max(0, min(1, t)) return t * t * (3 - 2 * t) end
local worn = {}                                              -- player address -> the run whose ring is round them
local CALLS = {"Saturn hung up.", "Saturn wants it back.", "Saturn left a voicemail.", "Saturn is very upset."}

local function refund(s)
  local address = s.player:GetAddress()
  for _, rec in pairs(D.live) do
    if rec.def.id == "saturn" and rec.p:IsValid() and rec.p:GetAddress() == address then
      local w = rec.p.EquippedWeapons[rec.slot + 1]
      if w and w:IsValid() then w.CurrentAmmo = min(w.MaxAmmo, w.CurrentAmmo + 1) end
    end
  end
end

D.gun("saturn", {
  name = "Saturn Ring", title = "Genuine Saturn-Ring Hula Defense System", price = 30000, ammo = 5, rate = 1, base = "Deagle",
  model = "dex_saturn", icon = "dex_saturn", color = ORANGE,
  pitch = "Took that straight off Saturn. Saturn still calling me. Nine hundred degrees, dishwasher safe.",
  does = "Saturn's ring spins around you for eight seconds and slices whatever comes close.",
  facts = {{"Heat", "900 degrees"}, {"Lasts", "8 seconds"}},
  fire = function(run, s)
    local key = s.player:GetAddress()
    if worn[key] and not worn[key].done then                  -- already wearing it: keep your charge
      refund(s)
      ui.pop(s.at, "One ring at a time", {color = ui.WHITE, size = 24, seconds = .8})
      return
    end
    worn[key] = run
    local hip = s.floor + 78
    local c = {X = s.at.X, Y = s.at.Y, Z = hip}
    local function band(r, color, power)
      local p = run.prop("dex_saturn_band", {at = c, picture = WHITE, tint = {color[1] * power, color[2] * power, color[3] * power, .95}, scale = .01})
      return {p = p, r = r}
    end
    local bands = {band(RING, PINK, 1.3), band(RING - 17, CREAM, .75), band(RING - 30, ORANGE, 1.3), band(RING - 48, AMBER, .9), band(RING - 66, ORANGE, .8)}
    local teeth = run.prop("dex_saturn_teeth", {at = c, picture = WHITE, tint = {1.7, .75, .08, .9}, scale = .01})
    local planet = run.prop("dex_saturn_planet", {at = c, scale = .01})
    local rocks = {}
    for i = 1, 7 do rocks[i] = {p = run.prop("dex_saturn_rock", {at = c, scale = .01}), a = i * 2 * pi / 7, r = RING - 58 + rnd() * 50, w = 3.4 + rnd() * 1.6, h = rnd() * 6, s = .7 + rnd() * .8} end

    local cut = setmetatable({}, {__mode = "k"})             -- zombie -> when the ring may bite it again
    local spin, orbit, spark, sound, beat, said = 0, 0, 0, 0, 0, 0
    local patch = run.keep(D.patch({X = c.X, Y = c.Y, Z = s.floor + 4}, ORANGE, .3))
    local ground, look = s.floor, 0

    fx.burst(c, {preset = "shock", color = ORANGE, size = 120, grow = 5, life = .45})
    fx.flash(c, {color = ORANGE, power = 2, reach = 700, seconds = .25})
    fx.burst(c, {preset = "stars", color = CREAM, count = 14, size = {18, 30}})
    D.sound("ArcRifle/ArcRiflePowerUp_Meta", s.at, 1, .7)
    ui.pop(s.at, "Incoming call: SATURN", {color = {R = 1, G = .75, B = .35, A = 1}, size = 30, seconds = 1.6, up = 190})
    for i = 0, 3 do bus.after(.25 + i * .2 + (i > 1 and .25 or 0), function() if not run.done then D.sound("CountdownBeep/CountdownBeep_Meta", s.at, .6, i % 2 == 0 and 1.7 or 1.35) end end, "dex") end

    run.tick = function(dt)
      local t = run.t
      local p = s.player
      if t > SECS or not p:IsValid() or p.IsDead then run.over() return end
      local l = p:K2_GetActorLocation()
      look = look - dt
      if look <= 0 then look = .2 ground = gear.ground(l.X, l.Y, l.Z) or ground end
      c.X, c.Y, c.Z = l.X, l.Y, ground + 74 + sin(t * 5) * 8
      local on = smooth(t / .35) * (1 - smooth((t - SECS + .45) / .45))
      if t > SECS - 1.3 and sin(t * 30) > .55 then on = on * .9 end           -- it flickers before it goes home
      spin = spin + dt * 430
      orbit = orbit + dt * 3.1
      -- the hula: the whole ring is tipped, and the tip goes round
      local tip, phase = 10, t * 8.5
      for i, b in ipairs(bands) do
        local q = b.p
        q.x, q.y, q.z = c.X, c.Y, c.Z + (i - 3) * .8
        q.yaw, q.pitch, q.roll = 0, tip * cos(phase), -tip * sin(phase)
        q.s = max(.01, b.r / 100 * on * (1 + .012 * sin(t * 23 + i * 2)))
      end
      teeth.x, teeth.y, teeth.z, teeth.yaw = c.X, c.Y, c.Z, spin
      local local_ = phase - rad(spin)
      teeth.pitch, teeth.roll = tip * cos(local_), -tip * sin(local_)
      teeth.s = max(.01, RING / 100 * on)
      local function high(a) return rad(tip) * cos(phase - a) end            -- how much the ring rises at this angle, per unit of radius
      local px, py = c.X + cos(orbit) * RING * on, c.Y + sin(orbit) * RING * on
      planet.x, planet.y, planet.z = px, py, c.Z + high(orbit) * RING + 6
      planet.yaw, planet.roll = orbit * 57.3 + 180, sin(t * 11) * 14
      planet.s = max(.01, 1.7 * on)
      for _, r in ipairs(rocks) do
        r.a = r.a + r.w * dt
        local q = r.p
        q.x, q.y, q.z = c.X + cos(r.a) * r.r * on, c.Y + sin(r.a) * r.r * on, c.Z + high(r.a) * r.r + sin(t * 4 + r.h) * 12
        q.yaw, q.pitch, q.s = t * 300 + r.h * 50, t * 220, max(.01, r.s * on)
      end
      patch.x, patch.y, patch.z, patch.sx, patch.sy = c.X, c.Y, ground + 4, 5.6 * on + .01, 5.6 * on + .01

      spark = spark - dt
      if spark <= 0 then                                       -- sparks fly off where the planet grinds round, and off the rim
        spark = .045
        fx.burst({X = px, Y = py, Z = planet.z}, {shape = "spark", color = rnd() < .5 and AMBER or PINK, glow = 8, count = 2, size = {16, 30}, dir = {X = sin(orbit), Y = -cos(orbit), Z = .3}, spread = .4, speed = {200, 420}, gravity = 500, life = {.2, .4}, rank = .7})
        local a = rnd() * 2 * pi
        fx.burst({X = c.X + cos(a) * RING * on, Y = c.Y + sin(a) * RING * on, Z = c.Z + high(a) * RING}, {shape = "ember", color = ORANGE, glow = 5, count = 1, size = {10, 18}, speed = {20, 80}, up = 2, gravity = -120, life = {.35, .6}, rank = .5})
      end

      beat = beat - dt
      if beat <= 0 and t > .2 and t < SECS - .2 then
        beat = BEAT / 2
        sound = sound - BEAT / 2
        for _, e in ipairs(gear.near(c, REACH + 15)) do
          if e.d <= REACH and (cut[e] or 0) <= bus.now then
            cut[e] = bus.now + BEAT - .01
            local x, y = e.x - c.X, e.y - c.Y
            local d = max(1, sqrt(x * x + y * y))
            local hit = {X = c.X + x / d * min(d, RING), Y = c.Y + y / d * min(d, RING), Z = c.Z + 6}
            fx.burst(hit, {shape = "slash", color = CREAM, glow = 5, count = 1, size = {120, 170}, speed = 0, gravity = 0, spin = {-900, 900}, life = .18, fade = true})
            fx.burst(hit, {preset = "sparks", count = 6, color = AMBER, colors = false, size = {14, 26}})
            -- the survivors stay where they are (in the ring), the finished ones are thrown off it, spinning
            local dead = run.hit(e, BEAT, {style = "axe", from = c, up = 620})
            if dead then
              fx.burst({X = e.x, Y = e.y, Z = e.h + 20}, {preset = "gore", count = 10, clump = 2})
              if said <= bus.now then said = bus.now + .45 ui.pop({X = e.x, Y = e.y, Z = ground + 150}, ({"SLICE", "CHOP", "SHWING", "HULA!"})[rnd(4)], {color = {R = 1, G = .7, B = .25, A = 1}, size = 32, seconds = .6}) end
              D.sound("Chainsaw/ChainsawHits_Meta", hit, .8, 1.25)
            elseif sound <= 0 then
              sound = .18
              D.sound("ArcRifle/ArcRifleShot_Meta", hit, .35, 1.8)
            end
          end
        end
      end
    end

    run.ending = function()
      if worn[key] == run then worn[key] = nil end
      if s.player:IsValid() and not s.player.IsDead then
        fx.burst(c, {preset = "shock", color = CREAM, size = 420, grow = -.8, life = .35})
        ui.pop(s.at, CALLS[rnd(#CALLS)], {color = ui.WHITE, size = 24, seconds = 1.2, up = 170})
      end
    end
  end,
})
