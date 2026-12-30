-- Small life on the old map: light cones and moths under the lamps, a lamp that flickers, steam from the drains, crows that fly up when
-- you come near, bats, fireflies, leaves and paper in the wind. All of it stays around the player; nothing here is searched for at
-- runtime: the old map never changes, so its lamps, drains and graves stand in places.lua.
local J = ...
local zcore, bus, fx = J.zcore, J.zcore.bus, J.zcore.fx
local A = zcore.assets
local rnd, sin, cos, floor, min, max, abs, sqrt, atan2, rad, deg = math.random, math.sin, math.cos, math.floor, math.min, math.max, math.abs, math.sqrt, math.atan, math.rad, math.deg
local L = {}
J.life = L
local places = assert(loadfile(J.pack.path .. "/places.lua"))()

local SCENE = StaticFindObject("/Script/Engine.SceneComponent")
local IDENT = {Rotation = {X=0,Y=0,Z=0,W=1}, Translation = {X=0,Y=0,Z=0}, Scale3D = {X=1,Y=1,Z=1}}
local NONE, FAR = FName("None"), {X = 0, Y = 0, Z = -50000}
local root, nudge = nil, 0
local loc, rot, scl = {X=0,Y=0,Z=0}, {Pitch=0,Yaw=0,Roll=0}, {X=1,Y=1,Z=1}
local function base()                                     -- everything that moves hangs on this; one nudge a frame moves it all (see zcore/fx.lua)
  if not (root and root:IsValid()) then
    root = J.holder():AddComponentByClass(SCENE, true, IDENT, false)
    root:K2_SetWorldLocationAndRotation({X=0,Y=0,Z=0}, {Pitch=0,Yaw=0,Roll=0}, false, {}, false)
  end
  return root
end
local function hang(c, on) c:K2_AttachToComponent(on or base(), NONE, 0, 0, 0, false) return c end
local function on_old() return J.set.life and J.where() == "old" and not bus.in_town end

