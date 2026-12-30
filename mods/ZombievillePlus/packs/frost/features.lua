-- What happens on Mount Kill-a-man-jaro. Everything that moves is a component of the map's own ground actor, so it vanishes with the map.
--   the lake    slippery for you and for them; it breaks under whoever stands on it (ice.lua)
--   avalanche   every couple of minutes down the ski run and out onto the lake, sirens, flags and a red lane first; the alpine horn (E) calls one (slide.lua)
--   snow plow   clears the road, whatever stands on it; by itself, or with E (slide.lua)
--   chair lift  never stops. E: ride over the lake, E again: jump. Its passengers drop on whoever walks below, and lose things that crack the ice
--   blizzard    you freeze unless you stay near a fire, the lodge, the sauna or the igloo, or drink something hot
--   bonfires    burn one zombie at a time       snow guns  E: slow a crowd down, then freeze it solid       cocoa  E: $250, heals and warms
--   snowmen     some of them are only waiting for you
local zcore, pack, F = ...
local bus, fx, zombies, maps, assets = zcore.bus, zcore.fx, zcore.zombies, zcore.maps, zcore.assets
local danger, ui, money, camera = zcore.danger, zcore.ui, zcore.money, zcore.camera
local UEHelpers = require("UEHelpers")
local GS = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local KMath = StaticFindObject("/Script/Engine.Default__KismetMathLibrary")
local PMC, BOX = StaticFindObject("/Script/ProceduralMeshComponent.ProceduralMeshComponent"), StaticFindObject("/Script/Engine.BoxComponent")
local IDENT = {Rotation = {X=0,Y=0,Z=0,W=1}, Translation = {X=0,Y=0,Z=0}, Scale3D = {X=1,Y=1,Z=1}}
local rad, deg, sin, cos, atan, sqrt, max, min, abs, floor, rnd, pi = math.rad, math.deg, math.sin, math.cos, math.atan, math.sqrt, math.max, math.min, math.abs, math.floor, math.random, math.pi
local L = F.L
local ID, FLOOR = L.id, L.floor
local WHITE, ICE = {{.80, .90, 1}, {.60, .74, .95}, {.95, .98, 1}}, {{.55, .80, 1}, {.80, .94, 1}, {.32, .55, .80}}
local R = {ready = false}
F.R = R
local function ease(t) t = max(0, min(1, t)) return t * t * (3 - 2 * t) end
local function host() return UEHelpers.GetGameModeBase():IsValid() end
local function here() return maps.here() == ID and R.ready end

---------------------------------------------------------------- sound: the game's own, quieter from far away
local SOUND = {Whoosh = "IceSword/IceSwordSwing_Meta", SnowballHit = "ZombieSpit/ZombieSpit_Impact_Meta", Siren = "CountdownBeep/CountdownBeep_Meta", Rumble = "Weather/Thunder_Meta", Crack = "IceSword/IceSwordHits_Meta",
  Splash = "ZombieSpit/ZombieSpit_Launch_Meta", Engine = "Helicopter/HelicopterTakeoff_Meta", Smash = "BaseballBat/BaseballBat_Hit_Meta", Cash = "CoinPickup/CoinPickup_Meta", Heal = "Medkit/MedKitHeal_Meta", Growl = "Zombie/ZombieLungeLowPitch_meta"}
F.SOUND = SOUND
function F.snd(name, at, volume, pitch)
  local n = SOUND[name]
  local s = n and StaticFindObject("/Game/Sound/" .. n .. "." .. n:match("[^/]+$"))
  local p = UEHelpers.GetPlayer()
  if not (s and s:IsValid() and p:IsValid()) then return end
  local v = volume or 1
  if at then local l = p:K2_GetActorLocation() v = v * max(0, 1 - sqrt((l.X - at.X) ^ 2 + (l.Y - at.Y) ^ 2) / 3200) end
  if v > .02 then GS:PlaySound2D(p, s, v, pitch or 1, 0, nil, nil, false) end
end
local snd = F.snd

---------------------------------------------------------------- toys: models on three common roots. put() only writes numbers, flush() moves a root's
-- children in one go, once a frame, and only if something on it was moved: 1 always on the way, 2 now and then, 3 stands still
local loc, rot, scl = {X=0,Y=0,Z=0}, {Pitch=0,Yaw=0,Roll=0}, {X=1,Y=1,Z=1}
local HUB = {chair = 1, rider = 1, rider_b = 1, bullwheel = 1, station = 3, pylon = 3, cable = 3, bonfire = 3, snowgun_base = 3, xmas_tree = 3, horn = 3, siren = 3, flagpole = 3}
local function attach(c, n) c:K2_AttachToComponent(R.hubs[n].c, FName("None"), 2, 2, 2, false) return R.hubs[n] end
local function put(t, x, y, z, yaw, pitch, roll)
  loc.X, loc.Y, loc.Z, rot.Yaw, rot.Pitch, rot.Roll = x, y, z, yaw or 0, pitch or 0, roll or 0
  t.x, t.y, t.z, t.yaw = x, y, z, yaw or 0
  for _, c in ipairs(t.parts) do c.RelativeLocation = loc c.RelativeRotation = rot end
  t.hub.moved = true
end
local function size(t, x, y, z) scl.X, scl.Y, scl.Z = x, y or x, z or x for _, c in ipairs(t.parts) do c.RelativeScale3D = scl end t.hub.moved = true end
local function flush()
  for _, h in ipairs(R.hubs) do
    if h.moved then h.moved, h.nudge = false, 1 - h.nudge scl.X, scl.Y, scl.Z = 1 + h.nudge * 1e-6, 1, 1 h.c:SetRelativeScale3D(scl) end
  end
end
local function show(t, on) if t.shown ~= on then t.shown = on for _, c in ipairs(t.parts) do if c:IsValid() then c:SetVisibility(on, false) end end end end
local function bright(t, v) for i = 2, #t.parts do local m = t.parts[i]:GetMaterial(0) if m:IsValid() then m:SetScalarParameterValue(FName("SecondaryEmissiveBoost"), v) end end end
-- toy(name, {X,Y,Z}, yaw): solid boxes and lamps of the model stay where it is built; the pictures can move
local function toy(name, at, yaw, scale)
  at = at or {X = R.o.X, Y = R.o.Y, Z = -4000}
  local parts = assets.building(R.map.ground, pack.art("map/frost_" .. name), at, yaw or 0, scale)
  local n = HUB[name] or 2
  for _, c in ipairs(parts) do attach(c, n) end
  local t = {parts = parts, shown = true, hub = R.hubs[n]}
  put(t, at.X, at.Y, at.Z, yaw)
  if scale then size(t, scale) end
  return t
end
local like                                                    -- a solid box of ours to copy the collision from
local function box(at, half, yaw)
  local c = R.map.ground:AddComponentByClass(BOX, true, {Rotation = KMath:Conv_RotatorToQuaternion({Pitch = 0, Yaw = yaw or 0, Roll = 0}), Translation = at, Scale3D = {X=1,Y=1,Z=1}}, false)
  c:SetBoxExtent(half, false)
  if like and like:IsValid() then c:SetCollisionObjectType(like:GetCollisionObjectType()) for ch = 0, 31 do c:SetCollisionResponseToChannel(ch, like:GetCollisionResponseToChannel(ch)) end end
  c:SetGenerateOverlapEvents(false) c:SetCollisionEnabled(3)
  return c
