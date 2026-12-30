-- Certified Organic Angry Sun in a Jar: the lid pops off and a furious baby sun drifts down the street, glaring at everyone,
-- frying whatever it passes. When it has had enough it throws a tantrum and goes off.
local zcore, pack, D = ...
local gear, bus, fx, assets = zcore.gear, zcore.bus, zcore.fx, require("zcore.assets")
local Quick = require("zcore.quick")
local min, max, floor, sqrt, sin, cos, rad, deg, abs, rnd, pi = math.min, math.max, math.floor, math.sqrt, math.sin, math.cos, math.rad, math.deg, math.abs, math.random, math.pi
local RED, ORANGE = {1, .025, 0}, {1, .30, 0}
local REACH, BURNS, SPEED, LIVES, TANTRUM = 230, 3, 140, 4.8, .75        -- how far it cooks, units a second, its drift, seconds
local BIG = .92                                                          -- its size: 1 = 100 units from middle to skin
local function clamp(v, a, b) return max(a, min(b, v)) end
local function ease(k) k = clamp(k, 0, 1) return k * k * (3 - 2 * k) end
local function pop(k) k = clamp(k, 0, 1) local q = k - 1 return 1 + 2.7 * q ^ 3 + 1.7 * q ^ 2 end
-- take a prop away before the shot is over. It must also leave the shot's list: props are used again, and at the end
-- the shot would otherwise take away whatever somebody else has made of it by then
local function drop(run, p)
  p.remove()
  for i, x in ipairs(run.kept) do if x == p then table.remove(run.kept, i) break end end
end
local function camera()
  local c = Quick.camera()
  if not c then return 0, -36 end
  local r = c:GetCameraRotation()
  return r.Yaw, r.Pitch
end
local function glow(run, model, color, power, o)             -- a shining prop that keeps its colour (on white, lamps bleach it)
  o.glow, o.power = color, power
  local p = run.prop(model, o)
  if p.m and p.m:IsValid() then p.m:SetTextureParameterValue(FName("MainColor"), assets.texture(zcore.root .. "/art/map/glow.png")) end
  return p
end

