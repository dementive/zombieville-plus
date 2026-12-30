-- Who lives in Rest In Pieces. Six creatures of its own:
--   graves_bones      falls to pieces, puts itself together again (twice). Run through the pile and he is history
--   graves_ghost      shy: look at him and he is thin air and slow; look away and he comes running
--   graves_hand       a pack of hands on their fingertips. They jump
--   graves_coffin     runs with only his feet sticking out, and then he runs REALLY fast
--   graves_scarecrow  hops on a spring. His head goes off a moment after the rest of him
--   graves_bog        big, slow, wears a flamingo. Spits puddles that hold you; the swamp heals him
local zcore, pack, G = ...
local bus, fx, zombies, creatures, danger = zcore.bus, zcore.fx, zcore.zombies, zcore.creatures, zcore.danger
local ui, money, camera = zcore.ui, zcore.money, zcore.camera
local max, min, sqrt, rad, deg, sin, cos, atan, abs, rnd, floor = math.max, math.min, math.sqrt, math.rad, math.deg, math.sin, math.cos, math.atan, math.abs, math.random, math.floor
local ONLY = {G.id}
local function art(n) return pack.art("graves_" .. n) end
local function low(rec, up) local q = rec.pos() q.Z = q.Z - 50 + (up or 0) return q end
local function part(rec, name) for i, p in ipairs(rec.creature.d.parts) do if p.name == name then local c = rec.creature.parts[i] return c:IsValid() and c or nil end end end
local function hide(rec) for _, c in ipairs(rec.creature.parts) do if c:IsValid() then c:SetVisibility(false, false) end end rec.creature.gone = true end
local function busy(rec) return G.midnight and G.midnight.dance or G.flying(rec.z) end          -- no tricks while they dance or fly