end
local function spray(at, n, sz, speed, o)
  local t = {shape = {"smoke", "puff2", "cloud"}, soft = true, fade = true, alpha = .85, glow = 1.9, colors = WHITE, count = n, clump = 4, size = sz or {40, 90}, speed = speed or {120, 380}, up = .8, gravity = 220, drag = 2.4, life = {.5, 1.1}, grow = .6, rank = .8}
  for k, v in pairs(o or {}) do t[k] = v end
  fx.burst(at, t)
end
local function lumps(at, n, sz, speed) fx.burst(at, {solid = pack.art("map/frost_chunk_snow"), count = n, size = sz or {.2, .5}, speed = speed or {250, 600}, up = 1.3, gravity = 1200, life = {.8, 1.3}, floor = at.Z, bounce = .3, rank = .8}) end

---------------------------------------------------------------- everybody on the mountain: a few looked at every frame, each of them four times a second
local Z = {}
local function thaw(e)
  if e.old and e.z:IsValid() and e.cm:IsValid() then e.cm.GroundFriction, e.cm.MaxAcceleration, e.cm.BrakingDecelerationWalking = e.old[1], e.old[2], e.old[3] end
  e.old = nil
end
local function chill(e, k) if e.z:IsValid() then e.z.CustomTimeDilation = k end e.cold = k < 1 and k or nil end
-- The ground is made of square tiles, the shore is not: whoever climbs out beyond the wall is moved inside while he is still in the ground.
local function fetch(z, q)
  local c, r = F.sheet(q.X, q.Y)
  if c > 1150 and c < 7600 and r > 1600 and r < 7450 then return q end      -- well inside, no need to measure
  local shore = F.def.exact.shore
  local far = shore(c, r)
  if far < 12 or far > 1500 then return q end
  local x, y = shore(c + 10, r) - shore(c - 10, r), shore(c, r + 10) - shore(c, r - 10)
  local l = max(.001, sqrt(x * x + y * y))
  x, y = F.world(c - x / l * (far + 80), r - y / l * (far + 80))
  local to = {X = x, Y = y, Z = q.Z}
  z:K2_SetActorLocation(to, false, {}, true)
  F.fetched = (F.fetched or 0) + 1
  return to
end
local function gone(a, e) thaw(e) if e.cold then chill(e, 1) end Z[a] = nil end
local function look_at(z, mine)
  if not z:IsValid() then return end
  local s, a = z.ZombieState, z:GetAddress()
  local e = Z[a]
  if s ~= 1 and s ~= 2 then if e then gone(a, e) end return end
  local q = z:K2_GetActorLocation()
  if mine and not (e and e.falls) then q = fetch(z, q) end
  if s == 1 then if e then gone(a, e) end return end
  if not e then e = {z = z, cm = z.CharacterMovement} Z[a] = e end
  e.x, e.y, e.pz, e.on = q.X, q.Y, q.Z, F.on_ice(q.X, q.Y)
  if e.dead and bus.now - e.dead > .6 then e.dead = nil end          -- somebody new in the same body
  if e.on and not e.old and e.cm.MaxAcceleration > 5000 then         -- the ice is slippery for them, too
    e.old = {e.cm.GroundFriction, e.cm.MaxAcceleration, e.cm.BrakingDecelerationWalking}
    e.cm.GroundFriction, e.cm.MaxAcceleration, e.cm.BrakingDecelerationWalking = .25, 850, 60
  elseif e.old and not e.on then thaw(e) end