local function fire(run, s)
  local dir, floor_at = s.dir, s.floor
  local start = D.point(s, 190, 110)
  local x, y, z = s.from.X, s.from.Y, s.from.Z + 40
  local cyaw, cpitch = camera()
  local face_yaw, face_pitch = cyaw + 180, -cpitch          -- he looks straight at you
  local ball = run.prop("dex_sun_ball", {at = {X = x, Y = y, Z = z}, scale = .2, shadow = false})
  local face = run.prop("dex_sun_face", {at = {X = x, Y = y, Z = z}, scale = .2, yaw = face_yaw, pitch = face_pitch, shadow = false})
  local rays = glow(run, "dex_sun_rays", ORANGE, 1.3, {at = {X = x, Y = y, Z = z}, scale = .2, yaw = face_yaw, pitch = face_pitch})
  local flames = glow(run, "dex_sun_rays", RED, 1.5, {at = {X = x, Y = y, Z = z}, scale = .2, yaw = face_yaw, pitch = face_pitch})
  local lid = run.prop("dex_sun_lid", {at = {X = s.from.X, Y = s.from.Y, Z = s.from.Z + 30}, scale = .55})
  local lx, ly, lz = dir.X * 120 - dir.Y * 200, dir.Y * 120 + dir.X * 200, 620
  local roar = run.keep(gear.loop("Chainsaw/ChainsawLoop_Meta", s.from, .35, .45))
  D.sound("Molotov/Molotov_Burst_Meta", s.from, 1, .8)
  fx.burst(s.from, {preset = "sparks", count = 22, clump = 2})
  fx.flash(s.from, {color = {1, .6, .15}, power = 2.5, reach = 700, seconds = .35})

  local travelled, age, burn, flame, mark, lamp, flare, next_flare, mad = 0, 0, 0, 0, 0, 0, 0, 1.3, 0
  local met, touching = {}, false
  local look_x, look_y, p_red = 0, 0, nil
  run.ending = function() roar.stop() end
  run.tick = function(dt)
    age = age + dt
    local t = run.t
    if lid then
      lz = lz - 1500 * dt
      lid.x, lid.y, lid.z = lid.x + lx * dt, lid.y + ly * dt, lid.z + lz * dt
      lid.roll, lid.pitch = lid.roll + 700 * dt, lid.pitch + 430 * dt
      if lid.z < floor_at + 10 and lz < 0 then D.sound("Grenade/GrenadeBounceMeta", {X = lid.x, Y = lid.y, Z = lid.z}, .7, 1.6) drop(run, lid) lid = nil end
    end
    ---------------------------------------------------------- where he is
    local born = ease(age / .5)
    local hover = floor_at + 150 + 16 * sin(t * 3.4)
    local drifting = t < LIVES
    if age < .5 then
      x = s.from.X + (start.X - s.from.X) * born
      y = s.from.Y + (start.Y - s.from.Y) * born
    elseif drifting then
      local free = gear.wall({X = x, Y = y, Z = floor_at + 60}, s.yaw, 150)
      if free >= 120 then
        x, y = x + dir.X * SPEED * dt, y + dir.Y * SPEED * dt
        travelled = travelled + SPEED * dt
      end
    end
    z = s.from.Z + 40 + (hover - s.from.Z - 40) * born

    -- he gets into a mood: a flare-up every so often, the tantrum at the end
    next_flare = next_flare - dt
    if next_flare <= 0 and drifting then
      next_flare, flare = 1.1 + rnd() * .5, .35
      D.sound("Zombie/ZombieLunge_meta", {X = x, Y = y, Z = z}, .9, 1.5)
      fx.burst({X = x, Y = y, Z = z}, {shape = {"flame", "ember"}, add = true, colors = {{1, .5, .05}, {1, .2, 0}, {1, .8, .2}}, glow = 5, count = 24, clump = 3, speed = {420, 700}, up = .7, gravity = 500, life = {.3, .55}, size = {34, 70}})
      fx.burst({X = x, Y = y, Z = floor_at + 20}, {preset = "shock", color = {1, .4, .05}, glow = 3, size = 90, grow = 4, life = .4})
    end
    flare = max(0, flare - dt)
    local rage = t > LIVES and ease((t - LIVES) / TANTRUM) or 0
    local swell = pop(age / .5) * (1 + .22 * sin(min(flare, .35) / .35 * pi) + .55 * rage) * (1 + (touching and .05 or .025) * sin(t * (touching and 22 or 7)))
    local size = BIG * max(.12, swell)
    local jx, jy, jz = 0, 0, 0
    if rage > 0 then jx, jy, jz = (rnd() - .5) * 26 * rage, (rnd() - .5) * 26 * rage, (rnd() - .5) * 26 * rage end

    ---------------------------------------------------------- his face: at you, but the eyes follow the nearest zombie
    local tx, ty = 0, 0
    local near = gear.near({X = x, Y = y}, 600)
    if near[1] then
      local ex, ey = near[1].x - x, near[1].y - y
      local l = max(sqrt(ex * ex + ey * ey), 1)
      local cx, cy = cos(rad(cyaw)), sin(rad(cyaw))
      tx, ty = (-ex * cy + ey * cx) / l, (ex * cx + ey * cy) / l                -- across the screen, and up it
    end
    look_x, look_y = look_x + (tx - look_x) * min(1, 5 * dt), look_y + (ty - look_y) * min(1, 5 * dt)
    for _, p in ipairs({ball, face, rays, flames}) do p.x, p.y, p.z, p.s = x + jx, y + jy, z + jz, size end
    ball.yaw = t * 25
    ball.s = size * .97
    face.yaw, face.pitch, face.roll = face_yaw - look_x * 24, face_pitch + look_y * 14, sin(t * 9) * 3 + (rage > 0 and sin(t * 40) * 9 or 0)
    face.s = size * (1 + .10 * rage)
    face.sx, face.sy, face.sz = face.s, face.s, face.s * (1 + (touching and .16 * abs(sin(t * 13)) or 0))       -- chomp
    rays.roll, flames.roll = t * 75, -t * 120
    rays.s = size * (1 + .07 * sin(t * 17) + .25 * sin(min(flare, .35) / .35 * pi))
    flames.s = size * (.90 + .08 * sin(t * 23 + 2) + .30 * rage)
    if rage > .4 and mad == 0 then mad = 1 D.sound("ZombieSpit/ZombieGurgle_Meta", {X = x, Y = y, Z = z}, 1, 1.8) end
    if rage > 0 and p_red ~= floor(t * 12) % 2 then
      p_red = floor(t * 12) % 2
      if rays.tint then rays.tint(p_red == 0 and RED or ORANGE, 1.6) end
    end

    ---------------------------------------------------------- what he does to people
    burn = burn - dt
    if burn <= 0 and age > .25 then
      burn = .2
      local fresh, any = {}, false
      for _, e in ipairs(gear.near({X = x, Y = y}, REACH)) do
        any = true
        if not met[e.a] or t - met[e.a] > 1.5 then met[e.a] = t fresh[#fresh+1] = e end
        fx.burst({X = e.x, Y = e.y, Z = e.h + 20}, {shape = "flame", add = true, color = {1, .45, .05}, glow = 4, count = 2, clump = 2, speed = {40, 120}, up = 3, gravity = -320, life = {.3, .5}, size = {36, 62}, rank = .8})
        run.hit(e, BURNS * .2, {style = "burn", from = {X = x, Y = y}})
      end
      touching = any
      local alive = {}
      for _, e in ipairs(fresh) do if gear.alive(e) and not e.boss then alive[#alive+1] = e end end
      if #alive > 0 then gear.debuff(alive, "burn", 1.5, 1) D.sound("Molotov/Molotov_Burst_Meta", {X = x, Y = y, Z = z}, .5, 1.5) end
    end
    flame = flame - dt
    if flame <= 0 then
      flame = .05
      local a, r = rnd() * 6.28, 50 * size
      fx.burst({X = x + cos(a) * r, Y = y + sin(a) * r, Z = z - 20}, {shape = {"flame", "ember"}, add = true, colors = {{1, .5, .05}, {1, .22, 0}, {1, .75, .2}}, glow = 4, count = 2, clump = 2, speed = {30, 110}, up = 3, gravity = -260, life = {.35, .65}, size = {30, 58}, rank = .7})
      if rnd() < .4 then fx.burst({X = x - dir.X * 70, Y = y - dir.Y * 70, Z = z + 20}, {shape = {"cloud", "puff2"}, soft = true, fade = true, alpha = .3, color = {.18, .14, .12}, count = 1, size = {70, 130}, speed = {20, 60}, up = 2, gravity = -120, life = {.7, 1.2}, grow = 1, rank = .5}) end
    end
    lamp = lamp - dt
    if lamp <= 0 then
      lamp = .22
      fx.flash({X = x, Y = y, Z = floor_at + 60}, {color = {1, .5, .12}, power = 1.1 + rage * 2, reach = 750, seconds = .45})
    end
    if travelled - mark > 120 then
      mark = travelled
      fx.splat({X = x, Y = y, Z = floor_at + 4}, {shape = "scorch", color = {.05, .025, .015}, size = 210, life = 10, wet = 0})
      fx.splat({X = x, Y = y, Z = floor_at + 5}, {shape = "cracks", color = {.9, .25, 0}, size = 120, life = 3.5, wet = 1})
    end

    ---------------------------------------------------------- and that is that
    if t >= LIVES + TANTRUM then
      local p = {X = x, Y = y, Z = z}
      fx.flash(p, {color = {1, .7, .3}, power = 5, reach = 1400, seconds = .5})
      zcore.camera.shake(1.8, .5)
      D.sound("BoomerExplosion/BoomerDeath", p, 1, .7)
      D.sound("RocketLauncher/RPG_Explosion_Meta", p, 1, 1.2)
      fx.burst(p, {shape = "pow", color = {1, .75, .1}, glow = 3, count = 1, exact = true, size = 520, speed = 0, gravity = 0, life = .25, spin = 0, grow = .5})
      fx.burst(p, {shape = {"flame", "ember"}, add = true, colors = {{1, .5, .05}, {1, .2, 0}, {1, .8, .25}}, glow = 5, count = 60, clump = 4, speed = {500, 900}, up = .5, gravity = 300, life = {.35, .7}, size = {50, 100}})
      fx.burst({X = x, Y = y, Z = floor_at + 20}, {preset = "shock", color = {1, .55, .1}, glow = 5, size = 130, grow = 6, life = .45})
      fx.burst(p, {preset = "dust", count = 14, clump = 2, color = {.2, .15, .12}, colors = {{.2, .15, .12}}, speed = {200, 450}, size = {90, 160}})
      fx.splat({X = x, Y = y, Z = floor_at + 4}, {shape = "scorch", color = {.04, .02, .01}, size = 620, life = 12, wet = 0})
      run.blast({X = x, Y = y, Z = z}, 300, 1, {style = "burn", speed = 800, fly = 450, up = 550})
      return run.over()
    end
  end
end

D.gun("sun", {
  name = "Angry Sun", title = "Certified Organic Angry Sun in a Jar", price = 40000, ammo = 8, rate = .8, base = "Shotgun",
  model = "dex_sun", icon = "dex_sun", color = {1, .5, .1},
  pitch = "It's a baby sun. He hungry. Do not make eye contact. I did, now I see purple.",
  does = "A small furious sun drifts forward and fries whatever it passes.",
  facts = {{"Degrees", "Plenty"}, {"Mood", "Furious"}},
  fire = fire,
})
