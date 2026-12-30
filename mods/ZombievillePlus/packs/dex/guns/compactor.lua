-- Industrial Black-Hole Trash Compactor Cannon: a black hole opens in front of you and drinks up five zombies, two steel jaws
-- clap them into a cube (CLANK, CLANK, CLANK), and the cube is fired down the street at their friends.
local zcore, pack, D = ...
local gear, bus, fx, assets = zcore.gear, zcore.bus, zcore.fx, require("zcore.assets")
local Quick = require("zcore.quick")
local min, max, floor, sqrt, sin, cos, atan, rad, deg, abs, rnd, pi = math.min, math.max, math.floor, math.sqrt, math.sin, math.cos, math.atan, math.rad, math.deg, math.abs, math.random, math.pi
local PURPLE = {.62, .22, 1}
local TAKE, DOES = 5, 2                                      -- how many it takes, what the cube does to each it hits
local function clamp(v, a, b) return max(a, min(b, v)) end
local function ease(k) k = clamp(k, 0, 1) return k * k * (3 - 2 * k) end
local function pop(k) k = clamp(k, 0, 1) local q = k - 1 return 1 + 2.7 * q ^ 3 + 1.7 * q ^ 2 end
-- take a prop away before the shot is over. It must also leave the shot's list: props are used again, and at the end
-- the shot would otherwise take away whatever somebody else has made of it by then
local function drop(run, p)
  p.remove()
  for i, x in ipairs(run.kept) do if x == p then table.remove(run.kept, i) break end end
end
local function camera()                                      -- yaw and pitch of the view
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

---------------------------------------------------------------- zombies going down the drain
local function shrink(run, e, k)                             -- only how it looks; put back by unshrink
  if e.rec and e.rec.creature then return end
  local m = e.z:IsValid() and e.z.Mesh
  if not (m and m:IsValid()) then return end
  if not run.small[e] then run.small[e] = m.RelativeScale3D.X end
  local s = run.small[e] * k
  m:SetRelativeScale3D({X = s, Y = s, Z = s})
end
local function unshrink(run, e)
  local s = run.small[e]
  if not s then return end
  run.small[e] = nil
  local m = e.z:IsValid() and e.z.Mesh
  if m and m:IsValid() then m:SetRelativeScale3D({X = s, Y = s, Z = s}) end
end
-- gone without a body: it dies far under the street (and still counts, for money and for jobs)
local function swallow(run, e)
  gear.free(e)
  unshrink(run, e)
  if not gear.alive(e) then return false end
  local l = e.z:K2_GetActorLocation()
  local x, y, z = l.X, l.Y, l.Z
  e.z:K2_SetActorLocation({X = x, Y = y, Z = -20000}, false, {}, true)
  if run.hit(e, 1000, {}) then return true end
  if gear.alive(e) then e.z:K2_SetActorLocation({X = x, Y = y, Z = z}, false, {}, true) end
  return false
end
local function coins(run, at)                                     -- what they dropped fell through the world: bring it back
  run.pool = run.pool or FindFirstOf("BP_MoneyPool_C")
  local pool = run.pool
  if not (pool and pool:IsValid()) then return end
  local n = 0
  pool.PoolArray:ForEach(function(_, el)
    local m = el:get()
    if m:IsValid() and m.IsLive and m:K2_GetActorLocation().Z < -5000 then
      n = n + 1
      m:K2_SetActorLocation({X = at.X + cos(n * 2.4) * (60 + n * 12), Y = at.Y + sin(n * 2.4) * (60 + n * 12), Z = at.Z + 45}, false, {}, true)
    end
  end)
end