end
local all, listed, turn = {}, -99, 0                          -- the game keeps its zombies in a pool: the list hardly ever changes
local function look_around(dt)
  if bus.now - listed > 5 or bus.now < listed then listed, all = bus.now, FindAllOf("ZombieCharacter") or {} end
  local n, mine = min(#all, math.ceil(#all * dt / .25)), host()
  for _ = 1, n do turn = turn % #all + 1 look_at(all[turn], mine) end
end
local function crowd(x, y, r) local n = 0 for _, e in pairs(Z) do if not e.dead and (e.x - x) ^ 2 + (e.y - y) ^ 2 < r * r then n = n + 1 end end return n end
-- zombies.kill needs a table: a bare zombie does nothing there (docs/packs/frost.md). True only once per zombie.
local function kill(e, style, push)
  if e.dead or not host() or not e.z:IsValid() or e.z.ZombieState ~= 2 then return false end
  e.dead = bus.now
  zombies.kill({z = e.z}, style, push)
  return true
end
F.zombies = Z

---------------------------------------------------------------- the lake, the avalanche, the plow
-- a place in the world -> on the plan (units, 500 = a tile), and back
function F.sheet(x, y) local d = F.def return (y - maps.origin.Y) + (d.w + 1) * 250, (d.h + 1) * 250 - (x - maps.origin.X) end
function F.world(c, r) local d = F.def return maps.origin.X + (d.h + 1) * 250 - r, maps.origin.Y - (d.w + 1) * 250 + c end
function F.on_ice(x, y)                                      -- the lake without its island, in the exact shape of the ground
  if not R.ready then return false end
  local c, r = F.sheet(x, y)
  if c < 2200 or c > 6900 or r < 2000 or r > 6400 then return false end
  return F.def.exact.lake(c, r) < 0 and F.def.exact.island(c, r) > 0
end
local skaters = {}
local function skate(p, on)
  local key = p:GetAddress()
  local s = skaters[key]
  local cm = p.CharacterMovement
  if on and not s then
    skaters[key] = {p = p, cm.GroundFriction, cm.BrakingDecelerationWalking, cm.MaxAcceleration, cm.BrakingFrictionFactor}
    cm.GroundFriction, cm.BrakingDecelerationWalking, cm.MaxAcceleration, cm.BrakingFrictionFactor = .12, 40, 950, 1
  elseif s and not on then
    cm.GroundFriction, cm.BrakingDecelerationWalking, cm.MaxAcceleration, cm.BrakingFrictionFactor = s[1], s[2], s[3], s[4]
    skaters[key] = nil
  end
end
local function all_off_the_ice() for _, s in pairs(skaters) do if s.p:IsValid() then skate(s.p, false) end end skaters = {} end
-- everybody alive and where he is, asked once a frame
local men, men_at = {}, -1
local function people()
  if men_at ~= bus.frame then
    men_at, men = bus.frame, {}
    for i, p in ipairs(danger.players()) do local l = p:K2_GetActorLocation() men[i] = {p = p, X = l.X, Y = l.Y, Z = l.Z} end
  end
  return men
end
-- the one who sits at this computer, asked once a frame, dead or alive; nil without a body
local me_now, me_at
local function myself()
  if me_at ~= bus.frame then
    me_at, me_now = bus.frame, nil
    local p = UEHelpers.GetPlayer()
    if p:IsValid() then local l = p:K2_GetActorLocation() me_now = {p = p, X = l.X, Y = l.Y, Z = l.Z} end
  end
  return me_now
end
-- the camera is somewhere else: the opening flight, or somebody takes pictures (R.film)
local function away() return R.film or camera.flying and camera.flying() end
-- is this place on the screen, or nearly
local function in_sight(x, y) local m = myself() return not m or (x - m.X) ^ 2 + (y - m.Y) ^ 2 < 2600 ^ 2 or away() end
local scratch, felt = 0, 0
local function skating()
  if bus.now < felt then return end
  felt = bus.now + .045
  for _, l in ipairs(people()) do
    local p = l.p
    local on = l.Z < FLOOR + 160 and F.on_ice(l.X, l.Y)
    skate(p, on)
    if on and bus.now > scratch then
      local v = p:GetVelocity()
      if v.X ^ 2 + v.Y ^ 2 > 330 ^ 2 then scratch = bus.now + .09 fx.burst({X = l.X, Y = l.Y, Z = FLOOR + 6}, {shape = "spark", colors = ICE, count = 2, size = {8, 16}, speed = {60, 200}, up = .8, gravity = 500, life = {.2, .4}, rank = .6}) end
    end
  end
end
F.kit = {R = R, Z = Z, put = put, size = size, show = show, bright = bright, toy = toy, box = box, spray = spray, lumps = lumps, snd = snd, kill = kill, chill = chill, crowd = crowd, ease = ease, host = host, people = people, attach = attach}
for _, f in ipairs({"ice", "slide"}) do assert(loadfile(pack.path .. "/" .. f .. ".lua"))(zcore, pack, F) end
local ice, slide = R.ice, F.slide

---------------------------------------------------------------- the chair lift
local C = {chairs = {}, drops = 0, ends = 900}
local get_off
R.lift = C
local GAUGE, SPEED_LIFT, HURRY = 110, 185, 470                       -- with a living passenger it goes faster
local function lift_build()
  local a, b = maps.at(L.lift.from[1], L.lift.from[2], FLOOR), maps.at(L.lift.to[1], L.lift.to[2], FLOOR)
  local dx, dy = b.X - a.X, b.Y - a.Y
  C.len = sqrt(dx * dx + dy * dy)
  C.ux, C.uy, C.a, C.yaw = dx / C.len, dy / C.len, a, deg(atan(dy, dx))
  C.points = {{0, 372}}
  toy("station", {X = a.X, Y = a.Y, Z = a.Z}, C.yaw + 180)
  C.wheel = toy("bullwheel", {X = a.X, Y = a.Y, Z = a.Z + 372}, 0)
  for i, p in ipairs(L.lift.pylons) do
    local s = (maps.at(1, p[1], 0).X - a.X) / C.ux
    toy("pylon", {X = a.X + C.ux * s, Y = a.Y + C.uy * s, Z = a.Z}, C.yaw, p[2])
    C.points[i + 1] = {s, 622 * p[2]}
  end
  C.points[#C.points + 1] = {C.len, 330}
  for i = 1, #C.points - 1 do for _, side in ipairs({-1, 1}) do
    local p, q = C.points[i], C.points[i + 1]
    local l = sqrt((q[1] - p[1]) ^ 2 + (q[2] - p[2]) ^ 2)
    local t = toy("cable")
    put(t, a.X + C.ux * p[1] - C.uy * side * GAUGE, a.Y + C.uy * p[1] + C.ux * side * GAUGE, a.Z + p[2], C.yaw, deg(atan(q[2] - p[2], q[1] - p[1])))
    size(t, l / 100, 1, 1)
  end end
  C.loop = C.len * 2 + pi * GAUGE * 2
  local n = floor(C.loop / 760)
  for i = 1, n do
    local e = {s = (i - 1) * C.loop / n, seed = i * 1.7, side = i % 2 == 0 and 1 or -1, chair = toy("chair"), man = toy(i % 2 == 0 and "rider" or "rider_b"), rides = i % 4 ~= 0}
    show(e.man, e.rides)
    C.chairs[i] = e
  end
end
local function rope(s) for i = 1, #C.points - 1 do local p, q = C.points[i], C.points[i + 1] if s <= q[1] then return p[2] + (q[2] - p[2]) * (s - p[1]) / (q[1] - p[1]) end end return C.points[#C.points][2] end
-- a place on the loop: up on the right side, round the wheel in the mountain, down on the left, round the wheel at the station
local function on_loop(s)
  local arc = pi * GAUGE
  if s < C.len then return s, GAUGE, C.yaw end
  s = s - C.len
  if s < arc then local w = s / GAUGE return C.len + sin(w) * GAUGE, cos(w) * GAUGE, C.yaw - deg(w) end
  s = s - arc
  if s < C.len then return C.len - s, -GAUGE, C.yaw + 180 end
  local w = (s - C.len) / GAUGE
  return -sin(w) * GAUGE, -cos(w) * GAUGE, C.yaw + 180 - deg(w)
end
local RIDER = {pack.art("map/frost_rider"), pack.art("map/frost_rider_b")}
local function drop(e, p)
  e.rides = false show(e.man, false)
  C.next = bus.now + 7 + rnd() * 5
  local l, v = p:K2_GetActorLocation(), p:GetVelocity()
  local to = {X = l.X + v.X * .35, Y = l.Y + v.Y * .35, Z = l.Z}
  local d = sqrt((to.X - e.x) ^ 2 + (to.Y - e.y) ^ 2)
  if d > 330 then to.X, to.Y = e.x + (to.X - e.x) / d * 330, e.y + (to.Y - e.y) / d * 330 end
  danger.lob{model = RIDER[e.side > 0 and 1 or 2], from = {X = e.x, Y = e.y, Z = e.z - 60}, to = to, secs = 1.0, height = 60, lift = 120, spin = 200, radius = 105, damage = 15, push = 260, owner = ID,
    on_land = function(at)
      fx.burst(at, {preset = "bones", count = 7, floor = at.Z, bounce = .4}) F.puff(at, 10) snd("Smash", at, .6)
      if host() then zombies.spawn("frost_boney", {X = at.X, Y = at.Y, Z = at.Z}) end
    end}
  C.drops = C.drops + 1
  if C.drops == 1 then ui.toast("MIND YOUR HEAD", "They have waited for this stop since 1987", {seconds = 4}) end
end
F.drop = function(e, p) drop(e, p) end
-- lost property: something falls out of a chair over the lake, and the ice does not like it
local LOST = {{"sled", 1, 26}, {"gift", 1.3, 30}, {"chunk_snow", 1.5, 34}, {"gift", 1.1, 30}}
local function lose(e)
  C.lost, C.count = bus.now + 13 + rnd() * 10, (C.count or 0) + 1
  local q = LOST[C.count % #LOST + 1]
  local to = {X = e.x + rnd(-150, 150), Y = e.y + rnd(-150, 150), Z = FLOOR + 50}
  if not F.on_ice(to.X, to.Y) then return end
  danger.lob{model = pack.art("map/frost_" .. q[1]), size = q[2], from = {X = e.x, Y = e.y, Z = e.z - 190}, to = to, secs = 1.35, height = 30, lift = q[3], spin = 260, radius = 110, damage = 12, push = 220, owner = ID,
    on_land = function(at) spray({X = at.X, Y = at.Y, Z = FLOOR + 20}, 10, {30, 60}, {120, 320}) ice.stress(at.X, at.Y, .55) end}
  C.fell = (C.fell or 0) + 1
end
F.lose = lose
-- the ride: slow, high above everybody, and you can jump whenever you like
local ride
F.ride = function() return ride end
local SEAT = {ahead = 20, side = 40, up = -200 + 52}
function get_off(jump)
  local r = ride
  ride = nil
  if not r or not r.p:IsValid() then return end
  r.p.CharacterMovement:SetMovementMode(3, 0)
  if r.e then r.e.taken = false end
  if jump and r.e then
    local w = rad(r.e.yaw)
    r.p:LaunchCharacter({X = cos(w) * 160 + sin(w) * -150, Y = sin(w) * 160 + cos(w) * 150, Z = 180}, true, true)
    C.landing = {p = r.p, t = bus.now + .25}
  end
end
local function board(place)
  if ride then return end
  ride = {p = UEHelpers.GetPlayer(), place = place, t = 0, wait = true}
  ui.toast("SKI LIFT", "Next chair please", {seconds = 2})
end
F.board, F.jump = board, function() get_off(true) end
local function riding(dt)
  if C.landing and bus.now > C.landing.t then                 -- he jumped: what does the ice say
    local p = C.landing.p
    if not p:IsValid() or p.IsDead then C.landing = nil
    elseif p.CharacterMovement.MovementMode == 1 then C.landing = nil local l = p:K2_GetActorLocation() ice.stress(l.X, l.Y, .5) spray({X = l.X, Y = l.Y, Z = FLOOR + 20}, 10, {30, 60}, {120, 300}) end
  end
  local r = ride
  if not r then return end
  if not r.p:IsValid() or r.p.IsDead then get_off() return end
  local l = r.p:K2_GetActorLocation()
  r.t = r.t + dt
  if r.wait then
    local q = r.place
    if (l.X - q.X) ^ 2 + (l.Y - q.Y) ^ 2 > 420 ^ 2 or r.t > 9 then ride = nil return end        -- he walked away
    for _, e in ipairs(C.chairs) do
      local s = e.s - q.s
      if s > 0 and s < 130 then
        r.wait, r.e, r.t, r.from = false, e, 0, {X = l.X, Y = l.Y, Z = l.Z}
        e.taken = true
        if e.rides then e.rides = false show(e.man, false) fx.burst({X = e.x, Y = e.y, Z = e.z - 150}, {preset = "bones", count = 6, floor = FLOOR, bounce = .4}) end      -- it is your seat now
        r.p.CharacterMovement:StopMovementImmediately() r.p.CharacterMovement:DisableMovement()
        snd("Whoosh", l, .7)
        break
      end
    end
    return
  end
  local e, w = r.e, rad(r.e.yaw)
  local x, y, z = e.x + cos(w) * SEAT.ahead - sin(w) * SEAT.side, e.y + sin(w) * SEAT.ahead + cos(w) * SEAT.side, e.z + SEAT.up
  if r.t < .45 then local k = ease(r.t / .45) local f = r.from x, y, z = f.X + (x - f.X) * k, f.Y + (y - f.Y) * k, f.Z + (z - f.Z) * k + 240 * k * (1 - k) end
  r.p:K2_SetActorLocation({X = x, Y = y, Z = z}, false, {}, true)
  if not C.told and r.t > 1 then C.told = true ui.toast("ENJOY THE VIEW", "Press E to jump. The ice will notice.", {seconds = 4}) end
  local s = e.s
  if r.t > 1 and (s > C.len - C.ends and s < C.len or s > C.loop - pi * GAUGE - C.ends) then C.rides = (C.rides or 0) + 1 get_off(true) end      -- end of the line
end
local function lift(dt)
  local a = C.a
  local want = ride and not ride.wait and HURRY or SPEED_LIFT
  C.v = (C.v or SPEED_LIFT) + (want - (C.v or SPEED_LIFT)) * min(1, dt * 1.6)
  local v = C.v
  C.turn = ((C.turn or 0) + deg(v / GAUGE) * dt) % 360
  put(C.wheel, C.wheel.x, C.wheel.y, C.wheel.z, -C.turn)
  local me, all = myself(), away()
  for i, e in ipairs(C.chairs) do
    e.s = (e.s + v * dt) % C.loop
    -- chairs nobody can see are moved now and then only
    if all or not me or not e.x or e.taken or (e.x - me.X) ^ 2 + (e.y - me.Y) ^ 2 < 2900 ^ 2 or (bus.frame + i) % 12 == 0 then
    local s, side, yaw = on_loop(e.s)
    local z = rope(max(0, min(C.len, s))) - 6
    e.yaw = yaw
    e.x, e.y, e.z = a.X + C.ux * s - C.uy * side, a.Y + C.uy * s + C.ux * side, a.Z + z
    local sw, ro = sin(bus.now * 1.3 + e.seed) * (4 + (R.storm or 0) * 9), sin(bus.now * .9 + e.seed * 2) * (2.5 + (R.storm or 0) * 12)
    put(e.chair, e.x, e.y, e.z, yaw, sw, ro)
    if e.rides then
      local w = rad(yaw)
      put(e.man, e.x + sin(w) * -36 * e.side, e.y + cos(w) * 36 * e.side, e.z, yaw, sw, ro)
    elseif s > C.len - 40 and not e.taken then e.rides = true show(e.man, true) end
    if bus.now > C.lost and not e.taken and s > 1200 and s < C.len - 1800 and rnd() < .02 and F.on_ice(e.x, e.y) then lose(e) end
    if e.rides and bus.now > C.next and s > 500 and s < C.len - 750 and i then
      for _, l in ipairs(people()) do
        if (l.X - e.x) ^ 2 + (l.Y - e.y) ^ 2 < 280 ^ 2 then drop(e, l.p) break end
      end
    end
    end
  end
  riding(dt)
end

---------------------------------------------------------------- cold and warmth
local fog
local function warm_at(l)
  for _, w in ipairs(R.warm) do if (l.X - w.X) ^ 2 + (l.Y - w.Y) ^ 2 < w.r * w.r then return true end end
  return false
end
local W = {state = "calm"}
R.blizzard = W
function F.blizzard() if W.state == "calm" then W.state, W.t = "warn", 0 ui.toast("BLIZZARD COMING", "Find a fire, the lodge, the sauna or a hot cocoa", {color = {.55, .82, 1}, seconds = 5}) snd("Rumble", nil, .5, 1.4) return true end return false end
local function edge(k) -- ice on the screen
  if k < .02 then if W.pic then W.pic.remove() W.pic = nil end return end
  if not W.pic then
    W.pic = ui.image(nil, pack.art("ui/frost_edge.png"), {x = 0, y = 0, w = 1920, h = 1080, alpha = 0})
    W.pic.slot:SetAnchors({Minimum = {X = 0, Y = 0}, Maximum = {X = 1, Y = 1}}) W.pic.slot:SetOffsets({Left = 0, Top = 0, Right = 0, Bottom = 0})   -- the whole screen, whatever its shape
    W.shown = nil
  end
  if W.shown ~= floor(k * 50) then W.shown = floor(k * 50) W.pic.alpha(min(1, k) * .7) end
end
local function weather(dt)
  local target = 0
  W.t = (W.t or 0) + dt
  if W.state == "calm" then if bus.now > W.due then F.blizzard() end
  elseif W.state == "warn" then target = .25 if W.t > 5 then W.state, W.t = "storm", 0 end
  elseif W.state == "storm" then target = 1 if W.t > 24 then W.state, W.due = "calm", bus.now + 130 + rnd() * 60 W.count = (W.count or 0) + 1 end end
  R.storm = R.storm + (target - R.storm) * min(1, dt * .9)
  if fog and fog:IsValid() and abs(R.storm - (W.fog or 0)) > .01 then
    W.fog = R.storm
    fog:SetFogDensity(.03 + .42 * R.storm) fog:SetFogInscatteringColor({R = .035 + .13 * R.storm, G = .07 + .18 * R.storm, B = .14 + .26 * R.storm, A = 1})
  end
  local l = myself()
  if not l then return end
  local p = l.p
  if bus.now > (W.felt or 0) or bus.now < (W.felt or 0) - 1 then W.felt, W.cozy = bus.now + .1, warm_at(l) end
  local cozy = W.cozy or bus.now < (F.cup or 0)
  F.cold = F.cold or 0
  if cozy then F.cold = max(0, F.cold - dt * .8)
  elseif W.state == "storm" then F.cold = min(1, F.cold + dt / 8)
  else F.cold = max(0, F.cold - dt * .12) end
  edge(F.cold)
  if F.cold > .45 and danger.slow and dt > 0 then danger.slow(p, 1 - .28 * (F.cold - .45) / .55, dt) end
  if F.cold >= 1 and p.CurrentHealth and p.CurrentHealth > 45 then
    W.bite = (W.bite or 0) + dt
    if W.bite > 1 then W.bite = 0 danger.hurt(p, 5, {dot = true}) end
  end
  if W.state == "storm" and bus.now > (W.gust or 0) then
    W.gust = bus.now + .32
    fx.burst({X = l.X + rnd(-700, 1000), Y = l.Y - 1500, Z = rnd(60, 320)}, {shape = {"cloud", "smoke"}, soft = true, glow = 1.7, colors = WHITE, count = 1, size = {260, 480}, dir = {X = -.25, Y = 1, Z = .02}, spread = .1, speed = {1200, 1800}, gravity = 0, drag = .15, life = {1.3, 2}, alpha = .36, fade = true, rank = .7})
  end
end

---------------------------------------------------------------- falling snow: a few big meshes of tiny flakes that wrap around the player
local SPAN = 1000
local flakes = {}
local function flake_mesh(n, r, seed, long)                -- long: a streak in the wind instead of a flake
  local m = {name = "frost_flakes" .. seed, v = {}, n = {}, uv = {}, t = {}}
  local s = seed * 7919 + 17
  local function rand() s = (s * 16807) % 2147483647 return s / 2147483647 end
  local pts = {} for i = 1, n do pts[i] = {rand() * SPAN, rand() * SPAN, rand() * SPAN, r * (.6 + rand() * .7)} end
  local D = {{1, 0, 0}, {0, 1, 0}, {-1, 0, 0}, {0, -1, 0}, {0, 0, 1}, {0, 0, -1}}
  if long then D[2], D[4] = {-.27 * long, long, -.24 * long}, {.27 * long, -long, .24 * long} end
  local T = {0,1,4, 1,2,4, 2,3,4, 3,0,4, 1,0,5, 2,1,5, 3,2,5, 0,3,5}
  for i = 0, 2 do for j = 0, 2 do for k = 0, 1 do for _, p in ipairs(pts) do
    local b = #m.v
    for _, d in ipairs(D) do
      m.v[#m.v+1] = {X = p[1] + i * SPAN + d[1] * p[4], Y = p[2] + j * SPAN + d[2] * p[4], Z = p[3] + k * SPAN + d[3] * p[4]}
      m.n[#m.n+1] = {X = d[1], Y = d[2], Z = d[3]} m.uv[#m.uv+1] = {X = .5, Y = .5}
    end
    for _, q in ipairs(T) do m.t[#m.t+1] = b + q end
  end end end end
  return m
end
local MESHES
local function snow_build()
  MESHES = MESHES or {flake_mesh(26, 2.1, 1), flake_mesh(20, 3.1, 2), flake_mesh(11, 4.4, 3), flake_mesh(24, 1.7, 4, 34), flake_mesh(12, 2.6, 5, 30)}
  flakes = {}
  for i, m in ipairs(MESHES) do
    local mat = assets.material(R.map.ground, nil, "/Game/MasterMaterials/M_BasicParticle.M_BasicParticle")
    mat:SetTextureParameterValue(FName("Shape"), assets.texture(zcore.root .. "/art/map/white.png"))
    mat:SetVectorParameterValue(FName("MainColor"), {R = .72, G = .84, B = 1, A = 1})
    mat:SetScalarParameterValue(FName("MainColorMult"), 1.0)
    local c = assets.build(R.map.ground, m, mat)
    c:SetCastShadow(false)
    flakes[i] = {parts = {c}, hub = attach(c, 1), fall = 95 + i * 45, wind = 30 + i * 14, ox = 0, oy = 0, oz = 0, i = i, storm = i > 3}
    if i > 3 then flakes[i].shown = true show(flakes[i], false) end
  end
end
local function snowfall(dt)
  local l = myself()
  if not l then return end
  local s = R.storm
  for _, f in ipairs(flakes) do
    if f.storm then show(f, s > (f.i == 4 and .3 or .55)) end
    if f.shown ~= false then
    local sway = sin(bus.now * .7 + f.i * 2) * 30
    f.ox = f.ox - (f.wind * .4 + s * 260) * dt + sway * dt * .5
    f.oy = f.oy + (f.wind + sway + s * (900 + f.i * 160)) * dt
    f.oz = f.oz - (f.fall + s * 260) * dt
    put(f, l.X + 150 - 2 * SPAN + (f.ox - l.X) % SPAN, l.Y - 2 * SPAN + (f.oy - l.Y) % SPAN, FLOOR - SPAN + f.oz % SPAN)
    end
  end
end

---------------------------------------------------------------- bonfires, snow guns, lights
local function bonfires(dt)
  for _, f in ipairs(R.fires) do
    f.t = f.t + dt
    if f.t > .07 then
      f.t = 0
      f.n = (f.n or 0) + 1
      if f.n % 6 == 1 then f.seen = in_sight(f.X, f.Y) end
      if f.seen then
      fx.burst({X = f.X, Y = f.Y, Z = FLOOR + 45}, {shape = "flame", colors = {{1, .42, .06}, {1, .68, .16}, {.95, .22, .03}}, glow = 2.6, count = 1, size = {34, 62}, speed = {60, 130}, dir = {X = 0, Y = .12, Z = 1}, spread = .28, gravity = -130, drag = 1, life = {.35, .65}, spin = {-60, 60}, radius = 14, rank = .75})
      end
      if f.seen and f.n % 6 == 0 then fx.burst({X = f.X, Y = f.Y, Z = FLOOR + 90}, {shape = "ember", color = {1, .55, .15}, glow = 7, count = 1, size = {6, 12}, speed = {60, 160}, dir = {X = 0, Y = .2, Z = 1}, spread = .4, gravity = -60, life = {.7, 1.4}, sway = 40, rank = .5}) end
    end
    if f.hot < bus.now then
      for _, e in pairs(Z) do
        if (e.x - f.X) ^ 2 + (e.y - f.Y) ^ 2 < 118 ^ 2 and kill(e, "burn", {X = 0, Y = 0, Z = 120}) then
          f.hot = bus.now + 3.5 F.burned = (F.burned or 0) + 1
          fx.burst({X = f.X, Y = f.Y, Z = FLOOR + 60}, {preset = "sparks", count = 14}) break
        end
      end
    end
  end
end
function F.gun(g)
  if g.left > 0 or bus.now < g.ready then return false end
  g.left, g.ready, g.frozen = 7, bus.now + 32, {}
  snd("Engine", nil, .5, 1.7)
  return true
end
local REACH = 950
local function guns(dt)
  for _, g in ipairs(R.guns) do
    if g.left > 0 then
      g.left = g.left - dt
      -- turn to the thickest crowd
      if bus.now > (g.think or 0) then
        g.think = bus.now + .3
        local best, score
        for _, e in pairs(Z) do local d = sqrt((e.x - g.X) ^ 2 + (e.y - g.Y) ^ 2) if d < REACH and d > 60 then local q = crowd(e.x, e.y, 260) - d / 400 if not score or q > score then best, score = e, q end end end
        if best then g.want = deg(atan(best.y - g.Y, best.x - g.X)) end
      end
      local turn = ((g.want or g.yaw) - g.yaw + 540) % 360 - 180
      g.yaw = g.yaw + max(-150 * dt, min(150 * dt, turn))
      put(g.head, g.X, g.Y, g.Z, g.yaw, sin(bus.now * 30) * .8)
      local w = rad(g.yaw)
      if bus.now > (g.puff or 0) then
        g.puff = bus.now + .045
        fx.burst({X = g.X + cos(w) * 95, Y = g.Y + sin(w) * 95, Z = g.Z + 55}, {shape = {"smoke", "puff2", "cloud"}, soft = true, fade = true, alpha = .8, glow = 1.9, colors = WHITE, count = 4, clump = 4, size = {40, 80}, dir = {X = cos(w), Y = sin(w), Z = .02}, spread = .22, speed = {900, 1300}, gravity = 60, drag = .9, life = {.6, .95}, grow = 2.2, rank = .8})
      end
      for a, e in pairs(Z) do
        local x, y = e.x - g.X, e.y - g.Y
        local d = sqrt(x * x + y * y)
        local off = abs((deg(atan(y, x)) - g.yaw + 540) % 360 - 180)
        if d < REACH and off < 24 and e.z:IsValid() then
          local t = (g.frozen[a] or 0) + dt
          g.frozen[a] = t
          if not e.cold then chill(e, .38) end
          e.warm = bus.now + 2.5
          if t > 1.8 and kill(e, "freeze", {X = 0, Y = 0, Z = 0}) then e.cold = nil F.iced = (F.iced or 0) + 1 end
        end
      end
      if g.left <= 0 then bright(g.base, .2) end
    elseif g.dark and bus.now > g.ready then g.dark = false bright(g.base, 2.5) end
    if g.left > 0 then g.dark = true end
  end
  for _, e in pairs(Z) do if e.cold and bus.now > (e.warm or 0) then chill(e, 1) end end
end
local COLORS = {{.52, .64, 1}, {.40, .78, .92}, {.60, .56, 1}, {.44, .70, 1}}
local sun
local function lights(dt)
  R.blink = (R.blink or 0) + dt
  if R.blink > .28 then
    R.blink = 0 R.beat = (R.beat or 0) + 1
    for i = 2, #R.tree.parts do local m = R.tree.parts[i]:GetMaterial(0) if m:IsValid() then m:SetScalarParameterValue(FName("SecondaryEmissiveBoost"), (R.beat + i) % 3 == 0 and .35 or 2.2) end end
    if sun and sun:IsValid() then                              -- northern lights: the snow slowly changes its color
      local t = bus.now / 9
      local a, b, k = COLORS[floor(t) % 4 + 1], COLORS[(floor(t) + 1) % 4 + 1], ease(t % 1)
      sun:SetLightColor({R = a[1] + (b[1] - a[1]) * k, G = a[2] + (b[2] - a[2]) * k, B = a[3] + (b[3] - a[3]) * k, A = 1}, false)
    end
  end
  if bus.now > (R.smoke or 0) then
    R.smoke = bus.now + .35
    for _, s in ipairs(R.chimneys) do if in_sight(s.X, s.Y) then fx.burst(s, {shape = {"smoke", "puff2"}, soft = true, glow = 1.6, colors = {{.72, .80, .95}, {.60, .68, .84}}, count = 1, size = {40, 80}, speed = {40, 80}, dir = {X = 0, Y = .35, Z = 1}, spread = .15, gravity = -30, drag = .4, life = {1.6, 2.6}, grow = 1.2, alpha = .55, fade = true, rank = .45}) end end
  end
end

---------------------------------------------------------------- snowmen that wait
local function wake(s)
  s.up, s.t = true, 0
  F.puff({X = s.X, Y = s.Y, Z = FLOOR + 60}, 8)
end
local function snowmen(dt)
  if bus.now > (R.wake or 0) then
    R.wake = bus.now + 1
    if bus.now > R.trick and host() then
      for _, s in ipairs(R.snowmen) do
        if s.there and not s.up then
          local _, d = danger.nearest(s)
          if d and d < 600 and d > 170 and rnd() < .35 then R.trick = bus.now + 25 + rnd() * 20 wake(s) break end
        end
      end
    end
  end
  for _, s in ipairs(R.snowmen) do
    if s.up then
      s.t = s.t + dt
      put(s, s.X, s.Y, FLOOR, s.a + sin(s.t * 38) * 7 * min(1, s.t * 2), 0, sin(s.t * 31) * 5)
      if s.t > 1.1 then
        s.up, s.there = false, false
        show(s, false) s.box:SetCollisionEnabled(0)
        spray({X = s.X, Y = s.Y, Z = FLOOR + 60}, 16, {40, 80}, {150, 380})
        zombies.spawn("frost_snowman", {X = s.X, Y = s.Y, Z = FLOOR + 60})
        F.woken = (F.woken or 0) + 1
        if F.woken == 1 then ui.toast("SURPRISE", "One of the snowmen was not a snowman", {seconds = 3}) end
      end
    end
  end
end

---------------------------------------------------------------- places to press E, like the shops in town
local spots, near, held = {}, nil, false
F.spots = spots
local function hold(on)
  local p = UEHelpers.GetPlayer()
  if not p:IsValid() then held = false return end
  if on and not p.firingLocked then p.firingLocked = true held = true elseif held and not on then p.firingLocked = false held = false end
end
local function glyph(d)                                      -- the shop chooses the right picture for the sign it points at
  local v = FindFirstOf("BP_PerkVendor_C")
  if not (v and v:IsValid()) then return end
  local own = v.NS_InteractPrompt
  v.NS_InteractPrompt = d.prompt
  pcall(function() v:ChooseGlyph() end)
  v.NS_InteractPrompt = own
end
local function spot(o)
  local sys = StaticFindObject("/Game/Vendors/VendorActors/NS_InteractPrompt.NS_InteractPrompt")
  if sys and sys:IsValid() then
    o.prompt = StaticFindObject("/Script/Niagara.Default__NiagaraFunctionLibrary"):SpawnSystemAtLocation(R.map.ground, sys, {X = o.X, Y = o.Y, Z = FLOOR + (o.up or 200)}, {Pitch = 0, Yaw = 0, Roll = 0}, {X = 1, Y = 1, Z = 1}, false, true, 0, false)
    if o.prompt and o.prompt:IsValid() then o.prompt:SetVisibility(false, true) else o.prompt = nil end
  end
  spots[#spots+1] = o
end
local function walk_up()
  local best, r
  local p = UEHelpers.GetPlayer()
  if p:IsValid() and not p.IsDead and here() and not ui.open_menu and not ride then
    local l = p:K2_GetActorLocation()
    for _, d in ipairs(spots) do
      local q = sqrt((l.X - d.X) ^ 2 + (l.Y - d.Y) ^ 2)
      if q < d.radius and (not r or q < r) and d.ready() then best, r = d, q end
    end
  end
  if best ~= near then
    for _, d in ipairs({near or false, best or false}) do if d and d.prompt and d.prompt:IsValid() then d.prompt:SetVisibility(d == best, true) if d == best then glyph(d) d.prompt:Activate(true) end end end
    near = best
    if best and best.label and bus.now > (best.said or -99) + 45 then best.said = bus.now ui.toast(best.label, best.sub, {seconds = 3}) end
  end
  -- E is also the trigger in this game, so the gun waits while you stand at a spot. Never while they are on you.
  local l = best and p:K2_GetActorLocation()
  hold(best ~= nil and crowd(l.X, l.Y, 600) == 0)
end
zcore.input.action("frost_use", {"E", "Gamepad_FaceButton_Left"}, "Use things on Mount Kill-a-man-jaro", function() if ride and not ride.wait and here() then if ride.t > .6 then get_off(true) end elseif near and here() then bus.guard(near, "frost spot", near.use, near) end end, true)

---------------------------------------------------------------- build it, run it, clean it up
-- the snow goes on under the trees: a picture without a body, so nobody climbs out of it
local function forest_floor()
  local m = {name = "frost_forest", v = {}, n = {}, uv = {}, t = {0, 2, 1, 1, 2, 3}}
  for i = 0, 3 do local x, y = (i % 2 * 2 - 1) * 12000, (i > 1 and 1 or -1) * 12000 m.v[i + 1], m.n[i + 1], m.uv[i + 1] = {X = R.o.X + x, Y = R.o.Y + y, Z = FLOOR + .7}, {X = 0, Y = 0, Z = 1}, {X = y / 1300, Y = -x / 1300} end
  local c = assets.build(R.map.ground, m, assets.material(R.map.ground, assets.texture(pack.art("map/frost_pave_forest.png"))))
  c:SetCastShadow(false) attach(c, 3)
end
-- warm light on the snow: a soft picture on the ground, much cheaper than a lamp
local function patches()
  local m = {name = "frost_glow", t = {0, 2, 1, 1, 2, 3}, v = {}, n = {}, uv = {}}
  for i = 0, 3 do local x, y = i % 2 * 2 - 1, i > 1 and 1 or -1 m.v[i + 1], m.n[i + 1], m.uv[i + 1] = {X = x * 100, Y = y * 100, Z = 0}, {X = 0, Y = 0, Z = 1}, {X = (x + 1) / 2, Y = (y + 1) / 2} end
  for i, g in ipairs(L.glow) do
    local mat = assets.material(R.map.ground, nil, "/Game/MasterMaterials/M_AddGlow.M_AddGlow")      -- adds light to whatever lies under it
    mat:SetTextureParameterValue(FName("MainShape"), assets.texture(zcore.root .. "/art/fx/glow.png"))
    mat:SetVectorParameterValue(FName("Tint"), {R = .30, G = .135, B = .04, A = 1})
    local c = assets.build(R.map.ground, m, mat)
    c:SetCastShadow(false)
    local t, a = {parts = {c}, hub = attach(c, 3)}, maps.at(g[1], g[2], 0)
    put(t, a.X, a.Y, FLOOR + 2.5 + i * .05, g[5]) size(t, g[4] / 100, g[3] / 100, 1)
  end
end
local function build(map)
  if map.def.id ~= ID then return end
  R.map, R.o, R.ready, R.storm = map, maps.origin, false, 0
  spots, near = {}, nil F.spots = spots
  R.hubs = {}
  for i = 1, 3 do
    local c = map.ground:AddComponentByClass(PMC, true, IDENT, false)
    c:K2_SetWorldLocationAndRotation({X=0,Y=0,Z=0}, {Pitch=0,Yaw=0,Roll=0}, false, {}, true)
    R.hubs[i] = {c = c, nudge = 0}
  end
  for _, c in ipairs(map.ground:K2_GetComponentsByClass(BOX) or {}) do c = c.get and c:get() or c if c and c:IsValid() then like = c break end end
  local function at(p, up) return maps.at(p[1], p[2], FLOOR + (up or 0)) end
  ice.build() slide.build()
  -- lift
  C.chairs, C.next, C.drops = {}, 0, 0
  lift_build()
  -- tree, fires, guns, snowmen
  R.tree = toy("xmas_tree", at(L.tree), 180, L.tree[3])
  forest_floor() patches()
  R.fires, R.warm = {}, {}
  for i, f in ipairs(L.fires) do local a = at(f) toy("bonfire", a, f[3]) R.fires[i] = {X = a.X, Y = a.Y, t = i * .02, hot = 0} R.warm[#R.warm+1] = {X = a.X, Y = a.Y, r = 330} end
  for _, w in ipairs(L.warm) do local a = at(w) R.warm[#R.warm+1] = {X = a.X, Y = a.Y, r = w[3]} end
  local k = at(L.cocoa) R.warm[#R.warm+1] = {X = k.X, Y = k.Y, r = 270}
  R.guns = {}
  for i, g in ipairs(L.guns) do
    local a = at(g)
    R.guns[i] = {X = a.X, Y = a.Y, Z = a.Z + 105, yaw = 150 - i * 40, left = 0, ready = 0, base = toy("snowgun_base", a, 200), head = toy("snowgun_head", {X = a.X, Y = a.Y, Z = a.Z + 105}, 150 - i * 40)}
    bright(R.guns[i].base, 2.5)
    local gun = R.guns[i]
    spot{X = a.X, Y = a.Y, radius = 190, up = 245, label = "SNOW GUN", sub = "Turns zombies into sculptures", ready = function() return gun.left <= 0 and bus.now > gun.ready end, use = function() F.gun(gun) end}
  end
  R.snowmen = {}
  for i, s in ipairs(L.snowmen) do
    local a = at(s)
    local t = toy("snowman", {X = a.X, Y = a.Y, Z = -3000}, s[3])      -- its solid box stays below; the real one can be switched off
    put(t, a.X, a.Y, a.Z, s[3])
    t.X, t.Y, t.a, t.there, t.box = a.X, a.Y, s[3], true, box({X = a.X, Y = a.Y, Z = a.Z + 70}, {X = 34, Y = 34, Z = 70})
    R.snowmen[i] = t
  end
  toy("horn", at(L.horn), L.horn[3])
  spot{X = at(L.horn).X, Y = at(L.horn).Y, radius = 230, up = 300, label = "ALPINE HORN", sub = "The sign says do not blow. You have to know why.", ready = function() return R.avalanche.state == "wait" and bus.now > (R.horn or 0) end,
    use = function() R.horn = bus.now + 60 snd("Growl", nil, 1, .5) F.avalanche() end}
  local S = R.plow
  spot{X = S.x, Y = S.y, radius = 330, up = 330, label = "SNOW PLOW", sub = "The key is in it. So is the driver.", ready = function() return S.state == "parked" end, use = function() F.plow() end}
  for i, s in ipairs({{0, 1}, {C.len + pi * GAUGE + C.ends - 60, -1}}) do                       -- at the station, and at the upper end for the way back
    local d, side = i == 1 and 150 or C.len - C.ends + 60, s[2] * (i == 1 and 230 or 160)
    local o = {X = C.a.X + C.ux * d - C.uy * side, Y = C.a.Y + C.uy * d + C.ux * side, s = i == 1 and 60 or s[1], radius = 210, up = i == 1 and 330 or 230, label = "SKI LIFT", sub = "Slow, high, and nobody checks the tickets.", ready = function() return host() end}
    o.use = function() board(o) end spot(o)
    C.stops = C.stops or {} C.stops[i] = o
  end
  local price = function() return 250 + 250 * (F.cups or 0) end
  local stall = spot{X = k.X, Y = k.Y, radius = 230, up = 440, label = "HOT COCOA", ready = function() return true end,
    use = function()
      local p = UEHelpers.GetPlayer()
      if not money.spend(price()) then ui.sound("fail") ui.toast("NO MONEY, NO COCOA", "A cup is " .. money.text(price()), {seconds = 2}) return end
      F.cups = (F.cups or 0) + 1
      F.cup, F.cold = bus.now + 60, 0
      p.CurrentHealth = min(p.MaxHealth, p.CurrentHealth + 120) p:UpdateHealthBar(true)
      snd("Cash") snd("Heal")
      ui.toast("CAREFUL, IT'S HOT", "+120 health and warm for a minute. The next cup is " .. money.text(price()), {seconds = 3})
      fx.burst(p, {preset = "hearts", count = 5})
    end}
  spots[#spots].sub = "Marshmallows are free. The cup is $250."
  R.chimneys = {} for i, q in ipairs(L.smoke) do local a = maps.at(q[1], q[2], q[3]) R.chimneys[i] = {X = a.X, Y = a.Y, Z = q[3]} end
  snow_build()
  R.ready = true
end
local bolt, bolt_color
local function arrive()
  if maps.here() ~= ID then return end
  F.cold, F.cup, F.cups, F.woken, near = 0, 0, 0, 0, nil
  W.due, W.state, R.trick, R.horn, C.next, C.lost, C.told = bus.now + 105 + rnd() * 40, "calm", bus.now + 12, 0, bus.now + 5, bus.now + 14, false
  slide.arrive()
  local f, s = FindFirstOf("ExponentialHeightFog"), FindFirstOf("DirectionalLight")
  fog, sun = f and f:IsValid() and f.Component or nil, s and s:IsValid() and s.LightComponent or nil
  W.fog, R.storm = 0, 0
  local b = FindFirstOf("BP_Atmospherics_C")                  -- the game's lightning turns white snow into a white screen: a dim blue one here
  bolt = b and b:IsValid() and b.DirectionalLight or nil
  if bolt and bolt:IsValid() then local c = bolt.LightColor bolt_color = bolt_color or {R = c.R / 255, G = c.G / 255, B = c.B / 255, A = 1} bolt:SetLightColor({R = .07, G = .10, B = .20, A = 1}, false) end
  for _, m in ipairs(R.snowmen or {}) do if not m.there then m.there, m.up = true, false show(m, true) put(m, m.X, m.Y, FLOOR, m.a) m.box:SetCollisionEnabled(3) end end
end
local function leave()
  if bolt and bolt:IsValid() and bolt_color then bolt:SetLightColor(bolt_color, false) end
  bolt = nil
  all_off_the_ice() ice.reset() get_off()
  for a, e in pairs(Z) do thaw(e) if e.cold then chill(e, 1) end Z[a] = nil end
  hold(false)
  F.cold = 0 W.state, W.due = "calm", bus.now + 100
  if W.pic then W.pic.remove() W.pic = nil end
  danger.clear(ID)
  if R.ready and R.map.ground:IsValid() then
    slide.leave()
    for _, d in ipairs(spots) do if d.prompt and d.prompt:IsValid() then d.prompt:SetVisibility(false, true) end end
  end
  near = nil
end
F.parts = {{"look_around", look_around}, {"skating", skating}, {"ice", ice.step}, {"slide", slide.step}, {"lift", lift}, {"weather", weather}, {"snowfall", snowfall}, {"bonfires", bonfires}, {"guns", guns}, {"lights", lights}, {"snowmen", snowmen}, {"flush", flush}}      -- a list, so that a test can measure them
local slow = 0
local function tick(dt)
  if not R.ready then return end
  if not (R.map.ground:IsValid() and maps.live == R.map) then R.ready = false for _, d in ipairs(spots) do if d.prompt and d.prompt:IsValid() then d.prompt:K2_DestroyComponent(d.prompt) end end spots = {} F.spots = spots return end
  if not maps.on_map then return end
  if dt <= 0 then return end
  slow = slow + dt
  if slow > .25 then
    slow = 0
    walk_up()
  end
  for _, q in ipairs(F.parts) do q[2](dt) end
end
bus.on("map_built", build) bus.on("map_enter", arrive) bus.on("map_leave", leave) bus.on("tick", tick)
-- a new level: the same list, emptied (the other files hold it too)
do local function forget() for a in pairs(Z) do Z[a] = nil end all, listed = {}, -99 R.ready, skaters, spots, near, held, fog, sun, W.pic, bolt, ride = false, {}, {}, nil, false, nil, nil, nil, nil, nil F.spots = spots end bus.on("level", forget) bus.on("map_gone", function(map) if map.def.id == "frost" then forget() end end) end
bus.on("stop", leave)
