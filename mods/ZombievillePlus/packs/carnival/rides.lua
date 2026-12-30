-- The rides of the Carnevil. Two signs explain them all: SHOOT the bullseyes, STAND on the stars.
--   the disc     always turns and carries everybody; now and then it speeds up and throws everybody off. Bullseye: at once, and the horses tear loose
--   train        runs around the rim all the time; bell and red lights at the gate crossing before it comes
--   cannon       star: whoever stands there gets fired across the wheel               organ     star: showtime, more zombies, double money
--   funhouse     laughs, then rolls out its tongue and eats whoever is on it          jacks     come too close and the box flies open
--   bumper cars  always looking for somebody                                          striker   star: the mallet launches whoever stands there
--   popcorn      bullseye: popcorn everywhere, and zombies stop to eat                gallery   ten ducks = a prize
--   cages        what lives in there reaches out for whoever walks by                 fireworks bullseye: three rockets look for zombies
-- All moving things are components of the map's own ground actor, so they vanish with the map.
local zcore, pack, L = ...
local bus, fx, zombies, maps, assets = zcore.bus, zcore.fx, zcore.zombies, zcore.maps, zcore.assets
local danger, ui, money = zcore.danger, zcore.ui, zcore.money
local UEHelpers = require("UEHelpers")
local PMC = StaticFindObject("/Script/ProceduralMeshComponent.ProceduralMeshComponent")
local GS = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local IDENT = {Rotation = {X=0,Y=0,Z=0,W=1}, Translation = {X=0,Y=0,Z=0}, Scale3D = {X=1,Y=1,Z=1}}
local rad, deg, sin, cos, atan, sqrt, max, min, abs, floor, rnd, pi = math.rad, math.deg, math.sin, math.cos, math.atan, math.sqrt, math.max, math.min, math.abs, math.floor, math.random, math.pi
local ID, FLOOR = "carnevil", 12
local R = {ready = false, parts = {}, targets = {}, pads = {}, alive = {}, kills = {}}
local WARM, PINK, BLUE, CREAM = {1, .70, .30}, {1, .25, .50}, {.35, .65, 1}, {1, .92, .70}
local PARTY = {{.95, .18, .16}, {1, .72, .15}, {.20, .70, .80}, {.80, .25, .60}, {.95, .90, .75}}
local function ease(t) t = max(0, min(1, t)) return t * t * (3 - 2 * t) end
local function dist2(ax, ay, bx, by) return (ax - bx) ^ 2 + (ay - by) ^ 2 end
-- (zombies.kill wants a record or a table with z: asking one of the game's own zombies for .z gives an empty object, not nil)
local function kill(z, style) zombies.kill({z = z}, style) end
local function host() return UEHelpers.GetGameModeBase():IsValid() end

---------------------------------------------------------------- sound: the game's own, quieter from far away
local function snd(name, at, volume, pitch)
  local s = StaticFindObject("/Game/Sound/" .. name .. "." .. name:match("[^/]+$"))
  local p = UEHelpers.GetPlayer()
  if not (s and s:IsValid() and p:IsValid()) then return end
  local v = volume or 1
  if at then local l = p:K2_GetActorLocation() v = v * max(0, 1 - sqrt(dist2(l.X, l.Y, at.X, at.Y)) / 3200) end
  if v > .02 then GS:PlaySound2D(p, s, v, pitch or 1, 0, nil, nil, false) end
end
R.sound = snd

---------------------------------------------------------------- things that move
-- A group is one invisible root; its toys are models hanging on it. put() only writes numbers, flush() moves the whole group once.
local groups = {}
local loc, rot, scl = {X=0,Y=0,Z=0}, {Pitch=0,Yaw=0,Roll=0}, {X=1,Y=1,Z=1}
local function group(at, yaw)
  local c = R.map.ground:AddComponentByClass(PMC, true, IDENT, false)
  local g = {c = c, n = 0, o = at, yaw = yaw or 0}
  c:K2_SetWorldLocationAndRotation({X = at.X, Y = at.Y, Z = at.Z}, {Pitch = 0, Yaw = yaw or 0, Roll = 0}, false, {}, true)
  groups[#groups+1] = g
  return g
end
local function put(t, x, y, z, yaw, pitch, roll) -- place in the group's own frame
  loc.X, loc.Y, loc.Z, rot.Yaw, rot.Pitch, rot.Roll = x, y, z, yaw or 0, pitch or 0, roll or 0
  t.x, t.y, t.z, t.yaw = x, y, z, yaw or 0
  for _, c in ipairs(t.parts) do c.RelativeLocation = loc c.RelativeRotation = rot end
  t.g.dirty = true
end
local function putw(t, x, y, z, yaw, pitch, roll) put(t, x - t.g.o.X, y - t.g.o.Y, z - t.g.o.Z, yaw, pitch, roll) end -- place in the world
local function size(t, x, y, z) scl.X, scl.Y, scl.Z = x, y or x, z or x for _, c in ipairs(t.parts) do c.RelativeScale3D = scl end t.g.dirty = true end
local function show(t, on) if t.shown ~= on then t.shown = on for _, c in ipairs(t.parts) do c:SetVisibility(on, false) end end end
local function toy(g, name, at, yaw)
  local parts = assets.building(R.map.ground, pack.art("map/" .. name), g.o, 0)
  for _, c in ipairs(parts) do c:K2_AttachToComponent(g.c, FName("None"), 2, 2, 2, false) end
  local t = {g = g, parts = parts, shown = true, name = name}
  if at then putw(t, at.X, at.Y, at.Z, yaw) end
  return t
end
local function flush()
  for _, g in ipairs(groups) do if g.dirty then
    g.dirty, g.n = false, 1 - g.n
    scl.X, scl.Y, scl.Z = 1 + g.n * 1e-6, 1, 1
    g.c:SetRelativeScale3D(scl)
  end end
end

---------------------------------------------------------------- zombies and players
local pool, pool_t, scan_t, busy, flights, flyers = {}, -99, -99, {}, {}, {}
local alive = R.alive
local function scan(force)
  if not force and bus.now - scan_t < .12 and bus.now >= scan_t then return end
  scan_t = bus.now
  if #pool == 0 or bus.now - pool_t > 12 or bus.now < pool_t then pool, pool_t = FindAllOf("ZombieCharacter") or {}, bus.now end
  for i = #alive, 1, -1 do alive[i] = nil end
  local mid = R.ready and maps.here() == ID and host() and R.mid or nil
  local mx, my, far = mid and mid.X or 0, mid and mid.Y or 0, mid and ((L.wall - .12) * 500) ^ 2 or 1e18
  for _, z in ipairs(pool) do if z:IsValid() then
    local state = z.ZombieState
    if state == 1 or state == 2 then
      local q, a = z:K2_GetActorLocation(), z:GetAddress()
      if not busy[a] then
        local x, y = q.X, q.Y
        -- Zombies climb out anywhere near the player, also in the corners behind the round wall. Those are put back inside before anybody sees them.
        if dist2(x, y, mx, my) > far then local k = (L.slice + .2) * 500 / sqrt(dist2(x, y, mx, my)) x, y = mx + (x - mx) * k, my + (y - my) * k z:K2_SetActorLocation({X = x, Y = y, Z = q.Z}, false, {}, true) R.saved = (R.saved or 0) + 1 end
        if state == 2 then alive[#alive+1] = {z = z, a = a, x = x, y = y, h = q.Z} end
      end
    end
  end end
end
local function near(x, y, r) local o, k = {}, r * r for _, e in ipairs(alive) do if not busy[e.a] and dist2(e.x, e.y, x, y) < k then o[#o+1] = e end end return o end
local function count(ride) R.kills[ride] = (R.kills[ride] or 0) + 1 bus.emit("carnival_ride", ride) end
-- somersaults: only the visible body turns, around its belly; upright() puts it back exactly as it was
local function tumble(f, a)
  if not f.body then
    local rec = zombies.record(f.z)
    f.own = rec and rec.creature
    f.body = f.own and f.own.root or f.z.Mesh
    local l, r = f.body.RelativeLocation, f.body.RelativeRotation
    f.l0, f.r0, f.half = {X = l.X, Y = l.Y, Z = l.Z}, {Pitch = r.Pitch, Yaw = r.Yaw, Roll = r.Roll}, -l.Z
    if f.own then f.half = f.z.CapsuleComponent:GetUnscaledCapsuleHalfHeight() end
  end
  if not f.body:IsValid() then return end
  local q = rad(a)
  if f.own then f.body:K2_SetRelativeLocationAndRotation({X = f.l0.X - f.half * sin(q), Y = f.l0.Y, Z = f.l0.Z + f.half * (1 - cos(q))}, {Pitch = -a, Yaw = f.r0.Yaw, Roll = 0}, false, {}, true)
  else f.body:K2_SetRelativeLocationAndRotation({X = f.l0.X - f.half * sin(q), Y = f.l0.Y, Z = -f.half * cos(q)}, {Pitch = f.r0.Pitch, Yaw = f.r0.Yaw, Roll = f.r0.Roll + a}, false, {}, true) end
end
local function upright(f) if f.body and f.body:IsValid() then f.body:K2_SetRelativeLocationAndRotation(f.l0, f.r0, false, {}, true) f.body = nil end end
-- fling: throw a zombie through the air; it does not survive the landing. Bosses only get a knock.
local function fling(e, vx, vy, vz, ride, o)
  if busy[e.a] or not e.z:IsValid() or e.z.ZombieState ~= 2 then return false end
  o = o or {}
  local rec = zombies.record(e.z)
  if (rec and (rec.boss or rec.def.on_kill)) or e.z.IsMiniBoss then
    busy[e.a] = {z = e.z, t = 0, free = 1.2}
    if rec and rec.def.on_kill then kill(e.z) else e.z:LaunchCharacter({X = vx * .3, Y = vy * .3, Z = 220}, true, true) end
    return true
  end
  busy[e.a] = {z = e.z, t = 0, a = e.a, style = o.style or "normal", spin = o.spin or (rnd() < .5 and -1 or 1) * (360 + rnd() * 420), pitch = 0, done = o.done, trail = o.trail, most = vz / 490 + .25, still = 0, h = e.h}
  if o.arc then busy[e.a].arc = {a = {X = e.x, Y = e.y, Z = e.h}, b = o.arc, secs = o.secs, h = o.high} e.z.CharacterMovement.GravityScale = 0
  else e.z:LaunchCharacter({X = vx, Y = vy, Z = vz}, true, true) end
  count(ride)
  return true
end
local function fling_from(e, x, y, out, up, ride, o) local dx, dy = e.x - x, e.y - y local k = max(1, sqrt(dx * dx + dy * dy)) return fling(e, dx / k * out, dy / k * out, up, ride, o) end
local function step_flights(dt)
  for a, f in pairs(busy) do
    local z = f.z
    f.t = f.t + dt
    if not z:IsValid() or z.ZombieState ~= 2 then upright(f) if f.arc and z:IsValid() then z.CharacterMovement.GravityScale = 1 end busy[a] = nil
    elseif f.free then if f.t > f.free then busy[a] = nil end
    elseif not f.held then
      f.pitch = f.pitch + f.spin * dt
      tumble(f, f.pitch)
      if f.trail and floor(f.t * 14) ~= f.puff then f.puff = floor(f.t * 14) fx.burst(z, {shape = "star5", colors = PARTY, glow = 1.6, count = 2, size = {14, 26}, speed = {20, 90}, gravity = 200, life = {.4, .8}}) end
      local landed
      if f.arc then -- a flight along a fixed line: zombies steer in the air, and a cannonball should hit
        local c, k = f.arc, min(1, f.t / f.arc.secs)
        z.CharacterMovement:StopMovementImmediately()
        z:K2_SetActorLocation({X = c.a.X + (c.b.X - c.a.X) * k, Y = c.a.Y + (c.b.Y - c.a.Y) * k, Z = c.a.Z + (FLOOR + 62 - c.a.Z) * k + c.h * 4 * k * (1 - k)}, false, {}, true)
        landed = k >= 1
        if landed then z.CharacterMovement.GravityScale = 1 end
      else -- on the ground, or lying on somebody's head
        local h = z:K2_GetActorLocation().Z
        f.still, f.h = abs(h - f.h) < 60 * dt and f.still + dt or 0, h
        landed = f.t > .25 and (z.CharacterMovement.MovementMode ~= 3 or f.still > .14) or f.t > f.most
      end
      if landed then
        upright(f) busy[a] = nil
        local p = z:K2_GetActorLocation()
        fx.burst({X = p.X, Y = p.Y, Z = p.Z - 50}, {preset = "dust", count = 5})
        kill(z, f.style)
        if f.done then f.done({X = p.X, Y = p.Y, Z = FLOOR}) end
      end
    end
  end
end
-- fly_player: along an arc, untouchable on the way
local function fly_player(p, to, secs, height, land)
  local a = p:K2_GetActorLocation()
  for _, f in ipairs(flyers) do if f.p:GetAddress() == p:GetAddress() then return false end end
  p.CharacterMovement.GravityScale = 0
  flyers[#flyers+1] = {p = p, a = {X = a.X, Y = a.Y, Z = a.Z}, b = {X = to.X, Y = to.Y, Z = FLOOR + 72}, secs = secs, h = height, t = 0, land = land}
  danger.grace(secs + .8)
  return true
end
local function step_flyers(dt)
  for i = #flyers, 1, -1 do
    local f = flyers[i]
    if not f.p:IsValid() then table.remove(flyers, i)
    else
      f.t = f.t + dt
      local k = min(1, f.t / f.secs)
      f.p.CharacterMovement:StopMovementImmediately()
      f.p:K2_SetActorLocation({X = f.a.X + (f.b.X - f.a.X) * k, Y = f.a.Y + (f.b.Y - f.a.Y) * k, Z = f.a.Z + (f.b.Z - f.a.Z) * k + f.h * 4 * k * (1 - k)}, false, {}, true)
      if k >= 1 then f.p.CharacterMovement.GravityScale = 1 table.remove(flyers, i) if f.land then f.land(f.b) end end
    end
  end
end
local function hurt_player(p, share, from, push) return danger.hurt(p, p.MaxHealth * share, {push = push, from = from}) end
R.kill, R.scan, R.near, R.fling, R.fling_from, R.fly_player = kill, scan, near, fling, fling_from, fly_player

---------------------------------------------------------------- bullseyes and stars
-- target{x=, y=, r=, ready = fn, hit = fn(player)}: something to shoot. One line through the player's aim decides.
local function target(t) R.targets[#R.targets+1] = t return t end
local function on_shot(p, yaw, reach)
  if not (R.ready and maps.here() == ID) then return end
  local l, a = p:K2_GetActorLocation(), rad(yaw)
  local cx, cy, best, bd = cos(a), sin(a), nil, 1e9
  for _, t in ipairs(R.targets) do
    local dx, dy = t.x - l.X, t.y - l.Y
    local f, s = dx * cx + dy * cy, abs(dy * cx - dx * cy)
    if f > -20 and f < (reach or 1500) and s < t.r and (not t.ready or t.ready()) then
      if t.all then t.hit(p) elseif s < bd then best, bd = t, s end
    end
  end
  if best then best.hit(p) end
end
zcore.hooks.on("/Script/Exodus.PlayerCharacter:Multicast_FireWeapon", nil, function(self, _, r) if R.ready then on_shot(self:get(), r:get().Yaw) end end)
zcore.hooks.on("/Script/Exodus.PlayerCharacter:Multicast_BeginMelee", nil, function(self) if R.ready then local p = self:get() on_shot(p, p.desiredFacing.Yaw, 190) end end)
R.shoot = on_shot
-- pad{at=, wait=, who = fn(entry or nil, player or nil)}: a star to stand on. ready() says whether its light is on.
local function pad(t)
  t.base, t.glow, t.on, t.r = toy(R.still, "pad", t.at, 0), toy(R.still, "pad_glow", t.at, 0), 0, t.r or 88
  R.pads[#R.pads+1] = t
  return t
end
local function step_pads(dt)
  for _, t in ipairs(R.pads) do
    local ready = t.ready()
    show(t.glow, ready and (t.on == 0 or floor(t.on * 12) % 2 == 0))
    local who
    if ready then for _, p in ipairs(danger.players()) do local l = p:K2_GetActorLocation() if dist2(l.X, l.Y, t.at.X, t.at.Y) < t.r * t.r then who = p end end end
    if who then
      t.on = t.on + dt
      if t.on >= t.wait then t.on = 0 t.who(nil, who) end
    else
      t.on = max(0, t.on - dt * 3)
      if ready and t.zombies then for _, c in ipairs(near(t.at.X, t.at.Y, t.r)) do   -- bosses are too big for this ride
        local rec = zombies.record(c.z)
        if not c.z.IsMiniBoss and not (rec and (rec.boss or rec.def.on_kill)) then t.who(c, nil) break end
      end end
    end
    local down = who and -5 or 0
    if down ~= t.down then t.down = down putw(t.base, t.at.X, t.at.Y, t.at.Z + down, 0) end
  end
end
-- a bullseye on a stick; it flips away while the ride is busy
local UNDER = FLOOR - 255      -- as the height of a warning whose middle is inside something solid: the search for the floor then starts at the floor, not on the roof
local function bullseye(at, yaw, r, ready, hit)
  local o = {t = toy(R.still, "target_disc", at, yaw), at = at, yaw = yaw, k = 0, nap = .25, x = at.X, y = at.Y}
  local t = target{x = at.X, y = at.Y, r = r, ready = function() return ready() end, hit = function(p)
    snd("CoinPickup/CoinPickup_Meta", at) fx.burst(at, {preset = "stars", count = 8}) hit(p) end}
  o.step = function(dt)
    local want = ready() and 0 or 1
    if want ~= o.k then
      o.k = want > o.k and min(want, o.k + dt * 2.5) or max(want, o.k - dt * 1.5)
      putw(o.t, at.X, at.Y, at.Z, yaw + 540 * ease(o.k), -80 * ease(o.k))
    end
  end
  R.parts[#R.parts+1] = o
  return t
end
local function ahead(at, yaw, f, s, up) local a = rad(yaw) return {X = at.X + cos(a) * f - sin(a) * (s or 0), Y = at.Y + sin(a) * f + cos(a) * (s or 0), Z = at.Z + (up or 0)} end
local function spot(p, up) return maps.at(p[1], p[2], FLOOR + (up or 0)) end
local function bang(at, r, ride, o) -- a blow that throws every zombie around a point
  o = o or {}
  fx.burst({X = at.X, Y = at.Y, Z = FLOOR + 6}, {preset = "shock", size = r * .42})
  fx.burst({X = at.X, Y = at.Y, Z = FLOOR + 20}, {preset = "dust", count = 10})
  scan(true)
  local n = 0
  for _, e in ipairs(near(at.X, at.Y, r)) do if fling_from(e, at.X, at.Y, 380 + rnd() * 220, 620 + rnd() * 260, ride) then n = n + 1 end end
  zcore.camera.shake(o.shake or .8, .35)
  return n
end
R.bang = bang

---------------------------------------------------------------- 1. the carousel
local setup = {}
setup[#setup+1] = function()
  local C = {a = 0, w = 11, mode = "idle", t = 0, wait = 0, next = 30, thrown = 0, horses = {}, runners = {}}
  R.carousel = C
  local at = spot(L.carousel)
  local g = group(at)
  toy(g, "carousel_roof", at, 0)
  R.disc:K2_AttachToComponent(g.c, FName("None"), 2, 2, 2, false)                  -- the floor turns with the roof, and so do its bulbs
  R.disc:K2_SetRelativeLocationAndRotation({X = 0, Y = 0, Z = 4.2}, {Pitch = 0, Yaw = 0, Roll = 0}, false, {}, true)
  local low = {X = at.X, Y = at.Y, Z = at.Z + 4}
  toy(g, "disc_rim", low, 0)
  local lamp_a, lamp_b, edge = toy(g, "disc_lamps_a", low, 0), toy(g, "disc_lamps_b", low, 0), L.disc * 500
  for i = 1, 8 do
    local a = (i - 1) * 45
    local r = i % 2 == 0 and 205 or 196
    local x, y = cos(rad(a)) * r, sin(rad(a)) * r
    put(toy(g, "horse_pole"), x, y, 100, a)
    C.horses[i] = {t = toy(g, "horse_" .. ({"a", "b", "c"})[(i - 1) % 3 + 1]), x = x, y = y, a = a, i = i}
    C.runners[i] = {t = toy(R.free, "horse_" .. ({"a", "b", "c"})[(i - 1) % 3 + 1])} show(C.runners[i].t, false)
  end
  local sw = spot(L.switch)
  toy(R.still, "target", sw, L.switch[3])
  local function start(quiet) C.mode, C.t, C.wild = "wind", 0, not quiet
    danger.warn({at = {X = at.X, Y = at.Y, Z = UNDER}, radius = edge}, 2.6, {color = {.85, .10, .04}, owner = "carnival"}) snd("CountdownBeep/CountdownBeep_Meta", sw, 1, .8) ui.pop({X = at.X, Y = at.Y, Z = 300}, "HOLD ON TIGHT!", {size = 34, seconds = 1.4}) end
  bullseye({X = sw.X, Y = sw.Y, Z = sw.Z + 158}, L.switch[3], 48, function() return C.mode == "idle" and C.wait <= 0 end, function() start() end)
  C.start = start
  local function let_go(h) -- one horse tears off the pole and runs
    local r = C.runners[h.i]
    local a = rad(h.a + C.a)
    r.x, r.y, r.yaw, r.t0, r.on, r.hits = at.X + cos(a) * 215, at.Y + sin(a) * 215, h.a + C.a + 55, 0, true, 0
    r.speed = 1050
    show(h.t, false) show(r.t, true) h.gone = true
    fx.burst({X = r.x, Y = r.y, Z = 110}, {preset = "stars", count = 7}) snd("BaseballBat/BaseballBat_Hit_Meta", at, .7, 1.2)
  end
  local function crash(r) r.on = false show(r.t, false) fx.burst({X = r.x, Y = r.y, Z = 80}, {preset = "dust", count = 8}) fx.burst({X = r.x, Y = r.y, Z = 80}, {preset = "stars", count = 6}) end
  -- whoever stands on the disc goes round with it. Zombies take turns, every other frame, because moving one costs time.
  local function carry(dt)
    local k = rad(C.w * dt)
    local c1, s1 = cos(k), sin(k)
    for _, p in ipairs(host() and danger.players() or {UEHelpers.GetPlayer()}) do if p:IsValid() then
      local l = p:K2_GetActorLocation() local x, y = l.X - at.X, l.Y - at.Y
      if x * x + y * y < edge * edge and l.Z < 190 then p:K2_SetActorLocation({X = at.X + x * c1 - y * s1, Y = at.Y + x * s1 + y * c1, Z = l.Z}, false, {}, true) C.rode = (C.rode or 0) + dt end
    end end
    if not host() then return end
    C.odd = 1 - (C.odd or 0)
    c1, s1 = cos(2 * k), sin(2 * k)
    for i, e in ipairs(alive) do if i % 2 == C.odd and not busy[e.a] and dist2(e.x, e.y, at.X, at.Y) < (edge + 60) ^ 2 and e.z:IsValid() then
      local l = e.z:K2_GetActorLocation() local x, y = l.X - at.X, l.Y - at.Y
      if x * x + y * y < edge * edge then e.x, e.y = at.X + x * c1 - y * s1, at.Y + x * s1 + y * c1 e.z:K2_SetActorLocation({X = e.x, Y = e.y, Z = l.Z}, false, {}, true) end
    end end
  end
  local function landing(a) -- a free place on the sawdust, a little further round
    for k = 0, 11 do
      local q = a + .75 + (k % 2 == 0 and 1 or -1) * k * .13
      local x, y, ok = at.X + cos(q) * 1290, at.Y + sin(q) * 1290, true
      for _, b in ipairs(R.blocks) do if dist2(b.x, b.y, x, y) < (b.r + 80) ^ 2 then ok = false break end end
      for _, t in ipairs(R.pads) do if dist2(t.at.X, t.at.Y, x, y) < 200 ^ 2 then ok = false end end
      if ok then return {X = x, Y = y} end
    end
    return {X = at.X - 1290, Y = at.Y}
  end
  C.step = function(dt)
    C.t, C.wait = C.t + dt, C.wait - dt
    if C.mode == "idle" then C.next = C.next - dt if C.next <= 0 then start(true) end end
    local want = C.mode == "wind" and 46 or C.mode == "loose" and 330 or 11
    C.w = C.w + (want - C.w) * min(1, dt * (C.mode == "loose" and 5 or want > C.w and 1.1 or 1.3))
    C.a = (C.a + C.w * dt) % 360
    g.c:K2_SetWorldRotation({Pitch = 0, Yaw = C.a, Roll = 0}, false, {}, true)
    local blink = floor(bus.now * (C.mode == "idle" and 1.4 or 9)) % 2
    if blink ~= C.blink then C.blink = blink show(lamp_a, blink == 0) show(lamp_b, blink == 1) if C.mode == "wind" and blink == 0 then snd("CountdownBeep/CountdownBeep_Meta", at, .6, 1 + C.t * .25) end end
    if C.mode ~= "loose" and C.w < 90 then carry(dt) end
    local me = UEHelpers.GetPlayer() me = me:IsValid() and me:K2_GetActorLocation() or at
    if C.mode ~= "idle" or dist2(me.X, me.Y, at.X, at.Y) < 1700 * 1700 then for i, h in ipairs(C.horses) do if not h.gone then
      local k = C.a * 2 + i * 90
      put(h.t, h.x, h.y, 108 + 18 * sin(rad(k * 2)), h.a + 90, 6 * cos(rad(k * 2)), -min(14, C.w * .05))
    end end end
    if C.mode == "loose" and C.t < 1.7 then -- everybody on the disc gets thrown off
      if host() then for _, e in ipairs(near(at.X, at.Y, edge)) do local a = atan(e.y - at.Y, e.x - at.X) + .9 if fling(e, cos(a) * 850, sin(a) * 850, 560, "carousel") then C.thrown = C.thrown + 1 end end end
      for _, p in ipairs(host() and danger.players() or {UEHelpers.GetPlayer()}) do if p:IsValid() then
        local l = p:K2_GetActorLocation()
        if dist2(l.X, l.Y, at.X, at.Y) < edge * edge and l.Z < 190 and fly_player(p, landing(atan(l.Y - at.Y, l.X - at.X)), .95, 330) then
          C.me = (C.me or 0) + 1 ui.pop(p, ({"WHEEE!", "NO REFUNDS!", "BYE NOW!"})[rnd(3)], {size = 42, color = ui.GOLD}) snd("IceSword/IceSwordSwing_Meta", nil, .8) zcore.camera.shake(.8, .4)
        end
      end end
      if floor(C.t * 9) ~= C.puff then C.puff = floor(C.t * 9) local a = rnd() * 6.28 fx.burst({X = at.X + cos(a) * edge, Y = at.Y + sin(a) * edge, Z = 30}, {preset = "dust", count = 3}) end
    end
    if C.mode == "wind" and C.t > 2.6 then C.mode, C.t, C.n = "loose", 0, C.wild and 0 or 8 snd("Helicopter/HelicopterTakeoff_Meta", at, .5, 1.9)
    elseif C.mode == "loose" then
      if C.n < 8 and C.t > C.n * .17 then C.n = C.n + 1 let_go(C.horses[C.n]) end
      if C.t > 2.2 then if C.wild then C.wait, C.back = 26, 0 end C.mode, C.next = "idle", 40 + rnd() * 14 end
    elseif C.back and C.wait < 22 - C.back * 1.2 then -- they come home one by one
      C.back = C.back + 1
      local h = C.horses[C.back]
      if h then h.gone = false show(h.t, true) local a = rad(h.a + C.a) fx.burst({X = at.X + cos(a) * 200, Y = at.Y + sin(a) * 200, Z = 110}, {preset = "dust", count = 5}) else C.back = nil end
    end
    for i, r in ipairs(C.runners) do if r.on then
      r.t0 = r.t0 + dt
      local best, bd
      for _, e in ipairs(alive) do if not busy[e.a] then
        local d = dist2(e.x, e.y, r.x, r.y) + ((floor(e.a / 16) % 8 == i % 8) and 0 or 90000)
        if (not bd or d < bd) and d < 2.2e6 then best, bd = e, d end
      end end
      if best then
        local want = deg(atan(best.y - r.y, best.x - r.x))
        local d = (want - r.yaw + 540) % 360 - 180
        r.yaw = r.yaw + max(-300 * dt, min(300 * dt, d))
      end
      local a = rad(r.yaw)
      r.x, r.y = r.x + cos(a) * r.speed * dt, r.y + sin(a) * r.speed * dt
      local k = r.t0 * 15
      putw(r.t, r.x, r.y, FLOOR + 58 + abs(sin(k)) * 34, r.yaw, cos(k) * 13, 0)
      if floor(r.t0 * 12) ~= r.puff then r.puff = floor(r.t0 * 12) fx.burst({X = r.x, Y = r.y, Z = FLOOR + 12}, {preset = "dust", count = 1, rank = .6}) end
      for _, e in ipairs(near(r.x, r.y, 88)) do if fling(e, cos(a) * 520 + rnd(-150, 150), sin(a) * 520 + rnd(-150, 150), 640 + rnd() * 200, "horses") then r.hits = r.hits + 1 fx.burst({X = e.x, Y = e.y, Z = 90}, {preset = "stars", count = 5}) end end
      if r.t0 > .45 then for _, b in ipairs(R.blocks) do if dist2(b.x, b.y, r.x, r.y) < (b.r + 20) ^ 2 then r.t0 = 99 end end end
      if r.t0 > 4.2 or dist2(r.x, r.y, at.X, at.Y) > (L.slice * 500) ^ 2 then crash(r) end
    end end
  end
  C.reset = function() C.mode, C.wait, C.back, C.w, C.next = "idle", 0, nil, 11, 30 for i, h in ipairs(C.horses) do h.gone = false show(h.t, true) C.runners[i].on = false show(C.runners[i].t, false) end end
  C.nap, C.x, C.y, C.reach = .05, at.X, at.Y, 2500
  R.parts[#R.parts+1] = C
end

---------------------------------------------------------------- 2. the human cannonball
setup[#setup+1] = function()
  local C = {mode = "idle", t = 0, kick = 0, shots = 0}
  R.cannon = C
  local at, yaw = spot(L.cannon), L.cannon[3]
  local goal = spot(L.bullseye)
  local barrel = toy(R.free, "cannon_barrel") toy(R.still, "cannon_sign", at, yaw)
  local axle = ahead(at, yaw, 10, 0, 118)
  local TILT = 34
  local function along(d) local b = ahead(axle, yaw, cos(rad(TILT)) * d, 0, sin(rad(TILT)) * d) return b end
  local star = pad{at = spot(L.cannon_pad), wait = .7, zombies = true, ready = function() return C.mode == "idle" end}
  local function load(e, p)
    if p then for _, f in ipairs(flyers) do if f.p:GetAddress() == p:GetAddress() then return end end end
    C.mode, C.t, C.e, C.p = "load", 0, e, p
    local g = UEHelpers.GetGameModeBase()
    if g:IsValid() and not C.range then C.range = g.ZombieDespawnRange g.ZombieDespawnRange = 12000 end
    if e then busy[e.a] = {z = e.z, t = 0, held = true} e.z.CharacterMovement.GravityScale = 0 C.from = {X = e.x, Y = e.y, Z = e.h}
    else local l = p:K2_GetActorLocation() C.from = {X = l.X, Y = l.Y, Z = l.Z} p.CharacterMovement.GravityScale = 0 danger.grace(4) end
    snd("SawedOff/SawedOffSpinMeta", at) snd("Crossbow/CrossbowFuse_Meta", at)
    ui.pop({X = at.X, Y = at.Y, Z = 260}, p and "YOU'RE NEXT!" or "NEXT!", {size = 32, seconds = 1.1})
    danger.warn({at = {X = goal.X, Y = goal.Y, Z = FLOOR}, radius = 330}, 2.3, {color = {.8, .08, .30}, owner = "carnival"})
  end
  star.who = load
  C.load = load
  local function drop() -- let go of whoever is inside
    if C.e and C.e.z:IsValid() then C.e.z.CharacterMovement.GravityScale = 1 busy[C.e.a] = nil end
    if C.p and C.p:IsValid() then C.p.CharacterMovement.GravityScale = 1 end
    C.e, C.p = nil, nil
  end
  local function boom(where, who)
    fx.play("Explosion", {X = where.X, Y = where.Y, Z = FLOOR + 30}, {scale = .8})
    fx.burst({X = where.X, Y = where.Y, Z = FLOOR + 40}, {shape = "star5", colors = PARTY, glow = 2, count = 26, size = {18, 40}, speed = {350, 800}, gravity = 800, life = {.7, 1.2}})
    snd("RocketLauncher/RPG_Explosion_Meta", where)
    local n = bang(where, who and 420 or 350, "cannon", {shake = 1.2})
    ui.pop({X = where.X, Y = where.Y, Z = 120}, n > 0 and "BULLSEYE!" or "TA-DAA!", {size = 40, seconds = 1.3})
    if who and n >= 4 then snd("Applause/Applause_Meta", nil, .8) end
  end
  C.step = function(dt)
    C.t = C.t + dt
    -- the game takes zombies back that are too far from everybody; not while one of them is in the cannon or on its way
    if C.range and (C.mode == "idle" or C.mode == "cool" and C.t > 2) then local g = UEHelpers.GetGameModeBase() if g:IsValid() then g.ZombieDespawnRange = C.range end C.range = nil end
    C.kick = max(0, C.kick - dt * 1.6)
    local shake = C.mode == "fuse" and sin(C.t * 70) * 1.2 or 0
    local b = along(-46 * ease(C.kick))
    putw(barrel, b.X, b.Y, b.Z, yaw + shake, TILT + 5 * sin(C.kick * 9) * C.kick)
    if C.mode == "idle" then return end
    if C.mode == "cool" then if C.t > 3 then C.mode = "idle" end return end
    local gone = (C.e and not (C.e.z:IsValid() and C.e.z.ZombieState == 2)) or (C.p and not (C.p:IsValid() and not C.p.IsDead))
    if gone then drop() C.mode, C.t = "cool", 0 return end
    local a, m = C.from, along(176)
    local k = C.mode == "load" and ease(C.t / .5) or 1
    local here = {X = a.X + (m.X - a.X) * k, Y = a.Y + (m.Y - a.Y) * k, Z = a.Z + (m.Z + 26 - a.Z) * k + (C.mode == "load" and 150 * 4 * k * (1 - k) or 0)}
    local who = C.p or C.e.z
    if C.mode ~= "fly" then
      who.CharacterMovement:StopMovementImmediately()
      who:K2_SetActorLocation(here, false, {}, true)
      if C.e then who:K2_SetActorRotation({Pitch = 0, Yaw = C.t * 500, Roll = 0}, true) end
    end
    if C.mode == "load" and C.t > .5 then C.mode, C.t = "fuse", 0
    elseif C.mode == "fuse" then
      if floor(C.t * 18) ~= C.puff then C.puff = floor(C.t * 18) fx.burst(along(-112), {preset = "sparks", count = 2, speed = {80, 260}}) end
      if C.t > .85 then
        C.mode, C.t, C.kick, C.shots = "cool", 0, 1, C.shots + 1
        fx.play("MuzzleFlashRPG", m, {scale = 2.2, rotation = {Pitch = TILT, Yaw = yaw, Roll = 0}}) fx.burst(m, {preset = "dust", count = 14, size = {60, 120}})
        fx.burst(m, {shape = "star5", colors = PARTY, glow = 1.6, count = 22, size = {12, 26}, dir = {X = cos(rad(yaw)), Y = sin(rad(yaw)), Z = .5}, spread = .5, speed = {500, 1100}, gravity = 500, life = {.8, 1.4}})
        snd("GrenadeLauncher/GrenadeLauncherFire_Meta", at) snd("RocketLauncher/RPG_Fire_Meta", at) zcore.camera.shake(1, .3)
        local e, p = C.e, C.p
        drop()
        if p then
          C.flown = (C.flown or 0) + 1
          ui.pop(p, "WHEEEE!", {size = 40, seconds = 1.2})
          fly_player(p, goal, 1.45, 420, function() boom(goal, p) end)
        else
          e.x, e.y, e.h = here.X, here.Y, here.Z
          ui.pop({X = here.X, Y = here.Y, Z = here.Z}, "WHEEEE!", {size = 34, seconds = 1})
          fling(e, 0, 0, 0, "cannon", {arc = goal, secs = 1.45, high = 400, style = "explode", trail = true, spin = 420, done = boom})
        end
      end
    end
  end
  C.reset = function() drop() C.mode, C.t = "idle", 0 local g = UEHelpers.GetGameModeBase() if C.range and g:IsValid() then g.ZombieDespawnRange = C.range end C.range = nil end
  C.nap, C.x, C.y = 0.25, at.X, at.Y
  R.parts[#R.parts+1] = C
end

---------------------------------------------------------------- 3. the high striker
setup[#setup+1] = function()
  local C = {mode = "idle", t = 0, puck = 0, v = 0, ring = 0}
  R.striker = C
  local at, yaw = spot(L.striker), L.striker[3]
  local mallet, puck, bell = toy(R.free, "mallet"), toy(R.free, "puck"), toy(R.free, "bell")
  local p0 = spot(L.striker_pad)
  local star = pad{at = p0, wait = .55, zombies = true, ready = function() return C.mode == "idle" end}
  local my = yaw + 90                                                      -- the mallet stands to the right of the star and swings over it
  local pivot = ahead(p0, my, -135, 0, 34)
  star.who = function(e, p) C.mode, C.t, C.e, C.p = "swing", 0, e, p end
  C.hit = star.who
  C.step = function(dt)
    C.t = C.t + dt
    local tilt = 78 + 2 * sin(bus.now * 2)
    if C.mode == "swing" then
      local k = C.t / .32
      tilt = k < .45 and 78 + 26 * ease(k / .45) or 104 - 100 * ease((k - .45) / .45) ^ 2
      if k >= 1 then
        C.mode, C.t, C.v = "up", 0, 1450
        fx.burst({X = p0.X, Y = p0.Y, Z = 30}, {preset = "shock", size = 60}) fx.burst({X = p0.X, Y = p0.Y, Z = 30}, {preset = "stars", count = 12}) snd("BaseballBat/BaseballBat_Hit_Meta", p0, 1, .7) zcore.camera.shake(.9, .25)
        scan(true)
        local top
        for _, e in ipairs(near(p0.X, p0.Y, 150)) do
          local first = not top
          top = true
          fling(e, (at.X - p0.X) * .10 + rnd(-60, 60), (at.Y - p0.Y) * .10 + rnd(-60, 60), first and 1500 or 1150 + rnd() * 200, "striker", {style = "explode", trail = true, spin = 700, done = function(w) fx.burst({X = w.X, Y = w.Y, Z = 60}, {shape = "star5", colors = PARTY, glow = 1.6, count = 14, size = {14, 30}, speed = {200, 520}, gravity = 700, life = {.6, 1}}) end})
        end
        local p = C.p
        if p and p:IsValid() then
          fly_player(p, {X = p0.X - 260, Y = p0.Y}, 1.3, 620, function(w) fx.burst({X = w.X, Y = w.Y, Z = 40}, {preset = "stars", count = 10}) snd("RocketLauncher/RPG_Explosion_Meta", w, .5, 1.4) bang(w, 330, "striker") end)
          ui.pop(p, "BOING!", {size = 40, seconds = 1})
        end
      end
    elseif C.mode == "up" then
      tilt = 4 + 74 * ease((C.t - .3) / .9)
      if C.t > 3.2 then C.mode = "idle" end
    end
    putw(mallet, pivot.X, pivot.Y, pivot.Z, my, tilt)
    C.puck = max(0, C.puck + C.v * dt) C.v = C.puck > 0 and C.v - 1500 * dt or 0
    if C.puck > 345 and C.v > 0 then -- ding
      C.puck, C.v, C.ring = 345, -60, 1
      local b = ahead(at, yaw, -20, 0, 510)
      fx.burst(b, {preset = "stars", count = 16, size = {24, 46}}) snd("CoinPickup/CoinPickup_Meta", at, 1, .7) snd("CountdownBeep/CountdownBeep_Meta", at, .8, 1.6)
      ui.pop(b, C.p and "WINNER!" or "DING!", {size = 40, seconds = 1.2})
      C.dings = (C.dings or 0) + 1
    end
    C.ring = max(0, C.ring - dt * .7)
    local q, w = ahead(at, yaw, 6, 0, 62 + C.puck), ahead(at, yaw, -20, 0, 500)
    putw(puck, q.X, q.Y, q.Z, yaw) putw(bell, w.X, w.Y, w.Z, yaw, 0, 22 * C.ring * sin(C.ring * 40))
  end
  C.reset = function() C.mode, C.puck, C.v = "idle", 0, 0 end
  C.nap, C.x, C.y = 0.25, at.X, at.Y
  R.parts[#R.parts+1] = C
end

---------------------------------------------------------------- 4. the ghost train
-- It never stops. A little faster than you, so you cannot outrun it, but you can always step aside.
setup[#setup+1] = function()
  local mid, r = spot(L.center), L.rail * 500
  local T = {a = L.track.start or 70, w = deg(700 / r), hits = 0, laps = 0}
  R.train = T
  local g, cars = group(mid), {}
  for i, n in ipairs({"loco", "cart_a", "cart_b", "cart_c"}) do
    local off = ({0, 4.3, 7.95, 11.6})[i]
    local u = {t = toy(g, n), off = off, half = i == 1 and 150 or 95}
    put(u.t, cos(rad(-off)) * r, sin(rad(-off)) * r, 14, 90 - off)
    cars[i] = u
  end
  local beam = R.map.ground:AddComponentByClass(StaticFindObject("/Script/Engine.PointLightComponent"), true, IDENT, false)       -- its headlight runs ahead over the rails
  beam:SetMobility(2) beam:SetCastShadows(false) beam:SetAttenuationRadius(620) beam:SetLightColor({R = 1, G = .82, B = .45, A = 1}, false) beam:SetIntensity(7 * (assets.lamp_power or 6000))
  beam:K2_AttachToComponent(g.c, FName("None"), 2, 2, 2, false) beam:K2_SetRelativeLocationAndRotation({X = cos(rad(5)) * r, Y = sin(rad(5)) * r, Z = 150}, {Pitch = 0, Yaw = 0, Roll = 0}, false, {}, true)
  local lamps = {}
  for _, p in ipairs(L.props) do if p[1] == "c/signal" then local a = spot({p[2], p[3]}) lamps[#lamps+1] = {toy(R.still, "signal_l", a, p[4]), toy(R.still, "signal_r", a, p[4]), at = a} end end
  local function lights(k) if k ~= T.k then T.k = k for _, l in ipairs(lamps) do show(l[1], k == 1) show(l[2], k == 2) end end end
  lights(0)
  T.where = function(off) local a = rad(T.a - (off or 0)) return mid.X + cos(a) * r, mid.Y + sin(a) * r, a end
  T.step = function(dt)
    local was = T.a
    T.a = T.a + T.w * dt
    if T.a >= 360 then T.a = T.a - 360 T.laps = T.laps + 1 end
    g.c:K2_SetWorldLocationAndRotation({X = mid.X, Y = mid.Y, Z = mid.Z + 1.6 * abs(sin(T.a * 2.6))}, {Pitch = 0, Yaw = T.a, Roll = 0}, false, {}, true)
    -- the crossing at the gate (180 degrees): red lights in turns and a bell from four seconds before until the last cart is through
    local to = (180 - T.a) % 360
    local on = to < T.w * 4.2 or to > 345
    lights(on and floor(bus.now * 4) % 2 + 1 or 0)
    if on and T.k == 1 and T.rang ~= floor(bus.now * 4) then T.rang = floor(bus.now * 4) snd("CountdownBeep/CountdownBeep_Meta", lamps[1] and lamps[1].at, .5, 1.5) end
    local pl = danger.players()
    for _, p in ipairs(pl) do -- somebody on the rails ahead: the whistle
      local l = p:K2_GetActorLocation()
      local x, y = l.X - mid.X, l.Y - mid.Y
      if abs(sqrt(x * x + y * y) - r) < 130 then
        local d = (deg(atan(y, x)) - T.a) % 360
        if d > 3 and d < T.w * 2.6 and bus.now - (T.toot or -9) > 3.5 then T.toot = bus.now ui.pop(p, "CHOO CHOO!", {size = 34, color = ui.RED, seconds = 1.1}) snd("Helicopter/HelicopterTakeoff_Meta", nil, .55, 1.8) end
      end
    end
    local on_rails = {}
    if host() then for _, e in ipairs(alive) do local d = sqrt(dist2(e.x, e.y, mid.X, mid.Y)) - r if d > -190 and d < 190 then on_rails[#on_rails+1] = e end end end
    for i, u in ipairs(cars) do
      local x, y, a = T.where(u.off)
      local cx, cy = -sin(a), cos(a)                                          -- the way it goes; outward is (cos, sin)
      do for _, e in ipairs(on_rails) do
        local dx, dy = e.x - x, e.y - y
        if dx * dx + dy * dy < (u.half + 75) ^ 2 and not busy[e.a] then
          local f, s = dx * cx + dy * cy, dx * cos(a) + dy * sin(a)
          if abs(s) < 105 and abs(f) < u.half + 30 then
            local side = s < 0 and -1 or 1
            local v = side * (260 + rnd() * 240)
            if fling(e, cx * 620 + cos(a) * v, cy * 620 + sin(a) * v, 700 + rnd() * 350, "train") then
              T.hits = T.hits + 1 fx.burst({X = e.x, Y = e.y, Z = 90}, {preset = "stars", count = 6}) snd("BaseballBat/BaseballBat_Hit_Meta", {X = x, Y = y}, .8, .8)
              if T.hits % 3 == 1 then ui.pop({X = e.x, Y = e.y, Z = 120}, ({"BONK!", "ALL ABOARD!", "TICKET PLEASE!", "MIND THE GAP!"})[rnd(4)], {size = 32, seconds = 1}) end
            end
          end
        end
      end end
      for _, p in ipairs(pl) do
        local l = p:K2_GetActorLocation()
        local dx, dy = l.X - x, l.Y - y
        local f, s = dx * cx + dy * cy, dx * cos(a) + dy * sin(a)
        if abs(s) < 92 and abs(f) < u.half + 20 and l.Z < 190 then
          local side = s < 0 and -1 or 1
          if hurt_player(p, .18, {X = l.X - cos(a) * side * 100 - cx * 40, Y = l.Y - sin(a) * side * 100 - cy * 40}, 1100) then T.ouch = (T.ouch or 0) + 1 ui.pop(p, "OW!", {size = 40, color = ui.RED}) zcore.camera.shake(1.4, .4) end
        end
      end
    end
    local x, y, a = T.where(0)
    local me = UEHelpers.GetPlayer():K2_GetActorLocation()
    local d = dist2(me.X, me.Y, x, y)
    if d < 6e6 then
      if floor(T.a * 1.3) ~= T.puff then T.puff = floor(T.a * 1.3) fx.burst({X = x - sin(a) * 62, Y = y + cos(a) * 62, Z = 250}, {shape = {"puff", "puff2"}, colors = {{.34, .32, .36}, {.24, .23, .27}}, count = 1, size = {60, 100}, speed = {20, 60}, up = 2, gravity = -120, drag = 1, life = {.7, 1.2}, grow = .9, rank = .8}) end
      if floor(T.a * .5) ~= T.clack then T.clack = floor(T.a * .5) snd("Grenade/GrenadeBounceMeta", {X = x, Y = y}, .35, .6) if d < 5e5 then zcore.camera.shake(.25, .2) end end
    end
  end
  T.reset = function() lights(0) end
  R.parts[#R.parts+1] = T
end

---------------------------------------------------------------- 5. fireworks
setup[#setup+1] = function()
  R.fireworks = {}
  for i, f in ipairs(L.fireworks) do
    local at, yaw = spot(f), f[3]
    local C = {wait = 0, mode = "idle", t = 0, rockets = {}, at = at}
    R.fireworks[i] = C
    toy(R.still, "rocket_rack", at, yaw)
    for k, n in ipairs({"rocket_a", "rocket_b", "rocket_c"}) do local b = ahead(at, yaw, -10, (k - 2) * 45, 62) C.rockets[k] = {t = toy(R.free, n, b, yaw), home = b} end
    bullseye(ahead(at, yaw, 42, 0, 128), yaw, 55, function() return C.mode == "idle" end, function() C.mode, C.t, C.n = "fuse", 0, 0 end)
    C.go = function() C.mode, C.t, C.n = "fuse", 0, 0 end
    local function burst(r)
      local p = r.b
      r.fly = nil show(r.t, false)
      local c = PARTY[rnd(#PARTY)]
      local z = {X = p.X, Y = p.Y, Z = FLOOR + 130}
      fx.play("Explosion", {X = p.X, Y = p.Y, Z = FLOOR + 60}, {scale = .75})
      fx.burst(z, {shape = "star5", colors = {c, {1, .95, .8}}, glow = 5, count = 24, clump = 4, size = {22, 44}, speed = {520, 780}, up = .9, gravity = 380, drag = 2, life = {.8, 1.3}})
      fx.burst(z, {shape = "spark", colors = {c}, glow = 12, count = 24, clump = 4, size = {10, 22}, speed = {300, 950}, gravity = 500, drag = 1.6, life = {.6, 1.2}})
      if fx.flash then fx.flash(z, {color = c, secs = .35}) end
      snd("RocketLauncher/RPG_Explosion_Meta", p, .9, 1.2)
      bang(p, 270, "fireworks", {shake = .7})
    end
    C.step = function(dt)
      C.t = C.t + dt
      if C.mode == "fuse" then
        if floor(C.t * 20) ~= C.puff then C.puff = floor(C.t * 20) fx.burst({X = at.X, Y = at.Y, Z = at.Z + 110}, {preset = "sparks", count = 2}) end
        if C.t > .55 + C.n * .28 then
          C.n = C.n + 1
          local r = C.rockets[C.n]
          scan(true)
          local l = near(at.X, at.Y, 1500)
          local pick for _ = 1, 6 do local e = l[rnd(max(1, #l))] if e and dist2(e.x, e.y, at.X, at.Y) > 90000 and not (C.last == e.a) then pick = e break end end
          local a = rnd() * 6.28
          r.b = pick and {X = pick.x, Y = pick.y, e = pick} or {X = at.X + cos(a) * 600, Y = at.Y + sin(a) * 600}
          C.last = pick and pick.a
          r.fly = 0
          danger.warn({at = {X = r.b.X, Y = r.b.Y, Z = FLOOR}, radius = 230}, 1.05, {color = {.8, .08, .30}, owner = "carnival"})
          snd("RocketLauncher/RPG_Fire_Meta", at, .8, 1.5)
          if C.n == 3 then C.mode, C.t = "empty", 0 end
        end
      elseif C.mode == "empty" and C.t > 32 then
        C.mode = "idle" for _, r in ipairs(C.rockets) do putw(r.t, r.home.X, r.home.Y, r.home.Z, yaw) show(r.t, true) fx.burst(r.home, {preset = "dust", count = 2}) end
      end
      for _, r in ipairs(C.rockets) do if r.fly then
        r.fly = r.fly + dt / 1.05
        local k = r.fly
        local h, b = r.home, r.b
        local function p(u) return h.X + (b.X - h.X) * u * u, h.Y + (b.Y - h.Y) * u * u, h.Z + 620 * 4 * u * (1 - u) * (1 - .25 * u) end
        if k >= 1 then burst(r)
        else
          local x, y, z = p(k) local x2, y2, z2 = p(k + .02)
          local fl = sqrt(dist2(x, y, x2, y2))
          putw(r.t, x, y, z, deg(atan(y2 - y, x2 - x)), deg(atan(z2 - z, fl)) - 90, 0)
          if floor(k * 26) ~= r.puff then r.puff = floor(k * 26) fx.burst({X = x, Y = y, Z = z}, {preset = "sparks", count = 2, speed = {40, 160}}) fx.burst({X = x, Y = y, Z = z}, {preset = "dust", count = 1, size = {30, 50}, speed = 20, rank = .6}) end
        end
      end end
    end
    C.reset = function() C.mode = "idle" for _, r in ipairs(C.rockets) do r.fly = nil putw(r.t, r.home.X, r.home.Y, r.home.Z, yaw) show(r.t, true) end end
    R.parts[#R.parts+1] = C
  end
end

---------------------------------------------------------------- 6. the duck gallery
setup[#setup+1] = function()
  local C = {score = 0, ducks = {}, bulbs = {}, closed = 0, wins = 0}
  R.gallery = C
  local at, turn = spot(L.gallery), (L.gallery[3] or 180) - 180             -- 180 = the front looks at the camera: right = +Y, back = +X
  local g = group(at, turn)
  for i = 1, 10 do
    local back = i > 5
    local d = {t = toy(g, "duck_target"), u = ((i - 1) % 5) / 5, back = back, down = 0, x = back and 38 or -30, z = back and 147 or 101, v = back and -.085 or .11}
    C.ducks[i] = d
    d.target = target{x = at.X, y = at.Y, r = 30, ready = function() return C.closed <= 0 and d.down == 0 and d.high end, hit = function()
      d.down = .001 C.score = C.score + 1
      local p = ahead(at, turn, d.x, d.y, d.z + 40)
      fx.burst(p, {shape = "leaf", colors = {{.95, .80, .25}, {1, .95, .7}}, count = 7, size = {12, 24}, speed = {120, 320}, gravity = 260, drag = 2, life = {.6, 1.1}}) ui.pop(p, tostring(C.score), {size = 34}) snd("CoinPickup/CoinPickup_Meta", p, .8, 1.1 + C.score * .06)
      if C.score >= 10 then C.win() end
    end}
    C.bulbs[i] = toy(g, "bulb") put(C.bulbs[i], -108, 153 - (i - 1) * 34, 72) show(C.bulbs[i], false)
    C.bulbs[i].t0 = i
  end
  C.win = function()
    C.score, C.closed, C.wins = 0, 40, C.wins + 1
    local cash = 500 + 250 * max(0, UEHelpers.GetGameModeBase():IsValid() and UEHelpers.GetGameModeBase().DifficultyLevel or 0)
    money.add(cash)
    for _, p in ipairs(danger.players()) do
      p.CurrentHealth = p.MaxHealth pcall(function() p:UpdateHealthBar(false) end)
      p.EquippedWeapons:ForEach(function(_, w) w = w:get() if w:IsValid() then w.CurrentAmmo = w.MaxAmmo end end)
      fx.burst(p, {preset = "hearts", count = 6})
    end
    ui.toast("WINNER, WINNER, DUCK DINNER", money.text(cash) .. ", a full reload and a fresh heart", {color = ui.GOLD, seconds = 4})
    snd("Applause/Applause_Meta", nil, 1)
    for k = 0, 5 do bus.after(k * .25, function() if R.map then fx.burst(ahead(at, turn, -60, -200 + k * 80, 280 - at.Z), {shape = "star5", colors = PARTY, glow = 2, count = 16, clump = 4, size = {16, 34}, speed = {200, 520}, gravity = 600, life = {.8, 1.4}}) end end) end
  end
  C.step = function(dt)
    local was = C.closed
    C.closed = max(0, C.closed - dt)
    for i, b in ipairs(C.bulbs) do show(b, C.closed > 30 and floor(bus.now * 8 + i) % 2 == 0 or i <= C.score) end
    for _, d in ipairs(C.ducks) do
      d.u = (d.u + d.v * dt) % 1
      local y = -235 + 470 * d.u
      local edge = min(1, min(d.u, 1 - d.u) / .07)
      if d.down > 0 then d.down = d.down + dt if d.down > 3.4 and C.closed <= 0 then d.down = 0 end end
      local flat = d.down > 0 and ease(d.down / .16) * (C.closed > 0 and 1 or 1 - ease((d.down - 3) / .4)) or 0
      if C.closed > 0 and d.down == 0 then d.down = .001 end
      d.y, d.high = y, edge > .7
      local w = ahead(at, turn, d.x, y)
      d.target.x, d.target.y = w.X, w.Y
      put(d.t, d.x, y, d.z - 55 * (1 - ease(edge)) + 5 * sin(y * .045) - 26 * flat, d.back and 270 or 90, 4 * sin(bus.now * 3 + d.u * 9), (d.back and 1 or -1) * 88 * flat)
    end
  end
  C.reset = function() C.score, C.closed = 0, 0 end
  C.nap, C.x, C.y = 0.3, at.X, at.Y
  R.parts[#R.parts+1] = C
end

---------------------------------------------------------------- 7. the hungry funhouse
setup[#setup+1] = function()
  local C = {mode = "idle", t = 0, wait = 9, len = 0, eaten = 0}
  R.funhouse = C
  local at, yaw, big = spot(L.funhouse), L.funhouse[3], L.funhouse[4] or 1
  local a = rad(yaw)
  local cx, cy = cos(a), sin(a)
  local MAX = 470
  local tongue, eyes = toy(R.free, "tongue"), toy(R.still, "fun_eyes", at, yaw)
  size(eyes, big) show(tongue, false) show(eyes, false)
  local root = ahead(at, yaw, 40 * big, 0, 6)
  local function on_it(x, y, l) local f, s = (x - root.X) * cx + (y - root.Y) * cy, (y - root.Y) * cx - (x - root.X) * cy return f > -10 and f < l and abs(s) < 82, f, s end
  C.go = function() C.mode, C.t = "laugh", 0 end
  C.step = function(dt)
    C.t = C.t + dt
    if C.mode == "idle" then
      C.wait = C.wait - dt
      if C.wait <= 0 then
        local n = 0 for _, e in ipairs(alive) do if on_it(e.x, e.y, MAX) then n = n + 1 end end
        if n >= 2 then C.go() else C.wait = .4 end
      end
    elseif C.mode == "laugh" then
      show(eyes, floor(C.t * 10) % 2 == 0)
      if floor(C.t * 4) ~= C.k then C.k = floor(C.t * 4) ui.pop(ahead(at, yaw, 60, rnd(-90, 90), 260), "HA!", {size = 34 + 4 * C.k, color = ui.RED, seconds = .8}) snd("Zombie/ZombieLungeLowPitch_meta", at, .9, .8 + .1 * C.k) end
      if not C.w then C.w = danger.warn({at = {X = root.X, Y = root.Y, Z = UNDER}, yaw = yaw, length = MAX, width = 150}, 1.15, {owner = "carnival", color = {1, .2, .3}}) end
      if C.t > 1.15 then C.mode, C.t, C.w, C.got = "out", 0, nil, 0 show(eyes, true) show(tongue, true) snd("ZombieSpit/ZombieSpit_Launch_Meta", at) end
    else
      if C.mode == "out" then C.len = MAX * ease(C.t / .28) if C.t > .5 then C.mode, C.t = "in", 0 end
      elseif C.mode == "in" then C.len = MAX * (1 - ease(C.t / 1.5)) if C.t > 1.55 then C.mode, C.t = "chew", 0 show(tongue, false) end
      elseif C.mode == "chew" then
        show(eyes, floor(C.t * 14) % 2 == 0)
        if C.t > .9 then
          C.mode, C.t, C.wait = "idle", 0, 22 + rnd() * 10 show(eyes, false)
          local m = ahead(at, yaw, 90, 0, 90)
          fx.burst(m, {shape = {"puff", "puff2"}, colors = {{.35, .55, .20}, {.45, .62, .28}}, count = 12, clump = 3, size = {50, 100}, dir = {X = cx, Y = cy, Z = .4}, spread = .4, speed = {200, 420}, gravity = -60, drag = 2, life = {.8, 1.4}, grow = .8})
          if C.got > 0 then fx.burst(m, {preset = "bones", count = 6 + 3 * C.got, dir = {X = cx, Y = cy, Z = .8}, spread = .5, speed = {350, 700}}) end
          ui.pop(m, C.got > 0 and "BUUURP!" or "HMPF.", {size = 44, color = ui.GREEN, seconds = 1.4}) snd("ZombieSpit/ZombieGurgle_LowFrequency_Meta", at)
        end
      end
      if C.mode == "in" or C.mode == "out" then
        size(tongue, max(.01, C.len / 100), 1.25, 1) -- the model is 1 m long
        putw(tongue, root.X, root.Y, root.Z, yaw, 0, 2 * sin(C.t * 20))
        for key, f in pairs(busy) do if f.lick then
          local q = f.z:IsValid() and f.z.ZombieState == 2 and f.z:K2_GetActorLocation()
          if q then
            f.lick = min(f.lick, max(20, C.len - 40))
            local w = ahead(root, yaw, f.lick, f.side * min(1, f.lick / 160), 0)
            f.z.CharacterMovement:StopMovementImmediately()
            f.z:K2_SetActorLocation({X = w.X, Y = w.Y, Z = q.Z}, false, {}, true)
            if f.lick < 45 then
              busy[key] = nil C.got, C.eaten = C.got + 1, C.eaten + 1 count("funhouse")
              kill(f.z, "explode") fx.burst({X = w.X, Y = w.Y, Z = 90}, {preset = "gore", count = 10}) snd("Zombie/ZombieBite_Meta", at) zcore.camera.shake(.4, .2)
              ui.pop({X = w.X, Y = w.Y, Z = 160}, "CHOMP!", {size = 34, color = ui.RED})
            end
          end
        end end
        if C.mode == "out" or C.t < .3 then for _, e in ipairs(near(root.X + cx * 240, root.Y + cy * 240, 340)) do
          local ok, f, s = on_it(e.x, e.y, C.len + 20)
          local rec = ok and zombies.record(e.z)
          if ok and not (rec and (rec.boss or rec.def.on_kill)) and not e.z.IsMiniBoss then busy[e.a] = {z = e.z, t = 0, held = true, lick = max(50, f), side = s} end
        end end
        for _, p in ipairs(danger.players()) do
          local l = p:K2_GetActorLocation()
          local ok, f = on_it(l.X, l.Y, C.len + 10)
          if ok and l.Z < 150 then
            if f < 70 and C.mode == "in" then
              if hurt_player(p, .18, root, 0) then ui.pop(p, "BLEH!", {size = 40, color = ui.RED}) fly_player(p, ahead(at, yaw, 620, rnd(-120, 120)), .7, 160) end
            elseif C.mode == "in" then p:K2_SetActorLocation({X = l.X - cx * 420 * dt, Y = l.Y - cy * 420 * dt, Z = l.Z}, true, {}, false) end
          end
        end
      end
    end
  end
  C.reset = function() C.mode, C.wait, C.w = "idle", 9, nil show(tongue, false) show(eyes, false) end
  R.parts[#R.parts+1] = C
end

---------------------------------------------------------------- 8. showtime
setup[#setup+1] = function()
  local C = {left = 0, wait = 0, cash = 0, every = 0}
  R.show = C
  local at, turn = spot(L.stage_pad), (L.stage[3] or 180) - 180
  local star = pad{at = at, wait = .8, ready = function() return C.left <= 0 and C.wait <= 0 end}
  C.go = function()
    C.left, C.wait, C.cash, C.every = 38, 95, 0, 0
    ui.banner("SHOWTIME!", "Twice the crowd. Twice the money.", {color = ui.GOLD})
    snd("Applause/Applause_Meta", nil, 1) snd("Weather/Thunder_Meta", nil, .6)
    for i = 0, 7 do bus.after(i * .16, function() if R.map then fx.burst(ahead(at, turn, 60, -190 + (i % 4) * 126, 90 - at.Z), {shape = {"star5", "note"}, colors = PARTY, glow = 2.5, count = 14, clump = 3, size = {18, 38}, dir = {X = -.2 * cos(rad(turn)), Y = -.2 * sin(rad(turn)), Z = 1}, spread = .45, speed = {450, 800}, gravity = 750, life = {.8, 1.4}}) end end) end
    bus.emit("carnival_show", true)
  end
  star.who = C.go
  local cast = {"carnival_stilts", "carnival_car", "carnival_mime", "carnival_strongman", "carnival_dog", "carnival_sad"}
  C.step = function(dt)
    if C.left <= 0 then C.wait = C.wait - dt return end
    C.left, C.every = C.left - dt, C.every - dt
    if floor(C.left * 5) ~= C.k then C.k = floor(C.left * 5) fx.burst(ahead(at, turn, 95, rnd(-90, 90), 330 - at.Z), {shape = "note", colors = PARTY, glow = 2, count = 1, size = {26, 44}, speed = {40, 110}, up = 2, gravity = -90, life = {1, 1.6}, spin = {-40, 40}}) end
    if C.every <= 0 and host() and #alive < 26 then
      C.every = 1.15
      local l = UEHelpers.GetPlayer():K2_GetActorLocation()
      local n = rnd() < .45 and cast[rnd(#cast)] or nil
      local a = rnd() * 6.28
      local m, w = maps.at(L.center[1], L.center[2]), {X = l.X + cos(a) * 850, Y = l.Y + sin(a) * 850, Z = l.Z}
      local out = sqrt(dist2(w.X, w.Y, m.X, m.Y)) / (L.slice * 500)
      if out > 1 then w.X, w.Y = m.X + (w.X - m.X) / out, m.Y + (w.Y - m.Y) / out end
      if n and zombies.types[n] then zombies.spawn(n, w) else R.extra(w) end
    end
    if C.left <= 0 then
      ui.banner("The crowd goes mild.", "The show earned you an extra " .. money.text(C.cash), {color = ui.ORANGE}) snd("Applause/Applause_Meta", nil, .7)
      bus.emit("carnival_show", false)
    end
  end
  bus.on("kill", function(rec) if R.show == C and C.left > 0 and maps.here() == ID and rec.z:IsValid() then
    local m = rec.z.MoneyRange
    local n = max(5, floor((m.X + m.Y) / 2 + .5))
    C.cash = C.cash + n money.add(n)
    if #alive < 40 then ui.pop(rec.z, "+" .. money.text(n), {size = 26, color = ui.GREEN}) end
  end end)
  C.reset = function() C.left, C.wait = 0, 0 end
  R.parts[#R.parts+1] = C
end
-- one more of the game's own zombies, out of the ground at that place
function R.extra(w)
  local g, p = UEHelpers.GetGameModeBase(), UEHelpers.GetPlayer()
  local free
  local kind = ({"Basic", "Basic", "Basic", "Fast", "Fast", "Slow", "Spitter"})[rnd(7)]
  g[kind .. "Zombies"].PoolArray:ForEach(function(_, e) local z = e:get() if z:IsValid() and z.ZombieState == 0 then free = z return true end end)
  if free then free:Spawn(w, p, 1.0, g.DifficultyLevel, false) end
end

---------------------------------------------------------------- 9. bumper cars
setup[#setup+1] = function()
  local C = {cars = {}, hits = 0}
  R.bumpers = C
  local A = L.arena                                                         -- {c, r, yaw, wide, deep}: the cars think in the hall's own frame, home() and world() translate
  local hall = spot({A.c, A.r})
  local x1, y1 = A.deep * 250 - 105, A.wide * 250 - 105
  local x0, y0 = -x1, -y1
  local ca, sa = cos(rad(A.yaw)), sin(rad(A.yaw))
  local function home(x, y) x, y = x - hall.X, y - hall.Y return x * ca + y * sa, y * ca - x * sa end
  local function world(x, y, z) return {X = hall.X + x * ca - y * sa, Y = hall.Y + x * sa + y * ca, Z = z or FLOOR} end
  toy(R.still, "arena_sign", world(A.deep * 250, 0), A.yaw + 180)
  local posts = {} for _, c in ipairs(L.crates) do local q = spot(c) local x, y = home(q.X, q.Y) if abs(x) < x1 and abs(y) < y1 then posts[#posts+1] = {x = x, y = y, r = 125} end end
  for i, n in ipairs({"a", "b", "c", "d"}) do C.cars[i] = {t = toy(R.free, "bumper_" .. n), x = x0 + (x1 - x0) * (i % 2 == 0 and .2 or .8), y = y0 + (y1 - y0) * (i / 4 - .12), yaw = i * 97, v = 200, back = 0, lean = 0, turn = 0, think = 0} end
  local function inside(x, y) return x > x0 - 70 and x < x1 + 70 and y > y0 - 70 and y < y1 + 70 end
  C.step = function(dt)
    local guests = {}
    for _, e in ipairs(alive) do if not busy[e.a] then local x, y = home(e.x, e.y) if inside(x, y) then guests[#guests+1] = {e = e, a = e.a, x = x, y = y} end end end
    local pl = {}
    for _, p in ipairs(danger.players()) do local l = p:K2_GetActorLocation() local x, y = home(l.X, l.Y) if inside(x, y) and l.Z < 180 then pl[#pl+1] = {p = p, x = x, y = y} end end
    for i, u in ipairs(C.cars) do
      u.think, u.back = u.think - dt, max(0, u.back - dt)
      local aim
      for _, e in ipairs(guests) do local d = dist2(e.x, e.y, u.x, u.y) if not busy[e.a] and (not aim or d < aim[3]) then aim = {e.x, e.y, d} end end
      if not aim and i % 2 == 0 and pl[1] then aim = {pl[1].x, pl[1].y} end
      if aim and u.back == 0 then local d = (deg(atan(aim[2] - u.y, aim[1] - u.x)) - u.yaw + 540) % 360 - 180 u.turn = max(-190, min(190, d * 5))
      elseif u.think <= 0 then u.think, u.turn = .5 + rnd(), rnd(-95, 95) end
      local want = u.back > 0 and -230 or aim and 640 or 330
      u.v = u.v + (want - u.v) * min(1, dt * (u.back > 0 and 9 or 2.2))
      u.yaw = u.yaw + u.turn * dt * (u.back > 0 and .4 or 1)
      local r = rad(u.yaw)
      u.x, u.y = u.x + cos(r) * u.v * dt, u.y + sin(r) * u.v * dt
      local bump
      local function bounce(nx, ny) -- turn away from a wall
        local vx, vy = cos(r), sin(r)
        local d = vx * nx + vy * ny
        if d < 0 and u.v > 0 then u.yaw = deg(atan(vy - 2 * d * ny, vx - 2 * d * nx)) bump = true end
      end
      if u.x < x0 then u.x = x0 bounce(1, 0) elseif u.x > x1 then u.x = x1 bounce(-1, 0) end
      if u.y < y0 then u.y = y0 bounce(0, 1) elseif u.y > y1 then u.y = y1 bounce(0, -1) end
      for _, q in ipairs(posts) do local dx, dy = u.x - q.x, u.y - q.y local d = sqrt(dx * dx + dy * dy) if d < q.r then dx, dy = dx / max(d, 1), dy / max(d, 1) u.x, u.y = q.x + dx * q.r, q.y + dy * q.r bounce(dx, dy) end end
      for j = i + 1, 4 do
        local w = C.cars[j]
        local dx, dy = w.x - u.x, w.y - u.y
        local d = sqrt(dx * dx + dy * dy)
        if d < 158 then
          dx, dy = dx / max(d, 1), dy / max(d, 1)
          local k = (158 - d) / 2
          u.x, u.y, w.x, w.y = u.x - dx * k, u.y - dy * k, w.x + dx * k, w.y + dy * k
          if u.back == 0 and w.back == 0 then
            u.back, w.back, u.lean, w.lean = .35, .35, 1, 1
            u.think, w.think, u.turn, w.turn = .8, .8, rnd() < .5 and 170 or -170, rnd() < .5 and 170 or -170
            local m = world((u.x + w.x) / 2, (u.y + w.y) / 2, 60) fx.burst(m, {preset = "stars", count = 4, rank = .6}) snd("BaseballBat/BaseballBat_Hit_Meta", m, .35, 1.5)
          end
        end
      end
      if bump then u.lean = 1 u.think = 0 end
      if u.v > 200 then for _, e in ipairs(guests) do if not busy[e.a] and dist2(e.x, e.y, u.x, u.y) < 108 * 108 then
        local way, w = rad(u.yaw + A.yaw), world(e.x, e.y, 90)
        if fling(e.e, cos(way) * 640 + rnd(-160, 160), sin(way) * 640 + rnd(-160, 160), 620 + rnd() * 260, "bumper") then
          C.hits = C.hits + 1 u.back, u.lean = .22, 1
          fx.burst(w, {preset = "stars", count = 8}) snd("BaseballBat/BaseballBat_Hit_Meta", w, .9)
          if C.hits % 3 == 1 then ui.pop({X = w.X, Y = w.Y, Z = 120}, ({"BONK!", "HONK!", "OOPS!", "NO BRAKES!"})[rnd(4)], {size = 32}) end
        end
      end end end
      for _, q in ipairs(pl) do if u.back == 0 and dist2(q.x, q.y, u.x, u.y) < 102 * 102 then
        u.back, u.lean = .5, 1
        if hurt_player(q.p, .05, world(u.x, u.y), 800) then ui.pop(q.p, "HONK!", {size = 36}) zcore.camera.shake(.6, .2) end
      end end
      u.lean = max(0, u.lean - dt * 2.4)
      local m = world(u.x, u.y)
      putw(u.t, m.X, m.Y, FLOOR + 3, u.yaw + A.yaw, -9 * u.lean * sin(u.lean * 7), 5 * sin(u.lean * 16) * u.lean - u.turn * .03)
      if rnd() < dt * .7 then local w = ahead(m, u.yaw + A.yaw, -66, 0, 183) fx.burst(w, {preset = "zap", count = 3, size = {14, 28}, rank = .5}) end
    end
  end
  C.reset = function() end
  C.nap, C.x, C.y = 0.04, hall.X, hall.Y
  R.parts[#R.parts+1] = C
end

---------------------------------------------------------------- 10. what lives in the cages
setup[#setup+1] = function()
  R.cages = {}
  for i, w in ipairs(L.cages) do -- {column, row, the way its open side looks, scale, model of the arm}
    local C = {mode = "idle", t = 0, wait = 2 + i, hits = 0}
    R.cages[i] = C
    local at, yaw, k = spot(w), w[3], w[4]
    local arm = toy(R.free, w[5])
    local a = rad(yaw)
    local cx, cy, LONG = cos(a), sin(a), 105 * k + 250
    local function pose(out, turn) size(arm, .5 + .75 * out, 1.1, 1.1) local q = ahead(at, yaw, (-20 + 85 * out) * k, (i % 2 == 0 and 40 or -40) * (1 - out), (132 - 20 * out) * k) putw(arm, q.X, q.Y, q.Z, yaw + turn, -4 - 17 * out) end
    pose(0, 0)
    local function inside(x, y, more) local f, s = (x - at.X) * cx + (y - at.Y) * cy, (y - at.Y) * cx - (x - at.X) * cy return f > 40 and f < LONG + (more or 0) and abs(s) < 105 end
    local function prey() for _, e in ipairs(alive) do if abs(e.x - at.X) < 600 and inside(e.x, e.y) then return true end end for _, p in ipairs(danger.players()) do local l = p:K2_GetActorLocation() if inside(l.X, l.Y) then return true end end end
    C.go = function() C.mode, C.t = "growl", 0 danger.warn({at = {X = at.X + cx * 70 * k, Y = at.Y + cy * 70 * k, Z = UNDER}, yaw = yaw, length = LONG - 70 * k, width = 200}, .85, {color = {.35, .8, .15}, owner = "carnival"}) snd("Zombie/ZombieLungeLowPitch_meta", at, .9, .6) end
    C.step = function(dt)
      C.t = C.t + dt
      if C.mode == "idle" then C.wait = C.wait - dt if C.wait <= 0 then if prey() then C.go() else C.wait = .25 end end
      elseif C.mode == "growl" then
        pose(.12 * abs(sin(C.t * 16)), 5 * sin(C.t * 40))
        if C.t > .85 then C.mode, C.t = "swipe", 0
          snd("IceSword/IceSwordSwing_Meta", at, 1, .8) scan(true)
          for _, e in ipairs(near(at.X + cx * LONG / 2, at.Y + cy * LONG / 2, LONG)) do if inside(e.x, e.y, 20) and fling(e, cx * 420 - cy * 420, cy * 420 + cx * 420, 620 + rnd() * 160, "cage") then C.hits = C.hits + 1 fx.burst({X = e.x, Y = e.y, Z = 90}, {preset = "stars", count = 6}) end end
          for _, p in ipairs(danger.players()) do local l = p:K2_GetActorLocation() if inside(l.X, l.Y) and hurt_player(p, .12, at, 900) then ui.pop(p, ({"BAD KITTY!", "NO PETTING!"})[i % 2 + 1], {size = 36, color = ui.RED}) zcore.camera.shake(1, .3) end end
        end
      elseif C.mode == "swipe" then
        local u = min(1, C.t / .30) pose(min(1, C.t / .09), -38 + 76 * ease(u))
        if C.t > .42 then C.mode, C.t = "back", 0 end
      else
        pose(1 - ease(C.t / .5), 38 * (1 - ease(C.t / .5)))
        if C.t > .5 then C.mode, C.wait = "idle", 5 + rnd() * 3 pose(0, 0) end
      end
    end
    C.reset = function() C.mode, C.wait = "idle", 3 pose(0, 0) end
    R.parts[#R.parts+1] = C
  end
end

---------------------------------------------------------------- 11. popcorn: even the dead stop for a snack
setup[#setup+1] = function()
  local C = {mode = "idle", t = 0, piles = {}, eating = {}, fed = {}, ate = 0}
  R.popper = C
  local at, big = spot(L.popper), L.popper[4]
  local sw = spot(L.popper_switch)
  toy(R.still, "target", sw, L.popper_switch[3])
  C.go = function() if C.mode == "idle" then C.mode, C.t, C.n = "pop", 0, 0 ui.pop({X = at.X, Y = at.Y, Z = 460}, "FREE POPCORN!", {size = 38, seconds = 1.6, color = ui.GOLD}) end end
  bullseye({X = sw.X, Y = sw.Y, Z = sw.Z + 158}, L.popper_switch[3], 48, function() return C.mode == "idle" end, C.go)
  local N = 16
  for i = 1, N do C.piles[i] = {t = toy(R.free, "popped")} show(C.piles[i].t, false) end
  local KERNEL = {{.62, .54, .30}, {.66, .62, .48}, {.58, .48, .22}}
  local function free_place(k) -- in a widening spiral around the machine, never inside something
    for n = 0, 9 do
      local a, r = k * 2.4 + n * .5, 230 + 620 * sqrt(k / N)
      local x, y, ok = at.X + cos(a) * r, at.Y + sin(a) * r, true
      for _, b in ipairs(R.blocks) do if dist2(b.x, b.y, x, y) < (b.r + 40) ^ 2 then ok = false break end end
      if ok and dist2(x, y, spot(L.center).X, spot(L.center).Y) < (L.slice * 500) ^ 2 then return x, y end
    end
  end
  local function done(e) if e.z:IsValid() then e.z.CharacterMovement.MaxWalkSpeed = e.v end end
  C.step = function(dt)
    if C.mode == "idle" then return end
    C.t = C.t + dt
    if C.mode == "pop" then
      if floor(C.t * 14) ~= C.k then C.k = floor(C.t * 14) fx.burst({X = at.X, Y = at.Y, Z = FLOOR + 215 * big}, {shape = {"puff", "puff2"}, colors = KERNEL, count = 5, size = {18, 34}, speed = {380, 760}, up = 1.6, gravity = 900, life = {.9, 1.5}, spin = {-400, 400}}) end
      if floor(C.t * 7) ~= C.s then C.s = floor(C.t * 7) snd("Grenade/GrenadeBounceMeta", at, .5, 1.6 + rnd() * .5) end
      if C.n < N and C.t > .35 + C.n * .11 then
        C.n = C.n + 1
        local q = C.piles[C.n]
        q.x, q.y = free_place(C.n)
        if q.x then q.left = 11 putw(q.t, q.x, q.y, FLOOR + 3, rnd() * 360) size(q.t, 1.5) show(q.t, true) fx.burst({X = q.x, Y = q.y, Z = FLOOR + 10}, {shape = "puff", colors = KERNEL, count = 4, size = {14, 24}, speed = {120, 260}, up = 1.5, gravity = 700, life = {.4, .7}}) end
      end
      if C.t > 2.6 then C.mode, C.t = "feast", 0 end
    end
    local any = false
    for _, q in ipairs(C.piles) do if q.left then
      any = true q.left = q.left - dt
      if q.left <= 0 then q.left = nil show(q.t, false) fx.burst({X = q.x, Y = q.y, Z = FLOOR + 8}, {preset = "dust", count = 2})
      elseif host() then for _, e in ipairs(near(q.x, q.y, 105)) do if not C.eating[e.a] and not C.fed[e.a] then
        local rec = zombies.record(e.z)
        if not (rec and rec.boss) and not e.z.IsMiniBoss then C.eating[e.a] = {z = e.z, v = e.z.CharacterMovement.MaxWalkSpeed, left = 5.5, say = rnd() * .8} e.z.CharacterMovement.MaxWalkSpeed = 3 C.ate = C.ate + 1 end
      end end end
    end end
    for a, e in pairs(C.eating) do
      e.left, e.say = e.left - dt, e.say - dt
      if not e.z:IsValid() or e.z.ZombieState ~= 2 or e.left <= 0 then done(e) C.eating[a], C.fed[a] = nil, true
      elseif e.say <= 0 then e.say = 1.6 + rnd() ui.pop(e.z, ({"NOM", "CRUNCH", "MMM", "NOM NOM"})[rnd(4)], {size = 24, seconds = .8}) fx.burst(e.z, {shape = "puff", colors = KERNEL, count = 3, size = {8, 14}, speed = {60, 160}, up = 1, gravity = 600, life = {.4, .7}}) end
    end
    if C.mode == "feast" and not any and next(C.eating) == nil then C.mode, C.fed = "rest", {} C.t = 0 end
    if C.mode == "rest" and C.t > 16 then C.mode = "idle" end
  end
  C.reset = function() for a, e in pairs(C.eating) do done(e) C.eating[a] = nil end C.mode, C.fed = "idle", {} for _, q in ipairs(C.piles) do q.left = nil show(q.t, false) end end
  R.parts[#R.parts+1] = C
end

---------------------------------------------------------------- 12. jack in the box
setup[#setup+1] = function()
  R.jacks = {}
  for i, w in ipairs(L.jacks) do
    local at, yaw, k = spot(w), w[3], w[4] or 1
    local C = {mode = "idle", t = 0, wait = i, hits = 0}
    R.jacks[i] = C
    local lid, pop = toy(R.free, "jack_lid"), toy(R.free, "jack_pop")
    size(lid, k) show(pop, false)
    local hinge = ahead(at, yaw, -61 * k, 0, 111 * k)
    local function pose(open, up, lean) putw(lid, hinge.X, hinge.Y, hinge.Z, yaw, 118 * open) if up > 0 then size(pop, k, k, k * max(.05, up)) putw(pop, at.X, at.Y, at.Z + 84 * k, yaw, lean or 0) end show(pop, up > 0) end
    pose(0, 0)
    local function close(r) for _, e in ipairs(alive) do if dist2(e.x, e.y, at.X, at.Y) < r * r then return true end end for _, p in ipairs(danger.players()) do local l = p:K2_GetActorLocation() if dist2(l.X, l.Y, at.X, at.Y) < r * r then return true end end end
    C.go = function() C.mode, C.t = "rattle", 0 danger.warn({at = {X = at.X, Y = at.Y, Z = UNDER}, radius = 215}, .7, {color = {.7, .25, 1}, owner = "carnival"}) end
    C.step = function(dt)
      C.t = C.t + dt
      if C.mode == "idle" then C.wait = C.wait - dt if C.wait <= 0 then if close(170) then C.go() else C.wait = .2 end end
      elseif C.mode == "rattle" then
        pose(.09 * abs(sin(C.t * 34)), 0)
        if floor(C.t * 7) ~= C.k then C.k = floor(C.t * 7) snd("CoinPickup/CoinPickup_Meta", at, .4, .5 + .1 * C.k) end
        if C.t > .7 then
          C.mode, C.t = "out", 0 snd("Zombie/ZombieLungeLowPitch_meta", at, 1, 1.7) ui.pop({X = at.X, Y = at.Y, Z = 330}, ({"BOO!", "PEEKABOO!", "SURPRISE!"})[rnd(3)], {size = 44, color = ui.GOLD, seconds = 1})
          fx.burst({X = at.X, Y = at.Y, Z = 130}, {shape = "star5", colors = PARTY, glow = 2, count = 14, clump = 3, size = {16, 30}, speed = {220, 520}, gravity = 600, life = {.6, 1.1}})
          C.hits = C.hits + bang(at, 215, "jack", {shake = .5})
          for _, p in ipairs(danger.players()) do local l = p:K2_GetActorLocation() if dist2(l.X, l.Y, at.X, at.Y) < 215 * 215 then hurt_player(p, .06, at, 1000) end end
        end
      elseif C.mode == "out" then
        pose(min(1, C.t / .1), min(1, C.t / .13) * (1 + .35 * cos(min(C.t, 2) * 17) * math.exp(-C.t * 3.2)), 13 * sin(C.t * 9) * math.exp(-C.t * 1.1))
        if C.t > 2.4 then C.mode, C.t = "in", 0 end
      else
        local u = ease(C.t / .6) pose(1 - u, 1 - u)
        if C.t > .6 then C.mode, C.wait = "idle", 8 + rnd() * 5 pose(0, 0) end
      end
    end
    C.reset = function() C.mode, C.wait = "idle", 2 pose(0, 0) end
    R.parts[#R.parts+1] = C
  end
end

---------------------------------------------------------------- the painted ground, and starting and stopping
local WIDE = {big_top = 540, carousel_base = 285, funhouse = 265, stage = 210, cannon = 110, gallery = 190, strength = 60, fortune = 130, tickets = 120, hotdogs = 120, prizes = 120, masks = 120, hoops = 120,
  darts = 120, cans = 120, candy = 120, lemonade = 120, cage = 165, cage_b = 165, popper = 125, table_burger = 160, table_cola = 160, table_shade = 160, fries = 115, icecream = 60, caravan = 175, covered = 115,
  campfire = 70, cage_small = 70, hay = 55, mirror = 65, jack_box = 65, blocks = 105, podium = 78, trunk = 80, shots = 80, tires = 115, cabin = 75, rope = 60, target = 40}
local UP = {X = 0, Y = 0, Z = 1}
local function round_mesh(name, picture, up, m)
  m.name = name
  local q = assets.build(R.map.ground, m, assets.material(R.map.ground, assets.texture(pack.art("map/" .. picture))))
  q:SetCastShadow(false)
  q:K2_SetWorldLocationAndRotation(maps.at(L.center[1], L.center[2], FLOOR + up), {Pitch = 0, Yaw = 0, Roll = 0}, false, {}, true)
  return q
end
local function plan_uv(x, y) return {X = y / 500, Y = -x / 500} end                        -- one picture per tile, upright on the map
local function pie(r0, r1, from, to) -- a slice of a ring between two angles (0 = up, clockwise)
  local v, n, uv, t, k = {}, {}, {}, {}, max(2, floor(abs(to - from) / 3))
  for i = 0, k do local a = rad(from + (to - from) * i / k) for _, r in ipairs({r0, r1}) do local x, y = cos(a) * r, sin(a) * r v[#v+1], n[#n+1], uv[#uv+1] = {X = x, Y = y, Z = 0}, UP, plan_uv(x, y) end end
  for i = 0, k - 1 do for _, j in ipairs({0, 1, 3, 0, 3, 2, 0, 3, 1, 0, 2, 3}) do t[#t+1] = i * 2 + j end end
  return {name = "carnival_pie", v = v, n = n, uv = uv, t = t}
end
local function plate(radius) -- a round picture
  local v, n, uv, t, k = {{X=0,Y=0,Z=0}}, {UP}, {{X=.5,Y=.5}}, {}, 72
  for i = 0, k do local a = i / k * 2 * pi local x, y = cos(a), sin(a) v[#v+1], n[#n+1], uv[#uv+1] = {X = x * radius, Y = y * radius, Z = 0}, UP, {X = .5 + y * .5, Y = .5 - x * .5} end
  for i = 1, k do for _, o in ipairs({0, i, i + 1, 0, i + 1, i}) do t[#t+1] = o end end
  return {name = "carnival_plate", v = v, n = n, uv = uv, t = t}
end
local function slab(x0, x1, w) -- a straight path along the map's up direction
  local v, n, uv, t = {}, {}, {}, {}
  for _, q in ipairs({{x0, -w}, {x1, -w}, {x1, w}, {x0, w}}) do v[#v+1], n[#n+1], uv[#uv+1] = {X = q[1], Y = q[2], Z = 0}, UP, plan_uv(q[1], q[2]) end
  for _, j in ipairs({0, 1, 2, 0, 2, 3, 0, 2, 1, 0, 3, 2}) do t[#t+1] = j end
  return {name = "carnival_slab", v = v, n = n, uv = uv, t = t}
end
local function rim(p, wide, high, skip) -- a wooden board along a closed line {{x, y}..}, on its outer side; skip(x, y) = leave a gap here
  local v, n, uv, t, m, run = {}, {}, {}, {}, #p, 0
  local out = {}
  for i = 1, m do
    local a, b = p[(i - 2) % m + 1], p[i % m + 1]
    local dx, dy = b[1] - a[1], b[2] - a[2] local k = max(1e-6, sqrt(dx * dx + dy * dy))
    out[i] = {-dy / k, dx / k}
  end
  local area = 0 for i = 1, m do local a, b = p[i], p[i % m + 1] area = area + a[1] * b[2] - b[1] * a[2] end
  local way = area > 0 and -1 or 1
  for i = 1, m do
    local j = i % m + 1
    local a, b, oa, ob = p[i], p[j], out[i], out[j]
    local len = sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
    local a2, b2 = {a[1] + oa[1] * way * wide, a[2] + oa[2] * way * wide}, {b[1] + ob[1] * way * wide, b[2] + ob[2] * way * wide}
    local function quad(q1, z1, q2, z2, q3, z3, q4, z4, nx, ny, nz, v0, v1)
      local f = #v
      for c, q in ipairs({{q1, z1, run, v0}, {q2, z2, run + len, v0}, {q3, z3, run + len, v1}, {q4, z4, run, v1}}) do v[f+c], n[f+c], uv[f+c] = {X = q[1][1], Y = q[1][2], Z = q[2]}, {X = nx, Y = ny, Z = nz}, {X = q[3] / 100, Y = q[4]} end
      for _, o in ipairs({0, 1, 2, 0, 2, 3, 0, 2, 1, 0, 3, 2}) do t[#t+1] = f + o end
    end
    if not (skip and skip((a[1] + b[1]) / 2, (a[2] + b[2]) / 2)) then
    quad(a, high, b, high, b2, high, a2, high, 0, 0, 1, .1, .6)
    quad(a, 0, b, 0, b, high, a, high, -oa[1] * way, -oa[2] * way, .25, .65, .95)
    quad(a2, -3, b2, -3, b2, high, a2, high, oa[1] * way, oa[2] * way, .25, .65, .95)
    end
    run = run + len
  end
  return {name = "carnival_rim", v = v, n = n, uv = uv, t = t}
end
local function hoop(inner, outer, high, pairs_) -- a striped kerb that runs around once
  local v, n, uv, t, k = {}, {}, {}, {}, 144
  local function strip(r0, z0, r1, z1, nr, nz, v0, v1)
    local first = #v
    for i = 0, k do local a = i / k * 2 * pi local x, y = cos(a), sin(a)
      for _, q in ipairs({{r0, z0, v0}, {r1, z1, v1}}) do v[#v+1], n[#n+1], uv[#uv+1] = {X = x * q[1], Y = y * q[1], Z = q[2]}, {X = x * nr, Y = y * nr, Z = nz}, {X = i / k * pairs_, Y = q[3]} end end
    for i = 0, k - 1 do local o = first + i * 2 for _, j in ipairs({0, 1, 3, 0, 3, 2, 0, 3, 1, 0, 2, 3}) do t[#t+1] = o + j end end
  end
  strip(inner, 0, inner + 5, high, -.8, .6, 0, .14) strip(inner + 5, high, outer - 5, high, 0, 1, .14, .86) strip(outer - 5, high, outer, 0, .8, .6, .86, 1)
  return {name = "carnival_hoop", v = v, n = n, uv = uv, t = t}
end
local function ground_jobs(jobs)
  -- The library can cut any shape out of the ground, but five slices took it half a minute. A slice of a circle is only a few triangles.
  local q, e = L.square * 500, L.slice * 500
  for _, f in ipairs(L.floors) do
    jobs[#jobs+1] = function() round_mesh("carnival_floor", f[3], 2.4, pie(q - 40, e, f[1], f[2])) end
    jobs[#jobs+1] = function()
      local p, k = {}, max(2, floor((f[2] - f[1]) / 3))
      for i = 0, k do local a = rad(f[1] + (f[2] - f[1]) * i / k) p[#p+1] = {cos(a) * e, sin(a) * e} end
      for j = 7, 1, -1 do local a, r = rad(f[2]), q + 44 + (e - q - 44) * j / 8 p[#p+1] = {cos(a) * r, sin(a) * r} end
      for i = k, 0, -1 do local a = rad(f[1] + (f[2] - f[1]) * i / k) p[#p+1] = {cos(a) * (q + 44), sin(a) * (q + 44)} end      -- this end hides under the striped edge
      for j = 1, 7 do local a, r = rad(f[1]), q + 44 + (e - q - 44) * j / 8 p[#p+1] = {cos(a) * r, sin(a) * r} end
      local top, w = -(L.gate.from - L.center[2]) * 500 + L.gate.width * 110, L.gate.width * 250
      round_mesh("carnival_rim", "pave_edge_wood.jpg", 2.4, rim(p, 13, 6, function(x, y) return x < top and abs(y) < w end))
    end
  end
  jobs[#jobs+1] = function() round_mesh("carnival_square", "pave_sawdust.jpg", 3, pie(0, q + 2, 0, 360)) end
  jobs[#jobs+1] = function() round_mesh("carnival_bed", "pave_railbed.jpg", 2.4, pie((L.rail - .23) * 500, (L.rail + .23) * 500, 0, 360)) end
  jobs[#jobs+1] = function() -- the gate path: a round head, straight on over the rails and away into the forest
    local w = L.gate.width * 250
    local top, low = -(L.gate.from - L.center[2]) * 500, -(L.gate.to - L.center[2]) * 500
    local p = {{low, -w}} for i = 0, 12 do local a = pi * i / 12 p[#p+1] = {top + sin(a) * w * .55, -cos(a) * w} end p[#p+1] = {low, w}
    round_mesh("carnival_path", "pave_boards.jpg", 3.4, slab(low, top, w))
    local head = {} for i = 2, #p - 1 do head[#head+1] = p[i] end
    local v, n, uv, t = {}, {}, {}, {}
    for i, c in ipairs(head) do v[i], n[i], uv[i] = {X = c[1], Y = c[2], Z = 0}, UP, plan_uv(c[1], c[2]) end
    for i = 1, #head - 2 do for _, o in ipairs({0, i, i + 1, 0, i + 1, i}) do t[#t+1] = o end end
    round_mesh("carnival_path_head", "pave_boards.jpg", 3.4, {name = "x", v = v, n = n, uv = uv, t = t})
    round_mesh("carnival_path_rim", "pave_edge_wood.jpg", 3.4, rim(p, 13, 5))
  end
  jobs[#jobs+1] = function() round_mesh("carnival_edge", "pave_edge_candy.jpg", 2, hoop(L.square * 500 - 8, L.square * 500 + 56, 13, 26)) end
  jobs[#jobs+1] = function() R.disc = round_mesh("carnival_disc", "disc.jpg", 4.2, plate(L.disc * 500)) end           -- a hair above the sawdust, and a component of its own so that it can turn
  jobs[#jobs+1] = function()
    for _, l in ipairs(L.lights) do
      local c = R.map.ground:AddComponentByClass(StaticFindObject("/Script/Engine.PointLightComponent"), true, IDENT, false)
      c:SetMobility(2) c:SetCastShadows(false) c:SetAttenuationRadius(l[5]) c:SetLightColor({R = l[4][1], G = l[4][2], B = l[4][3], A = 1}, false) c:SetIntensity(l[6] * (assets.lamp_power or 6000))
      c:K2_SetWorldLocation(maps.at(l[1], l[2], FLOOR + l[3]), false, {}, true)
    end
  end
end
-- Zombies walk straight at you, and straight into the back of a tent if you stand before it. Whoever has something big in the way gets
-- pushed along its side, towards the end that is nearer to you. Without this they would lean against the big top all night.
local function way_round(dt)
  if R.no_detour or not host() then return end
  local pl = {} for i, p in ipairs(danger.players()) do local l = p:K2_GetActorLocation() pl[i] = {l.X, l.Y} end
  if not pl[1] then return end
  R.odd = 1 - (R.odd or 0) dt = dt * 2                                      -- half of them per frame, twice the way
  for i, e in ipairs(alive) do local here = i % 2 == R.odd and not busy[e.a] and not (R.popper and R.popper.eating[e.a]) and R.bins[floor(e.x / 500) * 4096 + floor(e.y / 500)] if here then for _, b in ipairs(here) do
    local dx, dy = b.x - e.x, b.y - e.y
    local d = sqrt(dx * dx + dy * dy)
    if d < b.r + 110 and d > 1 and e.z:IsValid() and e.z.ZombieState == 2 then
      local best, bd = pl[1], 1e18
      for _, q in ipairs(pl) do local k = dist2(q[1], q[2], e.x, e.y) if k < bd then best, bd = q, k end end
      local far = sqrt(bd)
      local px, py = (best[1] - e.x) / max(1, far), (best[2] - e.y) / max(1, far)
      local along, aside = dx * px + dy * py, abs(dx * py - dy * px)
      if along > 0 and far > along and aside < b.r + 30 then
        local tx, ty = -dy / d, dx / d
        local s = tx * px + ty * py
        local old = R.sides[e.a]                                             -- once on the way round one side, nobody turns back (a building that stands at an angle would hold them otherwise)
        if old and bus.now - old.t < 1.5 and bus.now >= old.t then s = old.s old.t = bus.now
        else s = abs(s) < .06 and (floor(e.a / 16) % 2 == 0 and 1 or -1) or s > 0 and 1 or -1 old = {s = s, t = bus.now, v = 60} R.sides[e.a] = old end
        local go = e.z.CharacterMovement.Velocity
        old.v = max(old.v, min(420, sqrt(go.X * go.X + go.Y * go.Y)))              -- its own pace: a shuffler must not shoot off sideways
        local l, v = e.z:K2_GetActorLocation(), old.v
        local k, off = s * v * dt, v * .5 * dt      -- off: a little away from the wall too, or a flat back holds them like glue
        e.z:K2_SetActorLocation({X = l.X + tx * k - dx / d * off, Y = l.Y + ty * k - dy / d * off, Z = l.Z}, false, {}, false)          -- no sweep: whoever already touches a wall counts as blocked in every direction
      end
      break
    end
  end end end
end
local function build(map)
  R.mid = spot(L.center)
  R.map, R.ready, R.parts, R.targets, R.pads, R.sides, R.blocks, groups, busy, flyers, pool = map, false, {}, {}, {}, {}, {}, {}, {}, {}, {}
  for _, p in ipairs(L.props) do local wide = WIDE[p[1]:match("c/(.*)")] if wide then local q = spot({p[2], p[3]}) R.blocks[#R.blocks+1] = {x = q.X, y = q.Y, r = wide * (p.scale or 1), name = p[1]} end end
  R.bins = {}                                                              -- which of them matter on which square of ground
  for _, b in ipairs(R.blocks) do local m = b.r + 115
    for i = floor((b.x - m) / 500), floor((b.x + m) / 500) do for j = floor((b.y - m) / 500), floor((b.y + m) / 500) do local k = i * 4096 + j R.bins[k] = R.bins[k] or {} table.insert(R.bins[k], b) end end end
  local jobs = {}
  ground_jobs(jobs)
  jobs[#jobs+1] = function() R.still, R.free = group(maps.origin), group(maps.origin) end
  for _, f in ipairs(setup) do jobs[#jobs+1] = f end
  local i, h = 1, nil
  h = bus.on("frame", function() -- a little per frame, so nobody notices
    if R.map ~= map or not map.ground:IsValid() then h.off() return end
    local t = os.clock()
    while jobs[i] and os.clock() - t < .006 do i = i + 1 bus.guard(nil, "carnival ride", jobs[i - 1]) end
    if not jobs[i] then h.off() flush() R.ready = true bus.log("the rides are ready") bus.emit("carnival_ready") end
  end)
end
bus.on("map_built", function(map) if map.def.id == ID then build(map) end end)
local function let_go() -- nobody stays stuck in a ride when the party is over
  for _, f in ipairs(flyers) do if f.p:IsValid() then f.p.CharacterMovement.GravityScale = 1 end end
  flyers = {}
  for a, f in pairs(busy) do upright(f) if (f.held or f.arc) and f.z:IsValid() then f.z.CharacterMovement.GravityScale = 1 end busy[a] = nil end
  if R.map and R.map.ground:IsValid() then for _, p in ipairs(R.parts) do if p.reset then bus.guard(nil, "reset", p.reset) end end flush() end
end
bus.on("map_leave", function() if R.map then let_go() end end)
bus.on("stop", let_go)
do local function forget() R.map, R.ready, busy, flyers, pool = nil, false, {}, {}, {} end bus.on("level", forget) bus.on("map_gone", function(map) if map.def.id == "carnevil" then forget() end end) end
bus.on("map_enter", function(map)
  if not (map and map.def.id == ID) then return end
  pool = {}
  bus.after(maps.no_flight and 4 or 7.5, function() if maps.here() == ID then ui.toast("WELCOME TO THE CARNEVIL", "Shoot the bullseyes. Stand on the stars. Mind the train.", {color = ui.GOLD, seconds = 5}) end end)
end)
bus.on("tick", function(dt)
  if dt <= 0 or not R.ready or maps.here() ~= ID or not R.map.ground:IsValid() then return end
  scan()
  step_flights(dt) step_flyers(dt) way_round(dt)
  R.pad_dt = (R.pad_dt or 0) + dt
  if R.pad_dt > .045 then if host() then step_pads(R.pad_dt) end R.pad_dt = 0 end
  -- a ride that nobody is near takes a nap: it wakes a few times a second and makes up for the time it slept
  local pl = {} for i, p in ipairs(danger.players()) do local l = p:K2_GetActorLocation() pl[i] = {l.X, l.Y} end
  for _, p in ipairs(R.parts) do
    local step = dt
    if p.nap and (p.mode == nil or p.mode == "idle") then
      local close = false
      for _, q in ipairs(pl) do if dist2(q[1], q[2], p.x, p.y) < (p.reach or 1950) ^ 2 then close = true break end end
      if not close then p.owed = (p.owed or 0) + dt if p.owed < p.nap then step = nil else step = p.owed p.owed = 0 end end
    end
    if step then bus.guard(p, "ride", p.step, step) end
  end
  flush()
end)
return R