---------------------------------------------------------------- lamps: a cone of light in the damp air, moths, one that flickers
local HEAD = {lamp = {0, 123, 372, 560}, lot = {0, 123, 372, 560}, lantern = {-7, 1, 300, 0}}
local lamps = {}
for kind, h in pairs(HEAD) do
  for _, p in ipairs(places[kind] or {}) do
    local a = rad(p[4])
    lamps[#lamps+1] = {kind = kind, x = p[1] + h[1] * cos(a) - h[2] * sin(a), y = p[2] + h[1] * sin(a) + h[2] * cos(a), z = p[3] + h[3], foot = p[3], wide = h[4], ax = p[1], ay = p[2]}
  end
end
L.lamps = lamps
local near = {}                                           -- the lamps around us, nearest first, twice a second
local function look_around(x, y)
  near = {}
  for _, l in ipairs(lamps) do
    local dx, dy = l.x - x, l.y - y
    local d = dx * dx + dy * dy
    if d < 2600 * 2600 then l.d = d near[#near+1] = l end
  end
  table.sort(near, function(a, b) return a.d < b.d end)
end
local cones, CONES = {}, 9
local GLOW, TINT = "/Game/MasterMaterials/M_MYWIDGE.M_MYWIDGE", FName("TintColorAndOpacity")
local function cone_power() local e = J.env return e.mood and (e.name == "fog" and .42 or e.name == "dusk" and .08 or (e.wet > .3 or e.snow > 0) and .26 or .16) or .22 end
local cone_model
local function step_cones()
  local want, seen = {}, {}
  if on_old() then for _, l in ipairs(near) do if l.wide > 0 and #want < CONES then want[#want+1] = l seen[l] = true end end end
  local free = {}
  for _, c in ipairs(cones) do if not (c.lamp and seen[c.lamp]) then if c.lamp then c.lamp.cone = nil c.lamp = nil c.c:K2_SetWorldLocation(FAR, false, {}, true) end free[#free+1] = c end end
  for _, l in ipairs(want) do if not l.cone then
    local c = table.remove(free)
    if not c then
      if #cones >= CONES then break end
      local m = A.material(J.holder(), nil, GLOW)
      m:SetTextureParameterValue(FName("SlateUI"), A.texture(fx.art .. "/cone.png")) m:SetScalarParameterValue(FName("OpacityFromTexture"), 1)
      cone_model = cone_model or fx.quads("juice_cone", {{0, 0, -50, 50, 0}}) -- hangs down from its point
      c = {c = A.build(J.holder(), cone_model, m), m = m}
      c.c:SetCastShadow(false)
      cones[#cones+1] = c
    end
    c.lamp, l.cone, c.power = l, c, nil
    local yaw, pitch = J.cam()
    c.c:K2_SetWorldLocationAndRotation({X = l.x, Y = l.y, Z = l.z}, {Pitch = 0, Yaw = yaw + 180, Roll = 0}, false, {}, true)
    c.c:SetWorldScale3D({X = 1, Y = l.wide / 100, Z = (l.z - l.foot) / 100 * 1.04})
    return                                                -- one new cone per look is enough
  end end
end
local function light_cones()
  local p = cone_power()
  for _, c in ipairs(cones) do if c.lamp then
    local v = p * (c.lamp.dim or 1)
    if c.power ~= v then c.power = v c.m:SetVectorParameterValue(TINT, {R = 1.3, G = 1.06, B = .74, A = v}) end
  end end
end

-- one lamp nearby has a loose contact
local real, sick, sick_left = nil, nil, 0
local function real_lamp(l)                               -- the game's own light of that lamp
  if not real then
    real = {}
    for _, cls in ipairs({"BP_StreetLight_C", "BP_StreetLightParkingLot_C"}) do for _, a in ipairs(FindAllOf(cls) or {}) do if a:IsValid() then
      local p = a:K2_GetActorLocation()
      real[floor(p.X / 20 + .5) .. "," .. floor(p.Y / 20 + .5)] = a
    end end end
  end
  for i = -1, 1 do for k = -1, 1 do local a = real[floor(l.ax / 20 + .5) + i .. "," .. floor(l.ay / 20 + .5) + k] if a and a:IsValid() then return a.SpotLight end end end
end
local function heal()
  if sick then
    if sick.light and sick.light:IsValid() then sick.light:SetIntensity(sick.full) end
    sick.lamp.dim = nil sick = nil
  end
end
local function step_flicker(dt)
  sick_left = sick_left - dt
  if sick_left <= 0 then
    heal()
    sick_left = 12 + rnd() * 16
    local l = near[1 + rnd(3)]
    if l and l.wide > 0 then local s = real_lamp(l) if s and s:IsValid() then sick = {lamp = l, light = s, full = s.Intensity, t = 0} end end
  end
  if not sick then return end
  sick.t = sick.t - dt
  if sick.t <= 0 then
    sick.on = not sick.on
    sick.t = sick.on and (rnd() < .3 and .6 + rnd() * 1.6 or .04 + rnd() * .12) or .03 + rnd() * .10
    sick.lamp.dim = sick.on and 1 or .15
    if sick.light:IsValid() then sick.light:SetIntensity(sick.on and sick.full or sick.full * .12) end
    light_cones()
    if not sick.on and rnd() < .12 and sick.lamp.d < 1400 * 1400 then fx.burst({X = sick.lamp.x, Y = sick.lamp.y, Z = sick.lamp.z}, {shape = "ember", add = true, colors = {{1, .75, .35}, {1, .9, .7}}, glow = 7, count = 8, clump = 4, size = {8, 14}, speed = {40, 160}, up = .3, gravity = 700, life = {.4, .8}, floor = sick.lamp.foot + 4, bounce = .4, rank = .5}) end
  end
end

-- in one house nearby somebody still watches television (or has a loose bulb)
local houses, tv, tv_look = nil, nil, 0
local function parts_of(a, class)
  local l = {}
  for _, c in ipairs(a:K2_GetComponentsByClass(StaticFindObject("/Script/Engine." .. class)) or {}) do c = c.get and c:get() or c if c and c:IsValid() then l[#l+1] = c end end
  return l
end
local function tv_off()
  if not tv then return end
  for _, l in ipairs(tv.lights) do if l.c:IsValid() then l.c:SetIntensity(l.full) l.c:SetLightColor(l.color, false) end end
  for _, w in ipairs(tv.windows) do if w.c:IsValid() and w.old:IsValid() then w.c:SetMaterial(w.i, w.old) end end
  tv = nil
end
local function step_tv(dt, x, y)
  tv_look = tv_look - dt
  if tv_look <= 0 then
    tv_look = 1.5
    if not houses then                                    -- the houses never move: found once
      houses = {}
      for n = 1, 3 do for _, k in ipairs({"A", "B", "C", "D", "E", "F", "G", "H"}) do for _, a in ipairs(FindAllOf("BP_House" .. n .. k .. "_C") or {}) do
        if a:IsValid() then local p = a:K2_GetActorLocation() houses[#houses+1] = {a = a, x = p.X, y = p.Y} end
      end end end
      return
    end
    if tv and (tv.x - x) ^ 2 + (tv.y - y) ^ 2 > 2800 * 2800 then tv_off() end
    if not tv then
      local best, d = nil, 1900 * 1900
      for _, h in ipairs(houses) do local q = (h.x - x) ^ 2 + (h.y - y) ^ 2 if q < d and h.a:IsValid() then best, d = h, q end end
      if not best then return end
      tv = {x = best.x, y = best.y, lights = {}, windows = {}, t = 0, film = rnd() < .75}
      for _, c in ipairs(parts_of(best.a, "PointLightComponent")) do local q = c.LightColor tv.lights[#tv.lights+1] = {c = c, full = c.Intensity, color = {R = q.R / 255, G = q.G / 255, B = q.B / 255, A = 1}} end
      for _, c in ipairs(parts_of(best.a, "StaticMeshComponent")) do for i = 0, c:GetNumMaterials() - 1 do
        local old = c:GetMaterial(i)
        local b = old and old:IsValid() and old:GetBaseMaterial()
        if b and b:IsValid() and b:GetFName():ToString() == "M_HouseLight" then
          local m = A.material(J.holder(), A.texture(A.white or (zcore.root .. "/art/map/white.png")), "/Game/Environment/Props/StreetLightFancy/MI_StreetLightFancy.MI_StreetLightFancy")
          m:SetScalarParameterValue(FName("SecondaryEmissiveBoost"), 1.6)
          c:SetMaterial(i, m)
          tv.windows[#tv.windows+1] = {c = c, i = i, old = old, m = m}
        end
      end end
    end
  end
  if not tv then return end
  tv.t = tv.t - dt
  if tv.t > 0 then return end
  local k, r, g, b
  if tv.film then tv.t = .07 + rnd() * .35 k = .35 + rnd() * .9 local s = rnd() r, g, b = .30 + .35 * s, .50 + .25 * s, 1
  else tv.t = rnd() < .5 and .05 + rnd() * .08 or .4 + rnd() * 1.5 k = rnd() < .5 and .12 or 1.1 r, g, b = 1, .72, .38 end
  local col = {R = r, G = g, B = b, A = 1}
  for _, l in ipairs(tv.lights) do if l.c:IsValid() then l.c:SetIntensity(l.full * k) l.c:SetLightColor(col, false) end end
  for _, w in ipairs(tv.windows) do if w.m:IsValid() then w.m:SetVectorParameterValue(FName("ExtraEmissiveColor"), {R = r * k, G = g * k, B = b * k, A = 1}) end end
end

-- moths: three to a lamp, at the three nearest lanterns and lamps
local moths, MOTHS = {}, 7
local function step_moths(dt, t)
  if #moths < MOTHS then
    local m = A.material(J.holder(), nil, "/Game/MasterMaterials/M_BasicParticle.M_BasicParticle")
    m:SetTextureParameterValue(FName("Shape"), A.texture(fx.art .. "/moth.png"))
    m:SetVectorParameterValue(FName("MainColor"), {R = .82, G = .74, B = .58, A = 1})
    local c = A.build(J.holder(), fx.quads("juice_moth", {{0, 0, 0, 50, 0}}), m)
    c:SetCastShadow(false) hang(c)
    moths[#moths+1] = {c = c, a = rnd() * 6, s = 1.6 + rnd() * 2, r = 26 + rnd() * 40, i = #moths}
  end
  local yaw, pitch = J.cam()
  for _, m in ipairs(moths) do
    local l = near[1 + m.i % 3]
    local wide_awake = l and l.d < 1500 * 1500 and (l.dim or 1) > .5 and J.env.snow == 0 and J.env.name ~= "storm"
    m.on = (m.on or 0) + ((wide_awake and 1 or 0) - (m.on or 0)) * min(1, dt * 2)
    if l and m.on > .02 then
      local a = m.a + t * m.s
      local r = m.r * (1 + .4 * sin(t * 2.3 + m.a))
      loc.X, loc.Y, loc.Z = l.x + cos(a) * r, l.y + sin(a * 1.13) * r, l.z - 28 + sin(a * 2.7) * 24
      m.c.RelativeLocation = loc
      rot.Yaw, rot.Pitch, rot.Roll = yaw + 180, -pitch, sin(t * 5 + m.a) * 40
      m.c.RelativeRotation = rot
      local s = .17 * m.on
      scl.X, scl.Y, scl.Z = s, s * (.35 + .65 * abs(sin(t * 21 + m.a))), s
      m.c.RelativeScale3D = scl
      m.away = false
    elseif not m.away then m.away = true m.c.RelativeLocation = FAR end
  end
end

---------------------------------------------------------------- crows and bats: a body and two wings
local birds = {}
local function bird(kind)
  for _, b in ipairs(birds) do if b.kind == kind and not b.busy then return b end end
  local h = J.holder()
  local function part(n, on) local m = A.model(J.pack.art("juice_" .. n)) local c = A.build(h, m) hang(c, on) return c end
  local b = {kind = kind}
  b.body = part(kind)
  b.l, b.r = part(kind .. "_l", b.body), part(kind .. "_r", b.body)
  if kind == "bat" then b.body:SetCastShadow(false) b.l:SetCastShadow(false) b.r:SetCastShadow(false) end
  birds[#birds+1] = b
  return b
end
local function wings(b, up)                               -- up: -1 .. 1; folded = 2
  if up == 2 then rot.Yaw, rot.Pitch, rot.Roll = 62, -8, -28 b.l.RelativeRotation = rot rot.Yaw, rot.Roll = -62, 28 b.r.RelativeRotation = rot return end
  rot.Yaw, rot.Pitch = 0, 0
  rot.Roll = -up * 52 b.l.RelativeRotation = rot
  rot.Roll = up * 52 b.r.RelativeRotation = rot
end
local function rest(b) b.busy = nil b.body.RelativeLocation = FAR end
-- A flock sits by a lamp, a grave or a tree outside the picture and waits for you to walk into it.
local flock, next_flock = nil, 3
local function ground_at(l) return l.foot + 1 end
local function new_flock(x, y)
  local yaw = rad((J.cam()))
  local best
  for _ = 1, 24 do
    local list = rnd() < .5 and lamps or places.grave
    local p = list[rnd(#list)]
    local gx, gy, gz = p.ax or p[1], p.ay or p[2], p.foot or p[3]
    local dx, dy = gx - x, gy - y
    local d = sqrt(dx * dx + dy * dy)
    if d > 1000 and d < 3200 and gz > -40 and gz < 60 and (not best or d < best.d) then best = {x = gx, y = gy, z = gz, d = d} end
  end
  if not best then return end
  flock = {x = best.x, y = best.y, birds = {}, t = 0}
  for i = 1, 2 + rnd(3) do
    local b = bird("crow")
    local a = i * 1.7 + rnd()
    b.busy, b.x, b.y, b.z = true, best.x + cos(a) * (55 + rnd() * 60), best.y + sin(a) * (55 + rnd() * 60), best.z + 18
    b.yaw, b.t, b.hop, b.fly, b.delay = rnd() * 360, rnd() * 3, 0, nil, rnd() * .35
    b.size = .95 + rnd() * .25
    b.body.RelativeScale3D = {X = b.size, Y = b.size, Z = b.size}
    wings(b, 2)
    flock.birds[i] = b
  end
end
L.new_flock = new_flock
local loud = 0
function L.noise() loud = 1 end                           -- shots and explosions scare them too
local function step_flock(dt, x, y, z)
  if not flock then
    next_flock = next_flock - dt * ((J.env.mood and J.env.mood.crows) or .7)
    if next_flock <= 0 then next_flock = 5 + rnd() * 8 new_flock(x, y) end
    return
  end
  local f = flock
  local dx, dy = f.x - x, f.y - y
  local d = dx * dx + dy * dy
  if not f.up and (d < 430 * 430 or (loud > 0 and d < 900 * 900)) then
    f.up = 0
    fx.burst({X = f.x, Y = f.y, Z = z + 40}, {shape = "feather", colors = {{.10, .10, .14}, {.16, .15, .21}}, count = 6, size = {12, 18}, speed = {60, 190}, gravity = 90, drag = 2.5, sway = 60, life = {1.2, 2.2}, spin = {-160, 160}, rank = .6})
    bus.emit("juice_crows", f)                            -- for whoever makes sounds
  end
  if not f.up and d > 4200 * 4200 then for _, b in ipairs(f.birds) do rest(b) end flock = nil return end
  if not f.up and d > 2600 * 2600 then return end         -- nobody can see them
  if f.up then f.up = f.up + dt end
  for _, b in ipairs(f.birds) do
    b.t = b.t + dt
    if f.up and f.up > b.delay then
      if not b.fly then
        b.fly = 0
        local a = math.atan(b.y - y, b.x - x) + (rnd() - .5) * 1.2
        b.vx, b.vy, b.vz = cos(a) * (240 + rnd() * 160), sin(a) * (240 + rnd() * 160), 330 + rnd() * 120
        b.yaw = deg(a)
      end
      b.fly = b.fly + dt
      b.vx, b.vy = b.vx * (1 + dt * .5), b.vy * (1 + dt * .5)
      b.x, b.y, b.z = b.x + b.vx * dt, b.y + b.vy * dt, b.z + b.vz * dt
      wings(b, sin(b.t * 24))
      rot.Yaw, rot.Pitch, rot.Roll = b.yaw, 22, sin(b.t * 3) * 14
      b.body.RelativeRotation = rot
      loc.X, loc.Y, loc.Z = b.x, b.y, b.z b.body.RelativeLocation = loc
    else                                                  -- pecks, looks round, hops
      local peck = sin(b.t * 7) * max(0, sin(b.t * .9)) -- a few quick pecks, then a pause
      if rnd() < dt * .5 then b.yaw = b.yaw + (rnd() - .5) * 150 b.hop = .22 end
      b.hop = max(0, b.hop - dt)
      loc.X, loc.Y, loc.Z = b.x, b.y, b.z + sin(b.hop / .22 * 3.14) * 14
      b.body.RelativeLocation = loc
      rot.Yaw, rot.Pitch, rot.Roll = b.yaw, -max(0, peck) * 38, 0 b.body.RelativeRotation = rot
    end
  end
  if f.up and f.up > 4 then for _, b in ipairs(f.birds) do rest(b) end flock = nil end
end
-- bats cross the street in loops, low enough to be seen
local bats, next_bat = {}, 2
local function step_bats(dt, x, y, z)
  local want = J.env.mood and J.env.mood.bats or 0
  next_bat = next_bat - dt * want
  if next_bat <= 0 and want > 0 then
    next_bat = 3.5 + rnd() * 5
    local yaw = rad((J.cam()))
    local side = rnd() < .5 and -1 or 1
    for i = 1, rnd(want > 1.5 and 4 or 2) do
      if #bats >= 7 then break end
      local b = bird("bat")
      local deep, s = -200 + rnd() * 900, side * (1150 + i * 90)
      b.busy, b.t, b.a = true, rnd() * 6, yaw - side * (1.57 + (rnd() - .5) * .7)
      b.x, b.y, b.z = x + deep * cos(yaw) - s * sin(yaw), y + deep * sin(yaw) + s * cos(yaw), z + 190 + rnd() * 130
      b.left, b.v, b.turn, b.size = 5.5, 430 + rnd() * 160, (rnd() - .5) * .8, 1 + rnd() * .4
      b.body.RelativeScale3D = {X = b.size, Y = b.size, Z = b.size}
      bats[#bats+1] = b
    end
  end
  for i = #bats, 1, -1 do
    local b = bats[i]
    b.t, b.left = b.t + dt, b.left - dt
    b.a = b.a + (b.turn + sin(b.t * 2.6) * 1.3) * dt
    b.x, b.y = b.x + cos(b.a) * b.v * dt, b.y + sin(b.a) * b.v * dt
    loc.X, loc.Y, loc.Z = b.x, b.y, b.z + sin(b.t * 4.1) * 34 + sin(b.t * 20) * 7
    b.body.RelativeLocation = loc
    wings(b, sin(b.t * 20 + 1.6))
    rot.Yaw, rot.Pitch, rot.Roll = deg(b.a), 8, sin(b.t * 2.6) * -28 b.body.RelativeRotation = rot
    if b.left <= 0 then rest(b) table.remove(bats, i) end
  end
end

---------------------------------------------------------------- steam, fireflies, leaves, paper
local steam_at, steam_t, fly_t, leaf_t, gust_t = {}, 0, 0, 0, 5
local function find_steam(x, y)
  steam_at = {}
  for _, k in ipairs({"manhole", "drain"}) do for _, p in ipairs(places[k] or {}) do
    local dx, dy = p[1] - x, p[2] - y
    if dx * dx + dy * dy < 1700 * 1700 then steam_at[#steam_at+1] = {X = p[1], Y = p[2], Z = p[3]} end
  end end
end
local LEAVES = {{.62, .30, .06}, {.52, .20, .05}, {.60, .42, .09}, {.34, .30, .08}}
local function ahead(x, y, deep, side) local a = rad((J.cam())) return x + deep * cos(a) - side * sin(a), y + deep * sin(a) + side * cos(a) end
local function step_small(dt, x, y, z)
  local e, m = J.env, J.env.mood
  local amount = max(0, min(1.5, tonumber(J.set.weather_amount) or 1))
  steam_t = steam_t - dt
  if steam_t <= 0 and steam_at[1] then
    steam_t = .34 / min(3, #steam_at)
    local p = steam_at[rnd(#steam_at)]
    fx.burst(p, {shape = {"cloud", "smoke"}, soft = true, color = {.52, .56, .62}, alpha = .20, count = 1, size = {60, 95}, speed = {30, 60}, up = 3, gravity = -60, drag = .8, life = {2, 3}, grow = 1.9, fade = true, spin = {-25, 25}, lift = 14, rank = .4, sway = 14})
  end
  if m and m.fireflies then
    fly_t = fly_t - dt
    if fly_t <= 0 then
      fly_t = 3.2 / m.fireflies
      local fx_, fy = ahead(x, y, -250 + rnd() * 1500, (rnd() - .5) * 2200)
      fx.burst({X = fx_, Y = fy, Z = z + 30 + rnd() * 90}, {shape = "glow", soft = true, color = {.72, 1, .22}, glow = 7, count = 1, size = {15, 24}, speed = {10, 36}, up = 1, gravity = -6, drag = .2, sway = 55, life = {2.2, 3.8}, fade = true, spin = 0, rank = .35, exact = true})
    end
  end
  if m and m.leaves and amount > 0 then
    leaf_t = leaf_t - dt
    if leaf_t <= 0 then
      leaf_t = .9 / (m.leaves * amount)
      local w = e.wind
      local lx, ly = ahead(x, y, -200 + rnd() * 1500, (rnd() - .5) * 2000)
      fx.burst({X = lx - w[1] * 1.5, Y = ly - w[2] * 1.5, Z = z + 260 + rnd() * 240}, {shape = "leaf", colors = LEAVES, count = 1, size = {15, 25}, dir = {X = w[1] / 200, Y = w[2] / 200, Z = -.25}, spread = .2, speed = {150, 300}, gravity = 24, drag = .12, sway = 90, spin = {-260, 260}, life = {4, 6}, floor = z + 5, bounce = .15, stay = 2, rank = .45})
    end
  end
  gust_t = gust_t - dt
  if gust_t <= 0 then                                     -- a gust drives something down the street
    gust_t = (m and m.gusts and 3 or 8) + rnd() * 7
    if e.wet < .9 then
      local w = e.wind
      local l = max(1, sqrt(w[1] * w[1] + w[2] * w[2]))
      local gx, gy = ahead(x, y, rnd() * 700, 0)
      local p = {X = gx - w[1] / l * 1150, Y = gy - w[2] / l * 1150, Z = z + 20}
      local d = {X = w[1] / l, Y = w[2] / l, Z = .12}
      fx.burst(p, {shape = "paper", color = {.70, .68, .60}, count = rnd(2), size = {34, 44}, dir = d, spread = .10, speed = {330, 460}, gravity = 90, drag = 0, sway = 40, spin = {-340, 340}, life = {4.5, 6}, floor = z + 14, bounce = .75, radius = 60, rank = .5, exact = true})
      if e.snow == 0 then fx.burst(p, {shape = "leaf", colors = LEAVES, count = 7, size = {14, 22}, dir = d, spread = .18, speed = {300, 520}, gravity = 60, drag = 0, sway = 60, spin = {-400, 400}, life = {3.5, 5}, floor = z + 8, bounce = .7, radius = 130, rank = .5}) end
    end
  end
end

---------------------------------------------------------------- all together
local look_t, was_on = 0, false
local function put_away()
  heal() tv_off()
  for _, m in ipairs(moths) do if m.c:IsValid() then m.c.RelativeLocation = FAR end m.away = true end
  for _, b in ipairs(birds) do if b.body:IsValid() then rest(b) end end
  flock, bats, near = nil, {}, {}
  step_cones()
end
bus.on("tick", function(dt)
  if dt <= 0 or not bus.ready then return end
  local on = on_old()
  if not on then if was_on then was_on = false put_away() nudge = 1 - nudge if root and root:IsValid() then root:SetRelativeScale3D({X = 1 + nudge * 1e-6, Y = 1, Z = 1}) end end return end
  local x, y, z = J.me()
  if not x then return end
  if not was_on then was_on = true look_t = 0 next_flock = 2 end
  look_t = look_t - dt
  if look_t <= 0 then look_t = .4 look_around(x, y) step_cones() light_cones() find_steam(x, y) end
  base()
  step_flicker(dt)
  step_tv(dt, x, y)
  step_moths(dt, bus.now)
  step_flock(dt, x, y, z)
  step_bats(dt, x, y, z)
  step_small(dt, x, y, z)
  loud = max(0, loud - dt * 4)
  nudge = 1 - nudge
  scl.X, scl.Y, scl.Z = 1 + nudge * 1e-6, 1, 1
  root:SetRelativeScale3D(scl)
end, "juice", true)
bus.on("level", function()
  root, cones, moths, birds, bats, flock, real, sick, near, was_on, houses, tv = nil, {}, {}, {}, {}, nil, nil, nil, {}, false, nil, nil
  for _, l in ipairs(lamps) do l.cone, l.dim = nil, nil end
end)
bus.on("stop", function() heal() tv_off() end)
function L.count() local n = 0 for _, c in ipairs(cones) do if c.lamp then n = n + 1 end end return {cones = n, moths = #moths, birds = #birds, bats = #bats, crows = flock and #flock.birds or 0, steam = #steam_at, near = #near, tv = tv and #tv.windows or -1} end
