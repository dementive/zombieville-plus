-- Pack "freaks": the suburb has gone wrong. Eight original enemies that turn up on every map between the normal zombies.
--   freaks_mower     Lawn Mauler         revs up, then charges in a straight line and mows down everything in it, zombies too
--   freaks_gnome     Gnome Sweet Gnome   come in threes, stand still like statues while you face them, run when you do not
--   freaks_grill     Grill Sergeant      spits three burning sausages in high arcs
--   freaks_couch     Couch Potato        slow and tough; his remote control puts you on pause, and any zombie in the way
--   freaks_baby      Baby Boomer         throws a full diaper that leaves a cloud you do not want to stand in
--   freaks_paperboy  The Daily Dead      circles around you on his bike and delivers papers, hard
--   freaks_vacuum    Dust in Peace       sucks you closer and your cash in; pop the bag and you get it back double
--   freaks_mailbox   Chain Letter        plays an innocent mailbox, then leaps at you, and gets stuck in the ground
-- Every special move: a warning you can see, a way to dodge it, and a moment of weakness after it.
local zcore, pack = ...
local fx, bus, zombies, creatures, danger, money = zcore.fx, zcore.bus, zcore.zombies, zcore.creatures, zcore.danger, zcore.money
local UEHelpers = require("UEHelpers")
local GS = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local rad, deg, cos, sin, atan, sqrt, rnd, min, max, abs = math.rad, math.deg, math.cos, math.sin, math.atan, math.sqrt, math.random, math.min, math.max, math.abs
local M = {rules = {}, paused = {}, halted = {}}         -- pack.freaks: for tests and for other packs
pack.freaks = M

---------------------------------------------------------------- sounds: the game's own, played where it happens
-- The game does not tell which of them go on forever, so every one is cut off after four seconds.
local heard, playing = {}, {}
local function listen()                                 -- learns all of the game's sounds at once: looking for them one by one in a fight would stutter
  for _, class in ipairs({"MetaSoundSource", "SoundWave"}) do
    for _, q in ipairs(FindAllOf(class) or {}) do if q:IsValid() then heard[q:GetFName():ToString()] = q:GetFullName():match("%S+$") end end
  end
