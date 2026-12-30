-- Gold-Dipped Satellite Finger 9000: a red dot runs out ahead of you and draws a line (turn while it runs and the line
-- bends), the satellite drops by with a raccoon on top, and the sky burns along the line. Comes with a horoscope.
local zcore, pack, D = ...
local PLAIN = zcore.root .. "/art/map/white.png"           -- for flat unlit colour (a "glow" washes out to white under the street lamps)
local gear, bus, fx, ui = zcore.gear, zcore.bus, zcore.fx, zcore.ui
local Quick = require("zcore.quick")
local sin, cos, rad, deg, atan, tan, sqrt, min, max, pi, rnd = math.sin, math.cos, math.rad, math.deg, math.atan, math.tan, math.sqrt, math.min, math.max, math.pi, math.random
local RED, GOLD, WHITE = {1, .07, .04}, {1, .72, .2}, {1, .97, .85}
local DRAW, WAIT, BURN, LEAVE = 1.1, .42, 1.25, 1             -- the line, the delay, the beam, going home
local NEAR, FAR, WIDE = 230, 880, 135                        -- (further than this leaves the screen)
local smooth = function(t) t = max(0, min(1, t)) return t * t * (3 - 2 * t) end
local STARS = {"Avoid the sky today.", "You will meet a tall dark beam.", "Your lucky number is 9000.", "Mars says: not your week.", "Good day to stand elsewhere.",
  "Raccoon rising. Hide your trash.", "A stranger will burn a line.", "Romance: no. Lasers: yes.", "Venus is in your driveway.", "Do not sign anything. Run."}

local function camera()
  local cm = Quick.camera()
  if not cm then return 0, function() return 420 end end
  local c, r = cm:GetCameraLocation(), cm:GetCameraRotation()
  local x, y, down = cos(rad(r.Yaw)), sin(rad(r.Yaw)), tan(rad(-r.Pitch - 9))
  return r.Yaw, function(at) return c.Z - ((at.X - c.X) * x + (at.Y - c.Y) * y) * down - at.Z end
end

