-- Grade-A Free-Range Poultry Converter: an egg hits, a grown man becomes a panicking chicken, the chicken pops into feathers
-- and takes its neighbors with it. The zombie itself is only hidden meanwhile: it runs about where the chicken is, and can be shot.
local zcore, pack, D = ...
local gear, bus, fx, ui, hooks, zombies = zcore.gear, zcore.bus, zcore.fx, zcore.ui, zcore.hooks, zcore.zombies
local camera = require("zcore.camera")
local sqrt, atan, deg, rad, sin, cos, min, max, abs, rnd, pi = math.sqrt, math.atan, math.deg, math.rad, math.sin, math.cos, math.min, math.max, math.abs, math.random, math.pi
local LIFE, SWELL = 3.0, 2.0                                  -- the chicken takes 3 seconds; the last one of them it boils
local AROUND, RADIUS = .6, 240                                -- what the pop does to the neighbors
local BOSS = 2
local FEATHERS = {{1, 1, .96}, {.92, .90, .80}, {1, .97, .88}}

local hens = {}                                               -- address -> hen, for every zombie that is a chicken now

---------------------------------------------------------------- no body: the chicken was all there was
local hooked, unseen, dying = {}, {}, nil
local function on_corpse(self)
  local c = self:get()
  local a = c:GetAddress()
  if dying then
    c:SetActorHiddenInGame(true)
    unseen[a] = true
  elseif unseen[a] then                                        -- used again for somebody else
    unseen[a] = nil
    c:SetActorHiddenInGame(false)
  end
end
local function hook_corpses()
  for _, c in ipairs(FindAllOf("SkelMeshEffect") or {}) do
    local n = c:GetClass():GetFullName():match("%S+$")
    if not hooked[n] and not n:find("Erupt") then hooked[n] = true hooks.on(n .. ":BlueprintSequence", on_corpse) end
  end
end
bus.on("ready", hook_corpses)
bus.on("level", function() hens, unseen, dying = {}, {}, nil end)
hooks.on("/Script/Exodus.PlayerCharacter:Multicast_KillZombie", function(_, z)
  local h = hens[z:get():GetAddress()]
  dying = h ~= nil
  if h then
    local rec = h.e.rec
    local c = rec and rec.creature
    if c and c.root:IsValid() then                              -- its own body must not be seen dying, and must come back whole for the next one
      for _, part in ipairs(c.parts) do if part:IsValid() then part:SetVisibility(false, false) end end
    end
  end
end, function() dying = nil end)

local function hide(e, on)
  local z = e.z
  if not z:IsValid() then return end
  z:SetActorHiddenInGame(on)
  local c = e.rec and e.rec.creature
  if c and not c.dead and c.root:IsValid() then c.root:SetHiddenInGame(on, true)
  elseif z.Mesh:IsValid() and not (e.rec and e.rec.creature) then z.Mesh:SetHiddenInGame(on, true) end
end

---------------------------------------------------------------- feathers
local function feathers(at, count, speed, floor_at, o)
  fx.burst(at, {shape = "feather", colors = FEATHERS, glow = 1.15, count = count, clump = o and o.clump, size = o and o.size or {22, 40}, speed = speed, up = o and o.up or 1.4,
    gravity = 230, drag = 2.6, life = o and o.life or {1.1, 2.2}, sway = 110, spin = {-260, 260}, floor = floor_at, stay = o and o.stay})
end

