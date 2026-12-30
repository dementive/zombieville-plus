-- zcore.bosses: big fights. One boss at a time, every 4 to 6 minutes of a mission, with an entrance, a health bar, phases,
-- attacks that are announced on the ground, a big death and a shower of real money.
--
--   bosses.define("mypack_king", {
--     name = "KING KONK", line = "He knocks. You open.",      the banner; bye = "line when it is beaten"
--     creature = pack.art("king"),       a body from tools/creaturekit.py, 2.5 to 4 units tall. Useful animations: spawn (the
--                                        entrance, up to 3 s), idle, walk, roar (phase change), stun (loops), jump, death (up to 4 s)
--     size = {110, 260},                 radius and height of what bullets hit
--     maps = {"carnevil"},               leave out = everywhere ("old" = the game's own map)      min_level = 2,  chance = 1 (weight)
--     health = 1,                        1 = about 45 to 60 seconds of fighting       speed = 1 (300 units a second; the player runs 600)
--     attacks = {{name = "slam", min = 0, max = 400 (distance to the player), weight = 2, cool = 6 (seconds before it comes again),
--                 phase = 1 (from this phase on), last = nil (up to this phase), run = function(f) ... return seconds end}, ...},
--     phases = {.66, .33},               shares of health where the next phase starts; it gets faster each time
--     rest = {.9, 1.7},                  seconds of walking between two attacks
--     arrive = function(f) end,          extra things during the entrance      on_phase = function(f, n) end
--     on_die = function(f) end,          things during the death               cash = 3000,
--     banner_at = 3.7, money_at = 2.4 })  seconds into the death
--
-- run(f) plans the attack on a timeline and returns how long it lasts:
--   f.play("slam")  f.loop("roll")  f.unloop()             animations
--   f.at(.8, fn)    f.during(.2, .9, fn(k, dt))            k runs 0..1. Times count from the start of the attack; f.t = now
--   f.turn(180)                                            turn towards the player (degrees a second); f.turn(360, yaw) to a direction
--   f.aim(lead)     -> yaw towards the player (lead = seconds to look ahead)      f.target_pos(lead)     f.dist()    f.yaw
--   f.ahead(dist, side, up) -> a place in front of it (side: + = its right hand, the side with negative Y in Blender)
--             f.part("hand") -> where that part is      f.pos() (on the ground)
--   f.warn(shape, secs, {damage = 3, push = 700, done = fn}) (a lane stops at walls unless the shape has through = true), f.lob{...}, f.bolt{...}, f.zone{...}, f.strike(shape, {...})
--        as in zcore.danger, but `damage` is a multiple of a brute's bite (3 = about 40 of the player's 250 health)
--   f.prop{...}   as danger.prop: something that stands there for a while      f.sound("Grenade/GrenadeThrow_Meta", volume, pitch)
--   f.dash{from = 1, yaw = (number or function; without it: where it looks when it starts), speed = 900, dist = 1100, width = 200, damage = 3, push = 900, wall = fn, done = fn}   runs people over;
--        the attack ends when the dash does (+ after = .5 s). wall(f) is called when it hits one, e.g. f.stun(3)
--   f.leap{from = .5, to = place, secs = .8, height = 500}     f.stun(3)   helpless and taking half more damage
--   f.helpers(4, {type = "mypack_minion", radius = 250, hurry = .4})  at most 4 at a time, they vanish with their boss; hurry: 1 = sprinting        f.boom(at, size)   dust and shaking
--   f.phase (1, 2, 3)   f.last (true in the final phase)   f.haste (speed factor, already in all times above)   f.data (yours)
-- bosses.summon(id [, where, {level=}]) -> f, or nil when one is already here     bosses.current   bosses.stop() (goes away)
-- bosses.on = false switches the visits off; bosses.every = {240, 360} seconds.
-- Events: boss_start(id, f)  boss_dead(id, f)  boss_gone(id, f) (player died or stop())     Record: bosses.record(id) -> {kills=, best=}
-- zombies.kill() on a boss only takes 5% of its health, so traps and trains cannot end a fight.
local M = {defs = {}, current = nil, on = true, every = {240, 360}, PARTY = 4} -- PARTY = helpers at the same time
local B, Z, C, D, A = require("zcore.bus"), require("zcore.zombies"), require("zcore.creatures"), require("zcore.danger"), require("zcore.assets")
local U, fx, cam, money = require("zcore.ui"), require("zcore.fx"), require("zcore.camera"), require("zcore.money")
local UEHelpers = require("UEHelpers")
local rad, deg, sin, cos, atan, sqrt, max, min, abs, floor, rnd = math.rad, math.deg, math.sin, math.cos, math.atan, math.sqrt, math.max, math.min, math.abs, math.floor, math.random
local POOL = 300 -- the game's zombie gets this much more health than it needs; the real count is f.hp
local function saved() return require("zcore.save").get("bosses", {kills = {}, best = {}}) end
local function low_banner(a, b, color) local g = U.banner(a, b, {color = color, seconds = 3}) if g then g.move(nil, 290) end end -- below the player: the boss comes from the top of the screen
local function smooth(k) return k * k * (3 - 2 * k) end
local function wrap(a) return (a + 540) % 360 - 180 end

function M.record(id) local s = saved() return {kills = s.kills[id] or 0, best = s.best[id]} end