D.gun("satellite", {
  name = "Satellite Finger", title = "Gold-Dipped Satellite Finger 9000", price = 50000, ammo = 4, rate = .4, base = "SniperRifle",
  model = "dex_satellite", icon = "dex_satellite", color = GOLD,
  pitch = "You point, the sky handles it. Satellite run by three retired astronauts and a raccoon. Comes with one free horoscope.",
  does = "A laser draws a line ahead of you (turn to bend it). A beam from orbit burns along it.",
  facts = {{"Crew", "1 raccoon"}, {"Horoscope", "Free"}},
  fire = function(run, s)
    local camyaw, headroom = camera()
    local floor_z = s.floor
    local line, long = {}, {}                                  -- the points of the line, and how far along each one is
    local marks = {}
    local dot = run.prop("dex_satellite_mark", {at = {X = s.at.X, Y = s.at.Y, Z = floor_z - 100}, picture = PLAIN, tint = {2.2, .06, .03, 1}, scale = .5})
    local laser = run.keep(D.light(s.from, RED, .85))
    local glow = run.keep(D.patch(s.at, RED, .8))
    local sat, beam, soft, pool, column

    local function add(x, y)
      local last = line[#line]
      local z = gear.ground(x, y, (last and last.Z or floor_z) + 80) or (last and last.Z or floor_z)
      local q = {X = x, Y = y, Z = z}
      if not last then line[1], long[1] = q, 0 return end
      local dx, dy = x - last.X, y - last.Y
      local d = sqrt(dx * dx + dy * dy)
      if d < 1 then return end
      local n = #line
      line[n+1], long[n+1] = q, long[n] + d
      local yaw = deg(atan(dy, dx))
      local a = run.prop("dex_satellite_dash", {at = {X = last.X, Y = last.Y, Z = max(last.Z, z) + 9}, picture = PLAIN, tint = {1.8, .03, .02, 1}, yaw = yaw})
      a.sx, a.sy = d / 100, .8
      local b = run.prop("dex_satellite_dash", {at = {X = last.X, Y = last.Y, Z = max(last.Z, z) + 7}, picture = PLAIN, tint = {1, .1, .05, .3}, yaw = yaw})
      b.sx, b.sy = d / 100, 1.3
      marks[#marks+1] = {a = a, b = b, at = long[n+1]}
    end

    local function along(k)                                    -- the spot k units along the line
      for i = 2, #line do
        if long[i] >= k then
          local f = (k - long[i-1]) / max(1, long[i] - long[i-1])
          local a, b = line[i-1], line[i]
          return a.X + (b.X - a.X) * f, a.Y + (b.Y - a.Y) * f, a.Z + (b.Z - a.Z) * f
        end
      end
      local q = line[#line]
      return q.X, q.Y, q.Z
    end

    -- The line starts where you shot and then bends as far as you TURN while it runs. It follows smoothly: a
    -- jerky facing must not make a zigzag of it.
    local heading, faced = s.yaw, nil
    local function turn(a, b) return (b - a + 180) % 360 - 180 end
    local function dot_at(dt)                                  -- out in front of wherever you face NOW
      local p = s.player
      if not p:IsValid() then return nil end
      local l, facing = p:K2_GetActorLocation(), p:K2_GetActorRotation().Yaw
      if not faced or run.t < .15 then faced = facing end      -- (the character may still be swinging round to the shot)
      local off = turn(heading, s.yaw + turn(faced, facing))
      heading = heading + max(-110 * dt, min(110 * dt, off * min(1, dt * 8)))
      local yaw = heading
      local d = NEAR + (FAR - NEAR) * min(1, run.t / DRAW)
                                                                  -- walls do not matter to something that comes from above
      return l.X + cos(rad(yaw)) * d, l.Y + sin(rad(yaw)) * d, l, yaw
    end

    do local x, y = dot_at(0) if x then add(x, y) end end
    D.sound("CountdownBeep/CountdownBeep_Meta", s.at, .7, 2)

    local beep, stage, got, scorch, smoke = 0, "draw", setmetatable({}, {__mode = "k"}), 0, 0
    local from

    local function height(x, y, z) return max(165, min(360, headroom({X = x, Y = y, Z = z}) - 100)) end      -- low enough to see the raccoon

    local function burn(x, y, z)
      local at = {X = x, Y = y, Z = z}
      for _, e in ipairs(gear.near(at, WIDE)) do
        if not got[e] then
          got[e] = true
          fx.burst({X = e.x, Y = e.y, Z = e.h}, {preset = "sparks", count = 10, size = {16, 30}})
          fx.burst({X = e.x, Y = e.y, Z = e.h}, {shape = {"cloud", "puff"}, soft = true, fade = true, alpha = .8, color = {.08, .07, .07}, count = 6, size = {50, 90}, speed = {60, 140}, up = 2, gravity = -220, life = {.6, 1}})
          run.hit(e, 2, {style = "burn", from = {X = x, Y = y, Z = z}, speed = 420, up = 560, fly = 380})
        end
      end
    end

    run.tick = function(dt)
      local t = run.t
      if stage == "draw" then
        local x, y, l, yaw = dot_at(dt)
        if not x then run.over() return end
        local last = line[#line]
        if (x - last.X) ^ 2 + (y - last.Y) ^ 2 > 95 ^ 2 or t >= DRAW then add(x, y) end
        local z = gear.ground(x, y, l.Z) or floor_z
        dot.x, dot.y, dot.z, dot.yaw, dot.s = x, y, z + 14, t * 400, .62 + .1 * sin(t * 30)
        glow.x, glow.y, glow.z, glow.sx, glow.sy = x, y, z + 8, 2, 2
        local fx0, fy0, fz0 = l.X + cos(rad(yaw)) * 110, l.Y + sin(rad(yaw)) * 110, l.Z + 14
        local ex, ey, ez = x - fx0, y - fy0, z + 14 - fz0
        local flat = sqrt(ex * ex + ey * ey)
        laser.x, laser.y, laser.z, laser.yaw, laser.pitch = fx0, fy0, fz0, deg(atan(ey, ex)), deg(atan(ez, flat))
        laser.sx, laser.sy, laser.sz = sqrt(flat * flat + ez * ez) / 100, .2, .2
        beep = beep - dt
        if beep <= 0 then
          beep = .16
          D.sound("CountdownBeep/CountdownBeep_Meta", {X = x, Y = y, Z = z}, .6, 1.4 + t * .8)
          fx.burst({X = x, Y = y, Z = z + 12}, {shape = "ring", ground = true, color = RED, glow = 4, count = 1, size = 70, speed = 0, gravity = 0, life = .35, grow = 2.5, fade = true})
        end
        if t >= DRAW then
          stage = "wait"
          laser.sx = .001
          dot.s = .001
          glow.sx, glow.sy = .01, .01
          from = {X = line[1].X, Y = line[1].Y, Z = line[1].Z}
          sat = run.prop("dex_satellite_sat", {at = {X = from.X, Y = from.Y, Z = from.Z + 1600}, yaw = camyaw + 180, scale = 1})
          D.sound("Helicopter/HelicopterTakeoff_Meta", from, .7, 1.9)
        end
        return
      end
      local u = t - DRAW
      local flash = .5 + .5 * sin(t * 28)
      if stage == "wait" then
        for _, m in ipairs(marks) do m.b.sy, m.a.sy = .9 + 1.2 * flash, .6 + .5 * flash end
        local k = smooth(u / (WAIT * .9))
        sat.x, sat.y, sat.z = from.X, from.Y, from.Z + height(from.X, from.Y, from.Z) + 1300 * (1 - k)
        sat.yaw, sat.roll = camyaw + 180 + 40 * (1 - k), sin(t * 9) * 6
        if u > WAIT then
          stage = "burn"
          beam = run.prop("dex_satellite_beam", {at = from, glow = WHITE, power = 2.2})
          column = run.prop("dex_satellite_beam", {at = from, glow = GOLD, power = 1.4})
          soft = run.keep(D.light(from, GOLD, .55))
          pool = run.keep(D.patch(from, GOLD, .9))
          soft.pitch = 90
          D.sound("Weather/Thunder_Meta", from, 1, 1.5)
          D.sound("ArcRifle/ArcRifleShot_Meta", from, 1, .5)
          fx.burst({X = from.X, Y = from.Y, Z = from.Z + 14}, {preset = "shock", color = GOLD, size = 140, grow = 5, life = .45})
        end
        return
      end
      if stage == "burn" then
        local w = u - WAIT
        local k = min(1, w / BURN)
        local reach = long[#line] * k
        local x, y, z = along(reach)
        local open = smooth(w / .12)
        sat.x, sat.y, sat.z = x, y, z + height(x, y, z) + sin(t * 40) * 6
        sat.yaw, sat.roll, sat.pitch = camyaw + 180, sin(t * 33) * 7, sin(t * 27) * 5
        local tall = (sat.z - z - 55) / 1000
        local wob = 1 + .14 * sin(t * 61)
        beam.x, beam.y, beam.z, beam.sx, beam.sy, beam.sz = x, y, z, .42 * open * wob, .42 * open * wob, tall
        column.x, column.y, column.z = x, y, z                  -- four thin rails of gold circle the white core
        column.sx, column.sy, column.sz = .12, .12, tall
        column.x, column.y = x + cos(t * 14) * 62, y + sin(t * 14) * 62
        soft.x, soft.y, soft.z, soft.sx = x, y, z, (sat.z - z) / 100
        soft.sy, soft.sz = 2.3 * open * wob, 2.3 * open * wob
        soft.yaw = camyaw
        pool.x, pool.y, pool.z, pool.sx, pool.sy = x, y, z + 6, 3.8 * wob, 3.8 * wob
        -- what it has passed is gone
        for i = #marks, 1, -1 do if marks[i].at <= reach then marks[i].a.remove() marks[i].b.remove() table.remove(marks, i) end end
        burn(x, y, z)
        scorch = scorch - dt
        if scorch <= 0 then
          scorch = .07
          fx.splat({X = x, Y = y, Z = z}, {shape = "scorch", color = {.05, .035, .03}, size = 190, life = 7, wet = 0})
          fx.burst({X = x, Y = y, Z = z + 20}, {preset = "sparks", count = 14, size = {18, 34}, speed = {350, 750}, up = 1.5})
          fx.burst({X = x, Y = y, Z = z + 20}, {shape = "flame", colors = {{1, .5, .1}, {1, .8, .3}}, glow = 4, count = 5, size = {40, 80}, speed = {40, 160}, up = 2.5, gravity = -260, life = {.35, .7}})
          fx.burst({X = x, Y = y, Z = z + 14}, {shape = "ring", ground = true, color = GOLD, glow = 4, count = 1, size = 130, speed = 0, gravity = 0, life = .35, grow = 2, fade = true})
          fx.flash({X = x, Y = y, Z = z + 160}, {color = GOLD, power = 3, reach = 800, seconds = .12})
        end
        smoke = smoke - dt
        if smoke <= 0 then
          smoke = .16
          fx.burst({X = x, Y = y, Z = z + 20}, {shape = "cloud", soft = true, fade = true, alpha = .55, color = {.2, .17, .15}, count = 3, size = {90, 150}, speed = {40, 100}, up = 2, gravity = -140, life = {.9, 1.5}, rank = .6})
          fx.burst({X = x, Y = y, Z = z + 30}, {mesh = {"Dirt1", "Dirt2", "Dirt3"}, count = 3, size = {.4, .9}, speed = {250, 520}, up = 2, gravity = 1400, life = {.6, .9}, floor = z, rank = .6})
          D.sound("RocketLauncher/RPG_Explosion_Meta", {X = x, Y = y, Z = z}, .5, 1.5)
        end
        if k >= 1 then
          stage, from = "leave", {X = x, Y = y, Z = z}
          beam.s, beam.sx, beam.sy, beam.sz = .001, nil, nil, nil
          column.s, column.sx, column.sy, column.sz = .001, nil, nil, nil
          soft.sx, soft.sy, soft.sz = .001, .001, .001
          pool.sx, pool.sy = .001, .001
          ui.pop(s.player:IsValid() and s.player:K2_GetActorLocation() or from, "HOROSCOPE: " .. STARS[rnd(#STARS)], {color = {R = 1, G = .85, B = .4, A = 1}, size = 36, seconds = 2.4, up = 190})
          D.sound("Applause/NewRecord_Meta", from, .6, 1.2)
        end
        return
      end
      local w = u - WAIT - BURN                                -- the raccoon waves, the satellite leaves
      local k = smooth((w - .35) / (LEAVE - .35))
      sat.x, sat.y, sat.z = from.X, from.Y, from.Z + height(from.X, from.Y, from.Z) + 1500 * k * k
      sat.roll, sat.pitch, sat.yaw = sin(t * 14) * 12 * (1 - k), 0, camyaw + 180 + 300 * k
      if w > LEAVE then run.over() end
    end
  end,
})