end
local function sound(name, at, volume, pitch)
  if heard[name] == nil then listen() heard[name] = heard[name] or false end
  local s = heard[name] and StaticFindObject(heard[name])   -- by its path every time: the game may have let go of a sound we saw once
  if not s or not s:IsValid() or #playing > 14 then return end
  local c = GS:SpawnSoundAtLocation(UEHelpers.GetPlayer(), s, at, {Pitch = 0, Yaw = 0, Roll = 0}, volume or 1, pitch or 1, 0, nil, nil, false)
  if c and c:IsValid() then playing[#playing+1] = {c = c, left = 4} end
end
local function hush(dt)
  for i = #playing, 1, -1 do
    local e = playing[i]
    e.left = e.left - dt
    if not e.c:IsValid() then table.remove(playing, i) elseif e.left <= 0 then e.c:Stop() e.c:K2_DestroyComponent(e.c) table.remove(playing, i) end
  end
end
M.sound = sound

---------------------------------------------------------------- steering
-- A zombie walks straight ahead wherever it faces, and the game turns it towards its target. How fast: MaxWalkSpeed times a share the
-- game picks at the spawn (normal zombies: 70 units a second, fast ones up to 210; the player runs 317), but at least MinAnalogWalkSpeed.
-- pace() sets the real speed (0 = rooted, and it cannot bite), steer() takes over the turning, let_go() gives it back.
local function pace(rec, v, calm)
  local d, z = rec.data, rec.z
  calm = calm or v == 0
  if d.pace ~= v then d.pace = v z.CharacterMovement.MaxWalkSpeed = v z.CharacterMovement.MinAnalogWalkSpeed = v end
  if d.calm ~= calm then d.calm = calm z.AttackRange = calm and 0 or rec.old.AttackRange end
end
local function stroll(rec) pace(rec, rec.walk) end        -- its usual speed; a little more with every threat level
local function steer(rec, yaw, most)                     -- most = degrees it may turn now
  local d, z = rec.data, rec.z
  if not d.held then d.held = z:K2_GetActorRotation().Yaw z.CharacterMovement.bUseControllerDesiredRotation = false end
  local turn = (yaw - d.held + 540) % 360 - 180          -- nobody else turns it now, so there is no need to ask where it looks
  if most then turn = max(-most, min(most, turn)) end
  if abs(turn) < .02 then return end
  d.held = d.held + turn
  z:K2_SetActorRotation({Pitch = 0, Yaw = d.held, Roll = 0}, false)
end
local function let_go(rec)
  if rec.data.held then rec.data.held = nil rec.z.CharacterMovement.bUseControllerDesiredRotation = true end
end
M.pace, M.steer, M.let_go = pace, steer, let_go
local function toward(a, b) return deg(atan(b.Y - a.Y, b.X - a.X)) end
local function apart(a, b) return sqrt((a.X - b.X) ^ 2 + (a.Y - b.Y) ^ 2) end
local function off(a, yaw, forward, right, up)
  local c, s = cos(rad(yaw)), sin(rad(yaw))
  return {X = a.X + c * forward - s * (right or 0), Y = a.Y + s * forward + c * (right or 0), Z = a.Z + (up or 0)}
end
local function facing(rec) return rec.z:K2_GetActorRotation().Yaw end
local function speed_of(rec) local v = rec.z:GetVelocity() return sqrt(v.X * v.X + v.Y * v.Y) end
local function low(at, h) return {X = at.X, Y = at.Y, Z = (danger.ground(at) or at.Z - 50) + (h or 6)} end
local function where_is(p) local l = p:K2_GetActorLocation() return {X = l.X, Y = l.Y, Z = l.Z} end
local function soon(p, secs) local l, v = where_is(p), p:GetVelocity() return {X = l.X + v.X * secs, Y = l.Y + v.Y * secs, Z = l.Z} end
local function show(rec, name) creatures.play(rec.creature, name) end
local function calm_down(rec) creatures.stop(rec.creature) end
local through                                             -- written further down, next to the charge

-- Where the players are and where they look: asked for all enemies together, and every third frame is enough (at 60 a second).
local seen = {age = 9, host = false}
local function eyes()
  if seen.age > .045 then
    seen = {age = 0, host = UEHelpers.GetGameModeBase():IsValid()}
    for i, p in ipairs(danger.players()) do local l = p:K2_GetActorLocation() seen[i] = {p = p, X = l.X, Y = l.Y, Z = l.Z, yaw = p:K2_GetActorRotation().Yaw} end
  end
  return seen
end
local function closest(at)
  local best, d
  for _, e in ipairs(eyes()) do local q = (e.X - at.X) ^ 2 + (e.Y - at.Y) ^ 2 if not d or q < d then best, d = e, q end end
  if best then return best.p, sqrt(d), best end
end

-- freak(name, def): the shared part of all eight. Asking the engine is what costs time, so each one looks around only every LOOK seconds
-- (each fifth frame at 60 a second) and remembers: d.at = where it is, d.foe = where the player was, d.looked = it has just looked.
-- def.think(rec, d, player, distance, dt) runs after each look while nothing special goes on (dt = time since the last one);
-- it may start a move with d.act = function(rec, d, player, distance, dt), which runs every frame until it returns true (d.t = seconds in it).
-- def.glide(rec, d, dt): every frame while nothing special goes on, for what has to be smooth.
local LOOK = .08
local function freak(name, def)
  local think, spawned, died, gone, hit = def.think, def.on_spawn, def.on_death, def.on_gone, def.on_hit
  def.creature = pack.art(name)
  function def.on_spawn(rec)
    local d = rec.data
    d.cool, d.t, d.look_in, d.since = (def.first or 1.2) + rnd() * 1.5, 0, 0, 0
    rec.bite = rec.z.BaseAttackPowerCurve:GetFloatValue(rec.level)
    rec.walk = def.walk * min(1.6, 1 + .05 * (rec.level - 1))
    stroll(rec)
    if spawned then spawned(rec, d) end
  end
  function def.on_tick(rec, dt)
    if dt <= 0 or not eyes().host then return end
    dt = dt * rec.z.CustomTimeDilation                       -- paused on the couch means paused: no throwing, no charging
    local d = rec.data
    d.cool, d.t, d.look_in, d.since = d.cool - dt, d.t + dt, d.look_in - dt, d.since + dt
    d.looked = d.look_in <= 0 or not (d.p and d.p:IsValid())
    if d.looked then
      d.look_in = LOOK * (.8 + .4 * rnd())               -- not all of them in the same frame
      d.at = rec.pos()
      d.p, d.dist, d.foe = closest(d.at)
    end
    if not d.p then
      if d.act then d.act = nil calm_down(rec) let_go(rec) through(rec) d.pulling = nil if d.warn then d.warn.off() end stroll(rec) end
      return
    end
    if d.act then
      local a = d.act
      if a(rec, d, d.p, d.dist, dt) and d.act == a then d.act = nil end
    elseif d.looked then
      local since = d.since
      d.since = 0
      think(rec, d, d.p, d.dist, since)
    end
    if def.glide and not d.act then def.glide(rec, d, dt) end
    if def.always then def.always(rec, d, dt) end
  end
  function def.on_bite(rec, damage)                      -- the game bites on and on, so the body has to keep biting too
    if not rec.creature.once and not rec.data.act then show(rec, "attack") end
    if def.bitten then def.bitten(rec, damage) end
  end
  if hit then function def.on_hit(rec, damage) if not rec.dead then hit(rec, damage) end end end
  function def.on_death(rec, style)
    local d, at = rec.data, rec.pos()
    if d.warn then d.warn.off() end
    d.act = nil
    rec.z.CharacterMovement:StopMovementImmediately()
    local yaw = facing(rec)
    if style == "explode" or style == "volley" then def.guts(at, yaw, rec, 1.4)
    elseif style == "freeze" then bus.after(.75, function() def.guts(at, yaw, rec, .8, true) end)
    elseif died then died(at, yaw, rec, style) end
    if def.payout then def.payout(at, rec, style) end
  end
  function def.on_gone(rec)
    local d, z = rec.data, rec.z
    if d.warn then d.warn.off() end
    if gone then gone(rec, d) end
    if z:IsValid() then z.CharacterMovement.MaxWalkSpeed = def.normal z.CharacterMovement.MinAnalogWalkSpeed = 0 z.CharacterMovement.bUseControllerDesiredRotation = true end
  end
  def.normal = ({Basic = 500, Fast = 850, Slow = 300})[def.base]
  M.rules[name] = zombies.define(name, def)
end
local function throw(at, model, count, k, o)             -- solid pieces that fly, bounce and stay for a moment
  local t = {solid = model, count = count * (k or 1), size = 1, speed = {220, 460}, up = 1.8, gravity = 1050, life = {1.1, 1.7}, floor = low(at, 8).Z, bounce = .45, spin = {-420, 420}, lift = 30}
  for a, b in pairs(o or {}) do t[a] = b end
  fx.burst(at, t)
end
local function art(name) return pack.art("fx/" .. name .. ".png") end

-- What they are made of: the pack "juice" splashes this instead of blood and bones (blood, stain, bits).
local function made_of(def, blood, stain, ...)
  def.blood, def.stain = blood, stain
  for i, m in ipairs({...}) do def.bits = def.bits or {} def.bits[i] = pack.art("freaks_" .. m) end
  return def
end
local OIL, CERAMIC = {{.05, .05, .055}, {.10, .085, .07}, {.025, .025, .03}}, {{.52, .44, .36}, {.36, .28, .22}, {.62, .56, .49}}
local KETCHUP, MASH = {{.56, .05, .02}, {.66, .42, .05}, {.38, .03, .02}}, {{.62, .50, .27}, {.48, .37, .17}, {.70, .60, .38}}
local DUST, INK = {{.36, .33, .29}, {.24, .22, .20}, {.46, .43, .38}}, {{.05, .08, .26}, {.03, .04, .14}, {.09, .14, .36}}

---------------------------------------------------------------- Lawn Mauler
local GRASS = {{.16,.34,.07}, {.27,.46,.11}, {.11,.24,.05}}
local function clippings(at, n) fx.burst(at, {shape = "leaf", colors = GRASS, count = n, clump = 3, size = {12, 24}, speed = {160, 380}, up = 1.3, gravity = 700, life = {.4, .8}, spin = {-400, 400}, rank = .7}) end
local function exhaust(rec, n) fx.burst(off(rec.pos(), facing(rec), -10, 0, 45), {shape = {"puff", "smoke"}, color = {.12, .11, .11}, count = n or 2, size = {26, 52}, speed = {40, 110}, up = 2, gravity = -120, life = {.4, .8}, grow = .8, rank = .7}) end
function through(rec, list)                             -- while it charges, zombies in the lane do not turn it aside. No list: solid again
  local d, z = rec.data, rec.z
  if not z:IsValid() then return end
  if list and d.through then through(rec) end
  local body = z.CapsuleComponent
  if not body:IsValid() then return end
  for _, q in ipairs(list or d.through or {}) do if q:IsValid() then body:IgnoreActorWhenMoving(q, list ~= nil) end end
  d.through = list
end
local function mower_stall(rec, wall)
  local d = rec.data
  through(rec)
  pace(rec, 0) show(rec, "stall") sound("ChainsawStop_Meta", rec.pos())
  local again = wall
  if wall then fx.burst(off(rec.pos(), facing(rec), 60, 0, 30), {preset = "stars", count = 9}) sound("BaseballBat_Hit_Meta", rec.pos()) else exhaust(rec, 5) end
  d.t = 0
  d.act = function(rec2, e)
    if again and e.t > 1.15 then again = false show(rec2, "stall") fx.burst(off(rec2.pos(), 0, 0, 0, 90), {preset = "stars", count = 4, speed = {60, 130}}) end
    if e.t < (wall and 2.4 or 1.3) then return end
    let_go(rec2) stroll(rec2) e.cool = 2.6 + rnd() * 1.6
    return true
  end
end
freak("freaks_mower", made_of({title = "Lawn Mauler", base = "Basic", health = 2.2, damage = 1.3, money = 2, chance = .07, min_level = 2, walk = 95,
  think = function(rec, d, p, dist)
    if d.cool > 0 or dist < 300 or dist > 850 or not danger.turn(rec.pos(), 2.4) then return end
    local lane = {at = rec.pos(), yaw = toward(rec.pos(), where_is(p)), length = 1050, width = 150}
    if danger.wall(lane.at, lane.yaw, dist) < dist * .6 then d.cool = .7 return end   -- something stands in the way: walk on
    pace(rec, 0) show(rec, "rev") sound("ChainsawHits_Meta", lane.at, .8, .8)
    d.warn = danger.warn(lane, 1.05, {aim = function(s, h)
      if h.t < .5 and not rec.gone then local q = danger.nearest(s.at) if q then s.yaw = toward(s.at, where_is(q)) end end
    end})
    local puffed = 0
    d.t = 0
    d.act = function(_, e, _, _, dt)
      steer(rec, lane.yaw, 420 * dt)
      if e.t > puffed then puffed = e.t + .12 exhaust(rec, 2) clippings(off(rec.pos(), lane.yaw, -50, 0, -30), 3) end
      if e.t < 1.05 then return end
      show(rec, "charge") pace(rec, 1050, true) sound("ChainsawHits_Meta", rec.pos())
      e.t, puffed = 0, 0
      local struck, slow, prey, pass = false, 0, {}, {}
      for _, q in ipairs(zombies.near(lane.at, 1250)) do
        if q.z:GetAddress() ~= rec.address and not q.z.IsMiniBoss and not (q.rec and (q.rec.boss or q.rec.def.on_kill)) then prey[#prey+1], pass[#pass+1] = {z = q.z}, q.z end
      end
      through(rec, pass)
      e.act = function(_, g, foe, _, dt2)
        local at = rec.pos()
        local nose = off(at, lane.yaw, 45)
        steer(rec, lane.yaw)
        slow = slow + dt2
        if g.t > puffed then puffed = g.t + .05 clippings(off(at, lane.yaw, -50, 0, -30), 6) end
        if not struck and apart(nose, g.foe) < 300 and apart(nose, where_is(foe)) < 88 then
          struck = danger.hurt(foe, rec.bite * 2, {by = rec, push = 750, from = off(at, lane.yaw, -60)})
          if struck then sound("ChainsawHits_Meta", at) end
        end
        for i = #prey, 1, -1 do
          local q = prey[i]
          local z = q.z
          if g.looked or not q.at then q.at = z:IsValid() and z.ZombieState == 2 and where_is(z) or nil end
          if not q.at then table.remove(prey, i)
          elseif apart(nose, q.at) < 125 then
            table.remove(prey, i)
            zombies.kill({z = z}, "axe", {X = cos(rad(lane.yaw)) * 500, Y = sin(rad(lane.yaw)) * 500, Z = 380})
            fx.burst(nose, {preset = "gore", count = 9}) clippings(nose, 6) sound("ChainsawHits_Meta", at)
            M.mowed = (M.mowed or 0) + 1
          end
        end
        if g.looked then                                 -- what counts is how fast it gets on along its lane: no sliding off sideways along a wall
          local v = rec.z:GetVelocity()
          if g.t < .15 or v.X * cos(rad(lane.yaw)) + v.Y * sin(rad(lane.yaw)) > 700 then slow = 0 end
        end
        if slow > .15 or g.t > 1 then mower_stall(rec, slow > .15) end
      end
    end
  end,
  guts = function(at, _, _, k)
    throw(at, pack.art("freaks_wheel"), 4, 1, {speed = {260, 520}, life = {1.8, 2.6}, bounce = .6})
    fx.burst(at, {preset = "sparks", count = 14 * k}) clippings(at, 24 * k) fx.burst(at, {mesh = {"Barrel1", "Barrel2"}, count = 2, size = {.35, .55}, speed = {200, 420}, up = 2, gravity = 1000, life = {1.2, 1.8}, floor = low(at).Z, bounce = .3})
  end,
  on_gone = function(rec) through(rec) end,
  on_death = function(at) clippings(at, 18) fx.burst(at, {preset = "sparks", count = 8}) sound("ChainsawStop_Meta", at) fx.splat(low(at), {shape = "splat2", color = {.03, .03, .035}, size = 170, wet = 1, life = 9}) end,
}, OIL, {.03, .03, .035}, "wheel"))

---------------------------------------------------------------- Gnome Sweet Gnome
local function watched(at)                               -- does any player face this point?
  for _, e in ipairs(eyes()) do
    if apart(e, at) < 1500 and abs((toward(e, at) - e.yaw + 540) % 360 - 180) < 52 then return true end
  end
  return false
end
local KSL, NONE = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary"), {R = 0, G = 0, B = 0, A = 0}
-- Could a zombie walk from `at` to `w` and stand there? The map has blocks that only walkers feel: what appears on one floats in the air.
local function room(z, at, w)
  local function blocked(a, b) local h = {} if KSL:LineTraceSingleByProfile(z, a, b, FName("Pawn"), false, {}, 0, h, true, NONE, NONE, 0) then return h.Location.Z end end
  local function floor(q) return blocked({X = q.X, Y = q.Y, Z = at.Z + 250}, {X = q.X, Y = q.Y, Z = at.Z - 300}) end
  local here, there = floor(at), floor(w)
  return here and there and abs(there - here) < 40 and not blocked(at, {X = at.X + (w.X - at.X) * 1.4, Y = at.Y + (w.Y - at.Y) * 1.4, Z = at.Z}) or false
end
M.room = room
local function flock(rec, d)
  if d.alone then return end
  bus.after(.05, function()
    if rec.gone or rec.dead or not rec.z:IsValid() then return end
    local at = rec.pos()
    local found, yaw = 0, rnd(0, 359)
    for k = 0, 8 do                                      -- all around it, wherever there is room
      local w = off(at, yaw + k * 160, 110)
      if found < 2 and room(rec.z, at, w) then
        found = found + 1
        zombies.spawn(found == 1 and "freaks_gnome2" or "freaks_gnome", w, {level = rec.level, chance = 0, alone = true})
      end
    end
  end)
end
local function gnome(name, chance, color)
  local SHARDS = {pack.art(color), pack.art("freaks_shard"), pack.art(color)}
  freak(name, made_of({title = "Gnome Sweet Gnome", base = "Basic", health = .5, damage = .8, money = 1, chance = chance, min_level = 1, walk = 250,
    on_spawn = function(rec, d) d.alone = rec.def.alone flock(rec, d) end,
    think = function(rec, d, _, dist, dt)
      d.look = watched(d.at) and .28 or (d.look or 0) - dt      -- a moment of doubt before it dares to move again
      local still = d.look > 0
      if still ~= d.still then
        d.still = still
        if still then
          if d.moved then fx.burst(low(rec.pos(), 10), {preset = "dust", count = 3, size = {24, 44}, rank = .6}) sound("Interface_Clicky_Meta", rec.pos(), .5, .7) end
          pace(rec, 0) creatures.stop(rec.creature)
        else d.moved = true stroll(rec) end
      end
    end,
    guts = function(at, _, _, k) throw(at, SHARDS, 7, k) fx.burst(at, {preset = "dust", count = 5}) sound("Shatter_Meta", at) end,
    on_death = function(at) throw(at, SHARDS, 4, 1, {speed = {120, 280}}) fx.burst(at, {preset = "dust", count = 4}) sound("Shatter_Meta", at, .8, 1.2) end,
  }, CERAMIC, {.26, .21, .17}, (color:gsub("freaks_", "")), "shard"))
end
gnome("freaks_gnome", .04, "freaks_shard")
gnome("freaks_gnome2", 0, "freaks_shard2")

---------------------------------------------------------------- Grill Sergeant
local EMBERS = {{1, .42, .08}, {1, .72, .22}, {.9, .2, .04}}
local function embers(at, n, o)
  local t = {shape = {"ember", "spark"}, colors = EMBERS, glow = 6, count = n, size = {8, 20}, speed = {120, 340}, up = 1.8, gravity = 500, life = {.4, .9}, rank = .8}
  for a, b in pairs(o or {}) do t[a] = b end
  fx.burst(at, t)
end
freak("freaks_grill", made_of({title = "Grill Sergeant", base = "Basic", health = 1.4, damage = 1.1, money = 2, chance = .06, min_level = 3, walk = 80,
  think = function(rec, d, p, dist)
    if d.cool > 0 or dist < 300 or dist > 850 or not danger.turn(rec.pos(), 2.4) then return end
    pace(rec, 0) show(rec, "spit") sound("Flamer_Start_Meta", rec.pos())
    embers(off(rec.pos(), 0, 0, 0, 60), 8, {up = 3})
    d.t = 0
    local times, n = {.84, 1.05, 1.25}, 1
    d.act = function(_, e, foe)
      if times[n] and e.t >= times[n] then
        local at = off(rec.pos(), facing(rec), 35, 0, 60)
        local to = n == 1 and where_is(foe) or n == 2 and soon(foe, .9) or off(soon(foe, .5), rnd(0, 359), 150)
        n = n + 1
        sound("Molotov_Throw_Meta", at, .8, 1.2) embers(at, 5)
        danger.lob({from = at, to = to, secs = 1.05, height = 330, model = pack.art("freaks_sausage"), size = 1.25, spin = 540, radius = 112, damage = rec.bite * 1.1, by = rec, trail = "sparks",
          on_land = function(q)
            embers(q, 14) fx.burst(q, {shape = "puff", colors = {{1, .45, .1}, {.25, .2, .18}}, glow = 1.5, count = 6, size = {40, 80}, speed = {60, 200}, gravity = -120, life = {.3, .6}, grow = .5})
            fx.splat(low(q), {shape = "scorch", color = {.02, .018, .015}, size = 190, wet = .1, life = 6}) fx.flash(q, {color = {1, .5, .15}, power = .8, reach = 420})
            throw(q, pack.art("freaks_sausage"), 1, 1, {speed = {80, 160}, life = {.8, 1.1}}) sound("Molotov_Burst_Meta", q, .6, 1.3)
          end})
      end
      if e.t < 1.9 then return end
      stroll(rec) e.cool = 3.6 + rnd() * 2
      return true
    end
  end,
  always = function(rec, d, dt)                          -- the coals smoke a little
    d.smoke = (d.smoke or 0) + dt
    if d.smoke > .45 then d.smoke = 0 fx.burst(off(rec.pos(), 0, 0, 0, 55), {shape = "smoke", color = {.30, .29, .28}, count = 1, size = {30, 46}, speed = {20, 50}, up = 3, gravity = -130, life = {.7, 1.1}, grow = .9, soft = true, alpha = .5, rank = .5}) end
  end,
  guts = function(at, _, _, k, cold) throw(at, pack.art("freaks_sausage"), 6, k) if not cold then embers(at, 26 * k) fx.flash(at, {color = {1, .5, .15}, power = 1.5}) end end,
  on_death = function(at) bus.after(.3, function() throw(off(at, 0, 0, 0, 20), pack.art("freaks_sausage"), 5, 1, {up = 3}) embers(at, 18, {up = 3}) end) sound("Molotov_Burst_Meta", at, .7, .8) end,
}, KETCHUP, {.28, .03, .012}, "sausage"))

---------------------------------------------------------------- Couch Potato
local CHIPS = {{.62, .40, .10}, {.70, .50, .18}}
local function stuffing(at, n) fx.burst(at, {shape = {"feather", "puff"}, colors = {{.62, .58, .48}, {.50, .46, .38}}, count = n, size = {16, 34}, speed = {120, 320}, up = 1.6, gravity = 260, drag = 2.5, life = {.8, 1.5}, sway = 60}) end
local function crumbs(at, n) fx.burst(at, {shape = "shard", colors = CHIPS, count = n, size = {10, 20}, speed = {120, 320}, up = 2, gravity = 900, life = {.5, .9}}) end
local function sign(at, secs, size)
  fx.burst(at, {shape = art("pause"), color = {.10, .50, 1}, glow = 1.6, count = 1, size = size or 80, speed = 0, gravity = 0, life = secs, spin = 0, exact = true})
  local e = fx.live[#fx.live]
  if e then e.a = 0 end                                  -- upright
end
freak("freaks_couch", made_of({title = "Couch Potato", base = "Slow", health = 1.25, damage = 1.1, money = 2, chance = .10, min_level = 4, walk = 85, first = 1.8,
  think = function(rec, d, p, dist)
    if d.cool > 0 or dist < 220 or dist > 750 or not danger.turn(rec.pos(), 1.8) then return end
    local lane = {at = rec.pos(), yaw = toward(rec.pos(), where_is(p)), length = 900, width = 200}
    pace(rec, 0) show(rec, "zap") sound("SniperLaserSight_Meta", lane.at)
    d.warn = danger.warn(lane, 1.25, {color = {.10, .45, 1},
      aim = function(s, h) if h.t < .45 and not rec.gone then local q = danger.nearest(s.at) if q then s.yaw = toward(s.at, where_is(q)) end end end,
      done = function(s)
        if rec.gone or rec.dead then return end
        sound("Interface_Confirm_Meta", s.at, 1, .7)
        fx.burst(off(s.at, s.yaw, 60, 0, 40), {preset = "zap", count = 7}) fx.flash(off(s.at, s.yaw, 100), {color = {.3, .7, 1}, power = 1.2})
        for _, q in ipairs(danger.players()) do
          if danger.inside(s, where_is(q)) then M.paused[#M.paused+1] = {p = q, left = 1} sign(off(where_is(q), 0, 0, 0, 130), 1, 95) sound("Interface_Fail_Meta", where_is(q)) end
        end
        for _, e in ipairs(zombies.near(s.at, 950)) do
          if e.z:GetAddress() ~= rec.address and not e.z.IsMiniBoss and not (e.rec and e.rec.boss) and danger.inside(s, e.z:K2_GetActorLocation(), 20) then
            e.z.CustomTimeDilation = .02
            M.halted[#M.halted+1] = {z = e.z, left = 2.2} sign(off(where_is(e.z), 0, 0, 0, 120), 2.2, 60)
          end
        end
      end})
    d.t = 0
    d.act = function(_, e, _, _, dt)
      steer(rec, lane.yaw, 200 * dt)
      if e.t < 1.7 then return end
      let_go(rec) stroll(rec) e.cool = 4.5 + rnd() * 2
      return true
    end
  end,
  bitten = function(rec)                                 -- the footrest kicks out
    local p, dist = danger.nearest(rec.pos())
    if p and dist < 230 then danger.hurt(p, 0, {push = 620, from = rec.pos()}) crumbs(off(rec.pos(), facing(rec), 60), 5) end
  end,
  guts = function(at, _, _, k) stuffing(at, 26 * k) crumbs(at, 14 * k) end,
  on_death = function(at) bus.after(.28, function() stuffing(at, 16) crumbs(at, 14) end) sound("Mug_Meta", at) end,
}, MASH, {.30, .22, .10}))                                 -- and the bones of whoever sat there before

---------------------------------------------------------------- Baby Boomer
local STINK = {{.26, .36, .08}, {.38, .46, .12}, {.18, .25, .06}}
freak("freaks_baby", {title = "Baby Boomer", base = "Fast", health = .9, damage = 1, money = 1.5, chance = .15, min_level = 2, walk = 135,
  think = function(rec, d, p, dist)
    if d.cool > 0 or dist < 260 or dist > 800 or not danger.turn(rec.pos(), 2) then return end
    pace(rec, 0) show(rec, "bomb")
    local thrown = false
    d.t = 0
    d.act = function(_, e, foe)
      if not thrown and e.t > .82 then
        thrown = true
        local at = off(rec.pos(), facing(rec), 40, 0, 70)
        sound("GrenadeThrow_Meta", at)
        danger.lob({from = at, to = soon(foe, .35), secs = 1.15, height = 300, model = pack.art("freaks_diaper"), size = 1.2, spin = 420, radius = 125, damage = rec.bite * .8, by = rec, color_warn = {.45, .75, .05},
          on_land = function(q)
            sound("ZombieSpit_Impact_Meta", q)
            fx.burst(q, {shape = {"drop", "puff"}, colors = STINK, count = 12, size = {16, 40}, speed = {140, 340}, gravity = 900, life = {.4, .7}})
            danger.zone({at = q, radius = 150, secs = 3.6, damage = rec.bite * 1.3, color = {.30, .38, .06}, by = rec})
            fx.burst(q, {shape = art("stink"), colors = STINK, count = 12, every = .26, size = {50, 90}, speed = {10, 50}, up = 2, gravity = -90, radius = 80, life = {.8, 1.2}, grow = .5, soft = true, alpha = .55, spin = {-40, 40}, rank = .8})
          end})
      end
      if e.t < 1.5 then return end
      stroll(rec) e.cool = 4.6 + rnd() * 2.4
      return true
    end
  end,
  guts = function(at, _, _, k, cold)
    fx.burst(at, {preset = "stars", count = 10 * k}) throw(at, pack.art("freaks_diaper"), 2, 1)
    if not cold then fx.burst(at, {shape = "confetti", colors = {{.8, .2, .2}, {.2, .5, .8}, {.8, .7, .2}, {.3, .7, .3}}, count = 18 * k, size = {10, 20}, speed = {200, 420}, up = 1.6, gravity = 420, drag = 2, life = {.8, 1.5}}) end
  end,
  on_death = function(at, yaw, rec)                      -- lets the air out, flies away and pops
    sound("ZombieLunge_meta", at, 1, 1.6)
    bus.after(1.52, function()
      if rec.gone then return end
      local up = creatures.part(rec.creature, "p_kid") or creatures.part(rec.creature, "p_body") or off(at, yaw, 0, 0, 200)
      up = {X = up.X, Y = up.Y, Z = max(up.Z, at.Z + 160)}
      fx.burst(up, {preset = "stars", count = 10}) fx.burst(up, {preset = "slime", count = 10}) sound("GrenadeBounceMeta", up, 1, 1.5)
      fx.burst(up, {shape = "confetti", colors = {{.8, .2, .2}, {.2, .5, .8}, {.8, .7, .2}, {.3, .7, .3}}, count = 16, size = {10, 20}, speed = {160, 320}, up = 1, gravity = 360, drag = 2, life = {.9, 1.6}})
    end)
  end,
})

---------------------------------------------------------------- The Daily Dead
local function pages(at, n) fx.burst(at, {shape = art("page"), color = {.80, .77, .68}, count = n, size = {26, 44}, speed = {160, 380}, up = 1.8, gravity = 260, drag = 2.6, life = {1.1, 1.9}, sway = 90, spin = {-120, 120}}) end
local ROUND = 560                                        -- how far from the player he likes to ride
local function course(d, dist) d.goal = toward(d.at, d.foe) + d.side * (90 - max(-1, min(1, (dist - ROUND) / 260)) * 75) end  -- around the player, not at him
freak("freaks_paperboy", {title = "The Daily Dead", base = "Fast", health = 1.1, damage = 1, money = 1.5, chance = .10, min_level = 3, walk = 300,
  on_spawn = function(_, d) d.side = -1 d.wait = 0 end,  -- he throws with his right hand, so the player should be on his right
  think = function(rec, d, p, dist, dt)
    if d.bold then                                       -- the player came too close: bite like anybody else
      d.bold = d.bold - dt
      if d.bold <= 0 or dist > 330 then d.bold = nil else d.goal = nil let_go(rec) stroll(rec) return end
    elseif dist < 190 then d.bold = 1.6 return end
    pace(rec, rec.walk, true)
    course(d, dist)
    d.stuck = speed_of(rec) < 110 and (d.stuck or 0) + dt or 0
    if d.stuck > .35 then d.stuck = -.6 d.side = -d.side end
    if d.cool > 0 or dist < 260 or dist > 800 or not danger.turn(rec.pos(), 1.4) then return end
    show(rec, "throw")
    d.t = 0
    local thrown = false
    d.act = function(_, e, foe2, far, dt2)
      if e.looked then course(e, far) end
      steer(rec, e.goal, 230 * dt2)
      if not thrown and e.t > .42 then
        thrown = true
        local hand = off(rec.pos(), facing(rec), 20, 25, 70)
        sound("GrenadeThrow_Meta", hand, .8, 1.3)
        danger.lob({from = hand, to = soon(foe2, .45), secs = .85, height = 190, model = pack.art("freaks_paper"), size = 1.35, spin = 900, radius = 92, damage = rec.bite * 1.2, push = 260, by = rec,
          on_land = function(q) pages(q, 4) fx.burst(q, {preset = "dust", count = 4}) sound("BaseballBat_Hit_Meta", q, .6, 1.3) end})
      end
      if e.t < .8 then return end
      e.cool = 1.7 + rnd() * 1.3
      return true
    end
  end,
  glide = function(rec, d, dt) if d.goal then steer(rec, d.goal, 230 * dt) end end,
  guts = function(at, _, _, k) pages(at, 12 * k) throw(at, pack.art("freaks_paper"), 4, k) throw(at, pack.art("freaks_wheel"), 2, 1, {size = .9, life = {1.8, 2.6}, bounce = .6}) end,
  on_death = function(at) pages(at, 9) throw(at, pack.art("freaks_paper"), 3, 1) sound("Money_Small_Meta", at, .8, 1.5) end,
})

---------------------------------------------------------------- Dust in Peace
local GREEN = {{.22, .48, .16}, {.32, .60, .24}, {.16, .38, .12}}
local function bills(at, n, o)
  local t = {shape = "bill", colors = GREEN, count = n, size = {26, 40}, speed = {180, 420}, up = 2, gravity = 260, drag = 2.2, life = {1.1, 1.9}, sway = 80, spin = {-160, 160}}
  for a, b in pairs(o or {}) do t[a] = b end
  fx.burst(at, t)
end
local function swell(rec, k)                             -- the bag with its face and arms grows around its neck
  local h = rec.creature
  local d = rec.data
  if d.nudged == h.nudge then return end                 -- the library has not moved it since
  d.nudged = h.nudge
  if not d.bag then
    d.bag = {}
    for i, q in ipairs(h.d.parts) do for _, n in ipairs({"p_bag", "p_mouth", "p_arm"}) do if q.name:sub(1, #n) == n then d.bag[#d.bag+1] = i if n == "p_bag" then d.neck = i end end end end
  end
  if not d.neck then return end
  local s, b = h.now, (d.neck - 1) * 10
  h.pure, h.last = nil, nil                              -- the library has to write every part again next time
  for _, i in ipairs(d.bag) do
    local c, o = h.parts[i], (i - 1) * 10
    if c:IsValid() then
      c.RelativeLocation = {X = s[b+1] + (s[o+1] - s[b+1]) * k, Y = s[b+2] + (s[o+2] - s[b+2]) * k, Z = s[b+3] + (s[o+3] - s[b+3]) * k}
      c:SetRelativeScale3D({X = s[o+8] * k, Y = s[o+9] * k, Z = s[o+10] * k})
    end
  end
end
freak("freaks_vacuum", made_of({title = "Dust in Peace", base = "Basic", health = 1.5, damage = 1, money = 1, chance = .05, min_level = 3, walk = 105,
  think = function(rec, d, p, dist)
    if d.cool > 0 or dist < 170 or dist > 560 or not danger.turn(rec.pos(), 3) then return end
    local cone = {at = rec.pos(), yaw = toward(rec.pos(), where_is(p)), radius = 640, degrees = 46}
    pace(rec, 0) show(rec, "suck") sound("MinigunSpindown_Meta", cone.at, .7, 1.4)
    d.warn = danger.warn(cone, .8, {color = {.55, .25, 1}, aim = function(s, h) if h.t < .5 and not rec.gone then local q = danger.nearest(s.at) if q then s.yaw = toward(s.at, where_is(q)) end end end})
    local bill, dust, most = 0, 0, 350 + 90 * rec.level
    d.t = 0
    d.act = function(_, e, _, _, dt)
      steer(rec, cone.yaw, 300 * dt)
      if e.t < .8 then return end
      if not e.pulling then e.pulling = true d.warn = danger.warn(cone, 2.2, {color = {.35, .16, .75}}) end
      local here = e.at                                  -- it is rooted to the spot
      local mouth = off(here, cone.yaw, 45, 0, -25)
      local want = toward(mouth, e.foe)                  -- turns after you, but slowly: run around it
      local turn = (want - cone.yaw + 540) % 360 - 180
      cone.yaw = cone.yaw + max(-38 * dt, min(38 * dt, turn))
      if e.t > dust then
        dust = e.t + .045
        local a, reach = cone.yaw + rnd(-20, 20), rnd(240, 560)
        fx.burst(off(mouth, a, reach, 0, rnd(0, 60)), {shape = {"puff", "leaf", "paper", "puff2"}, colors = {{.72, .68, .78}, {.52, .48, .58}, {.85, .82, .88}}, count = 1, size = {24, 52}, dir = {X = -cos(rad(a)), Y = -sin(rad(a)), Z = -.06}, spread = .04, speed = reach * 2.2, drag = 0, gravity = 0, life = .45, spin = {-400, 400}, rank = .75})
      end
      cone.at.X, cone.at.Y, cone.at.Z = here.X, here.Y, here.Z
      for _, q in ipairs(danger.players()) do
        local l = where_is(q)
        if danger.inside(cone, l, 0) and apart(l, mouth) > 70 then
          local b, k = toward(l, mouth), 190 * dt
          for _, lift in ipairs({0, 16}) do              -- second try: up a curb; the game puts the feet back on the ground
            q:K2_SetActorLocation({X = l.X + cos(rad(b)) * k, Y = l.Y + sin(rad(b)) * k, Z = l.Z + lift}, true, {}, false)
            if apart(where_is(q), l) > k * .5 then break end
          end
          if e.t > bill and q:GetAddress() == UEHelpers.GetPlayer():GetAddress() then
            bill = e.t + .32                             -- few big bites: the wallet is saved to disk each time
            local n = min(money.get(), 10 + 6 * rec.level, most - (e.loot or 0))
            if n > 0 and money.spend(n) then
              e.loot = (e.loot or 0) + n
              fx.burst(off(l, 0, 0, 0, 20), {shape = "bill", colors = GREEN, count = 3, every = .08, size = 40, dir = {X = cos(rad(b)), Y = sin(rad(b)), Z = .15}, spread = .15, speed = max(apart(l, mouth) * 2.2, 200), drag = 0, gravity = 60, life = .45, spin = {-300, 300}, exact = true})
              sound("Money_Small_Meta", l, .5, 1.3)
            end
          end
        end
      end
      if e.t < 3 then return end
      calm_down(rec) let_go(rec) stroll(rec) e.pulling = nil e.cool = 4 + rnd() * 2
      return true
    end
  end,
  always = function(rec, d)
    if d.loot then
      local want = 1 + min(.42, .12 + d.loot / 700)
      d.fat = (d.fat or 1) + (want - (d.fat or 1)) * .06
      swell(rec, d.fat)
    end
  end,
  guts = function(at, _, _, k) bills(at, 14 * k) fx.burst(at, {shape = "ghost", color = {.75, .80, .95}, count = 1, size = 90, speed = 60, up = 9, gravity = -160, life = 1.6, soft = true, alpha = .8, sway = 60, spin = 0, exact = true}) fx.burst(at, {preset = "dust", count = 12}) end,
  on_death = function(at) bus.after(.65, function() bills(off(at, 0, 0, 0, 50), 16) fx.burst(off(at, 0, 0, 0, 50), {preset = "dust", count = 12}) sound("GrenadeBounceMeta", at, 1, .7) end) end,
  payout = function(at, rec, style)
    local n = rec.data.loot
    rec.data.loot = nil
    if not n or n <= 0 then return end
    bus.after((style == "explode" or style == "volley") and .05 or .65, function() money.add(n * 2) sound("Money_Large_Meta", at) end)
    M.paid = (M.paid or 0) + n * 2
  end,
  on_gone = function(rec, d) if d.loot and not rec.dead then money.add(d.loot) d.loot = nil end end,  -- it got away: at least you keep your own
}, DUST, {.13, .12, .11}, "wheel", "paper"))

---------------------------------------------------------------- Chain Letter
local function letters(at, n, o)
  local t = {shape = art("letter"), colors = {{.80, .76, .66}, {.72, .66, .56}, {.70, .42, .38}}, count = n, size = {26, 42}, speed = {200, 440}, up = 2.4, gravity = 420, drag = 2, life = {1, 1.8}, sway = 70, spin = {-200, 200}}
  for a, b in pairs(o or {}) do t[a] = b end
  fx.burst(at, t)
end
local function unmask(rec, d)
  if not d.hidden then return end
  d.hidden, d.cool = nil, .5
  stroll(rec) sound("Interface_Next_Meta", rec.pos(), 1, 1.4)
  show(rec, "attack") letters(off(rec.pos(), 0, 0, 0, 60), 4) fx.burst(low(rec.pos(), 10), {preset = "dust", count = 6})
end
freak("freaks_mailbox", made_of({title = "Chain Letter", base = "Basic", health = 1.3, damage = 1.1, money = 1.5, chance = .07, min_level = 1, walk = 120,
  on_spawn = function(rec, d) if rec.def.hide ~= false and (rec.def.hide or rnd() < .4) then d.hidden = true pace(rec, 0) end end,
  on_hit = function(rec) unmask(rec, rec.data) end,
  think = function(rec, d, p, dist)
    if d.hidden then if dist < 430 or rec.age > 12 then unmask(rec, d) end return end
    if d.cool > 0 or dist < 240 or dist > 640 or not danger.turn(rec.pos(), 2.2) then return end
    local spot = {at = where_is(p), radius = 135}
    pace(rec, 0) show(rec, "aim") sound("CoinPickup_Meta", rec.pos(), 1, .8)
    fx.burst(off(rec.pos(), 0, 0, 0, 120), {preset = "stars", count = 3, speed = {60, 140}})
    d.warn = danger.warn(spot, 1.42, {damage = rec.bite * 1.8, push = 480, by = rec, aim = function(s, h)
      if h.t < .5 and not rec.gone then local q = danger.nearest(s.at) if q then local l = where_is(q) s.at.X, s.at.Y, s.at.Z = l.X, l.Y, l.Z end end
    end})
    d.t = 0
    d.act = function(_, e, _, _, dt)
      steer(rec, toward(e.at, spot.at), 500 * dt)
      if e.t < .7 then return end
      show(rec, "leap") sound("ZombieLunge_meta", rec.pos(), 1, 1.2) fx.burst(low(rec.pos(), 10), {preset = "dust", count = 7})
      e.t = 0
      e.act = function(_, g)
        local left, me = .72 - g.t, rec.pos()
        local far = apart(me, spot.at)
        if left > .02 and far > 14 then steer(rec, toward(me, spot.at)) pace(rec, max(1, min(1500, far / left)), true) else pace(rec, 0) end
        if g.t < .74 then return end
        pace(rec, 0) show(rec, "stuck") sound("BaseballBat_Hit_Meta", me, 1, .7)
        fx.burst(low(me, 10), {preset = "dust", count = 10}) letters(off(me, 0, 0, 0, 40), 4)
        fx.burst(low(me, 10), {mesh = {"Dirt1", "Dirt2", "Dirt3"}, count = 5, size = {.3, .6}, speed = {180, 360}, up = 2.4, gravity = 1100, life = {.7, 1.1}, floor = low(me, 0).Z, bounce = .2})
        g.t = 0
        g.act = function(_, k)
          if k.t < 1.7 then return end
          let_go(rec) stroll(rec) k.cool = 2.8 + rnd() * 1.8
          return true
        end
      end
    end
  end,
  guts = function(at, _, _, k) letters(at, 20 * k) fx.burst(at, {mesh = {"Barrel1", "Barrel2"}, count = 2, size = {.35, .5}, speed = {200, 400}, up = 2, gravity = 1000, life = {1.2, 1.8}, floor = low(at).Z, bounce = .3}) end,
  on_death = function(at) letters(off(at, 0, 0, 0, 50), 16) sound("Interface_Fail_Meta", at) end,
}, INK, {.02, .03, .10}, "paper"))

---------------------------------------------------------------- the pause button, and sizes the art tool cannot know
bus.on("tick", function(dt)
  seen.age = seen.age + dt
  hush(dt)
  for i = #M.paused, 1, -1 do
    local e = M.paused[i]
    e.left = e.left - dt
    if e.left <= 0 or not e.p:IsValid() or e.p.IsDead then table.remove(M.paused, i) elseif dt > 0 then danger.slow(e.p, .45, dt) end
  end
  for i = #M.halted, 1, -1 do
    local e = M.halted[i]
    e.left = e.left - dt
    if not e.z:IsValid() then table.remove(M.halted, i)
    elseif e.left <= 0 or e.z.ZombieState ~= 2 then e.z.CustomTimeDilation = 1 table.remove(M.halted, i) end
  end
end)
bus.on("level", function() M.paused, M.halted, heard, playing, seen = {}, {}, {}, {}, {age = 9, host = false} end)
for name, tall in pairs({freaks_mower = 130, freaks_grill = 140, freaks_couch = 165, freaks_baby = 165, freaks_mailbox = 135}) do zcore.assets.creature(pack.art(name)).height = tall end
-- the first throw should not stutter
bus.on("mission", function()
  listen()
  for _, m in ipairs({"freaks_sausage", "freaks_paper", "freaks_diaper", "freaks_shard", "freaks_shard2", "freaks_wheel"}) do fx.warm({solid = pack.art(m)}, 4) end
end)