---------------------------------------------------------------- one fight
local function new_fight(d, level)
  local f = {def = d, id = d.id, level = level, phase = 1, haste = 1, t = 0, tl = {}, state = "arrive", len = 9, yaw = 0, data = {}, mates = {}, cool = {}, began = B.now, h = {owner = d.id}}
  local r, tall = d.size[1], d.size[2]
  local half = max(r, tall / 2)
  f.radius, f.half = r, half

  function f.ok() return f.z and f.z:IsValid() and f.rec and not f.rec.gone end
  function f.pos() if f.ok() then local q = f.z:K2_GetActorLocation() f.x, f.y, f.floor = q.X, q.Y, q.Z - half - (f.up or 0) end return {X = f.x, Y = f.y, Z = f.floor + 55} end
  function f.place(x, y, up) f.up = up or 0 f.x, f.y = x, y if f.ok() then f.z:K2_SetActorLocation({X = x, Y = y, Z = f.floor + half + f.up}, false, {}, true) end end
  function f.ahead(d1, side, up)
    local p, a = f.pos(), rad(f.yaw)
    return {X = p.X + cos(a) * d1 - sin(a) * (side or 0), Y = p.Y + sin(a) * d1 + cos(a) * (side or 0), Z = f.floor + (up or 55)}
  end
  function f.part(name) return f.rec and f.rec.creature and C.part(f.rec.creature, name) or f.ahead(60, 0, tall * .6) end

  -- where the player is. With several players it goes for the nearest one.
  function f.player() local p = D.nearest(f.pos()) if p then f.target = p end return p end
  function f.target_pos(lead)
    local p = f.player()
    if not p then return f.ahead(400) end
    local l, v = p:K2_GetActorLocation(), p:GetVelocity()
    return {X = l.X + v.X * (lead or 0), Y = l.Y + v.Y * (lead or 0), Z = l.Z}
  end
  function f.dist() local a, b = f.pos(), f.target_pos() return sqrt((a.X - b.X) ^ 2 + (a.Y - b.Y) ^ 2) end
  function f.aim(lead) local a, b = f.pos(), f.target_pos(lead) return deg(atan(b.Y - a.Y, b.X - a.X)) end
  function f.turn(rate, yaw)
    local w = wrap((yaw or f.aim()) - f.yaw)
    local s = (rate or 180) * f.dt * f.haste
    f.yaw = f.yaw + max(-s, min(s, w))
    if f.ok() then f.z:K2_SetActorRotation({Pitch = 0, Yaw = f.yaw, Roll = 0}, false) end
  end

  -- timeline
  function f.at(t, fn) f.tl[#f.tl+1] = {a = t, fn = fn} end
  function f.during(t0, t1, fn) f.tl[#f.tl+1] = {a = t0, b = max(t1, t0 + .01), fn = fn} end
  function f.run_timeline(dt)
    f.t = f.t + dt * f.haste
    local tl, i = f.tl, 1
    while i <= #tl do
      local e = tl[i]
      if f.t >= e.a then
        if e.b then B.guard(f.h, "during", e.fn, min(1, (f.t - e.a) / (e.b - e.a)), dt * f.haste) else B.guard(f.h, "at", e.fn) end
        if f.tl ~= tl then return end -- that step started something new
        if not e.b or f.t >= e.b then table.remove(tl, i) i = i - 1 end
      end
      i = i + 1
    end
  end

  -- body
  function f.play(n) return f.rec and f.rec.creature and C.play(f.rec.creature, n) end
  function f.loop(n) return f.play(n) end
  function f.unloop() if f.rec and f.rec.creature then C.stop(f.rec.creature) end end
  function f.has(n) return f.rec and f.rec.creature and f.rec.creature.d.anims[n] end
  function f.stand() -- stop the game's own walking; from here we move it
    if not f.ok() then return end
    f.yaw = f.z:K2_GetActorRotation().Yaw
    local m = f.z.CharacterMovement
    m:StopMovementImmediately() m:SetMovementMode(0, 0)
    f.pos()
    f.floor = D.ground({X = f.x, Y = f.y, Z = f.floor + 60}) or f.floor
    f.place(f.x, f.y, 0)
  end
  function f.go() -- let the game walk it again
    if not f.ok() then return end
    if (f.up or 0) ~= 0 then f.place(f.x, f.y, 0) end
    if f.rec.creature then f.rec.creature.drop = 0 end
    f.z.CharacterMovement:SetMovementMode(1, 0)
  end
  function f.start(state, len) f.state, f.t, f.tl, f.len, f.shield, f.weak = state, 0, {}, len, false, false end
  function f.chase(rest)
    f.unloop() f.go()
    f.start("chase", 1e9)
    local a, b = d.rest[1], d.rest[2]
    f.next_at = B.now + (rest or a + rnd() * (b - a)) / f.haste
    f.slow_since = nil
  end

  -- attacks, with this boss as the one who did it
  function f.power(k) return k and k * .85 * f.bite end
  local function mine(o) local q = {} for k, v in pairs(o or {}) do q[k] = v end q.by, q.owner, q.damage = f.rec, f, f.power(q.damage) return q end
  function f.warn(s, secs, o)
    if s.length and not s.through then s.length = max(160, min(s.length, D.wall({X = s.at.X, Y = s.at.Y, Z = f.floor + 60}, s.yaw, s.length) + 20)) end -- a lane ends where the wall is
    return D.warn(s, secs / f.haste, mine(o))
  end
  function f.strike(s, o) return D.strike(s, mine(o)) end
  function f.lob(o) o = mine(o) o.secs = (o.secs or 1.1) / f.haste return D.lob(o) end
  function f.bolt(o) return D.bolt(mine(o)) end
  function f.zone(o) return D.zone(mine(o)) end
  function f.prop(o) return D.prop(mine(o)) end
  function f.sound(n, volume, pitch, at) return require("zcore.gear").sound(n, at or f.pos(), volume or 1, pitch or 1) end
  function f.boom(at, size)
    size = size or 1
    local z = (D.ground(at) or at.Z - 40) + 8
    fx.burst({X = at.X, Y = at.Y, Z = z}, {preset = "shock", size = 60 * size})
    fx.burst({X = at.X, Y = at.Y, Z = z + 10}, {preset = "dust", count = floor(6 + 6 * size), radius = 60 * size, speed = {120, 300 * size}})
    cam.shake(.5 * size, .35)
  end

  -- moving by our own hand: with a sweep, so walls stop it. It rides 40 units up so that kerbs do not.
  function f.slide(dx, dy)
    local q = f.z:K2_GetActorLocation()
    f.z:K2_SetActorLocation({X = q.X + dx, Y = q.Y + dy, Z = q.Z}, true, {}, false)
    local n = f.z:K2_GetActorLocation()
    f.x, f.y = n.X, n.Y
    return sqrt((n.X - q.X) ^ 2 + (n.Y - q.Y) ^ 2) < .35 * sqrt(dx * dx + dy * dy)
  end
  function f.ride(on) f.up = on and 40 or 0 if f.rec.creature then f.rec.creature.drop = f.up end f.place(f.x, f.y, f.up) end
  function f.dash(o)
    local gone, hit, stuck, checked, over = 0, {}, 0, 0, false
    local yaw = o.yaw or f.yaw
    local t0, long = o.from or f.t, (o.dist or 1000) / (o.speed or 900)
    f.len = max(t0 + long + (o.after or .5), 0)
    f.at(t0, function() yaw = type(o.yaw) == "function" and o.yaw() or o.yaw or f.yaw f.ride(true) end)
    local function finish(wall)
      if over then return end
      over = true f.ride(false)
      f.len = f.t + (o.after or .5)
      if wall and o.wall then o.wall(f) end
      if o.done then o.done(f, wall) end
    end
    f.during(t0, t0 + long, function(k, dt)
      if over then return end
      if o.steer then local w = wrap(f.aim() - yaw) yaw = yaw + max(-o.steer * dt, min(o.steer * dt, w)) if not o.sideways and not o.spin then f.yaw = yaw f.turn(0) end end
      local s = (o.speed or 900) * dt
      gone = gone + s
      local blocked = f.slide(cos(rad(yaw)) * s, sin(rad(yaw)) * s)
      stuck = blocked and stuck + 1 or 0
      if f.t - checked > .08 then
        checked = f.t
        local g = D.ground({X = f.x, Y = f.y, Z = f.floor + 60})
        if g and abs(g - f.floor) < 60 then f.floor = g f.place(f.x, f.y, 40) end
        if o.trail ~= false then fx.burst({X = f.x, Y = f.y, Z = f.floor + 20}, {preset = o.trail or "dust", count = 2, radius = r * .6}) end
        for _, e in ipairs(Z.near(f.pos(), r + 30)) do if not (e.rec and e.rec.def.on_kill) then Z.kill(e.z, "explode", {X = cos(rad(yaw)) * 500, Y = sin(rad(yaw)) * 500, Z = 350}) end end
      end
      for _, p in ipairs(D.players()) do
        local l, a = p:K2_GetActorLocation(), p:GetAddress()
        if not hit[a] and (l.X - f.x) ^ 2 + (l.Y - f.y) ^ 2 < ((o.width or r * 2) / 2 + 12) ^ 2 then
          hit[a] = true
          D.hurt(p, f.power(o.damage or 3), {by = f.rec, push = o.push or 900, from = {X = f.x - cos(rad(yaw)) * 60, Y = f.y - sin(rad(yaw)) * 60}})
          if o.on_hit then o.on_hit(f, p) end
        end
      end
      if stuck >= 2 then finish(true) elseif k >= 1 then finish(false) end
    end)
  end
  -- a free place near p: away from walls by its own size
  function f.fit(p)
    local q = {X = p.X, Y = p.Y, Z = p.Z}
    for i = 0, 7 do
      local free = D.wall(q, i * 45, r + 30)
      if free < r + 30 then local a = rad(i * 45) q.X, q.Y = q.X - cos(a) * (r + 30 - free), q.Y - sin(a) * (r + 30 - free) end
    end
    return q
  end
  function f.leap(o)
    local t0, secs, to, a = o.from or f.t, o.secs or .8, nil, nil
    f.during(t0, t0 + secs, function(k)
      if not a then a = {X = f.x, Y = f.y} to = f.fit(type(o.to) == "function" and o.to() or o.to) f.goal = D.ground(to) or f.floor f.base = f.floor end
      local e = o.even and k or smooth(k)
      f.floor = f.base + (f.goal - f.base) * k
      f.place(a.X + (to.X - a.X) * e, a.Y + (to.Y - a.Y) * e, (o.height or 450) * 4 * k * (1 - k))
      if k >= 1 then f.place(to.X, to.Y, 0) if o.done then o.done(f) end end
    end)
  end
  function f.stun(secs)
    D.clear(f)
    f.stand()
    f.start("stun", secs)
    f.weak = true
    if not f.loop("stun") then f.loop("idle") end
    U.pop(f.ahead(0, 0, tall), "DIZZY!", {size = 40, color = U.GOLD, seconds = 1.2})
    local i = 0
    f.during(0, secs, function() if f.t > i * .22 then i = i + 1 local a = i * 1.1 fx.burst(f.ahead(cos(a) * r * .8, sin(a) * r * .8, tall + 10), {preset = "stars", count = 1, speed = 40, gravity = 0, life = .7}) end end)
  end
  function f.helpers(n, o)
    o = o or {}
    if f.over or f.state == "dying" then return 0 end -- something thrown before he fell may still land
    local alive = 0
    for _, m in ipairs(f.mates) do if not m.dead and not m.gone then alive = alive + 1 end end
    local a0, made = rnd() * 6.28, 0
    for i = 1, min(n, M.PARTY - alive) do
      local a = a0 + i * 6.283 / n
      local p = o.where and o.where(i) or {X = f.x + cos(a) * (o.radius or r + 110), Y = f.y + sin(a) * (o.radius or r + 110), Z = f.floor + 55}
      local g = D.ground(p)
      if g then p.Z = g + 55 local m = Z.spawn(o.type or "bosses_minion", p, {level = max(1, floor(f.level * .7)), hurry = o.hurry or .4}) if m then f.mates[#f.mates+1] = m made = made + 1 end end
    end
    return made
  end
  return setmetatable(f, {__index = d.methods})
end

---------------------------------------------------------------- health
local function show_bar(f)
  local n = f.last and f.def.name .. "  (FURIOUS)" or f.def.name
  local k = max(0, f.hp / f.max)
  if f.shown ~= k or f.bar_name ~= n then f.shown, f.bar_name = k, n U.boss(n, k) end
end
local function hit(f, lost)
  if not f.max or f.state == "dying" then return end
  if f.state == "arrive" or f.shield or f.next_phase and f.state ~= "stun" then     -- a dizzy boss takes everything: that is the prize
    if B.now - (f.no_at or -9) > .8 then f.no_at = B.now U.pop(f.ahead(0, 0, f.def.size[2] * .8), "BLOCKED", {size = 24, color = U.GREY}) end
    return
  end
  -- A fight is a fight, whatever gun the player brings: beyond a certain damage per second only a part counts.
  local now, cap = B.now, f.max / (f.weak and 18 or 42)
  f.budget = min(f.max * .06, (f.budget or f.max * .06) + (now - (f.budget_at or now)) * cap)
  f.budget_at = now
  lost = lost * (f.weak and 1.5 or 1)
  local full = min(lost, f.budget)
  f.budget = f.budget - full
  local was = f.hp
  f.hp = f.hp - full - (lost - full) * .2
  local stop = f.def.phases[f.phase]
  if stop and f.state ~= "stun" and f.hp <= f.max * stop then
    if was > f.max * stop then f.hp = f.max * stop end       -- only held at the mark when this hit crosses it: the bar never goes back up
    f.next_phase = true
  end
end

---------------------------------------------------------------- the course of a fight
local function thin_out(f, on) -- fewer ordinary zombies while a boss is here (at most 5), never none
  local g = UEHelpers.GetGameModeBase()
  if not g:IsValid() then return end
  if not on then
    if f.spawning_off then if B.in_mission then g.SpawningEnabled = true end f.spawning_off = nil end   -- never back on in town
    if f.range then g.ZombieDespawnRange = f.range f.range = nil end
    return
  end
  if not f.range then f.range = g.ZombieDespawnRange g.ZombieDespawnRange = max(f.range, 2600) end
  local n = 0
  for _, k in ipairs({"BasicZombies", "FastZombies", "SlowZombies", "SpitterZombies", "BoomerZombies"}) do
    g[k].PoolArray:ForEach(function(_, e) local z = e:get() if z:IsValid() and (z.ZombieState == 1 or z.ZombieState == 2) then n = n + 1 end end)
  end
  if n > 7 and g.SpawningEnabled then g.SpawningEnabled = false f.spawning_off = true
  elseif n < 5 and f.spawning_off then g.SpawningEnabled = true f.spawning_off = nil end
end
local function dismiss(f, dead, push) -- the helpers go with their boss
  for _, m in ipairs(f.mates) do
    if not m.dead and not m.gone and m.z:IsValid() then
      if dead and m.z.ZombieState == 2 then Z.kill(m, "explode", push) else m.z:ReturnToPool() end -- one that is still climbing out cannot be killed
    end
  end
end
local function finish(f, how)
  if f.over then return end
  f.over = true
  M.current = nil
  M.next_at = B.now + M.every[1] + rnd() * (M.every[2] - M.every[1])
  D.clear(f)
  U.boss(nil)
  thin_out(f, false)
  dismiss(f, how == "dead")
  if how ~= "dead" and f.ok() and f.z.ZombieState ~= 0 then f.z:ReturnToPool() end
  if f.def.on_end then B.guard(f.h, "on_end", f.def.on_end, f, how) end
  B.emit(how == "dead" and "boss_dead" or "boss_gone", f.id, f)
end

local function money_shower(f, cash)
  local pool = FindFirstOf("BP_MoneyPool_C")
  if not (pool and pool:IsValid()) then money.add(cash) return end
  local free = {}
  pool.PoolArray:ForEach(function(_, e) local m = e:get() if m:IsValid() and not m.IsLive and #free < 26 then free[#free+1] = m end end)
  if #free < 4 then money.add(cash) return end
  local each, p = math.ceil(cash / #free), f.pos()
  local p0 = {X = p.X, Y = p.Y, Z = f.floor + 150}
  for i, m in ipairs(free) do
    B.after(i * .06, function()
      if not m:IsValid() or m.IsLive then return end
      local a, far = i * 2.4, 130 + 330 * sqrt(i / #free)
      local free_way = D.wall(p, deg(a), far + 40)
      far = max(40, min(far, free_way - 40))
      local to = {X = p0.X + cos(a) * far, Y = p0.Y + sin(a) * far}
      local z = (D.ground({X = to.X, Y = to.Y, Z = p.Z}) or f.floor) + 45
      m:K2_SetActorLocation(p0, false, {}, true)
      m.MoneyValue = each
      m:SpawnFinish(i % 3 == 0, i % 5 == 0)
      m.IsLive = true
      local t = 0
      local step
      step = B.on("tick", function(dt)
        t = t + dt / .75
        if not m:IsValid() or not m.IsLive then step.off() return end
        local k = min(1, t)
        m:K2_SetActorLocation({X = p0.X + (to.X - p0.X) * k, Y = p0.Y + (to.Y - p0.Y) * k, Z = p0.Z + (z - p0.Z) * k + 1100 * k * (1 - k)}, false, {}, true)
        if k >= 1 then step.off() end
      end, "bosses")
    end)
  end
end

local function die(f)
  if f.state == "dying" then return end
  D.clear(f)
  f.stand()
  f.start("dying", 5.6)
  f.hp = 0
  show_bar(f)
  local d = f.def
  f.rec.creature.tough, f.rec.creature.rate = true, 1
  f.haste = 1
  f.killing = true
  Z.kill(f.rec, "normal", {X = 0, Y = 0, Z = 50})
  f.killing = nil
  C.look(f.rec.creature, "BaselineEmissive", f.calm_glow or 0)
  cam.shake(1.4, .8)
  dismiss(f, true, {X = 0, Y = 0, Z = 500})
  local s = saved()
  local first, secs = (s.kills[f.id] or 0) == 0, B.now - f.began
  s.kills[f.id] = (s.kills[f.id] or 0) + 1
  local record = not s.best[f.id] or secs < s.best[f.id]
  if record then s.best[f.id] = floor(secs * 10) / 10 end
  require("zcore.save").soon()
  if d.on_die then B.guard(f.h, "on_die", d.on_die, f) end
  local cash = (d.cash or 2400) + 450 * f.level
  f.cash = cash
  f.at(.8, function() U.boss(nil) end)
  f.at(d.banner_at or 3.7, function() low_banner(d.beaten or "BOSS DOWN", d.bye or d.name .. " is history", U.GOLD) end)
  f.at(d.money_at or 2.4, function() money_shower(f, cash) fx.burst(f.ahead(0, 0, 120), {preset = "stars", count = 26, speed = {350, 800}}) end)
  f.at(4.9, function()
    if first then
      money.add(d.first or 5000)
      U.toast("FIRST KILL: " .. d.name, "Bonus " .. money.text(d.first or 5000) .. ". Beaten in " .. floor(secs) .. " seconds.", {seconds = 6})
    elseif record then U.toast("NEW RECORD: " .. floor(secs) .. " seconds", d.name .. " never saw it coming.", {seconds = 5}) end
  end)
end

local function next_phase(f)
  f.next_phase = nil
  f.phase = f.phase + 1
  f.last = f.phase > #f.def.phases
  f.haste = 1 + .07 * (f.phase - 1)
  local h = f.rec.creature
  h.rate = f.haste
  D.clear(f)
  f.stand()
  f.start("phase", 1.7)
  f.shield = true
  f.play("roar")
  f.during(0, .5, function() f.turn(300) end)
  f.at(.55, function()
    fx.burst(f.ahead(0, 0, 14), {preset = "shock", size = 130, life = .6})
    cam.shake(1.3, .7)
    f.strike({at = f.pos(), radius = f.radius + 330}, {push = 1100})
    if f.last then U.pop(f.ahead(0, 0, f.def.size[2] + 30), "FURIOUS!", {size = 54, color = U.RED, seconds = 1.4}) C.look(h, "BaselineEmissive", f.def.fury or .10) end
  end)
  if f.def.on_phase then f.at(.8, function() f.def.on_phase(f, f.phase) end) end
end

local function choose_attack(f, far_ok)
  local dist, fit, sum = f.dist(), {}, 0
  for _, a in ipairs(f.def.attacks) do
    if f.phase >= (a.phase or 1) and f.phase <= (a.last or 99) and (far_ok or dist >= (a.min or 0) and dist <= (a.max or 1200)) and B.now >= (f.cool[a] or 0)
      and not (a == f.before and #f.def.attacks > 1) then fit[#fit+1] = a sum = sum + (a.weight or 1) end
  end
  local roll = rnd() * sum
  for _, a in ipairs(fit) do roll = roll - (a.weight or 1) if roll <= 0 then return a end end
  return fit[#fit]
end
function M.attack(f, a) -- start one attack now (a = its name or the entry itself)
  if type(a) == "string" then for _, e in ipairs(f.def.attacks) do if e.name == a then a = e break end end end
  assert(type(a) == "table", "no such attack")
  f.stand()
  f.start("act", 9)
  f.before, f.attack = a, a
  f.cool[a] = B.now + (a.cool or 0)
  f.done_attacks = (f.done_attacks or 0) + 1
  local n = B.guard(f.h, a.name or "attack", a.run, f)
  if f.state == "act" then if n then f.len = n elseif f.len == 9 then f.len = 2 end end
end
-- too far away or stuck behind a house: jump next to the player
local function come_closer(f)
  f.stand()
  f.start("act", 1.9)
  local to = f.fit(f.target_pos(.3))
  f.play(f.has("jump") and "jump" or "roar")
  f.warn({at = to, radius = f.radius + 90}, 1.25, {damage = 2.5, push = 700, done = function() f.boom(to, 1.4) end})
  f.leap{from = .4, to = to, secs = .85, height = 700}
end

local function walk(f)
  if not f.player() then -- everybody is dead: enjoy the moment
    if not f.gloating then f.gloating = true D.clear(f) f.stand() f.play("roar") end
    return
  end
  f.gloating = nil
  local z, dist = f.z, f.dist()
  local m = z.CharacterMovement
  local want = dist < f.radius + 85 and 0 or f.walk_speed * f.haste
  if abs((f.speed_set or -1) - want) > 1 then f.speed_set = want m.MaxWalkSpeed = want end
  z.AttackRange = 0
  f.yaw = z:K2_GetActorRotation().Yaw
  if want == 0 then f.turn(150) end
  local v = z:GetVelocity()
  if want > 0 and v.X * v.X + v.Y * v.Y < 2500 then f.slow_since = f.slow_since or B.now else f.slow_since = nil end
  if B.now < f.next_at then return end
  if dist > f.radius + 130 and B.now - (f.over_at or -99) > 7 and D.wall(f.pos(), f.aim(), dist) < dist - 70 then f.over_at = B.now come_closer(f) return end -- a fence between us: over it
  local a = choose_attack(f)
  if a then M.attack(f, a)
  elseif dist > 1250 or f.slow_since and B.now - f.slow_since > 1.2 or B.now > f.next_at + 5 then come_closer(f) end
end

-- Nobody stands inside a boss (bullets that start in there hit nothing): it shoves people out gently, or steps back itself.
local function shove(f, dt)
  local up = f.up or 0
  if up > 0 or up < -100 then return end            -- in the air or under the ground it is in nobody's way
  for _, p in ipairs(D.players()) do
    local l, q = p:K2_GetActorLocation(), f.pos()
    local x, y = l.X - q.X, l.Y - q.Y
    local d, want = sqrt(x * x + y * y), f.radius + 48
    if d < want then
      if d < 5 then x, y, d = cos(rad(f.yaw)), sin(rad(f.yaw)), 1 end
      local s = min(want - d, 700 * dt)
      p:K2_SetActorLocation({X = l.X + x / d * s, Y = l.Y + y / d * s, Z = l.Z}, true, {}, false)
      local n = p:K2_GetActorLocation()
      if (n.X - l.X) ^ 2 + (n.Y - l.Y) ^ 2 < s * s * .2 and f.ok() then f.z:K2_SetActorLocation({X = q.X - x / d * s, Y = q.Y - y / d * s, Z = f.z:K2_GetActorLocation().Z}, true, {}, false) end
    end
  end
end

-- The view opens up a little during a fight and leans towards the boss, so that something this tall fits on the screen. It works on top
-- of zcore.camera (which has set its own values just before this runs) and only adds: the player keeps full control.
local lens = {k = 0, x = 0, y = 0}
local function frame_both(f, dt)
  local dying = f and f.state == "dying"
  local on = f and f.held and not f.over and (not dying or f.t < 4.4)
  if not on and lens.k == 0 then return end
  local p = UEHelpers.GetPlayer()
  local boom = p:IsValid() and p.CameraBoom
  if not (boom and boom:IsValid()) then lens.k = 0 return end
  local e = 1 - math.exp(-dt * 2.2)
  lens.k = lens.k + ((on and 1 or 0) - lens.k) * e
  local x, y = 0, 0
  if on then
    local l = p:K2_GetActorLocation()
    local share, most = dying and .6 or .22, dying and 430 or 130           -- its death is worth a look; the player stays on the screen
    x, y = (f.x - l.X) * share, (f.y - l.Y) * share
    local n = sqrt(x * x + y * y)
    if n > most then x, y = x / n * most, y / n * most end
  end
  lens.x, lens.y = lens.x + (x - lens.x) * e, lens.y + (y - lens.y) * e
  if not on and lens.k < .004 then lens.k, lens.x, lens.y = 0, 0, 0 end
  boom.TargetArmLength = 2000 * min(2.3, cam.get().zoom * (1 + .2 * lens.k))
  local t = boom.TargetOffset
  local bx, by = t.X, t.Y
  if lens.mine and abs(bx - lens.mine[1]) + abs(by - lens.mine[2]) < .01 then bx, by = 0, 0 end -- the camera did not write this frame
  lens.mine = lens.k > 0 and {bx + lens.x, by + lens.y} or nil
  boom.TargetOffset = {X = bx + lens.x, Y = by + lens.y, Z = 45 * lens.k}
end

local function tick(dt)
  local f = M.current
  if not f then return end
  f.dt = dt
  if dt == 0 then return end
  if f.state == "arrive" or f.state == "dying" then
    f.run_timeline(dt)
    if f.t >= f.len then
      if f.state == "dying" then finish(f, "dead") elseif f.ok() and f.max then f.chase(.5) thin_out(f, true) else finish(f, "gone") end
    end
    if f.state == "arrive" and f.ok() and f.z.ZombieState == 2 and not f.held then f.held = true f.stand() end
    return
  end
  if not f.ok() then -- the game took its zombie away (too far off): it comes back
    f.lost_at = f.lost_at or B.now
    if B.now - f.lost_at > .7 then f.lost_at = nil M.enter(f, nil, true) end
    return
  end
  if B.frame % 40 == 0 then thin_out(f, true) end
  show_bar(f)
  if f.hp <= 0 then die(f) return end
  shove(f, dt)
  if f.last and B.now - (f.steam or 0) > .28 then f.steam = B.now fx.burst(f.ahead(-10, rnd(-40, 40), f.def.size[2] * .85), {shape = "puff", colors = {{.75,.12,.05}, {.35,.05,.04}}, count = 1, size = {30, 60}, speed = {30, 90}, up = 2, gravity = -160, life = {.5, .9}, grow = .5}) end
  if f.state == "chase" then
    if f.next_phase then next_phase(f) else walk(f) end
  else
    f.run_timeline(dt)
    if f.t >= f.len then
      local stop = f.def.phases[f.phase]                       -- beaten past the mark while it was dizzy: now it gets angry
      if f.next_phase or f.state == "stun" and stop and f.hp <= f.max * stop then next_phase(f) else f.chase() end
    end
  end
end

---------------------------------------------------------------- coming in
-- spot(dist): free ground near the player that the camera sees: up the screen first, then to the sides.
function M.spot(dist, r)
  local p = UEHelpers.GetPlayer():K2_GetActorLocation()
  local up = cam.get().yaw
  local best, score
  for _, a in ipairs({0, 35, -35, 65, -65, 100, -100, 180, 140, -140}) do
    for _, k in ipairs({1, .75, .55}) do
      local q = {X = p.X + cos(rad(up + a)) * dist * k, Y = p.Y + sin(rad(up + a)) * dist * k, Z = p.Z}
      local g = D.ground(q)
      if g and abs(g - (p.Z - 52)) < 60 then
        local free = D.wall({X = p.X, Y = p.Y, Z = p.Z + 10}, up + a, dist * k + r) / (dist * k + r)
        local room = 1
        for i = 0, 5 do room = min(room, D.wall({X = q.X, Y = q.Y, Z = g + 60}, i * 60, r + 60) / (r + 60)) end
        local s = free * 2 + room * 2 + k - abs(a) / 180
        if not score or s > score then best, score = q, s end
      end
    end
  end
  return best or {X = p.X + 400, Y = p.Y, Z = p.Z}
end

function M.enter(f, where, again)
  local d = f.def
  local at = where or M.spot(again and 520 or 640, d.size[1])
  at = {X = at.X, Y = at.Y, Z = at.Z}
  f.x, f.y, f.floor, f.held = at.X, at.Y, D.ground(at) or at.Z - 55, nil
  f.start("arrive", 9)
  local p = UEHelpers.GetPlayer():K2_GetActorLocation()
  f.yaw = deg(atan(p.Y - at.Y, p.X - at.X))
  local wait = again and .5 or .7
  if not again then
    low_banner(d.name, d.line, d.color or U.RED)
    D.grace(2.3)
    cam.look_at({X = at.X * .62 + p.X * .38, Y = at.Y * .62 + p.Y * .38, Z = at.Z}, 1.7)
    for i = 0, 3 do f.at(i * .22, function() cam.shake(.5 + i * .15, .4) end) end
  end
  D.warn({at = at, radius = d.size[1] + 100}, wait + (d.land or .7), {owner = f, push = 800})
  f.at(wait, function()
    f.rec = Z.spawn(f.id, at, {level = f.level, hurry = 1})
    if not f.rec then f.len = f.t return end
    local z = f.rec.z
    f.z = z
    f.rec.turn_speed = z.TurnSpeed
    z.AttackRange, z.TurnSpeed = 0, 5
    local c = z.CapsuleComponent
    c:SetCollisionResponseToChannel(2, 0) c:SetCollisionResponseToChannel(17, 0) -- walks through people; its attacks are what hurts
    local h = f.rec.creature
    h.soft, h.blush, h.tough, h.rate = .25, .12, true, f.haste
    f.bite = f.rec.old.BaseAttackPowerCurve:GetFloatValue(f.level)
    f.walk_speed = 1000 * f.rec.old.SpeedCurve:GetFloatValue(1) * (d.speed or 1)
    if not f.max then
      f.max = f.rec.old.MaxHealthCurve:GetFloatValue(f.level) * 20 * (d.health or 1) * (1 + .6 * (#D.players() - 1))
      f.hp = f.max
    end
    if f.last then C.look(h, "BaselineEmissive", d.fury or .10) end
    local s = h.d.anims.spawn
    f.len = f.t + max(1.05, s and s.secs or 1.05)
    f.during(f.t, f.len, function() f.turn(720) end)
    f.t0 = f.t
    if d.arrive then B.guard(f.h, "arrive", d.arrive, f, again) end
    if not again then f.at(f.len - .35, function() U.boss(d.name, 0) f.shown = 0 end) f.during(f.len - .3, f.len, function(k) U.boss(d.name, k) f.shown = nil end) end
  end)
end

function M.summon(id, where, o)
  local d = M.defs[id] or error("no boss called " .. tostring(id))
  if M.current or not UEHelpers.GetGameModeBase():IsValid() then return nil end
  local level = o and o.level or UEHelpers.GetGameModeBase().DifficultyLevel
  M.prepare(id)
  local f = new_fight(d, level)
  M.current, M.last_id = f, id
  M.enter(f, where)
  B.emit("boss_start", id, f)
  return f
end
function M.stop() if M.current then finish(M.current, "gone") end end

---------------------------------------------------------------- types
function M.define(id, d)
  assert(d.name and d.creature and d.attacks and #d.attacks > 0, id .. ": a boss needs name, creature and attacks")
  local file = io.open(d.creature .. ".lua", "r")
  assert(file, id .. ": no creature file " .. d.creature) file:close()
  d.id, d.size, d.phases, d.rest, d.min_level = id, d.size or {110, 260}, d.phases or {.66, .33}, d.rest or {.9, 1.7}, d.min_level or 2
  M.defs[id] = d
  local function fight(rec) local f = M.current return f and f.rec == rec and f or nil end
  Z.define(id, {
    base = "Slow", creature = d.creature, lazy = true, height = d.height, hitbox = d.size, health = POOL, chance = 0, boss = true, aura = false,
    on_hit = function(rec, lost)
      local f = fight(rec)
      if not f then return end
      if rec.hp_ok then rec.set_hp(rec.health) else lost = f.max and f.max / 110 or 0 end
      hit(f, lost)
    end,
    on_kill = function(rec, style)
      local f = fight(rec)
      if not f or f.killing then return end
      if f.max and B.now - (f.knock_at or -9) > 1 then f.knock_at = B.now hit(f, f.max * .05) end
      return false
    end,
    on_death = function(rec) local f = fight(rec) if f and not f.killing then f.killing = true die(f) f.killing = nil end end, -- something of the game killed it outright
    on_gone = function(rec) if rec.z:IsValid() then
      local z, c = rec.z, rec.z.CapsuleComponent
      z.CharacterMovement:SetMovementMode(1, 0) c:SetCollisionResponseToChannel(2, 2) c:SetCollisionResponseToChannel(17, 2)
      z.TurnSpeed = rec.turn_speed or 12
    end end,
  })
  return d
end

---------------------------------------------------------------- when they come
function M.choose()
  local where, level, fit, sum = require("zcore.maps").here(), UEHelpers.GetGameModeBase().DifficultyLevel, {}, 0
  local others = 0
  for id, d in pairs(M.defs) do
    local ok = not d.maps
    for _, m in ipairs(d.maps or {}) do ok = ok or m == where end
    if ok and (d.chance or 1) > 0 and level >= d.min_level then fit[#fit+1] = d if id ~= M.last_id then others = others + 1 end end
  end
  local list = {}
  for _, d in ipairs(fit) do if others == 0 or d.id ~= M.last_id then list[#list+1] = d sum = sum + (d.chance or 1) end end
  local roll = rnd() * sum
  for _, d in ipairs(list) do roll = roll - (d.chance or 1) if roll <= 0 then return d.id end end
end
-- prepare(id): read its files now and send them to the graphics card a piece per frame, so the entrance does not stutter.
local ready, todo = {}, {}
function M.prepare(id)
  if ready[id] == (A.level or 0) then return end
  local d = M.defs[id]
  local c = A.creature(d.creature)
  A.texture(c.png)
  for _, p in ipairs(c.parts) do todo[#todo+1] = p end
  for _, m in ipairs(d.models or {}) do local q = A.model(m) A.texture(q.png) todo[#todo+1] = q end
  ready[id] = A.level or 0
end
local checked = 0
B.on("tick", function(dt)
  if #todo > 0 then A.prepare(table.remove(todo)) end
  tick(dt)
  if dt > 0 then frame_both(M.current, dt) end
  if not B.in_mission or M.current or not M.on or dt == 0 or B.now - checked < 1 then return end
  checked = B.now
  if not M.next_at then return end
  if not M.soon and B.now > M.next_at - 45 then M.soon = M.choose() if M.soon then M.prepare(M.soon) end end
  if B.now < M.next_at or not D.players()[1] or not UEHelpers.GetGameModeBase():IsValid() then return end
  if B.now < M.next_at + 40 then -- one of the game's own bosses is here: wait for it to be dealt with
    for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 2 and z.IsMiniBoss then return end end
  end
  local id = M.soon or M.choose()                    -- the one that was made ready
  M.soon = nil
  if id then M.summon(id) else M.next_at = B.now + 20 end
end, "bosses")
B.on("mission", function() M.next_at = B.now + M.every[1] * .8 + rnd() * (M.every[2] - M.every[1]) M.soon = nil end, "bosses")
B.on("mission_end", function() if M.current then finish(M.current, "gone") end M.next_at = nil end, "bosses")
B.on("level", function() lens = {k = 0, x = 0, y = 0} M.current, ready, todo, M.next_at = nil, {}, {}, nil end, "bosses")
B.on("stop", function()
  if M.current then finish(M.current, "gone") end
  local p = lens.k > 0 and UEHelpers.GetPlayer()
  if p and p:IsValid() and p.CameraBoom:IsValid() then p.CameraBoom.TargetOffset = {X = 0, Y = 0, Z = 0} p.CameraBoom.TargetArmLength = 2000 * cam.get().zoom end
end, "bosses")
return M
