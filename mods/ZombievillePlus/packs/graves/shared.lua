-- Things that the graveyard's features and its people both use: sounds, who is where, how fast they may walk, and flying through the air.
local zcore, pack, G = ...
local bus, maps, zombies = zcore.bus, zcore.maps, zcore.zombies
local UEHelpers = require("UEHelpers")
local GS = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local max, min, sqrt, rnd = math.max, math.min, math.sqrt, math.random

function G.host() return UEHelpers.GetGameModeBase():IsValid() end                  -- in co-op only the host changes the world
function G.here() return maps.here() == G.id end
function G.ease(t) t = max(0, min(1, t)) return t * t * (3 - 2 * t) end
function G.flat(a, b) return sqrt((a.X - b.X) ^ 2 + (a.Y - b.Y) ^ 2) end

---------------------------------------------------------------- sound: the game's own, quieter from far away; a missing one is simply quiet
local SOUND = {bell = "BaseballBat/BaseballBat_Hit_Meta", boom = "RocketLauncher/RPG_Explosion_Meta", thunder = "Weather/Thunder_Meta", beep = "CountdownBeep/CountdownBeep_Meta", splash = "ZombieSpit/ZombieSpit_Launch_Meta",
  splat = "ZombieSpit/ZombieSpit_Impact_Meta", gurgle = "ZombieSpit/ZombieGurgle_LowFrequency_Meta", whoosh = "Grenade/GrenadeThrow_Meta", crack = "Cryogun/Shatter_Meta", cash = "Money/Money_Large_Meta", coin = "Money/Money_Small_Meta",
  charge = "ArcRifle/ArcRiflePowerUp_Meta", engine = "Helicopter/HelicopterTakeoff_Meta", horn = "Buzzer/Buzzer_Meta", yes = "Interface/Interface_Confirm_Meta", no = "Interface/Interface_Fail_Meta", clap = "Applause/Applause_Meta",
  fuse = "Crossbow/CrossbowFuse_Meta", bite = "Zombie/ZombieBite_Meta"}
G.SOUND = SOUND
function G.snd(name, at, volume, pitch)
  local n = SOUND[name]
  local s, p = n and StaticFindObject("/Game/Sound/" .. n .. "." .. n:match("[^/]+$")), UEHelpers.GetPlayer()
  if not (s and s:IsValid() and p:IsValid()) then return end
  local v = volume or 1
  if at then v = v * max(0, 1 - G.flat(p:K2_GetActorLocation(), at) / 3000) end
  if v > .02 then GS:PlaySound2D(p, s, v, pitch or 1, 0, nil, nil, false) end
end

---------------------------------------------------------------- everybody walking about, looked up four times a second
local Z, stamp = {}, 0
G.Z = Z
local function entry(z)
  local a = z:GetAddress()
  local e = Z[a]
  if not e then local q = z:K2_GetActorLocation() e = {z = z, why = {}, seen = stamp, x = q.X, y = q.Y, pz = q.Z} Z[a] = e end
  return e
end
-- speed(z, "why", k): share of the normal walking speed. Several reasons multiply; k = nil means that reason is over. Always put back.
function G.speed(z, why, k)
  if not z:IsValid() then return end
  local e = entry(z)
  if e.why[why] == k then return end
  if not e.base then e.base = z.WalkSpeedMult end
  e.why[why] = k
  local f, any = 1, false
  for _, v in pairs(e.why) do f = f * v any = true end
  z.WalkSpeedMult = e.base * f
  if not any then e.base = nil end
end
-- calm(z, true): it cannot bite for the moment
function G.calm(z, on)
  if not z:IsValid() then return end
  local e = entry(z)
  if on and not e.range then e.range = z.AttackRange z.AttackRange = 0
  elseif not on and e.range then z.AttackRange = e.range e.range = nil end
end
local function let_go(e)
  if e.z:IsValid() then
    if e.base then e.z.WalkSpeedMult = e.base end
    if e.range then e.z.AttackRange = e.range end
  end
  e.base, e.range, e.why = nil, nil, {}
  if G.on_forget then G.on_forget(e) end
end
-- plan(place) -> column, row on the drawing
function G.plan(q)
  local a, t = zcore.maps.at(0, 0), math.rad(G.def.turn or 0)
  local u, v = q.X - a.X, q.Y - a.Y
  return (v * math.cos(t) - u * math.sin(t)) / 500, -(u * math.cos(t) + v * math.sin(t)) / 500
end
-- The ground tiles are square and the skull is not, so now and then somebody climbs out just beyond the wall. He is put back inside at once.
local function fetch(z)
  if not G.host() or G.flying(z) then return end
  local q = z:K2_GetActorLocation()
  local c, r = G.plan(q)
  if c > 3.9 and c < 14.1 and r > 4.5 and r < 10.5 or c > 5.8 and c < 12.2 and r > 10 and r < 15 then return end      -- well inside, no need to measure
  if G.outside(c, r) <= .03 then return end
  local tr = math.max(4, math.min(14, r))
  for k = 1, 12 do
    local nc, nr = c + (9 - c) * k * .04, r + (tr - r) * k * .04
    if G.outside(nc, nr) == 0 and G.outside(nc + (nc < 9 and -.12 or .12), nr) == 0 or k == 12 then
      local p = zcore.maps.at(nc, nr) z:K2_SetActorLocation({X = p.X, Y = p.Y, Z = q.Z}, false, {}, true) return
    end
  end