local function fire(run, s)
  local dir, floor_at = s.dir, s.floor
  local mouth = D.point(s, 230)
  mouth.Z = floor_at + 135
  local cyaw, cpitch = camera()
  local across = {X = -sin(rad(cyaw)), Y = cos(rad(cyaw))}    -- to the right on screen: the jaws come from the two sides
  run.small = {}

  -- who goes in: the nearest five ahead (and whoever stands at the mouth). Bosses only get their share of pain.
  local prey, seen, turn = {}, {}, {}                        -- turn: they go down one after the other, so each is seen going
  local function take(e)
    if seen[e] then return end
    seen[e] = true
    if e.boss then run.hit(e, 1, {from = s.at}) return end
    if #prey < TAKE and gear.hold(e, 4) then prey[#prey+1] = e turn[e] = #prey end
  end
  local near = D.lane(s, 1100, 340)
  table.sort(near, function(a, b) return (a.x - mouth.X) ^ 2 + (a.y - mouth.Y) ^ 2 < (b.x - mouth.X) ^ 2 + (b.y - mouth.Y) ^ 2 end)
  for _, e in ipairs(near) do take(e) end
  for _, e in ipairs(gear.near(mouth, 300)) do take(e) end

  local hole = run.prop("dex_compactor_hole", {at = mouth, scale = .05, shadow = false})
  local swirl = glow(run, "dex_compactor_swirl", PURPLE, .7, {at = mouth, scale = .05, yaw = cyaw + 180, pitch = -cpitch})
  local swirl2 = glow(run, "dex_compactor_swirl", {1, .1, .6}, .7, {at = mouth, scale = .05, yaw = cyaw + 180, pitch = -cpitch})
  local suck = run.keep(gear.loop("Minigun/MinigunSpinLoop_Meta", mouth, .9, .55))
  D.sound("ArcRifle/ArcRiflePowerUp_Meta", mouth, .9, .6)
  fx.flash(mouth, {color = PURPLE, power = 1.5, reach = 900, seconds = 1.1})

  local taken, dust, beat = 0, 0, 0
  local plates, cube, size, half = nil, nil, .5, 40
  local hit, gone, fly, at = {}, 0, false, {X = mouth.X, Y = mouth.Y, Z = mouth.Z}

  local function crunch(n)
    D.sound("VolleyGun/VolleyGun_SnapShut_Meta", mouth, 1, .6 - n * .04)
    D.sound("BaseballBat/BaseballBat_Hit_Meta", mouth, 1, .55)
    zcore.camera.shake(.8, .2)
    fx.flash(mouth, {color = {1, .8, .5}, power = 2, reach = 600, seconds = .2})
    for _, side in ipairs({1, -1}) do
      local p = {X = mouth.X + across.X * side * half, Y = mouth.Y + across.Y * side * half, Z = mouth.Z}
      fx.burst(p, {preset = "sparks", count = 14, clump = 2, speed = {300, 700}})
    end
    fx.burst(mouth, {shape = "pow", color = n % 2 == 0 and {1, .85, .2} or {1, .5, .15}, glow = 2, count = 1, exact = true, size = 260 + n * 40, speed = 0, gravity = 0, life = .2, spin = 0, grow = .4})
    fx.burst(mouth, {preset = "gore", count = 8, clump = 4, colors = {{.25, .5, .1}, {.4, .6, .15}, {.5, .06, .05}}, speed = {350, 650}})
  end

  run.ending = function()
    suck.stop()
    for _, e in ipairs(prey) do gear.free(e) unshrink(run, e) end
    for e in pairs(run.small) do unshrink(run, e) end
  end

  local function blocked(p, ahead)                            -- a wall, not a lamp post: both edges of the cube meet something
    for _, side in ipairs({1, -1}) do
      local from = {X = p.X - dir.Y * side * half * .8, Y = p.Y + dir.X * side * half * .8, Z = p.Z}
      if gear.wall(from, s.yaw, ahead + 40) >= ahead + 30 then return false end
    end
    return true
  end

  run.tick = function(dt)
    local t = run.t
    ---------------------------------------------------------- the drain
    if t < 1.42 then
      local k = pop(t / .25) * (1 - ease((t - 1.17) / .25))
      local breath = 1 + .08 * sin(t * 30)
      hole.s = .75 * k * breath + .001
      swirl.s, swirl2.s = 1.35 * k + .001, .9 * k + .001
      swirl.roll, swirl2.roll = t * 560, -t * 820
      dust = dust - dt
      if dust <= 0 and t < 1.15 then
        dust = .07
        for _ = 1, 2 do                                        -- litter and leaves flying into it
          local a, r = rnd() * 2 * pi, 260 + rnd() * 380
          local from = {X = mouth.X + dir.X * r * .5 + cos(a) * r, Y = mouth.Y + dir.Y * r * .5 + sin(a) * r, Z = floor_at + 20 + rnd() * 120}
          local to = {X = mouth.X - from.X, Y = mouth.Y - from.Y, Z = mouth.Z - from.Z}
          local d = sqrt(to.X ^ 2 + to.Y ^ 2 + to.Z ^ 2)
          fx.burst(from, {shape = {"leaf", "paper", "streak"}, colors = {{.55, .45, .25}, {.75, .72, .65}, {.7, .4, 1}}, glow = 1.6, count = 4, clump = 4, exact = true,
            dir = {X = to.X / d, Y = to.Y / d, Z = to.Z / d}, spread = .04, speed = d * 2.4, drag = 0, gravity = 0, life = .4, size = {24, 44}, spin = {-700, 700}})
        end
      end
    elseif hole then drop(run, hole) drop(run, swirl) drop(run, swirl2) hole = nil suck.stop() end
    for i = #prey, 1, -1 do
      local e = prey[i]
      if not gear.alive(e) then unshrink(run, e) table.remove(prey, i)
      elseif t > .12 then
        local h = e.hold
        local dx, dy = mouth.X - e.x, mouth.Y - e.y
        local d = sqrt(dx * dx + dy * dy)
        if h then
          local u, w = dx / max(d, 1), dy / max(d, 1)
          local pull, round = clamp((d - 175) * 4, -350, min(140 + 800 * t, 1000)), min(650, 220 + 450 * t)
          h.vx, h.vy = u * pull - w * round, w * pull + u * round    -- round and round the drain, outside the black, where you see them
          h.lift = h.lift + (110 * clamp(1 - d / 500, 0, 1) - h.lift) * min(1, 12 * dt)
          h.yaw = (h.yaw or 0) + (400 + 900 * t) * dt
          h.roll = sin(t * 14 + i * 2) * 40
          h.pitch = -30 * clamp(1 - d / 400, 0, 1)
          shrink(run, e, clamp(d / 320, .55, 1))
        end
        if (d < 270 and t > .45 + turn[e] * .12) or t > 1.12 then
          fx.burst({X = e.x, Y = e.y, Z = mouth.Z}, {shape = "ring", color = PURPLE, glow = 4, count = 1, exact = true, size = 190, speed = 0, gravity = 0, life = .22, grow = -.7, spin = 400, fade = true})
          D.sound("Grenade/GrenadeThrow_Meta", mouth, .8, .7 + taken * .12)
          if swallow(run, e) then taken = taken + 1 end
          table.remove(prey, i)
          run.coins = t + .15
        end
      end
    end
    if run.coins and t > run.coins then run.coins = nil coins(run, D.spot(mouth.X, mouth.Y, mouth.Z)) end

    ---------------------------------------------------------- the press
    if t >= 1.1 and not plates and beat < 4 then
      size = .7 + .13 * taken
      half = 80 * size
      plates = {run.prop("dex_compactor_plate", {at = mouth, yaw = cyaw - 90}), run.prop("dex_compactor_plate", {at = mouth, yaw = cyaw + 90})}
    end
    if plates then
      -- gap between each jaw and the middle: three claps
      local keys = {{1.1, 620}, {1.35, 330}, {1.49, half - 8}, {1.63, half + 110}, {1.73, half - 8}, {1.85, half + 90}, {1.95, half - 8}, {2.07, half + 40}, {2.3, 700}}
      local gap = keys[#keys][2]
      for i = 2, #keys do
        local a, b = keys[i-1], keys[i]
        if t < b[1] then
          local k = clamp((t - a[1]) / (b[1] - a[1]), 0, 1)
          k = b[2] < a[2] and k * k * k or ease(k)              -- slamming shut is sudden
          gap = a[2] + (b[2] - a[2]) * k
          break
        end
      end
      local out = 1 - ease((t - 2.1) / .2)
      for i, p in ipairs(plates) do
        local side = i == 1 and -1 or 1                         -- the first stands to the left and faces right
        p.x, p.y, p.z = mouth.X + across.X * side * gap, mouth.Y + across.Y * side * gap, mouth.Z
        p.s = 1.15 * pop((t - 1.1) / .2) * out + .001
      end
      local claps = {1.49, 1.73, 1.95}
      if claps[beat+1] and t >= claps[beat+1] then
        beat = beat + 1
        crunch(beat)
        if beat == 1 then cube = run.prop("dex_compactor_cube", {at = mouth, yaw = s.yaw, scale = size}) end
      end
      if t > 2.3 then drop(run, plates[1]) drop(run, plates[2]) plates, beat = nil, 4 end
    end
    if t > 1.65 and not cube then cube = run.prop("dex_compactor_cube", {at = mouth, yaw = s.yaw, scale = size}) end

    ---------------------------------------------------------- the lawn chair
    if cube and not fly then
      if t < 2.15 then                                         -- sits there, sulking
        cube.sx, cube.sy, cube.sz = size * (1 + .05 * sin(t * 40)), size * (1 + .05 * sin(t * 40)), size * (1 - .05 * sin(t * 40))
      elseif t < 2.6 then                                      -- drops to the street and winds up
        local k = (t - 2.15) / .45
        local back = ease(k) * 70
        cube.x, cube.y = mouth.X - dir.X * back, mouth.Y - dir.Y * back
        cube.z = mouth.Z + (floor_at + half - mouth.Z) * ease(k * 1.8)
        cube.pitch = 16 * ease(k)
        cube.sx, cube.sy, cube.sz = size * (1 + .12 * ease(k)), size * (1 + .12 * ease(k)), size * (1 - .18 * ease(k))
      else
        fly = true
        at = {X = mouth.X, Y = mouth.Y, Z = mouth.Z}
        cube.sx, cube.sy, cube.sz = nil, nil, nil
        D.sound("RocketLauncher/RPG_Fire_Meta", mouth, 1, .75)
        zcore.camera.shake(1.2, .25)
        fx.burst({X = mouth.X, Y = mouth.Y, Z = floor_at + 30}, {preset = "dust", count = 16, clump = 4, speed = {250, 500}})
        fx.flash(mouth, {color = {1, .6, .3}, power = 2.5, reach = 700, seconds = .25})
      end
    elseif cube and fly == true then
      local step = 1300 * dt
      local wall = blocked({X = at.X, Y = at.Y, Z = floor_at + 60}, step + half)
      if not wall then
        at.X, at.Y = at.X + dir.X * step, at.Y + dir.Y * step
        gone = gone + step
      end
      local hop = abs(sin(gone / 300 * pi)) * 130 * max(0, 1 - gone / 1700)
      cube.x, cube.y, cube.z = at.X, at.Y, floor_at + half + hop
      cube.pitch = 16 - deg(gone / half) * .75
      run.puff = (run.puff or 0) - dt
      if run.puff <= 0 then
        run.puff = .05
        fx.burst({X = at.X - dir.X * half, Y = at.Y - dir.Y * half, Z = floor_at + 25}, {preset = "dust", count = 4, clump = 4, speed = {60, 160}, life = {.3, .6}, rank = .7})
        fx.burst({X = at.X, Y = at.Y, Z = cube.z}, {shape = "streak", soft = true, fade = true, color = {1, .9, .7}, count = 1, size = half * 2.6, speed = 0, gravity = 0, life = .14, spin = 0, rank = .5})
      end
      if hop < 14 and not run.landed then
        run.landed = true
        D.sound("Grenade/GrenadeBounceMeta", at, 1, .5)
        zcore.camera.shake(.5, .15)
        fx.splat({X = at.X, Y = at.Y, Z = floor_at + 4}, {shape = "splat", color = {.22, .28, .06}, size = 130 * size, life = 9})
      elseif hop > 40 then run.landed = false end
      for _, e in ipairs(gear.near(at, half + 95)) do
        if not hit[e] then
          hit[e] = true
          run.hit(e, DOES, {from = {X = at.X - dir.X * 120 + (at.X - e.x) * .6, Y = at.Y - dir.Y * 120 + (at.Y - e.y) * .6}, speed = 950, fly = 520, up = 620})
          fx.burst({X = e.x, Y = e.y, Z = e.h + 40}, {preset = "stars", count = 5})
          D.sound("BaseballBat/BaseballBat_Hit_Meta", at, 1, .8 + rnd() * .3)
          zcore.camera.shake(.6, .12)
        end
      end
      if wall or gone > 1400 then                              -- and it comes apart
        fly = "done"
        local p = {X = at.X, Y = at.Y, Z = floor_at + half}
        drop(run, cube)
        D.sound("BoomerExplosion/BoomerDeath", p, 1, .9)
        zcore.camera.shake(1.2, .3)
        fx.flash(p, {color = {.7, .9, .4}, power = 2, reach = 800, seconds = .3})
        fx.burst(p, {mesh = {"Chunk1", "Chunk2", "Chunk3", "Chunk4", "Chunk5", "Chunk6", "Large1", "Large2", "Large3"}, count = 6 + 2 * taken, exact = true, size = {.8, 1.4}, speed = {220, 620}, up = 1.3, gravity = 1500, floor = floor_at + 8, bounce = .35, stay = 3, life = {.9, 1.4}})
        fx.burst(p, {preset = "bones", count = 8, stay = 3, floor = floor_at + 6, life = {1, 1.6}})
        fx.burst(p, {preset = "dust", count = 18, clump = 3, speed = {250, 550}, size = {70, 130}})
        fx.burst(p, {shape = "pow", color = {.75, 1, .3}, glow = 2, count = 1, exact = true, size = 330, speed = 0, gravity = 0, life = .28, spin = 0, grow = .5})
        fx.splat({X = at.X, Y = at.Y, Z = floor_at + 4}, {shape = "splat", color = {.20, .26, .05}, size = 260, life = 10})
        run.done_at = t + .3
      end
    end
    if run.done_at and t > run.done_at and not run.coins then return run.over() end
    if t > 5 then return run.over() end
  end
  fx.burst(s.from, {shape = "ring", color = PURPLE, glow = 3, count = 1, exact = true, size = 100, speed = 0, gravity = 0, life = .25, grow = 1.5, fade = true})
end

D.gun("compactor", {
  name = "Trash Compactor", title = "Industrial Black-Hole Trash Compactor Cannon", price = 45000, ammo = 7, rate = .45, base = "Shotgun",
  model = "dex_compactor", icon = "dex_compactor", color = PURPLE,
  pitch = "Sucks up five dudes, folds them like a lawn chair, shoots the lawn chair at their friends.",
  does = "Vacuums up zombies, presses them into a cube and fires the cube.",
  facts = {{"Takes", "5 dudes"}, {"Cube", "Heavy"}},
  fire = fire,
})
