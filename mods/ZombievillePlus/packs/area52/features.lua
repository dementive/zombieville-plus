-- What moves in Area 52, and what it does to you and to them. Everything announces itself first.
--   visitor      a saucer comes by about every 100 seconds and beams up whoever stands in its circle: zombies come back stranger, you come back
--                healed and somewhere else        searchlight  zombies in the light run faster and pay double. One of the four locks on to you when it sees you
--   truck        Moon Pies Express. Follows the road, flies off its end into the crater, blows up        missile  DO NOT STEP ON the button. It lands on the biggest crowd
--   sandbags     you hop over them, zombies bite across
--   puddles      zombies that wade through them swell up and burst, and that hurts the others
-- The saucer itself, the scar, the crystals and the crop circle: crash.lua
-- Moving things are components of the map's own ground actor, so they vanish with the map. F.call("visitor") starts one now (tests, jobs).
local zcore, pack = ...
local bus, fx, zombies, maps, assets = zcore.bus, zcore.fx, zcore.zombies, zcore.maps, zcore.assets
local danger, ui, money, gear, camera = zcore.danger, zcore.ui, zcore.money, zcore.gear, zcore.camera
local UEHelpers = require("UEHelpers")
local PMC = StaticFindObject("/Script/ProceduralMeshComponent.ProceduralMeshComponent")
local LAMP = StaticFindObject("/Script/Engine.PointLightComponent")
local IDENT = {Rotation = {X=0,Y=0,Z=0,W=1}, Translation = {X=0,Y=0,Z=0}, Scale3D = {X=1,Y=1,Z=1}}
local rad, deg, sin, cos, atan, sqrt, max, min, abs, floor, rnd, pi = math.rad, math.deg, math.sin, math.cos, math.atan, math.sqrt, math.max, math.min, math.abs, math.floor, math.random, math.pi
local ID, FLOOR = "area52", 12
local function there(c, r, up) return maps.at(c, r, (up or 0) + FLOOR) end      -- a place on the sand
local PLAN = maps.defs[ID].plan                             -- where everything stands: see pack.lua
local function spot(name, x, y)                             -- a place of the plan, or a point x in front of and y beside it
  local p = PLAN[name] local q, a = there(p[1], p[2]), math.rad(p[3] or 0)
  if x then q.X, q.Y = q.X + x * math.cos(a) - y * math.sin(a), q.Y + x * math.sin(a) + y * math.cos(a) end
  return q, a
end
local GREEN, CYAN, RED, WHITE, AMBER, VIOLET = {.35, 1, .18}, {.25, .85, 1}, {1, .12, .05}, {1, .95, .78}, {1, .55, .12}, {.62, .35, 1}
local F = {count = {}, puddles = {}, auto = true}
zcore.area52 = F
local S                                                     -- everything of the map that stands right now
local told = {}
local function ease(t) t = max(0, min(1, t)) return t * t * (3 - 2 * t) end
local function away(a, b) return sqrt((a.X - b.X) ^ 2 + (a.Y - b.Y) ^ 2) end
local function host() return UEHelpers.GetGameModeBase():IsValid() end
local function tell(key, title, sub, o) if told[key] then return end told[key] = true ui.toast(title, sub, o) end
local function did(what, n) F.count[what] = (F.count[what] or 0) + (n or 1) bus.emit("area52", what, n or 1) end
local function sound(name, at, volume, pitch) gear.sound(name, at, volume, pitch) end

---------------------------------------------------------------- things that move
local loc, rot, scl = {X=0,Y=0,Z=0}, {Pitch=0,Yaw=0,Roll=0}, {X=1,Y=1,Z=1}
local FAR = -6000
local function toy(name, scale, actor, at, yaw)
  local parts = assets.building(actor or S.map.ground, pack.art("map/area52_" .. name), at or {X = S.o.X, Y = S.o.Y, Z = FAR}, yaw or 0, scale or 1)
  for i = 2, #parts do parts[i]:K2_AttachToComponent(parts[1], FName("None"), 1, 1, 1, false) end
  local t = {c = parts[1], parts = parts, s = scale or 1}
  function t.put(x, y, z, yaw, pitch, roll)
    loc.X, loc.Y, loc.Z, rot.Yaw, rot.Pitch, rot.Roll = x, y, z, yaw or 0, pitch or 0, roll or 0
    t.x, t.y, t.z = x, y, z
    assets.move(t.c, loc, rot)
  end
  function t.size(k) scl.X, scl.Y, scl.Z = k * t.s, k * t.s, k * t.s t.c:SetWorldScale3D(scl) end
  function t.show(on) if t.shown ~= on then t.shown = on t.c:SetVisibility(on, true) end end
  function t.glow(i, power) local c = parts[i] if c then c:GetMaterial(0):SetScalarParameterValue(FName("SecondaryEmissiveBoost"), power) end end
  return t