---------------------------------------------------------------- Mr. Bones
local piles = {}
zombies.define("graves_bones", {base = "Basic", creature = art "bones", maps = ONLY, chance = .28, health = .75, speed = 1.12, money = 1.2,
  on_spawn = function(rec) rec.creature.rate = .95 + rnd() * .15 end,
  on_death = function(rec, style)
    local again = rec.def.again or 0
    local at = rec.pos()
    if again >= 2 or style == "explode" or style == "burn" or style == "volley" or style == "freeze" or style == "energy" or not G.host() then
      if style == "normal" or style == "axe" then fx.burst(at, {preset = "bones", count = 6}) end
      return
    end
    piles[#piles+1] = {rec = rec, at = at, t = 0, again = again, level = rec.level}
  end})
bus.on("tick", function(dt)
  for i = #piles, 1, -1 do
    local p = piles[i]
    p.t = p.t + dt
    local over = not p.rec.z:IsValid() or p.rec.gone
    if not over and p.t > .5 then
      for _, q in ipairs(G.players()) do
        local l = q:K2_GetActorLocation()
        if G.flat(l, p.at) < 95 and abs(l.Z - p.at.Z) < 120 then                             -- run him over: he stays in pieces
          over = true
          hide(p.rec)
          local a = {X = p.at.X, Y = p.at.Y, Z = p.at.Z - 30}
          fx.burst(a, {preset = "bones", count = 12, speed = {320, 620}, up = 1.3}) fx.burst(a, {preset = "dust", count = 5})
          G.snd("crack", a, .7, 1.3) money.add(15) ui.pop({X = a.X, Y = a.Y, Z = a.Z + 90}, "SCATTERED +$15", {color = {.95, .92, .80}})
        end
      end
    end
    if not over and p.t > 1.9 and not p.shook then p.shook = true fx.burst({X = p.at.X, Y = p.at.Y, Z = p.at.Z - 40}, {preset = "dust", count = 4}) G.snd("coin", p.at, .3, .6) end
    if not over and p.t > 2.5 then
      over = true
      hide(p.rec)
      if G.here() then zombies.spawn("graves_bones", p.at, {level = p.level, money = 0, again = p.again + 1, health = .5}) end
    end
    if over then table.remove(piles, i) end
  end
end)
bus.on("map_leave", function() piles = {} end) do local function forget() piles = {} end bus.on("level", forget) bus.on("map_gone", function(map) if map.def.id == "graves" then forget() end end) end

---------------------------------------------------------------- Sheet Happens, the ghost
local THIN = "/Game/Characters/Ghost/Mat/M_GhostShader.M_GhostShader"
local SOLID = {Sphere = true, Cube = true, ["Cube.001"] = true}                          -- the eyes and the sneakers never disappear
local KML = StaticFindObject("/Script/Engine.Default__KismetMaterialLibrary")
local function thin(rec, on)
  local d = rec.data
  if d.thin == on then return end
  d.thin = on
  if on and not d.mat then
    local m = StaticFindObject(THIN)
    d.mat = m and m:IsValid() and KML:CreateDynamicMaterialInstance(rec.z, m, FName("None"), 0) or nil
  end
  if d.mat and d.mat:IsValid() then
    for i, p in ipairs(rec.creature.d.parts) do local c = rec.creature.parts[i] if not SOLID[p.name] and c:IsValid() then c:SetMaterial(0, on and d.mat or rec.creature.mat) end end
  end
  G.speed(rec.z, "shy", on and .38 or nil)
  if rec.age > 1 then fx.burst(low(rec, 60), {shape = "puff", colors = {{.55, .62, .95}, {.75, .80, 1}}, count = 6, size = {30, 60}, speed = {60, 160}, gravity = -80, life = {.4, .7}, grow = .5}) end
end
zombies.define("graves_ghost", {base = "Basic", creature = art "ghost", maps = ONLY, chance = .15, min_level = 2, health = .8, speed = 1.45, damage = 1.1, money = 1.5,
  on_spawn = function(rec) rec.creature.soft = .4 end,
  on_tick = function(rec, dt)
    local d = rec.data
    d.wait = (d.wait or 0) - dt
    if d.wait > 0 then return end
    d.wait = .12
    local at, seen = rec.pos(), false
    for _, p in ipairs(G.players()) do
      local l = p:K2_GetActorLocation()
      local a = abs((deg(atan(at.Y - l.Y, at.X - l.X)) - p:K2_GetActorRotation().Yaw + 540) % 360 - 180)
      if a < (d.thin and 42 or 30) and G.flat(l, at) < 1500 then seen = true end
    end
    if seen ~= (d.thin or false) then
      d.sure = (d.sure or 0) + 1
      if d.sure >= 2 then d.sure = 0 thin(rec, seen) end
    else d.sure = 0 end
  end,
  on_hit = function(rec, lost)                                                           -- bullets go half through him while he is thin air
    local hp = rec.hp()
    if rec.data.thin and hp and hp > 0 and lost and lost > 0 then rec.set_hp(min(rec.health, hp + lost * .45)) end
  end,
  on_death = function(rec) thin(rec, false) end})

---------------------------------------------------------------- Lend A Hand
zombies.define("graves_hand", {base = "Fast", creature = art "hand", maps = ONLY, chance = .42, health = .4, damage = .45, speed = 1.05, money = .5, scale = .86,
  on_spawn = function(rec)
    rec.data.cd = .8 + rnd() * 2.5
    rec.creature.rate = 1 + rnd() * .2
    if rec.def.alone or not G.host() then return end
    local at = rec.pos()
    bus.after(.1, function() if G.here() then for i = 1, rnd(2, 3) do zombies.spawn("graves_hand", {X = at.X + rnd(-110, 110), Y = at.Y + rnd(-110, 110), Z = at.Z}, {alone = true, level = rec.level}) end end end)
  end,
  on_tick = function(rec, dt)
    local d = rec.data
    d.cd = d.cd - dt
    if d.cd > 0 or busy(rec) or not G.host() then return end
    d.cd = .25
    local at = rec.pos()
    local p, r = G.nearest(at)
    if not p or r < 190 or r > 430 then return end
    local l = p:K2_GetActorLocation()
    local free = danger.wall(at, deg(atan(l.Y - at.Y, l.X - at.X)), r)
    if free < r * .8 then return end
    d.cd = 2.6 + rnd() * 2.4
    local v = p:GetVelocity()
    local to = {X = l.X + v.X * .25 - (l.X - at.X) / r * 40, Y = l.Y + v.Y * .25 - (l.Y - at.Y) / r * 40, Z = at.Z}
    creatures.play(rec.creature, "attack")
    rec.creature.rate = .85
    G.fly(rec.z, to, .62, 130, function()
      rec.creature.rate = 1.1
      local a = low(rec)
      fx.burst(a, {preset = "dust", count = 3})
      danger.strike({at = a, radius = 60}, {damage = 7, by = rec, push = 160})
    end)
  end})

---------------------------------------------------------------- Boxer Shorts, the coffin
zombies.define("graves_coffin", {base = "Basic", creature = art "coffin", maps = ONLY, chance = .17, min_level = 2, health = 2.1, speed = 1.08, damage = 1.1, money = 1.8,
  on_spawn = function(rec) rec.data.cd = 1.5 + rnd() * 3 rec.creature.soft = .4 end,
  on_tick = function(rec, dt)
    local d, z = rec.data, rec.z
    if d.act == "aim" then
      d.t = d.t + dt
      if d.t > .85 then
        d.act, d.t = "run", 0
        G.speed(z, "charge", nil) z.CharacterMovement:DisableMovement() G.calm(z, true)
        creatures.play(rec.creature, "walk") rec.creature.rate = 13                    -- moved by hand, so the legs do not know how fast they are
        G.snd("whoosh", rec.pos(), .8, .7)
      end
      return
    elseif d.act == "run" then
      d.t = d.t + dt
      local q = rec.pos()
      local step = 1150 * dt
      z:K2_SetActorLocation({X = q.X + cos(rad(d.yaw)) * step, Y = q.Y + sin(rad(d.yaw)) * step, Z = q.Z}, true, {}, false)
      z:K2_SetActorRotation({Pitch = 0, Yaw = d.yaw, Roll = 0}, false)
      local n = rec.pos(true)                                  -- it has just moved
      local stuck = dt > 0 and G.flat(q, n) < step * .4
      if floor(d.t * 14) ~= d.puff then d.puff = floor(d.t * 14) fx.burst(low(rec), {preset = "dust", count = 1, speed = 40}) end
      if not d.hit and danger.strike({at = n, radius = 75}, {damage = 20, by = rec, push = 850}) > 0 then d.hit = true G.snd("bell", n, .8, .8) camera.shake(.5, .2) end
      if d.t > d.secs or stuck or d.hit then
        z.CharacterMovement:SetMovementMode(1, 0) G.calm(z, false)
        d.act, d.cd = nil, 4 + rnd() * 3
        creatures.stop(rec.creature) rec.creature.rate = 1
        if stuck then fx.burst(rec.pos(), {preset = "stars", count = 7}) G.snd("bell", n, .7, .6) G.speed(z, "dizzy", .05) d.dizzy = 1.6 end
      end
      return
    end
    if d.dizzy then d.dizzy = d.dizzy - dt if d.dizzy <= 0 then d.dizzy = nil G.speed(z, "dizzy", nil) end return end
    d.cd = d.cd - dt
    if d.cd > 0 or busy(rec) or not G.host() then return end
    d.cd = .3
    local at = rec.pos()
    local p, r = G.nearest(at)
    if not p or r < 280 or r > 820 or z.Attacking or not danger.turn(at, 2.2) then return end
    local l = p:K2_GetActorLocation()
    d.yaw = deg(atan(l.Y - at.Y, l.X - at.X))
    if danger.wall(at, d.yaw, r) < r - 60 then return end
    local long = min(r + 260, (danger.wall(at, d.yaw, r + 260)))
    d.act, d.t, d.secs, d.hit = "aim", 0, long / 1150, false
    G.speed(z, "charge", .02) creatures.play(rec.creature, "attack")
    danger.warn({at = low(rec), yaw = d.yaw, length = long, width = 130}, .85, {owner = "graves"})
  end,
  on_gone = function(rec) if rec.data.act == "run" and rec.z:IsValid() then rec.z.CharacterMovement:SetMovementMode(1, 0) end end,
  on_death = function(rec) if rec.data.act == "run" then rec.z.CharacterMovement:SetMovementMode(1, 0) end rec.creature.rate = 1 rec.data.act = nil end})

---------------------------------------------------------------- Hay Fever, the scarecrow
local function pop(rec, at, by)
  local part_ = part(rec, "fuse")
  if part_ then part_:SetVisibility(false, false) end
  G.boom(at, 240, 24)
end
zombies.define("graves_scarecrow", {base = "Basic", creature = art "scarecrow", maps = ONLY, chance = .16, min_level = 2, health = 1.2, speed = 1.12, damage = 1.1, money = 1.6,
  on_death = function(rec, style)
    if style == "freeze" or style == "energy" or not G.host() then return end
    if style == "explode" or style == "volley" then local a = low(rec) bus.after(.15, function() G.boom(a, 200, 20) end) return end
    local wait = style == "burn" and .9 or 1.75
    G.snd("fuse", rec.pos(), .8)
    bus.after(style == "burn" and .1 or .85, function()
      if rec.gone or not G.here() then return end
      local a = creatures.part(rec.creature, "fuse") or rec.pos()
      a.Z = danger.ground({X = a.X, Y = a.Y, Z = a.Z + 20}) or a.Z
      danger.warn({at = a, radius = 240}, max(1.1, wait - .5), {owner = "graves", color = {1, .42, .04}, done = function(s) if not rec.gone then pop(rec, s.at) end end})
    end)
  end})

---------------------------------------------------------------- Bog Dylan
local GOO = {.16, .42, .05}
zombies.define("graves_bog", {base = "Slow", creature = art "bog", maps = ONLY, chance = .22, health = 1.05, speed = .95, damage = 1.1, money = 1.6,
  on_spawn = function(rec) rec.creature.soft = .3 rec.data.cd = 2 + rnd() * 3 end,
  on_tick = function(rec, dt)
    local d = rec.data
    if G.in_swamp and G.in_swamp(rec.pos()) then                                         -- home, sweet home
      local hp = rec.hp()
      if hp and hp > 0 and hp < rec.health then rec.set_hp(min(rec.health, hp + rec.health * .04 * dt)) end
    end
    d.cd = d.cd - dt
    if d.spit then
      d.spit = d.spit - dt
      if d.spit <= 0 then
        d.spit = nil
        local at = rec.pos()
        local p, r = G.nearest(at)
        if p then
          local l, v = p:K2_GetActorLocation(), p:GetVelocity()
          local mouth = {X = at.X + (l.X - at.X) / r * 40, Y = at.Y + (l.Y - at.Y) / r * 40, Z = at.Z + 70}
          G.snd("splash", at, .9, .7)
          for i = 0, 2 do
            local k = i == 0 and 0 or 170
            local w = rnd() * 6.28
            danger.lob{from = mouth, to = {X = l.X + v.X * .4 + cos(w) * k, Y = l.Y + v.Y * .4 + sin(w) * k, Z = l.Z}, secs = .95 + i * .12, height = 260, shape = "drop", color = {.30, .62, .10}, size = 62, trail = "slime", owner = "graves",
              radius = i == 0 and 120 or 80, damage = i == 0 and 12 or 5, by = rec, color_warn = {.35, .9, .08},
              on_land = function(a) fx.burst(a, {preset = "slime", count = 10}) G.snd("splat", a, .6) danger.zone{at = a, radius = i == 0 and 150 or 95, secs = 4.5, slow = .5, color = GOO, owner = "graves"} end}
          end
        end
        G.speed(rec.z, "spit", nil)
      end
      return
    end
    if d.cd > 0 or busy(rec) or not G.host() or rec.z.Attacking then return end
    d.cd = .5
    local p, r = G.nearest(rec.pos())
    if p and r > 260 and r < 850 and danger.turn(rec.pos(), 2.4) then d.cd, d.spit = 5 + rnd() * 3, .42 G.speed(rec.z, "spit", .05) creatures.play(rec.creature, "hurt") G.snd("gurgle", rec.pos(), .9) end
  end,
  on_death = function(rec, style)
    local a = low(rec, 10)
    fx.burst(a, {preset = "bubbles", count = 10}) fx.burst(a, {preset = "slime", count = 8})
    if style == "normal" or style == "axe" then danger.zone{at = a, radius = 130, secs = 3.5, slow = .55, color = GOO, owner = "graves"} end
  end})