end
local folk, known, turn, again = {}, {}, 0, 0                                   -- every zombie the game has made (it uses them again and again)
local function recruit()                                                        -- searching the whole game is dear: rarely, and in between the newcomers report themselves
  folk, known, again = {}, {}, 8
  for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z:IsValid() then folk[#folk+1] = z known[z:GetAddress()] = true end end
end
zcore.hooks.on("/Script/Exodus.ZombieCharacter:Spawn", function(self)           -- the same body comes back as somebody new: what held the old one is over
  local a = self:get():GetAddress()
  if Z[a] then let_go(Z[a]) Z[a] = nil end
end, function(self)
  local z = self:get()
  if z:IsValid() and not known[z:GetAddress()] then known[z:GetAddress()] = true folk[#folk+1] = z end
end)
local function visit(z)
  if not z:IsValid() then again = 0 return end
  local s = z.ZombieState
  if s ~= 1 and s ~= 2 then return end
  fetch(z)
  if s ~= 2 then return end
  local e, q = entry(z), z:K2_GetActorLocation()
  e.x, e.y, e.pz, e.seen, e.rec = q.X, q.Y, q.Z, stamp, zombies.record(z)
end
local function round_over()                                                     -- forget the dead. 1 = climbing out, 2 = walking (one can turn into the other in the middle of a round)
  for a, e in pairs(Z) do local s = e.z:IsValid() and e.z.ZombieState if s ~= 1 and s ~= 2 then let_go(e) Z[a] = nil end end
  stamp, turn = stamp + 1, 0
  if again <= 0 then recruit() end
end
local function look_around(dt)                                                  -- a few each frame, everybody four times a second
  again = again - dt
  if turn >= #folk then round_over() end
  for _ = 1, math.ceil(#folk * dt / .25) do
    turn = turn + 1
    if not folk[turn] then return end
    visit(folk[turn])
  end
end
G.look_around = look_around

---------------------------------------------------------------- the players, asked once a frame
local crew, places, asked = {}, {}, -1
local function ask()
  if asked == bus.now then return end
  asked, crew, places = bus.now, zcore.danger.players(), {}
  for i, p in ipairs(crew) do local l = p:K2_GetActorLocation() places[i] = {X = l.X, Y = l.Y, Z = l.Z, p = p} end
end
function G.players() ask() return crew end
function G.places() ask() return places end                                     -- {X=, Y=, Z=, p=}
function G.nearest(at)
  ask()
  local best, d
  for _, l in ipairs(places) do local e = G.flat(l, at) if not d or e < d then best, d = l.p, e end end
  return best, d
end

-- crowd(at, radius, function(e, distance) end) -> how many
function G.crowd(at, r, f)
  local n = 0
  for _, e in pairs(Z) do
    local d = (e.x - at.X) ^ 2 + (e.y - at.Y) ^ 2
    if d < r * r and e.z:IsValid() and e.z.ZombieState == 2 then n = n + 1 if f then f(e, sqrt(d)) end end
  end
  return n
end
function G.kill(z, style, push) if G.host() and z:IsValid() and z.ZombieState == 2 then zombies.kill(z, style, push) return z.ZombieState == 3 end return false end

---------------------------------------------------------------- flights: fly(actor, to, seconds, height, done). The game's own LaunchCharacter does nothing to zombies.
local air = {}
function G.flying(a) return a:IsValid() and air[a:GetAddress()] ~= nil end
function G.fly(a, to, secs, height, done, step)
  local q, key = a:K2_GetActorLocation(), a:GetAddress()
  if air[key] then return false end
  a.CharacterMovement:DisableMovement()
  local zombie = a.ZombieState ~= nil and a:GetClass():GetFName():ToString() ~= "BP_PlayerCharacter_C"
  if zombie then G.calm(a, true) end
  air[key] = {a = a, zombie = zombie, from = {X = q.X, Y = q.Y, Z = q.Z}, to = to, secs = secs, height = height or 200, t = 0, done = done, step = step}
  return true
end
local function land(key, f)
  air[key] = nil
  if not f.a:IsValid() then return end
  f.a.CharacterMovement:SetMovementMode(1, 0)
  if f.zombie then G.calm(f.a, false) end
end
function G.drop(a) local key = a:GetAddress() if air[key] then land(key, air[key]) end end      -- lets go at once
local function fly_step(dt)
  for key, f in pairs(air) do
    if not f.a:IsValid() then air[key] = nil
    elseif f.zombie and f.a.ZombieState ~= 2 or not f.zombie and f.a.IsDead then land(key, f)
    else
      f.t = f.t + dt
      local k = min(1, f.t / f.secs)
      local a, b = f.from, f.to
      f.a:K2_SetActorLocation({X = a.X + (b.X - a.X) * k, Y = a.Y + (b.Y - a.Y) * k, Z = a.Z + (b.Z - a.Z) * k + f.height * 4 * k * (1 - k)}, false, {}, true)
      if f.step then f.step(f, k) end
      if k >= 1 then land(key, f) if f.done then f.done(f.a) end end
    end
  end
end

function G.release() for key, f in pairs(air) do land(key, f) end for a, e in pairs(Z) do let_go(e) Z[a] = nil end end
bus.on("tick", function(dt)
  if next(air) then fly_step(dt) end
  if G.here() then G.look_around(dt) end
end)
bus.on("map_leave", function() G.release() end)
bus.on("stop", G.release)
do local function forget() for a in pairs(Z) do Z[a] = nil end air, folk, known, turn, again, crew, places, asked = {}, {}, {}, 0, 0, {}, {}, -1 end bus.on("level", forget) bus.on("map_gone", function(map) if map.def.id == "graves" then forget() end end) end