local function become(run, e)
  local z = e.z
  gear.free(e)
  local at = {X = e.x, Y = e.y, Z = e.h}
  local h = {e = e, a = e.a, t = 0, turn = 0, yaw = rnd() * 360, cluck = .15, drop = 0}
  hens[e.a], e.dex_gone = h, true
  hide(e, true)
  h.p = run.puppet("dex_chicken", {at = {X = e.x, Y = e.y, Z = run.floor}, yaw = h.yaw, scale = 1.35})
  h.p.loop = "walk"
  run.list[#run.list+1] = h
  -- poof
  fx.burst(at, {shape = {"cloud", "puff2"}, soft = true, fade = true, color = {.95, .93, .88}, count = 14, clump = 2, size = {80, 130}, speed = {100, 260}, gravity = -60, drag = 4, life = {.35, .6}, grow = .5})
  feathers(at, 34, {200, 520}, run.floor, {clump = 3, size = {28, 48}})
  fx.burst({X = e.x, Y = e.y, Z = run.floor + 8}, {preset = "shock", color = {1, .95, .7}})
  fx.flash(at, {color = {1, .95, .75}, power = 1.6, seconds = .2})
  ui.pop(at, "BAWK!", {color = {1, .95, .8}, size = 38, seconds = .9})
  D.sound("Zombie/HeadPop4", at, .9, 1.6)
  D.sound("ZombieSpit/ZombieGurgle_2", at, 1, 2.3)
  h.ok = gear.hold(e, LIFE + .5, function(_, held, dt)
    h.turn = h.turn - dt
    local wall = h.turn <= 0 and gear.wall({X = e.x, Y = e.y, Z = e.h}, h.yaw, 160) < 150
    if h.turn <= 0 then
      h.turn = .2 + rnd() * .3
      h.to = h.yaw + (wall and (150 + rnd() * 60) or (rnd() < .5 and -1 or 1) * (50 + rnd() * 90))
    end
    local d = (h.to - h.yaw + 180) % 360 - 180
    h.yaw = h.yaw + d * min(1, 12 * dt)
    local speed = h.t > SWELL and 40 or 360
    held.vx, held.vy = cos(rad(h.yaw)) * speed, sin(rad(h.yaw)) * speed
  end)
end

local function pop(run, h)
  local e = h.e
  local at = {X = h.p.x, Y = h.p.y, Z = run.floor + 60}
  h.popped = true
  h.p.remove()
  feathers(at, 66, {260, 900}, run.floor + 3, {clump = 3, size = {38, 66}, life = {1.6, 3}, up = 1.8})
  feathers({X = at.X, Y = at.Y, Z = at.Z + 70}, 20, {60, 240}, run.floor + 3, {size = {32, 52}, life = {2.2, 3.4}, up = 2})
  fx.burst(at, {shape = {"cloud", "puff2"}, soft = true, fade = true, color = {.96, .94, .9}, count = 16, clump = 2, size = {90, 150}, speed = {150, 420}, gravity = -30, drag = 4.5, life = {.4, .8}, grow = .7})
  fx.burst(at, {shape = "pow", color = {1, .97, .8}, glow = 2.5, count = 1, size = 300, speed = 0, gravity = 0, spin = 0, life = .22, grow = .8})
  fx.burst({X = at.X, Y = at.Y, Z = run.floor + 8}, {shape = "ring", ground = true, color = {1, .92, .6}, glow = 4, count = 1, size = 90, speed = 0, gravity = 0, life = .4, grow = RADIUS * 2 / 90 - 1, spin = 0})
  fx.flash(at, {color = {1, .92, .7}, power = 3, seconds = .3, reach = 900})
  fx.splat({X = at.X, Y = at.Y, Z = run.floor}, {shape = "splat2", color = {.75, .72, .62}, size = 150, life = 8, wet = .2})
  camera.shake(.55, .22)
  D.sound("Zombie/HeadPop5", at, 1, 1)
  D.sound("RocketLauncher/RPGExplosion2", at, .45, 1.8)
  for _, o in ipairs(gear.near(at, RADIUS)) do
    if o ~= e and not o.dex_gone then run.hit(o, AROUND, {from = at, speed = 700, up = 420, fly = 380}) end
  end
  if gear.alive(e) then                                        -- the man he was
    run.hit(e, 50, {style = (e.rec and e.rec.creature) and "explode" or "normal"})
  end
  local c = e.rec and e.rec.creature                           -- its body is used again: the parts are away already, the whole must not stay hidden
  if c and c.root:IsValid() and not gear.alive(e) then c.root:SetHiddenInGame(false, true) end
  h.after = 0
  -- what is left of him: one egg
  local egg = run.prop("dex_chicken_egg", {at = {X = at.X, Y = at.Y, Z = run.floor + 140}, scale = .7, glow = {.95, .85, .65}, power = .9})
  h.egg = {p = egg, t = 0, up = 260, z = run.floor + 140}
end

local function release(h)
  hens[h.a] = nil
  local e = h.e
  e.dex_gone = nil
  if not e.z:IsValid() then return end
  gear.free(e)
  hide(e, false)
end

local function step_hen(run, h, dt)
  local e = h.e
  if h.egg then                                                -- wobbles, then cracks
    local g = h.egg
    g.t = g.t + dt
    g.up = g.up - 1200 * dt
    g.z = g.z + g.up * dt
    local rest = run.floor + 14
    if g.z < rest then g.z, g.up = rest, g.up < -90 and -g.up * .45 or 0 end
    g.p.z = g.z
    g.p.roll = sin(g.t * 16) * 22 * min(1, max(0, g.t - .8))
    if g.t > 2 then
      local at = {X = g.p.x, Y = g.p.y, Z = run.floor + 25}
      fx.burst(at, {shape = "shard", color = {1, .95, .82}, count = 7, size = {12, 22}, speed = {100, 260}, gravity = 900, life = {.4, .7}, floor = run.floor})
      fx.splat({X = at.X, Y = at.Y, Z = run.floor}, {shape = "splat", color = {.85, .82, .7}, size = 90, life = 7, wet = .7})
      fx.splat({X = at.X, Y = at.Y, Z = run.floor}, {shape = "glow", color = {1, .62, .02}, size = 55, life = 7, wet = .9})
      g.p.remove()
      h.egg = nil
    end
  end
  if h.popped then
    local z = e.z
    if not h.a then return not h.egg end
    local state = z:IsValid() and z.ZombieState or 0
    h.after = h.after + dt
    if state ~= 2 and state ~= 3 or state == 2 and h.after > 8 then release(h) h.a = nil end   -- put away for the next zombie: give it its looks back
    return not h.a and not h.egg
  end
  if not gear.alive(e) then pop(run, h) return false end       -- shot while a chicken
  h.t = h.t + dt
  local p = h.p
  p.x, p.y, p.yaw = e.x, e.y, h.yaw
  p.z = run.floor + (h.t < .3 and sin(h.t / .3 * pi) * 90 or 0)
  h.drop = h.drop - dt
  h.cluck = h.cluck - dt
  if h.drop <= 0 and h.t < SWELL then
    h.drop = .09
    feathers({X = e.x, Y = e.y, Z = run.floor + 60}, 2, {60, 180}, run.floor + 3, {size = {18, 28}, life = {.9, 1.5}})
  end
  if h.cluck <= 0 then
    h.cluck = h.t < SWELL and .42 or .22
    D.sound("ZombieSpit/ZombieGurgle_" .. rnd(1, 3), {X = e.x, Y = e.y, Z = e.h}, .7, 2.2 + rnd() * .5 + max(0, h.t - SWELL) * .6)
    if h.t < SWELL and rnd() < .5 then ui.pop({X = e.x, Y = e.y, Z = run.floor + 90}, rnd() < .5 and "bawk" or "BOK!", {color = {1, .97, .85}, size = 28, up = 40}) end
  end
  if h.t > SWELL then
    local k = (h.t - SWELL) / (LIFE - SWELL)
    p.loop = "swell"
    p.s = 1.35 * (1 + .6 * k * k + .06 * sin(h.t * 46) * k)
    p.look("DamageFlash", max(0, sin(h.t * (14 + 30 * k))) * .8 * k)
    if not h.warned then
      h.warned = true
      fx.burst({X = e.x, Y = e.y, Z = run.floor + 8}, {shape = "ring", ground = true, color = {1, .35, .2}, glow = 3, count = 1, size = RADIUS * 2, speed = 0, gravity = 0, spin = 40, life = LIFE - SWELL, grow = -.25})
      ui.pop({X = e.x, Y = e.y, Z = run.floor + 130}, "uh oh", {color = {1, .5, .35}, size = 40, seconds = 1})
    end
  end
  if h.t >= LIFE then pop(run, h) end
  return false
end

---------------------------------------------------------------- the egg in flight
local function splat_egg(run, at)
  fx.burst(at, {shape = "shard", color = {1, .95, .82}, count = 8, size = {14, 26}, speed = {140, 380}, gravity = 900, life = {.4, .8}, floor = run.floor})
  fx.burst(at, {shape = {"drop", "puff"}, color = {1, .75, .1}, glow = 1.6, count = 12, size = {18, 34}, speed = {120, 380}, gravity = 1100, life = {.3, .7}})
  fx.splat({X = at.X, Y = at.Y, Z = run.floor}, {shape = "splat", color = {.85, .82, .7}, size = 130, life = 8, wet = .7})
  fx.splat({X = at.X, Y = at.Y, Z = run.floor}, {shape = "glow", color = {1, .62, .02}, size = 80, life = 8, wet = .9})
  D.sound("Zombie/HeadPop3", at, .8, 1.5)
end

D.gun("chicken", {
  name = "Poultry Converter", title = "Grade-A Free-Range Poultry Converter", price = 30000, ammo = 14, rate = 1.2, base = "Shotgun",
  model = "dex_chicken", icon = "dex_chicken", color = {1, .9, .6},
  pitch = "Turns a whole grown man into a chicken. Organic. No hormones. He been a chicken the whole time, I just prove it.",
  does = "A zombie becomes a panicking chicken, then pops into feathers and hurts its neighbors.",
  facts = {{"Grade", "A"}, {"Range", "Free"}},
  fire = function(run, s)
    if next(hooked) == nil then hook_corpses() end
    run.list, run.floor = {}, s.floor
    local target
    for _, e in ipairs(D.lane(s, 1100, 170)) do
      if not e.dex_gone and not e.hold then target = e break end
    end
    if not target then for _, e in ipairs(D.lane(s, 1100, 170)) do if not e.dex_gone then target = e break end end end
    local from = {X = s.from.X, Y = s.from.Y, Z = s.floor + 90}
    local goal = target and {X = target.x, Y = target.y, Z = target.h} or D.point(s, 800)
    local long = max(.18, sqrt((goal.X - from.X) ^ 2 + (goal.Y - from.Y) ^ 2) / 1500)
    local egg = run.prop("dex_chicken_egg", {at = from, yaw = s.yaw, glow = {1, .82, .5}, power = 2})
    local t, trail = 0, 0
    fx.burst(from, {shape = "feather", colors = FEATHERS, count = 6, size = {18, 30}, speed = {100, 260}, gravity = 300, life = {.5, .9}, sway = 90})
    run.tick = function(dt)
      gear.crowd()                                                -- puts e.x and e.y where the zombies are now
      if egg then
        t = t + dt
        local k = min(1, t / long)
        if target and gear.alive(target) then goal.X, goal.Y, goal.Z = target.x, target.y, target.h end
        egg.x = from.X + (goal.X - from.X) * k
        egg.y = from.Y + (goal.Y - from.Y) * k
        egg.z = from.Z + (goal.Z - from.Z) * k + sin(pi * k) * 110
        egg.pitch = egg.pitch - 900 * dt
        trail = trail - dt
        if trail <= 0 then
          trail = .03
          fx.burst({X = egg.x, Y = egg.y, Z = egg.z}, {shape = "glow", soft = true, fade = true, color = {1, .8, .35}, glow = 2, count = 1, size = 70, speed = 0, gravity = 0, spin = 0, life = .25, rank = .7})
        end
        if k >= 1 then
          egg.remove() egg = nil
          if target and gear.alive(target) and not target.dex_gone then
            if target.boss then
              splat_egg(run, goal)
              run.hit(target, BOSS, {})
              ui.pop({X = goal.X, Y = goal.Y, Z = goal.Z + 80}, "Too big to fry.", {color = {1, .85, .4}})
            else become(run, target) end
          else
            splat_egg(run, {X = goal.X, Y = goal.Y, Z = run.floor + 20})
          end
        end
      end
      for i = #run.list, 1, -1 do if step_hen(run, run.list[i], dt) then table.remove(run.list, i) end end
      if not egg and #run.list == 0 and run.t > .5 then run.over() end
    end
    run.ending = function()
      for _, h in ipairs(run.list) do if h.a then release(h) h.a = nil end end
      run.list = {}
    end
  end,
})
D.chicken_count = function() local n = 0 for _ in pairs(hens) do n = n + 1 end return n end