end
local shapes = {}
local function cone()                                       -- along +X: a narrow end at 0, a ring of radius 1 at 1
  if shapes.cone then return shapes.cone end
  local m, n = {name = "area52_cone", v = {}, n = {}, uv = {}, t = {}}, 28
  for i = 0, n do
    local a = i / n * 2 * pi
    for k = 0, 1 do local r = k == 0 and .10 or 1 m.v[#m.v+1] = {X = k, Y = cos(a) * r, Z = sin(a) * r} m.n[#m.n+1] = {X = 0, Y = cos(a), Z = sin(a)} m.uv[#m.uv+1] = {X = i / n, Y = k} end
  end
  for i = 0, n - 1 do for _, q in ipairs{i*2, i*2+1, i*2+2, i*2+1, i*2+3, i*2+2, i*2, i*2+2, i*2+1, i*2+1, i*2+2, i*2+3} do m.t[#m.t+1] = q end end
  shapes.cone = m return m
end
local function disc()
  if not shapes.disc then
    local up = {X = 0, Y = 0, Z = 1}
    shapes.disc = {name = "area52_disc", v = {{X=-1,Y=-1,Z=0}, {X=1,Y=-1,Z=0}, {X=1,Y=1,Z=0}, {X=-1,Y=1,Z=0}}, n = {up, up, up, up}, uv = {{X=0,Y=0}, {X=1,Y=0}, {X=1,Y=1}, {X=0,Y=1}}, t = {0,1,2, 0,2,3, 0,2,1, 0,3,2}}
  end
  return shapes.disc
end
local function dome()                                       -- the night sky, seen from inside
  if shapes.dome then return shapes.dome end
  local m, n, k = {name = "area52_dome", v = {}, n = {}, uv = {}, t = {}}, 32, 8
  for j = 0, k do for i = 0, n do local a, e = i / n * 2 * pi, (1 - j / k) * pi * .5 - .06 m.v[#m.v+1] = {X = cos(a) * cos(e), Y = sin(a) * cos(e), Z = sin(e)} m.n[#m.n+1] = {X = 0, Y = 0, Z = 1} m.uv[#m.uv+1] = {X = i / n, Y = j / k} end end
  for j = 0, k - 1 do for i = 0, n - 1 do local a = j * (n + 1) + i for _, q in ipairs{a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1, a, a + n + 1, a + 1, a + 1, a + n + 1, a + n + 2} do m.t[#m.t+1] = q end end end
  shapes.dome = m return m
end
local LOOK = {add = {"/Game/MasterMaterials/M_AddGlow.M_AddGlow", "MainShape", "Tint"}, soft = {"/Game/MasterMaterials/M_MYWIDGE.M_MYWIDGE", "SlateUI", "TintColorAndOpacity"}, flat = {"/Game/MasterMaterials/M_BasicParticle.M_BasicParticle", "Shape", "MainColor"}}
local KIND = {beam = "add", rings = "add", pool = "soft", shaft = "soft", zone = "add", wave = "soft", comet = "soft", blast = "soft", target = "soft", sky = "flat"}
local tint = {R=0,G=0,B=0,A=1}
local function sheet(mesh, pic, color, alpha, glow)         -- a piece of light: unlit, see-through
  local look, how = LOOK[KIND[pic]], KIND[pic]
  local m = assets.material(S.map.ground, nil, look[1])
  m:SetTextureParameterValue(FName(look[2]), assets.texture(pack.art("map/area52_" .. pic .. ".png")))
  if how == "soft" then m:SetScalarParameterValue(FName("OpacityFromTexture"), 1) end
  local c = assets.build(S.map.ground, mesh, m)
  c:SetCastShadow(false)
  local t, main = {c = c}, FName(look[3])
  function t.color(k, a, g)
    g = (g or 1) * (how == "add" and a or 1)
    tint.R, tint.G, tint.B, tint.A = k[1] * g, k[2] * g, k[3] * g, a
    m:SetVectorParameterValue(main, tint)
  end
  function t.put(x, y, z, sx, sy, sz, yaw, pitch)
    loc.X, loc.Y, loc.Z, rot.Yaw, rot.Pitch, rot.Roll = x, y, z, yaw or 0, pitch or 0, 0
    assets.move(c, loc, rot)
    if t.sy ~= sy or not t.sx or abs(sx - t.sx) > .006 * t.sx then t.sx, t.sy = sx, sy scl.X, scl.Y, scl.Z = sx, sy, sz c:SetWorldScale3D(scl) end    -- every call into the engine costs, so only what changed
  end
  function t.show(on) if t.shown ~= on then t.shown = on c:SetVisibility(on, false) end end
  t.color(color or WHITE, alpha or 1, glow or 1) t.show(false)
  return t
end
local function lamp(color, reach, power)
  local c = S.map.ground:AddComponentByClass(LAMP, true, IDENT, false)
  c:SetMobility(2) c:SetCastShadows(false) c:SetAttenuationRadius(reach) c:SetIntensity(0)
  c:SetLightColor({R = color[1], G = color[2], B = color[3], A = 1}, false)
  local t = {c = c}
  function t.put(x, y, z) loc.X, loc.Y, loc.Z = x, y, z c:K2_SetWorldLocation(loc, false, {}, true) end
  function t.power(k) if t.k ~= k then t.k = k c:SetIntensity(k * power) end end
  function t.color(k) c:SetLightColor({R = k[1], G = k[2], B = k[3], A = 1}, false) end
  return t
end
local function strong(e) return e.boss end
local function foil(e) return e.rec and e.rec.type == "area52_tinfoil" end
local RIM = maps.defs[ID].barriers[1]
local function inside(at, margin)                           -- inside the rim, and at least so far away from it?
  local o, u = there(1, 1), there(2, 2)                     -- where column 1, row 1 is, and one tile further
  local c, r = 1 + (at.Y - o.Y) / (u.Y - o.Y), 1 + (at.X - o.X) / (u.X - o.X)
  local hit, near = false, 1e9
  for i = 1, #RIM - 1 do
    local a, b = RIM[i], RIM[i + 1]
    if (a[2] > r) ~= (b[2] > r) and c < (b[1] - a[1]) * (r - a[2]) / (b[2] - a[2]) + a[1] then hit = not hit end
    local dx, dy = b[1] - a[1], b[2] - a[2] local k = max(0, min(1, ((c - a[1]) * dx + (r - a[2]) * dy) / max(1e-9, dx * dx + dy * dy)))
    near = min(near, (c - a[1] - dx * k) ^ 2 + (r - a[2] - dy * k) ^ 2)
  end
  return hit and near >= ((margin or 0) / 500) ^ 2
end
F.inside = inside
local function scale(z, x, y, w) scl.X, scl.Y, scl.Z = x, y, w z:SetActorScale3D(scl) end
F.on_hush = {}

---------------------------------------------------------------- the scenery that lives
local function build_life()
  local L = {}
  S.life = L
  L.sky = sheet(dome(), "sky", {1, 1, 1}, 1, 1.15)
  local mid = there((S.map.def.w + 1) / 2, (S.map.def.h + 1) / 2) L.sky.put(mid.X, mid.Y, -200, 9000, 9000, 7200, -84) L.sky.show(true)
  local q, a if PLAN.pumpjack then q, a = spot("pumpjack")
  L.beam, L.crank = toy("pumpjack_beam", 1.1), toy("crank", 1.1)
  L.pump = {q.X + .05 * 110 * cos(a), q.Y + .05 * 110 * sin(a), q.Z + 262, q.X - 1.35 * 110 * cos(a), q.Y - 1.35 * 110 * sin(a), q.Z + 110}
  end
  if PLAN.cow then
  L.cow, L.pet, L.light = toy("cow", .85), toy("mini_ufo", 1), sheet(cone(), "beam", GREEN, .42, 1.5)
  L.spot = sheet(disc(), "zone", GREEN, .55, 1.4)
  L.at = spot("cow")
  L.cow.show(true) L.pet.show(true) L.light.show(true) L.spot.show(true)
  L.light.put(L.at.X, L.at.Y, L.at.Z + 505, 500, 150, 150, 0, -90) L.spot.put(L.at.X, L.at.Y, FLOOR + 9, 160, 160, 1)
  end
  L.weeds = {}
  for i = 1, 2 do L.weeds[i] = {t = toy("weed", .8 + .25 * i), wait = i * 5} end
  L.warn = {}
  for i, w in ipairs(PLAN.warn) do local t, p = toy("warn_lamp"), there(w[1], w[2]) t.put(p.X, p.Y, p.Z, 180) t.glow(1, .05) t.glow(2, .05) L.warn[i] = t end
end
local function step_life(dt, t)
  local L = S.life
  local w = t * 1.15
  if L.beam then L.beam.put(L.pump[1], L.pump[2], L.pump[3], 60, 13 * sin(w)) L.crank.put(L.pump[4], L.pump[5], L.pump[6], 150, 0, deg(w) % 360) end
  if L.cow then L.cow.put(L.at.X, L.at.Y, L.at.Z + 235 + 26 * sin(t * .9), (t * 24) % 360, 9 * sin(t * .7), 14 * sin(t * .53))
  L.pet.put(L.at.X, L.at.Y, L.at.Z + 520 + 10 * sin(t * 1.4), (t * -50) % 360, 0, 4 * sin(t * 1.1)) end
  for i, e in ipairs(L.weeds) do
    if e.wait then e.wait = e.wait - dt
      if e.wait <= 0 then e.wait = nil local r = PLAN.weeds[1] + rnd() * (PLAN.weeds[2] - PLAN.weeds[1]) local p = there(-1, r) e.x, e.y, e.v, e.h, e.up, e.roll, e.x0 = p.X, p.Y, 240 + rnd() * 160, 60, 0, 0, p.X e.t.show(true) end
    elseif F.seen(e.x0, e.y) or (S.frame + i) % 4 == 0 then
      local dt = bus.now - (e.at or bus.now) e.at = bus.now
      e.y, e.up, e.roll = e.y + e.v * dt, e.up - 900 * dt, e.roll + e.v * 1.1 * dt
      e.h = e.h + e.up * dt
      if e.h < 45 then e.h, e.up = 45, 190 + rnd() * 160 end
      e.t.put(e.x0 + 70 * sin(e.y / 420), e.y, FLOOR + e.h, 90, -(e.roll % 360))
      if e.y > S.right + 900 then e.at = nil e.wait = 9 + rnd() * 14 e.t.show(false) end
    end
  end
  if floor(t * 8) ~= L.beat then                                                     -- the wreck: three colours take turns
    L.beat = floor(t * 8)
    for i = 2, 4 do S.wreck.glow(i, (.35 + 1.3 * max(0, sin(L.beat * .55 + i * 2.1)) ^ 2) * (S.power or 1)) end
    local on = S.truck and S.truck.warn and L.beat % 4 < 2
    if on ~= L.on then L.on = on for i, k in ipairs(L.warn) do k.glow(1, on and 4 or .05) k.glow(2, on == false and S.truck and S.truck.warn and 4 or .05) end end
  end
end

---------------------------------------------------------------- the army's searchlights: one for each side of the crater
local FAST, REACH = 1.45, 235
local function build_search()
  S.lights, S.calm, S.fast = {}, 6, {}
  local mid = spot("wreck")
  for i, p in ipairs(PLAN.lights) do
    local q = there(p[1], p[2])
    local s = {x = q.X, y = q.Y, z = q.Z + 290, head = toy("searchlight", 1.15), cone = sheet(cone(), "shaft", WHITE, .30, 1), spot = sheet(disc(), "pool", WHITE, .35, 1), lamp = lamp(WHITE, 620, 7500),
               a = atan(q.Y - mid.Y, q.X - mid.X), way = i * 1.7, r = REACH, seen = 0, mode = "sweep", t = 0}
    s.px, s.py = mid.X + cos(s.a) * 1500, mid.Y + sin(s.a) * 1500
    s.spot.put(s.px, s.py, FLOOR + 21, REACH, REACH, 1) s.lamp.put(s.px, s.py, FLOOR + 230) s.lamp.c:K2_AttachToComponent(s.spot.c, FName("None"), 1, 1, 1, false)       -- the light travels with the spot
    s.cone.show(true) s.spot.show(true) s.lamp.power(1)
    S.lights[i] = s
  end
  S.mid = mid
end
local function in_light(x, y)
  for _, s in ipairs(S and S.lights or {}) do if (x - s.px) ^ 2 + (y - s.py) ^ 2 < REACH ^ 2 then return s end end
end
F.in_light = in_light
local function step_light(s, dt, now)
  s.t = s.t + dt
  local tx, ty
  if s.mode == "lock" then
    local p = s.who
    if not (p and p:IsValid()) or p.IsDead or s.t > 6.5 then s.mode, s.t, s.who, S.calm, S.locked = "sweep", 0, nil, 14, nil
    else local l = p:K2_GetActorLocation() tx, ty = l.X, l.Y end
  end
  if not tx then                                                                   -- to and fro over its own side of the crater
    s.way = s.way + dt * .11
    local a, r = s.a + .60 * sin(s.way * 2.6), 1500 + 560 * sin(s.way * 4.1 + .8) tx, ty = S.mid.X + cos(a) * r, S.mid.Y + sin(a) * r
  end
  local dx, dy = tx - s.px, ty - s.py
  local d = max(1, sqrt(dx * dx + dy * dy))
  local v = min(d * 2.2, s.mode == "lock" and 430 or 330) * dt
  s.px, s.py = s.px + dx / d * min(v, d), s.py + dy / d * min(v, d)
  local ax, ay, az = s.px - s.x, s.py - s.y, FLOOR - s.z
  local flat = max(1, sqrt(ax * ax + ay * ay)) local yaw, pitch, long = deg(atan(ay, ax)), deg(atan(az, flat)), sqrt(flat * flat + az * az)
  s.head.put(s.x, s.y, s.z, yaw, pitch) s.cone.put(s.x + ax / long * 45, s.y + ay / long * 45, s.z + az / long * 45, max(60, long - 45), REACH * .92, REACH * .92, yaw, pitch)
  s.spot.put(s.px, s.py, FLOOR + 21, REACH, REACH, 1)
  local c = s.mode == "lock" and (floor(now * 5) % 2 == 0 and RED or AMBER) or WHITE
  if c ~= s.color then s.color = c s.cone.color(c, s.mode == "lock" and .42 or .28, 1) s.spot.color(c, s.mode == "lock" and .60 or .32, 1) s.lamp.color(c) end
end
local function step_search(dt, now)
  for i, s in ipairs(S.lights) do                              -- every second frame, and out of the picture every sixth
    s.due = (s.due or 0) + dt
    if (S.frame + i) % ((s.mode == "lock" or S.all_seen or F.seen(s.px, s.py, 1650) or F.seen(s.x, s.y, 1500)) and 2 or 6) == 0 then step_light(s, s.due, now) s.due = 0 end
  end
  S.calm = S.calm - dt
  S.look = (S.look or 0) - dt
  if S.look > 0 then return end
  S.look = .1
  if not S.locked and S.calm <= 0 then                                             -- only one of them follows you at a time
    for _, s in ipairs(S.lights) do
      local seen
      for _, p in ipairs(danger.players()) do local l = p:K2_GetActorLocation() if (l.X - s.px) ^ 2 + (l.Y - s.py) ^ 2 < REACH ^ 2 then seen = p end end
      s.seen = seen and s.seen + .1 or max(0, s.seen - .1)
      if s.seen > .45 then
        s.mode, s.who, s.t, s.seen, S.locked = "lock", seen, 0, 0, s
        sound("CountdownBeep/CountdownBeep_Meta", nil, .8, .7)
        tell("search", "SPOTTED!", "Zombies in the light run faster. They also pay double.", {color = RED})
        did("spotted")
        break
      end
    end
  end
  if not host() then return end
  local now_in = {}
  for _, e in ipairs(gear.crowd()) do if in_light(e.x, e.y) and not foil(e) then
    now_in[e.a] = e.z
    if not S.fast[e.a] and abs(e.z.CustomTimeDilation - 1) < .01 then e.z.CustomTimeDilation = FAST end
  end end
  for a, z in pairs(S.fast) do if not now_in[a] and z:IsValid() and abs(z.CustomTimeDilation - FAST) < .01 then z.CustomTimeDilation = 1 end end
  S.fast = now_in
end

---------------------------------------------------------------- the truck: nobody told the driver that the road ends here
local FLIGHT, SLIDE = .95, .45
function F.start_truck()
  if S.truck then return false end
  local R = PLAN.road
  local T = {t = 0, warn = true, mode = "road", a = there(R.stop, R.row), b = there(R.land[1], R.land[2]), c = there(R.rest[1], R.rest[2]), y = S.right + 2600, v = 2100, hit = {}, toy = S.rig.truck}
  S.truck = T
  danger.warn({at = {X = T.a.X, Y = S.right, Z = 60}, yaw = -90, length = S.right - T.a.Y, width = 300}, 2.6, {owner = "area52"})
  danger.warn({at = {X = T.b.X, Y = T.b.Y, Z = 60}, radius = 320}, 1.6 + (T.y - T.a.Y) / T.v + FLIGHT, {owner = "area52"})
  sound("Weather/Thunder_Meta", nil, .35, 2.2)
  tell("truck", "MOON PIES EXPRESS", "Fresh every minute. The road ends. The truck does not.", {color = AMBER})
  return true
end
local function truck_boom(T)
  local at = {X = T.c.X, Y = T.c.Y, Z = 60}
  fx.play("Explosion", at, {scale = 1.9}) fx.flash({X = at.X, Y = at.Y, Z = 240}, {color = AMBER, size = 1100})
  fx.burst(at, {preset = "shock", ground = true}) fx.burst({X = at.X, Y = at.Y, Z = 160}, {preset = "stars", color = AMBER, count = 18, clump = 2})
  fx.splat({X = at.X, Y = at.Y, Z = 20}, {shape = "scorch", size = 420, seconds = 20})
  camera.shake(3, .7) sound("RocketLauncher/RPG_Explosion_Meta", nil, .9, .9)
  if not host() then return end
  for _, e in ipairs(gear.near(at, 420)) do
    local k = max(e.d, 1)
    if gear.hurt(e, gear.unit() * (strong(e) and 3 or 20), {style = "explode", push = {X = (e.x - at.X) / k * 800, Y = (e.y - at.Y) / k * 800, Z = 750}}) then T.kills = (T.kills or 0) + 1 did("truck_kill") end
  end
end
local function run_over(T, x, y, yaw)                        -- whoever is in front of the bumper
  local a = rad(yaw) local ca, sa = cos(a), sin(a)
  local function hit(px, py) local dx, dy = px - x, py - y local along, side = dx * ca + dy * sa, -dx * sa + dy * ca return abs(side) < 165 and along > -430 and along < 520 end
  for _, e in ipairs(gear.crowd()) do
    if not T.hit[e.a] and e.h < 260 and hit(e.x, e.y) then
      T.hit[e.a] = true
      fx.burst({X = e.x, Y = e.y, Z = 90}, {preset = "gore", count = 10, clump = 3})
      if gear.hurt(e, gear.unit() * (strong(e) and 2 or 20), {style = "volley", push = {X = 1500 * ca + rnd(-400, 400), Y = 1500 * sa, Z = 700}}) then T.kills = (T.kills or 0) + 1 did("truck_kill") else gear.push(e, {X = ca, Y = sa}, 1500, {dir = true, up = 700, spin = 500}) end
      camera.shake(.6, .15)
    end
  end
  for _, p in ipairs(danger.players()) do
    local l, id = p:K2_GetActorLocation(), p:GetAddress()
    if not T.hit[id] and l.Z < 260 and hit(l.X, l.Y) then
      T.hit[id] = true
      danger.hurt(p, 75, {push = 1300, lift = 650, from = {X = l.X - 160 * ca, Y = l.Y - 160 * sa}})
      camera.shake(2, .5) did("truck_player")
    end
  end
end
local function step_truck(dt)
  local T = S.truck
  if not T then return end
  T.t = T.t + dt
  if T.t < 1.6 then return end
  local rig = S.rig
  if not T.go then T.go = true T.toy.show(true) rig.beam1.show(true) rig.beam2.show(true) rig.lamp.power(1) sound("Helicopter/HelicopterTakeoff_Meta", nil, .6, 1.4) end
  local x, y, z, yaw, pitch, roll
  if T.mode == "road" then
    T.y = T.y - T.v * dt
    x, y, z, yaw, pitch, roll = T.a.X, T.y, 2 + 3 * abs(sin(T.t * 17)), -90, 0, .6 * sin(T.t * 23)
    if host() then run_over(T, x, y, yaw) end
    if T.y <= T.a.Y then
      T.mode, T.k, T.warn = "air", 0, false
      fx.burst({X = x, Y = y, Z = 40}, {preset = "dust", count = 14, clump = 3, size = 130, speed = 500}) sound("RocketLauncher/RPG_Fire_Meta", nil, .5, 1.5)
    end
  end
  if T.mode == "air" then
    T.k = T.k + dt / FLIGHT local k = min(1, T.k)
    x, y, z = T.a.X + (T.b.X - T.a.X) * k, T.a.Y + (T.b.Y - T.a.Y) * k, 4 + 1400 * k * (1 - k)
    yaw, pitch, roll = -90 + 34 * k * k, 18 - 44 * k, 16 * sin(k * pi * 1.5)
    if k >= 1 then
      T.mode, T.k = "slide", 0
      fx.burst({X = x, Y = y, Z = 30}, {preset = "dust", count = 22, clump = 3, size = 170, speed = 650, ground = true}) camera.shake(2.4, .4)
      if host() then danger.strike({at = {X = x, Y = y, Z = 60}, radius = 300}, {damage = 75, push = 1000, lift = 550}) end
    end
  end
  if T.mode == "slide" then
    T.k = T.k + dt / SLIDE local k = min(1, T.k) local e = 1 - (1 - k) ^ 2
    x, y, z = T.b.X + (T.c.X - T.b.X) * e, T.b.Y + (T.c.Y - T.b.Y) * e, 10 * (1 - k)
    yaw, pitch, roll = -56, -8 * (1 - k) - 5, 9 * k
    if host() then run_over(T, x, y, yaw) end
    if k >= 1 then T.mode, T.k = "burn", 0 rig.beam1.show(false) rig.beam2.show(false) rig.lamp.power(0) truck_boom(T) end
  end
  if T.mode == "burn" then                                    -- it burns a moment, then the soft ground takes it
    T.k = T.k + dt
    x, y, z, yaw, pitch, roll = T.c.X, T.c.Y, -230 * ease((T.k - 1.5) / 1.1), -56, -5 - 14 * ease((T.k - 1.5) / 1.1), 9
    if T.k > (T.puff or 0) then
      T.puff = T.k + .08
      fx.burst({X = x + rnd(-190, 190), Y = y + rnd(-190, 190), Z = 130}, {shape = "flame", colors = {AMBER, {1, .8, .3}}, count = 4, clump = 3, size = 90, speed = 160, life = .4, glow = 2})
      if T.k > 1.5 then fx.burst({X = x, Y = y, Z = 20}, {preset = "dust", count = 4, clump = 3, size = 120, speed = 300, ground = true}) end
    end
    if T.k > 2.7 then
      T.toy.show(false)
      if (T.kills or 0) >= 3 then ui.toast("SPECIAL DELIVERY", T.kills .. " zombies, one bumper.", {color = AMBER}) end
      S.truck = nil
      return
    end
  end
  T.toy.put(x, y, z, yaw, pitch, roll)
  if T.mode == "road" or T.mode == "air" then
    local a = rad(yaw) local ca, sa = cos(a), sin(a)
    for i, b in ipairs{rig.beam1, rig.beam2} do local o = (i * 2 - 3) * 72 b.put(x + ca * 440 - sa * o, y + sa * 440 + ca * o, z + 92, 900, 190, 120, yaw + (i * 2 - 3) * 3, pitch - 5) end
    rig.lamp.put(x + ca * 860, y + sa * 860, z + 190)
    if T.mode == "road" and T.t > (T.puff or 0) then T.puff = T.t + .05 fx.burst({X = x + rnd(-120, 120), Y = y + 420, Z = 40}, {preset = "dust", count = 3, clump = 3, size = 60, rank = .6}) end
    if T.mode == "air" then T.puff = 0 end
  end
end

---------------------------------------------------------------- the missile
local LOAD = 75
local function build_missile()
  local q, a = spot("transporter") local yaw = PLAN.transporter[3]
  local M = {toy = toy("missile", 1.15), base = {X = q.X - 3.55 * 115 * cos(a), Y = q.Y - 3.55 * 115 * sin(a), Z = q.Z + 215}, dome = toy("button_dome", 1.1), ring = sheet(disc(), "target", RED, .9, 2), lamp = lamp(AMBER, 900, 26000), t = 0, load = 0, mode = "ready"}
  M.yaw = yaw M.at = spot("button") M.z = M.at.Z + 17
  M.toy.put(M.base.X, M.base.Y, M.base.Z, M.yaw, 0) M.toy.show(true)
  M.dome.put(M.at.X, M.at.Y, M.z, 180) M.dome.show(true)
  S.missile = M
end
local function crowd_center()                               -- where do most of them stand?
  local l, best, n = gear.crowd(), nil, 0
  for i = 1, #l, max(1, floor(#l / 24)) do
    local c, x, y = 0, 0, 0
    for _, e in ipairs(l) do if (e.x - l[i].x) ^ 2 + (e.y - l[i].y) ^ 2 < 420 ^ 2 then c, x, y = c + 1, x + e.x, y + e.y end end
    if c > n then n, best = c, {X = x / c, Y = y / c, Z = 60} end
  end
  return best, n
end
function F.start_missile(who)
  local M = S.missile
  if M.mode ~= "ready" then return false end
  M.mode, M.t, M.beep = "up", 0, 0
  ui.banner("YOU STEPPED ON IT", "Stay out of the red circle", {color = RED, seconds = 2})
  did("missile")
  return true
end
local BLAST = 560
local function boom(M)
  local at = M.aim
  fx.play("Explosion", {X = at.X, Y = at.Y, Z = 60}, {scale = 2.6}) fx.play("GasExplosion", {X = at.X, Y = at.Y, Z = 40}, {scale = 2})
  fx.flash({X = at.X, Y = at.Y, Z = 260}, {color = AMBER, size = 1600})
  fx.burst({X = at.X, Y = at.Y, Z = 60}, {preset = "shock", ground = true}) fx.splat({X = at.X, Y = at.Y, Z = 20}, {shape = "scorch", size = 620, seconds = 25})
  camera.shake(4, .9) sound("RocketLauncher/RPG_Explosion_Meta", nil, 1, .7)
  if not host() then return end
  local n = 0
  for _, e in ipairs(gear.near(at, BLAST)) do
    local k = max(e.d, 1)
    if gear.hurt(e, gear.unit() * (strong(e) and 5 or 30), {style = "explode", push = {X = (e.x - at.X) / k * 900, Y = (e.y - at.Y) / k * 900, Z = 800}}) then n = n + 1 end
  end
  danger.strike({at = at, radius = BLAST * .8}, {damage = 85, push = 1100, lift = 600})
  did("missile_kill", n)
  if n >= 5 then local pay = n * 20 money.add(pay) ui.toast("DIRECT HIT: " .. n, "The army pays $" .. pay .. " and denies it.", {color = AMBER}) end
end
local function step_missile(dt, now)
  local M = S.missile
  M.t = M.t + dt
  if M.mode == "ready" then
    if S.frame % 3 ~= 0 or not F.seen(M.at.X, M.at.Y) then return end
    local down = false
    for _, p in ipairs(danger.players()) do local l = p:K2_GetActorLocation() if away(l, M.at) < 78 and l.Z < 260 then down = p end end
    M.dome.put(M.at.X, M.at.Y, M.z + 4 * sin(now * 4), 180)
    if floor(now * 6) ~= M.beat then M.beat = floor(now * 6) M.dome.glow(2, .75 + .55 * sin(M.beat * .8)) end
    if down and host() then F.start_missile(down) end
    return
  end
  if M.sink ~= true then M.sink = true M.dome.put(M.at.X, M.at.Y, M.z - 20, 180) M.dome.glow(2, .05) end
  if M.mode == "up" then
    if M.t > M.beep then M.beep = M.beep + .5 sound("CountdownBeep/CountdownBeep_Meta", nil, .9, .8 + M.t * .12) end
    local k = ease(M.t / 1.7)
    M.toy.put(M.base.X, M.base.Y, M.base.Z, M.yaw, 84 * k)
    if M.t > .35 and not M.aim then M.aim = crowd_center() or {X = M.at.X + rnd(-900, 900), Y = M.at.Y + rnd(-900, 900), Z = 60} M.ring.show(true) end
    if M.t > 1.7 then
      if not M.fire then M.fire = true sound("RocketLauncher/RPG_Fire_Meta", nil, 1, .6) camera.shake(1.6, 1.2) end
      M.lamp.put(M.base.X, M.base.Y, M.base.Z + 20) M.lamp.power(.7 + .3 * rnd())
      fx.burst({X = M.base.X, Y = M.base.Y, Z = M.base.Z - 90}, {preset = "dust", count = 6, clump = 3, size = 110, speed = 420, ground = true})
      fx.burst({X = M.base.X, Y = M.base.Y, Z = M.base.Z - 20}, {shape = "flame", colors = {AMBER, {1, .8, .3}}, count = 6, clump = 3, size = 90, speed = 160, life = .35, glow = 2})
    end
    if M.t > 2.3 then M.mode, M.t, M.z1, M.vz = "fly", 0, M.base.Z, 150 end
  elseif M.mode == "fly" then
    M.vz = M.vz + 3600 * dt
    M.z1 = M.z1 + M.vz * dt
    if M.z1 < 5200 then
      M.toy.put(M.base.X, M.base.Y, M.z1, M.yaw, 84 + min(6, M.t * 10), M.t * 200) M.lamp.put(M.base.X, M.base.Y, M.z1 - 60)
      fx.burst({X = M.base.X, Y = M.base.Y, Z = M.z1 - 30}, {shape = "smoke", color = {.55, .52, .5}, count = 3, clump = 3, size = 120, speed = 60, life = .9})
    else M.lamp.power(0) end
    if M.t > 2.6 then M.mode, M.t = "fall", 0 end
  elseif M.mode == "fall" then
    local k = min(1, M.t / .55)
    local z = 4600 * (1 - k) + 60
    M.toy.put(M.aim.X - 700 * (1 - k), M.aim.Y, z + 560, 0, -83, M.t * 300) M.lamp.put(M.aim.X, M.aim.Y, z + 700) M.lamp.power(1)
    if k >= 1 then M.toy.show(false) M.ring.show(false) M.lamp.power(0) boom(M) M.mode, M.t, M.aim, M.fire, M.load = "empty", 0, nil, nil, 0 end
  elseif M.mode == "empty" then
    if M.t > LOAD then
      M.mode, M.t = "load", 0
      M.toy.put(M.base.X, M.base.Y, M.base.Z, M.yaw, 0) M.toy.size(.02) M.toy.show(true)
      fx.burst({X = M.base.X, Y = M.base.Y + 280, Z = 220}, {preset = "stars", count = 14, clump = 3}) sound("WeaponCrate/SpecialCrateOpen", M.base, .8, 1)
    end
  elseif M.mode == "load" then
    M.toy.size(max(.02, ease(M.t / .5) * (1 + .12 * sin(min(1, M.t / .8) * pi))))
    if M.t > .8 then M.toy.size(1) M.mode, M.sink = "ready", nil end
  end
  if M.aim then                                             -- the circle follows the crowd, then stays: fair is fair
    if M.mode == "up" and (M.think or 0) < now then M.think = now + .25 M.want = crowd_center() end
    if M.mode == "up" and M.want then M.aim.X, M.aim.Y = M.aim.X + (M.want.X - M.aim.X) * min(1, dt * 3), M.aim.Y + (M.want.Y - M.aim.Y) * min(1, dt * 3) end
    local pop = 1 + .06 * sin(now * 14)
    M.ring.put(M.aim.X, M.aim.Y, FLOOR + 24, BLAST * pop, BLAST * pop, 1, (now * 70) % 360)
  end
end

---------------------------------------------------------------- the puddles
local HOT, SWELL = 4, 2.4
function F.puddle(at, radius, secs, own)                    -- also for the goo that natives leave behind
  F.puddles[#F.puddles+1] = {x = at.X, y = at.Y, r = radius, till = secs and bus.now + secs or nil, own = own}
end
local growing = {}
local function burst(g)
  local e = g.e
  local at = {X = e.x, Y = e.y, Z = 70}
  fx.burst(at, {preset = "slime", count = 26, clump = 4, speed = 420}) fx.play("GasExplosion", at, {scale = 1.1}) fx.flash({X = at.X, Y = at.Y, Z = 160}, {color = GREEN, size = 500})
  sound("ZombieSpit/ZombieSpit_Launch_Meta", at, 1, .7) camera.shake(.7, .2)
  zombies.kill({z = e.z}, "explode", {X = 0, Y = 0, Z = 400}) -- a table: a bare zombie object does nothing here
  if e.z:IsValid() then e.z:SetActorScale3D(g.size) end
  for _, o in ipairs(gear.near(at, 260)) do if o ~= e and gear.hurt(o, gear.unit() * (strong(o) and .8 or 1.6), {style = "explode"}) then did("puddle_kill") end end
  danger.strike({at = at, radius = 210}, {damage = 28, push = 500})
  did("puddle_pop")
end
local function step_puddles(dt, now)
  S.goo = (S.goo or 0) - dt
  local tick = S.goo <= 0
  if tick then S.goo = .2 end
  if tick and host() then
    for i = #F.puddles, 1, -1 do local p = F.puddles[i] if p.till and now > p.till then table.remove(F.puddles, i) end end
    local n = 0 for _ in pairs(growing) do n = n + 1 end
    for _, e in ipairs(gear.crowd()) do
      if not growing[e.a] and n < HOT and not strong(e) and not e.hold and not (e.rec and (e.rec.type == "area52_hazmat" or e.rec.type == "area52_cactus" or e.rec.type == "area52_grey")) then
        for _, p in ipairs(F.puddles) do if (e.x - p.x) ^ 2 + (e.y - p.y) ^ 2 < p.r ^ 2 then
          local s = e.z:GetActorScale3D()
          growing[e.a] = {e = e, t = 0, size = {X = s.X, Y = s.Y, Z = s.Z}, rec = e.rec} n = n + 1
          fx.burst({X = e.x, Y = e.y, Z = 60}, {preset = "bubbles", color = GREEN, count = 8, clump = 2})
          tell("puddle", "GLOW JUICE", "They grow. Then they pop. Stand back.", {color = GREEN})
          break
        end end
      end
    end
    for _, q in ipairs(danger.players()) do
      local l = q:K2_GetActorLocation()
      for _, p in ipairs(F.puddles) do if not p.own and l.Z < 200 and (l.X - p.x) ^ 2 + (l.Y - p.y) ^ 2 < (p.r * .9) ^ 2 then
        S.wet = (S.wet or 0) + .2
        if S.wet >= .6 then S.wet = 0 danger.hurt(q, 7, {dot = true}) fx.burst({X = l.X, Y = l.Y, Z = l.Z - 40}, {preset = "bubbles", color = GREEN, count = 5}) end
      end end
    end
  end
  for a, g in pairs(growing) do
    local z = g.e.z
    if not z:IsValid() then growing[a] = nil
    elseif z.ZombieState ~= 2 then g.gone = (g.gone or 0) + dt if g.gone > 3 or z.ZombieState == 0 then z:SetActorScale3D(g.size) growing[a] = nil end
    else
      g.t = g.t + dt
      local k = min(1, g.t / SWELL)
      if tick or k > .7 then
        local s = 1 + .55 * k * k + (k > .7 and .07 * sin(g.t * 34) or 0)
        scl.X, scl.Y, scl.Z = g.size.X * (1 + (s - 1) * 1.25), g.size.Y * (1 + (s - 1) * 1.25), g.size.Z * (1 + (s - 1) * .6)
        z:SetActorScale3D(scl)
      end
      if k > .62 and not g.ring then g.ring = true danger.warn({at = {X = g.e.x, Y = g.e.y, Z = 60}, radius = 215}, SWELL * .38, {color = GREEN, owner = "area52", aim = function(s) if z:IsValid() then local l = z:K2_GetActorLocation() s.at.X, s.at.Y = l.X, l.Y end end}) end
      if tick then fx.burst({X = g.e.x, Y = g.e.y, Z = 60 + 60 * k}, {preset = "bubbles", color = GREEN, count = 2, rank = .5}) end
      if k >= 1 then growing[a] = nil local s = g.size burst(g) if z:IsValid() then z:SetActorScale3D(s) end end
    end
  end
end
local function shrink_all() for a, g in pairs(growing) do if g.e.z:IsValid() then g.e.z:SetActorScale3D(g.size) end growing[a] = nil end end

---------------------------------------------------------------- the visitor
local CIRCLE, HIGH = 330, 760
local function build_visitor() S.ufo = {toy = toy("visitor", 1.12), cone = sheet(cone(), "beam", CYAN, .55, 1.6), rings = sheet(cone(), "rings", CYAN, .6, 1.4), zone = sheet(disc(), "zone", CYAN, .6, .9), lamp = lamp(CYAN, 1100, 24000), mode = "gone", t = 0, bag = {}} end
local STRANGE = {"area52_cow", "area52_hazmat", "area52_jockey", "area52_coyote"}
local function far_place(from)                              -- the arrival spot farthest from here
  local best, d
  for i = 1, #S.map.def.arrive do local a = S.map.def.arrive[i] local p = there(a[1], a[2]) local k = away(p, from) * (.75 + .5 * rnd()) if not d or k > d then best, d = p, k end end
  return best
end
local function drop_place(p)                                 -- just outside the picture: near enough to stay in the game, far enough to run
  local wreck, best = (spot("wreck")), nil                   -- in brackets: spot also returns the angle, which must not become the place
  for i = 1, 24 do
    local a, r = rnd() * 2 * pi, 850 + 250 * rnd()
    local q = {X = p.X + cos(a) * r, Y = p.Y + sin(a) * r, Z = 60}
    if F.inside(q, 200) and away(q, wreck) > PLAN.orbit + 240 and away(q, S.missile.at) > 260 then
      local free = true for _, k in ipairs(PLAN.keep) do if away(q, there(k[1], k[2])) < k[3] * 500 then free = false end end
      if free then best = q break end
    end
  end
  return best or far_place(p)
end
F.drop_place = drop_place
function F.start_visitor(at)
  local u = S.ufo
  if u.mode ~= "gone" then return false end
  if not at then
    local l = danger.players() if #l == 0 then return false end
    local p = l[rnd(#l)]:K2_GetActorLocation() local a = rnd() * 2 * pi at = {X = p.X + cos(a) * 150, Y = p.Y + sin(a) * 150}
    local c, n = crowd_center() if c and n >= 3 and away(c, p) < 900 then at = {X = (c.X + p.X) / 2, Y = (c.Y + p.Y) / 2} end
  end
  u.mode, u.t, u.at, u.side = "come", 0, {X = at.X, Y = at.Y, Z = 60}, rnd() < .5 and -1 or 1
  u.toy.show(true) u.zone.show(true)
  sound("Helicopter/HelicopterTakeoff_Meta", nil, .7, .7)
  if told.visitor then ui.toast("VISITORS", "Out of the circle. Or in it.", {color = CYAN}) else ui.banner("VISITORS", "Whoever stands in the circle goes for a ride", {color = CYAN, seconds = 2.4}) told.visitor = true end
  did("visitor")
  return true
end
local function hover(u, now, x, y, z, tilt) u.toy.put(x, y, z + 14 * sin(now * 2.3), (now * 70) % 360, tilt or 0, 4 * sin(now * 1.7)) end
local function beam_look(u, now, k, r)                      -- k: how bright
  local x, y = u.toy.x, u.toy.y
  u.cone.put(x, y, HIGH - 60, HIGH - 75, r, r, (now * 40) % 360, -90) u.cone.color(CYAN, .42 * k) u.rings.put(x, y, HIGH - 60, HIGH - 75, r * .95, r * .95, (now * -90) % 360, -90) u.rings.color(CYAN, .45 * k * (.7 + .3 * sin(now * 9)))
  u.lamp.put(x, y, 330) u.lamp.power(k)
end
local function abduct(u)
  for _, e in ipairs(gear.near(u.at, CIRCLE)) do
    if foil(e) then tell("foil", "THE HAT WORKS", "Tin foil: one. Visitors: zero.", {color = CYAN}) fx.burst({X = e.x, Y = e.y, Z = 150}, {preset = "sparks", count = 10, clump = 2})
    elseif not strong(e) and not growing[e.a] and #u.bag < 14 then
      local turn, goal = (rnd() < .5 and -1 or 1) * (90 + rnd() * 160), {X = u.at.X, Y = u.at.Y}
      if gear.hold(e, 3, function(q, h, d) h.lift = h.lift + (240 + h.lift * 1.6) * d h.roll = h.roll + turn * d local k = min(1, d * 60) * 1.4 h.vx, h.vy = (goal.X - q.x) * k, (goal.Y - q.y) * k end) then u.bag[#u.bag+1] = {e = e, level = nil} end
    end
  end
  for _, p in ipairs(danger.players()) do local l = p:K2_GetActorLocation() if away(l, u.at) < CIRCLE * .95 then u.men = u.men or {} u.men[#u.men+1] = {p = p, x = l.X, y = l.Y, z = l.Z} end end
  if u.men then danger.grace(3.2) end
end
local FUN = {{"PROBED", "You feel great. Do not ask."}, {"RETURNED TO SENDER", "They checked you. They sent you back."}, {"FIVE STAR RIDE", "Please rate your abduction."}, {"YOU SMELL FUNNY", "They said it, not us. All healed up."}}
local function step_visitor(dt, now)
  local u = S.ufo
  if u.mode == "gone" then return end
  u.t = u.t + dt
  if u.mode == "come" then                                  -- 3.4 seconds to get out (or in)
    local k = ease(u.t / 2.2)
    hover(u, now, u.at.X + 2600 * (1 - k), u.at.Y + 3400 * u.side * (1 - k), HIGH + 900 * (1 - k), -16 * (1 - k))
    local z = min(1, u.t / .3)
    u.zone.put(u.at.X, u.at.Y, FLOOR + 23, CIRCLE * z, CIRCLE * z, 1, (now * 60) % 360) u.zone.color(CYAN, u.t > 2.4 and floor(now * 10) % 2 == 0 and .8 or .45, u.t > 2.4 and 1.3 or .9)
    if u.t > 2.4 and not u.beep then u.beep = true sound("CountdownBeep/CountdownBeep_Meta", nil, .8, 1.4) end
    if u.t > 3.4 then u.mode, u.t, u.beep = "beam", 0, nil u.cone.show(true) u.rings.show(true) sound("SawedOff/SawedOffSpinMeta", nil, 1, .5) camera.shake(1.4, 1.2) if host() then abduct(u) end end
  elseif u.mode == "beam" then
    hover(u, now, u.at.X, u.at.Y, HIGH)
    beam_look(u, now, min(1, u.t / .15) * min(1, max(0, 2.1 - u.t) / .3), CIRCLE)
    u.zone.put(u.at.X, u.at.Y, FLOOR + 23, CIRCLE, CIRCLE, 1, (now * 160) % 360)
    if now > (u.next or 0) then u.next = now + .08 local a, r = rnd() * 2 * pi, CIRCLE * .9 * sqrt(rnd()) fx.burst({X = u.at.X + cos(a) * r, Y = u.at.Y + sin(a) * r, Z = 20}, {shape = "star5", color = CYAN, count = 2, size = 22, speed = 30, gravity = -500, life = 1.1, glow = 2, rank = .5}) end
    for _, m in ipairs(u.men or {}) do if m.p:IsValid() and not m.p.IsDead then
      local k = min(1, u.t / 1.5)
      m.p:K2_SetActorLocation({X = m.x + (u.at.X - m.x) * k, Y = m.y + (u.at.Y - m.y) * k, Z = m.z + 640 * k * k}, false, {}, true)
      m.p.CharacterMovement.Velocity = {X = 0, Y = 0, Z = 0}
    end end
    if host() then for _, b in ipairs(u.bag) do local h = b.e.hold if not b.gone and h and h.lift > 610 then
      b.gone = true gear.free(b.e) b.e.z:ReturnToPool() u.full = (u.full or 0) + 1
    end end end
    if u.t > 2.1 then
      for _, b in ipairs(u.bag) do if not b.gone and gear.alive(b.e) and b.e.hold then gear.free(b.e) b.e.z:ReturnToPool() u.full = (u.full or 0) + 1 end end
      did("abducted", u.full or 0)
      for _, m in ipairs(u.men or {}) do if m.p:IsValid() and not m.p.IsDead then
        local q = far_place(u.at)
        m.p:K2_SetActorLocation({X = q.X, Y = q.Y, Z = 130}, false, {}, true)
        m.p.CurrentHealth = min(m.p.MaxHealth, m.p.CurrentHealth + 60) m.p:UpdateHealthBar(true)
        fx.burst({X = q.X, Y = q.Y, Z = 60}, {preset = "stars", color = CYAN, count = 18, clump = 3}) danger.grace(1.6)
        local f = FUN[rnd(#FUN)] ui.toast(f[1], f[2], {color = CYAN})
        did("ridden")
      end end
      u.bag, u.men, u.next = {}, nil, nil u.cone.show(false) u.rings.show(false) u.zone.show(false) u.lamp.power(0)
      u.mode, u.t = "carry", 0
      u.from = {X = u.at.X, Y = u.at.Y}
      local l = danger.players() local p = l[1] and l[1]:K2_GetActorLocation() or u.at
      u.to = drop_place(p) u.wild = 0
      if (u.full or 0) == 0 then u.mode = "leave" end
    end
  elseif u.mode == "carry" then                             -- somewhere else they come back down, changed
    local k = ease(u.t / 2)
    hover(u, now, u.from.X + (u.to.X - u.from.X) * k, u.from.Y + (u.to.Y - u.from.Y) * k, HIGH + 120 * sin(k * pi), 10 * sin(k * pi))
    if u.t > 2 then
      if not u.open then u.open = true u.cone.show(true) u.rings.show(true) end
      beam_look(u, now, min(1, (u.t - 2) / .15) * min(1, max(0, 4 - u.t) / .3), 200)
      if host() and u.full > 0 and now > (u.next or 0) then
        u.next, u.full = now + .22, u.full - 1
        local a = rnd() * 2 * pi
        local at = {X = u.to.X + cos(a) * 130 * rnd(), Y = u.to.Y + sin(a) * 130 * rnd(), Z = 60}
        local what = STRANGE[rnd(#STRANGE)]
        if what == "area52_coyote" then u.wild = u.wild + 1 if u.wild > 2 then what = "area52_cow" end end -- one pair is a pack, eight are a carpet
        local rec = zombies.spawn(what, at, what == "area52_coyote" and {on_spawn = false} or nil)
        if rec then fx.burst(at, {preset = "stars", color = CYAN, count = 8, clump = 2}) did("changed") end
      end
      if u.t > 4 then u.mode, u.t, u.open, u.full = "leave", 0, nil, nil u.from = u.to u.cone.show(false) u.rings.show(false) u.lamp.power(0) end
    end
  elseif u.mode == "leave" then
    local k = (u.t / 1.5) ^ 2
    hover(u, now, u.from.X + 2600 * k, u.from.Y - 4200 * u.side * k, HIGH + 1500 * k, 18 * min(1, k * 3))
    if u.t > 1.5 then u.mode, u.full = "gone", nil u.toy.show(false) end
  end
end

---------------------------------------------------------------- the sandbags and the rim
-- You hop over sandbags by running against them. Zombies cannot: they bite across. So a crowd never pins you to the wall.
local BAGS = maps.defs[ID].fences
local function build_edges()
  S.bags, S.rim, S.let_in, S.hop, S.press = {}, {}, {}, {}, {}
  for i, f in ipairs(BAGS) do
    local a, b = there(f.from[1], f.from[2]), there(f.to[1], f.to[2])
    local dx, dy = b.X - a.X, b.Y - a.Y local l = sqrt(dx * dx + dy * dy)
    S.bags[i] = {a.X, a.Y, dx / l, dy / l, l}
  end
  for _, a in ipairs(S.map.actors) do if a and a:IsValid() and a:GetFName():ToString():find("Blocker", 1, true) then S.rim[#S.rim+1] = a end end
end
local function step_edges(dt, now)
  if S.frame % 3 ~= 0 then return end
  dt = dt * 3
  for _, p in ipairs(danger.players()) do
    local v, w = p:GetVelocity(), p.CharacterMovement:GetCurrentAcceleration()
    local push, id = sqrt(w.X * w.X + w.Y * w.Y), p:GetAddress()
    local held = false
    if push > 50 and abs(v.Z) < 5 and now > (S.hop[id] or 0) then
      local l = p:K2_GetActorLocation()
      for _, b in ipairs(S.bags) do
        local x, y = l.X - b[1], l.Y - b[2]
        local along, side = x * b[3] + y * b[4], x * -b[4] + y * b[3]                 -- how far along the bags, how far beside them
        local into = (w.X * -b[4] + w.Y * b[3]) / push * (side > 0 and -1 or 1)
        local toward = (v.X * -b[4] + v.Y * b[3]) * (side > 0 and -1 or 1)             -- sliding along them is fine, what counts is that you do not get through
        if along > -40 and along < b[5] + 40 and abs(side) < 95 and into > .5 and toward < 60 then
          held = true
          S.press[id] = (S.press[id] or 0) + dt
          if S.press[id] < .14 then break end
          local k = side > 0 and -320 or 320
          S.hop[id] = now + .9
          p:LaunchCharacter({X = -b[4] * k, Y = b[3] * k, Z = 460}, true, true)
          fx.burst({X = l.X, Y = l.Y, Z = 30}, {preset = "dust", count = 5, clump = 2, size = 60}) did("hop")
          break
        end
      end
    end
    if not held then S.press[id] = nil end
  end
  S.edge = (S.edge or 0) - dt
  if S.edge > 0 or not host() then return end
  S.edge = .3
  for _, e in ipairs(gear.crowd()) do                         -- some climb out of the ground behind the rim: for them it is no wall
    local out = not inside({X = e.x, Y = e.y}, 0)              -- the same body lives again later: once it is inside, the rim is a wall for it again
    if out ~= (S.let_in[e.a] or false) and (not out or not inside({X = e.x, Y = e.y}, 60)) then
      S.let_in[e.a] = out or nil
      local body = e.z.CapsuleComponent
      if body and body:IsValid() then for _, a in ipairs(S.rim) do if a:IsValid() then body:IgnoreActorWhenMoving(a, out) end end end
    end
  end
end

-- where the player is, looked up three times less often than asked for: decides what needs every frame and what does not
function F.seen(x, y, r) r = r or 2100 return S.me_x and (x - S.me_x) ^ 2 + (y - S.me_y) ^ 2 < r * r end
local function step_eye()
  S.frame = (S.frame or 0) + 1
  if S.frame % 3 ~= 1 then return end
  local p = UEHelpers.GetPlayer()
  if p:IsValid() then local l = p:K2_GetActorLocation() S.me_x, S.me_y, S.me_z = l.X, l.Y, l.Z end
  S.all_seen = camera.flying and camera.flying() or camera.get().zoom > 1.6
end
F.kit = {toy = toy, sheet = sheet, lamp = lamp, disc = disc, there = there, spot = spot, tell = tell, did = did, sound = sound, host = host, strong = strong, foil = foil, ease = ease, away = away, scale = scale,
  growing = function() return growing end, GREEN = GREEN, CYAN = CYAN, VIOLET = VIOLET, FLOOR = FLOOR, PLAN = PLAN}     -- for crash.lua

---------------------------------------------------------------- one clock for all
F.on_hush[#F.on_hush+1] = function()                        -- the next mission on this map starts clean: no truck still on the road, no saucer holding the last squad
  local rig = S.rig
  S.truck = nil
  rig.truck.show(false) rig.beam1.show(false) rig.beam2.show(false) rig.lamp.power(0)
  local M = S.missile
  if M and M.mode ~= "ready" then
    M.toy.put(M.base.X, M.base.Y, M.base.Z, M.yaw, 0) M.toy.size(1) M.toy.show(true) M.ring.show(false) M.lamp.power(0)
    M.mode, M.t, M.aim, M.fire, M.load, M.sink = "ready", 0, nil, nil, 0, nil
  end
  local u = S.ufo
  if u and u.mode ~= "gone" then
    u.toy.show(false) u.cone.show(false) u.rings.show(false) u.zone.show(false) u.lamp.power(0)
    u.mode, u.t, u.men, u.bag, u.next, u.full, u.open, u.beep = "gone", 0, nil, {}, nil, nil, nil, nil
  end
  S.next = {visitor = 45 + rnd() * 15, truck = 22 + rnd() * 12, crop = 30 + rnd() * 10}
end
local function hush()                                       -- everything back to normal, for the town and for the next mission
  if not S then return end
  if S.fast then for _, z in pairs(S.fast) do if z:IsValid() and abs(z.CustomTimeDilation - FAST) < .01 then z.CustomTimeDilation = 1 end end S.fast = {} end
  shrink_all()
  for _, f in ipairs(F.on_hush) do f() end
  danger.clear("area52")
end
bus.on("map_built", function(map)
  if map.def.id ~= ID then return end
  local a, b = there(.5, 1), there(map.def.w + .5, 1)
  S = {map = map, o = there(1, 1), left = min(a.Y, b.Y), right = max(a.Y, b.Y), next = {visitor = 45 + rnd() * 15, truck = 22 + rnd() * 12, crop = 30 + rnd() * 10}}
  F.puddles, F.count = {}, {}
  local q = spot("wreck")
  local parts = assets.building(map.ground, pack.art("map/" .. PLAN.wreck.model), q, PLAN.wreck[3], PLAN.wreck.scale)
  S.wreck = {glow = function(i, power) if parts[i] then parts[i]:GetMaterial(0):SetScalarParameterValue(FName("SecondaryEmissiveBoost"), power) end end}
  build_edges() build_life() build_search() build_missile() build_visitor()
  S.rig = {truck = toy("truck", .95), beam1 = sheet(cone(), "shaft", WHITE, .34, 1), beam2 = sheet(cone(), "shaft", WHITE, .34, 1), lamp = lamp(WHITE, 900, 22000)}
  S.rig.truck.show(false) S.ufo.toy.show(false) for _, w in ipairs(S.life.weeds) do w.t.show(false) end
  for i, p in ipairs(PLAN.puddles) do local at = there(p[1], p[2]) assets.building(map.ground, pack.art("map/area52_puddle"), at, i * 77, p[3]) F.puddle(at, 150 * p[3]) end
  F.state = S
end)
local steps = {{"eye", step_eye}, {"life", step_life}, {"edges", step_edges}, {"search", step_search}, {"truck", step_truck}, {"missile", step_missile}, {"puddles", step_puddles}, {"visitor", step_visitor}}
F.steps = {steps}                                           -- tests/packs/area52_profile.lua puts a clock on each of them
bus.on("tick", function(dt)
  if not (S and maps.on_map and maps.live == S.map) or dt <= 0 then return end
  local now = bus.now
  for i = 1, #steps do steps[i][2](dt, now) end
  if not (bus.in_mission and F.auto and host()) or zcore.bosses and zcore.bosses.current then return end
  local n = S.next
  for k in pairs(n) do n[k] = n[k] - dt end
  if (S.quiet or 0) > now then return end                                             -- never two surprises at the very same moment
  if n.visitor <= 0 then if F.start_visitor() then S.quiet = now + 7 end n.visitor = 95 + rnd() * 25
  elseif n.truck <= 0 then F.start_truck() S.quiet = now + 5 n.truck = 45 + rnd() * 15
  elseif n.crop <= 0 then F.start_crop() S.quiet = now + 4 n.crop = 38 + rnd() * 12 end
end)
bus.on("kill", function(rec)
  if not S or not maps.on_map or not (rec.z and rec.z:IsValid()) then return end
  local l = rec.z:K2_GetActorLocation()
  if in_light(l.X, l.Y) then
    local g = UEHelpers.GetGameModeBase()
    local pay = 10 + 2 * (g:IsValid() and g.DifficultyLevel or 1)
    money.add(pay) ui.pop({X = l.X, Y = l.Y, Z = l.Z}, "+$" .. pay, {up = 130}) did("lit_kill")
  end
end)
bus.on("map_leave", function(map) if S and map == S.map then hush() end end)
bus.on("mission_end", function() told = {} hush() end)
bus.on("stop", hush)
do local function forget() S, growing, F.state = nil, {}, nil end bus.on("level", forget) bus.on("map_gone", function(map) if map.def.id == "area52" then forget() end end) end
-- F.call("visitor", {X=,Y=}) / "truck" / "missile" / "crop": start one right now
function F.call(what, at) return S and F["start_" .. what](at) or false end
