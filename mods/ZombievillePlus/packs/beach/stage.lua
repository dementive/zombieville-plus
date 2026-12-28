-- Dead Beach, part 1: helpers that everything on the beach shares.
--   S.on()                    is the player on this map right now?      S.host()   may this machine change the world?
--   S.at(col, row, up)        world position of a place in the drawing (up counts from the sand)
--   S.piece(name, at, yaw, scale) -> piece     one of our own models as a movable thing;  S.put(piece, at, rot, scale) moves it
--   S.sheet(name, mesh, mat, at, yaw)          a flat mesh made in Lua (water, foam, footprints)
--   S.puppet(path, at, yaw, scale)             a creature that is not a zombie: p.play("bite"), p.at, p.yaw; walks through its animations by itself
--   S.people(), S.zombies()                    living players and zombies, as {a = actor, x, y, z}; looked up at most once per frame
local zcore, pack, S = ...
local A, B, fx, maps = zcore.assets, zcore.bus, zcore.fx, zcore.maps
local UEHelpers = require("UEHelpers")
local KML, PMC = StaticFindObject("/Script/Engine.Default__KismetMaterialLibrary"), StaticFindObject("/Script/ProceduralMeshComponent.ProceduralMeshComponent")
local GS = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local IDENT = {Rotation = {X=0,Y=0,Z=0,W=1}, Translation = {X=0,Y=0,Z=0}, Scale3D = {X=1,Y=1,Z=1}}
local floor, sqrt, asin, atan, sin, cos, rad, deg, min, max, abs, pi = math.floor, math.sqrt, math.asin, math.atan, math.sin, math.cos, math.rad, math.deg, math.min, math.max, math.abs, math.pi
S.ID = "beach"
S.coast = assert(loadfile(pack.path .. "/coast.lua"))()      -- height of the ground, made by art/map_src/beach_coast.py; dry sand = 0
local SPRITE = "/Game/MasterMaterials/M_BasicParticle.M_BasicParticle" -- see-through, and hidden behind what stands in front of it. (M_MYWIDGE has softer edges but shines through everybody)

function S.on() return maps.here() == S.ID and S.ground and S.ground:IsValid() end
function S.host() local g = UEHelpers.GetGameModeBase() return g and g:IsValid() end
-- rise(col, row): height of the ground there;  S.height(X, Y): the same for a place in the world, as a world Z;  S.at stands things on the ground
function S.rise(c, r)
  local k = S.coast local x, y = max(0, min(k.w - 1.001, (c - k.c0) / k.step)), max(0, min(k.h - 1.001, (r - k.r0) / k.step))
  local i, j = floor(x), floor(y) local u, v, z, n = x - i, y - j, k.z, j * k.w + i + 1
  return (z[n] * (1 - u) + z[n + 1] * u) * (1 - v) + (z[n + k.w] * (1 - u) + z[n + k.w + 1] * u) * v
end
function S.at(c, r, up) return maps.at(c, r, S.rise(c, r) + (up or 0)) end
function S.tile(X, Y) local o, d = maps.origin, maps.defs[S.ID] return (d.w + 1) / 2 + (Y - o.Y) / 500, (d.h + 1) / 2 - (X - o.X) / 500 end
function S.height(X, Y) return maps.origin.Z + S.rise(S.tile(X, Y)) end
-- room(X, Y): how far (in tiles) this place is inside the walls; below 0 = outside
function S.room(X, Y)
  local c, r = S.tile(X, Y) local w, odd, d = S.wall, false, 1e9
  for i = 1, #w do local a, b = w[i], w[i % #w + 1]
    if (a[2] > r) ~= (b[2] > r) and c < (b[1] - a[1]) * (r - a[2]) / (b[2] - a[2]) + a[1] then odd = not odd end
    local x, y = b[1] - a[1], b[2] - a[2] local l = x * x + y * y local k = l > 0 and max(0, min(1, ((c - a[1]) * x + (r - a[2]) * y) / l)) or 0
    d = min(d, sqrt((c - a[1] - x * k) ^ 2 + (r - a[2] - y * k) ^ 2))
  end
  return odd and d or -d
end
function S.spread(line, step)                                  -- a line of {col, row} -> places every `step` tiles on it: {col, row, yaw}
  local out, left = {}, step / 2
  for i = 1, #line - 1 do
    local a, b = line[i], line[i + 1] local dc, dr = b[1] - a[1], b[2] - a[2] local l = sqrt(dc * dc + dr * dr)
    while left <= l do out[#out+1] = {a[1] + dc * left / l, a[2] + dr * left / l, deg(atan(dc, -dr))} left = left + step end
    left = left - l
  end
  return out
end
function S.ease(t) t = max(0, min(1, t)) return t * t * (3 - 2 * t) end
function S.dist(p, q) return sqrt((p.X - q.X) ^ 2 + (p.Y - q.Y) ^ 2) end
function S.model(n) return pack.art("map/beach_" .. n) end

---------------------------------------------------------------- our models as things that can move
local function rot3(r) return type(r) == "table" and r or {Pitch = 0, Yaw = r or 0, Roll = 0} end
-- neon(part): a glowing part gets a dark skin under its glow. The library's is white, and in broad evening sun white wins
function S.neon(c)
  if not c:IsValid() then return end
  local m = c:GetMaterial(0) if not (m and m:IsValid()) then return end
  local base = m.Parent if base and base:IsValid() and base:GetFName():ToString() == "MI_StreetLightFancy" then m:SetTextureParameterValue(FName("MainColor"), A.texture(pack.art("map/unlit.png"))) end
end
S.builders, S.steps, S.stops = {}, {}, {}
S.builders[#S.builders+1] = function(job)
  local PMC = StaticFindObject("/Script/ProceduralMeshComponent.ProceduralMeshComponent")
  for _, a in ipairs(maps.live.actors) do job(function() if a:IsValid() then for _, c in pairs(a:K2_GetComponentsByClass(PMC)) do S.neon(type(c) == "userdata" and c.get and c:get() or c) end end end) end
end
function S.piece(n, at, yaw, s)
  local p = {name = n, at = at, rot = rot3(yaw), s = s or 1}
  p.parts = A.building(S.ground, S.model(n), at, p.rot.Yaw, p.s)
  for _, c in ipairs(p.parts) do S.neon(c) end
  if type(yaw) == "table" then S.put(p, at, yaw) end
  return p
end
-- move(component, at, rotation, scale): for our own parts that hang on nothing. The engine's K2_SetWorld... calls hand back a hit result, and
-- filling in that table costs three times as much as the move. SetAbsolute makes the engine take over the three values without one.
local function move(c, at, r, s)
  if at then c.RelativeLocation = at end if r then c.RelativeRotation = r end if s then c.RelativeScale3D = s end
  c:SetAbsolute(false, false, false)
end
S.move = move
function S.put(p, at, r, s)
  p.at, p.rot, p.s = at or p.at, r and rot3(r) or p.rot, s or p.s
  local k = type(p.s) == "table" and p.s or {X = p.s, Y = p.s, Z = p.s}
  for _, c in ipairs(p.parts) do if c:IsValid() then
    move(c, p.at, p.rot, s and k)
  end end
end
function S.show(p, on) if p.shown ~= on then p.shown = on for _, c in ipairs(p.parts) do if c:IsValid() then c:SetVisibility(on, false) end end end end
function S.drop(p) if p then for _, c in ipairs(p.parts) do if c:IsValid() then c:K2_DestroyComponent(c) end end p.parts = {} end end
-- glow(piece, n, {r, g, b}): the colour of its n-th glowing part (a black one is switched off)
function S.glow(p, n, c)
  local k = p.parts[n + (p.dark and 0 or 1)] if not (k and k:IsValid()) then return end
  local m = k:GetMaterial(0) if m and m:IsValid() then m:SetVectorParameterValue(FName("ExtraEmissiveColor"), {R = c[1], G = c[2], B = c[3], A = 1}) end
end

---------------------------------------------------------------- flat things
-- grid{x = {..}, z = {..}, y0, y1, ny, u = units per texture width, v = {..}}: a sheet that runs along Y, with a height profile over X
function S.strip(name, o)
  local m, n = {name = "beach_" .. name, v = {}, n = {}, uv = {}, t = {}}, #o.x
  -- tile: the see-through material stretches a picture instead of repeating it, so the sheet starts anew (own corners) at every picture
  local rows = {}
  if o.tile then for k = 0, floor((o.y1 - o.y0) / o.u + .5) - 1 do for q = 0, o.tile do rows[#rows+1] = {y = o.y0 + (k + q / o.tile) * o.u, u = .001 + .998 * q / o.tile, new = q == 0} end end
  else for j = 0, o.ny do local y = o.y0 + (o.y1 - o.y0) * j / o.ny rows[#rows+1] = {y = y, u = y / o.u, new = j == 0} end end
  for j, row in ipairs(rows) do local y = row.y
    for i = 1, n do
      local dx, dz, kz = 0, 0, 1
      if o.bend then dx, dz, kz = o.bend(y, i, j) end
      m.v[#m.v+1] = {X = o.x[i] + dx, Y = y, Z = o.z[i] * (kz or 1) + dz} m.uv[#m.uv+1] = {X = row.u, Y = o.v[i]}
      local a, b = max(1, i - 1), min(n, i + 1) local l = sqrt((o.x[b] - o.x[a]) ^ 2 + (o.z[b] - o.z[a]) ^ 2)
      m.n[#m.n+1] = {X = (o.z[a] - o.z[b]) / l * (o.x[b] > o.x[a] and 1 or -1), Y = 0, Z = abs(o.x[b] - o.x[a]) / l}
    end end
  for j = 0, #rows - 2 do if not rows[j + 2].new then for i = 0, n - 2 do local a = j * n + i for _, k in ipairs({a, a + 1, a + n, a + 1, a + n + 1, a + n, a, a + n, a + 1, a + 1, a + n, a + n + 1}) do m.t[#m.t+1] = k end end end end
  return m
end
function S.quad(name, w, h) return {name = "beach_" .. name, t = {0,1,2, 0,2,3, 0,2,1, 0,3,2}, v = {{X=h/2,Y=-w/2,Z=0},{X=h/2,Y=w/2,Z=0},{X=-h/2,Y=w/2,Z=0},{X=-h/2,Y=-w/2,Z=0}},
  n = {{X=0,Y=0,Z=1},{X=0,Y=0,Z=1},{X=0,Y=0,Z=1},{X=0,Y=0,Z=1}}, uv = {{X=0,Y=0},{X=1,Y=0},{X=1,Y=1},{X=0,Y=1}}} end
function S.paint(file, color, mult) -- a stencil (beach_paint.py) in one colour {r, g, b, how solid}, not touched by light
  local m = KML:CreateDynamicMaterialInstance(S.ground, StaticFindObject(SPRITE), FName("None"), 0)
  m:SetTextureParameterValue(FName("Shape"), A.texture(pack.art("map/" .. file .. ".png")))
  local c = color or {1, 1, 1, 1} m:SetVectorParameterValue(FName("MainColor"), {R = c[1], G = c[2], B = c[3], A = c[4] or 1}) m:SetScalarParameterValue(FName("MainColorMult"), mult or 1)
  return m
end
function S.shine(file, k) local m = S.solid(file) m:SetScalarParameterValue(FName("BaselineEmissive"), k) return m end -- a picture with its own light
function S.solid(file) return A.material(S.ground, A.texture(pack.art("map/" .. file .. ".png"))) end
function S.sheet(mesh, mat, at, yaw, shadow)
  local c = A.build(S.ground, mesh, mat)
  if not shadow then c:SetCastShadow(false) end
  local p = {name = mesh.name, parts = {c}, at = at, rot = rot3(yaw), s = 1, mat = mat, dark = true}
  S.put(p) return p
end

---------------------------------------------------------------- creatures that are not zombies: shark, gulls, piranhas
S.puppets = {}
local function sample(d, a, phase, out)
  local x = phase * (a.loop and a.n or a.n - 1) local i = floor(x) local f = x - i
  local k0, k1 = i, i + 1
  if a.loop then k0, k1 = i % a.n, (i + 1) % a.n else k0, k1 = min(i, a.n - 1), min(i + 1, a.n - 1) end
  local w = #d.parts * 10 local p, q, src = (a.first + k0) * w, (a.first + k1) * w, d.pose
  for o = 0, w - 10, 10 do
    local s = src[p+o+4]*src[q+o+4] + src[p+o+5]*src[q+o+5] + src[p+o+6]*src[q+o+6] + src[p+o+7]*src[q+o+7] < 0 and -1 or 1
    for c = 1, 10 do local u, v = src[p+o+c], src[q+o+c] if c > 3 and c < 8 then v = v * s end out[o+c] = u + (v - u) * f end
  end
end
function S.puppet(path, at, yaw, scale)
  local d = A.creature(pack.art("creatures/" .. path))
  local h = {d = d, scale = scale or 1, parts = {}, now = {}, phase = math.random(), nudge = 0, base = 0, at = at, yaw = yaw or 0, pitch = 0, roll = 0, rate = 1, anim = nil}
  h.root = S.ground:AddComponentByClass(PMC, true, IDENT, false)
  h.mat = A.material(S.ground, A.texture(d.png))
  for i, p in ipairs(d.parts) do local c = A.build(S.ground, p, h.mat) c:K2_AttachToComponent(h.root, FName("None"), 2, 2, 2, false) h.parts[i] = c end
  h.holder = S.ground:AddComponentByClass(PMC, true, IDENT, false)   -- creatures.show writes the root's own place, so the root hangs in a holder that we move
  h.root:K2_AttachToComponent(h.holder, FName("None"), 2, 2, 2, false)
  for i = 1, #d.parts * 10 do h.now[i] = d.pose[i] end
  function h.play(n, keep) if d.anims[n] then h.once, h.anim, h.phase, h.keep = n, n, 0, keep end end
  function h.show(on) if h.shown ~= on then h.shown = on for _, c in ipairs(h.parts) do if c:IsValid() then c:SetVisibility(on, false) end end end end
  function h.gone() h.dead = true for _, c in ipairs(h.parts) do if c:IsValid() then c:K2_DestroyComponent(c) end end for _, c in ipairs({h.root, h.holder}) do if c:IsValid() then c:K2_DestroyComponent(c) end end end
  h.loop = d.anims.idle and "idle" or next(d.anims) h.shown = true
  S.puppets[#S.puppets+1] = h
  return h
end
local function step_puppets(dt)
  for i = #S.puppets, 1, -1 do local h = S.puppets[i]
    if h.dead or not h.root:IsValid() then table.remove(S.puppets, i)
    elseif h.shown and h.high then        -- higher than the camera: only its place still matters
      if (i + B.frame) % 2 == 0 then move(h.holder, h.at, {Pitch = h.pitch, Yaw = h.yaw, Roll = h.roll}) end
    elseif h.shown and not h.far then
      local want = h.once or h.loop
      if want ~= h.anim then h.anim, h.phase = want, 0 end
      local a = h.d.anims[h.anim]
      h.phase = h.phase + dt * h.rate / a.secs
      if a.loop then h.phase = h.phase % 1 elseif h.phase >= 1 then h.phase = 1 if h.once and not h.keep then h.once = nil end end
      sample(h.d, a, h.phase, h.now)
      move(h.holder, h.at, {Pitch = h.pitch, Yaw = h.yaw, Roll = h.roll})
      zcore.creatures.show(h)
    end
  end
end

---------------------------------------------------------------- who is here
local seen, folk, dead = -9, {}, {}
local pool, asked, asked3 = {}, -9, -9
-- zombies(old): who is there and where. The list may be `old` seconds old (then look whether z.a is still valid); without it at most two frames
function S.zombies(old)
  if old and B.now - asked3 < old and B.now >= asked3 then return folk end
  if B.now - asked > .9 or B.now < asked then asked = B.now pool = {}            -- the game keeps about 50 unused ones in stock: only those in play, once a second (climbing out takes that long)
    for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z:IsValid() and z.ZombieState ~= 0 then pool[#pool+1] = z end end end
  if B.frame - seen > 2 or B.frame < seen then seen, asked3 = B.frame, B.now folk = {}                  -- every third frame: by then a zombie has moved about 5 units
    for _, z in ipairs(pool) do if z:IsValid() and z.ZombieState == 2 then local l = z:K2_GetActorLocation() folk[#folk+1] = {a = z, X = l.X, Y = l.Y, Z = l.Z} end end end
  return folk
end
B.on("spawn", function(r) -- ours are in the list at once
  if not S.on() then return end
  for _, z in ipairs(pool) do if z:IsValid() and z:GetAddress() == r.address then return end end pool[#pool+1] = r.z
end)
local men, seen2, asked2 = {}, -1, -9
local list = {}
function S.people()
  if B.now - asked2 > 1 then asked2 = B.now men = FindAllOf("BP_PlayerCharacter_C") or {} end
  if seen2 ~= B.frame then seen2 = B.frame list = {} for _, p in ipairs(men) do if p:IsValid() and not p.IsDead and p.Controller:IsValid() then local l = p:K2_GetActorLocation() list[#list+1] = {a = p, X = l.X, Y = l.Y, Z = l.Z} end end end
  return list
end
local me, me_at, mine, me_asked = nil, -1, nil, -9
function S.me()
  if me_at == B.frame then return me end
  me_at, me = B.frame, nil
  if B.now - me_asked > .5 or B.now < me_asked or not (mine and mine:IsValid()) then me_asked, mine = B.now, UEHelpers.GetPlayer() end       -- asking who I am is the dear part
  local p = mine if p and p:IsValid() then local l = p:K2_GetActorLocation() me = {a = p, X = l.X, Y = l.Y, Z = l.Z} end
  return me
end
-- near(place, more): can it be in the picture? What is only there to be looked at (palms, buoys, gulls ...) stands still otherwise. S.wide = true: everything moves (films from afar)
function S.near(q, more)
  if S.wide or zcore.camera.flying and zcore.camera.flying() then return true end
  local p = S.me() if not p then return true end
  local x, y, r = q.X - p.X, q.Y - p.Y, 2100 + (more or 0) return x > -r * .8 and x < r * 1.25 and y > -r and y < r
end
-- over_camera(z): is this height above the camera? The view always points down (20 degrees or more, the picture is 20 degrees high), so nobody sees what is up there
function S.over_camera(z)
  if S.wide or zcore.camera.flying and zcore.camera.flying() then return false end
  local p, c = S.me(), zcore.camera.get() if not p then return false end
  return c.pitch < -19 and z > p.Z + 2000 * c.zoom * sin(rad(-c.pitch)) + 200
end
function S.hurt(p, share, push) -- share of full health; push = velocity
  local a = p.a if not a:IsValid() or a.IsDead then return end
  if share > 0 then
    a.CurrentHealth = max(0, a.CurrentHealth - a.MaxHealth * share)
    pcall(function() a:UpdateHealthBar(true) a:PlayHitReact() end)
    if a.CurrentHealth <= 0 then a:SR_Die() end
  end
  if push then a:LaunchCharacter(push, true, true) end
end
function S.heal(p, share) local a = p.a if a.CurrentHealth < a.MaxHealth then a.CurrentHealth = min(a.MaxHealth, a.CurrentHealth + a.MaxHealth * share) pcall(function() a:UpdateHealthBar(false) end) return true end end
function S.kill(z, style, push)
  if not S.host() then return end
  local a = z.a or z.z zcore.zombies.kill({z = a}, style, push)
  local l = {} for _, e in ipairs(folk) do if e.a ~= a and e ~= z then l[#l+1] = e end end folk = l          -- a new list: whoever is just walking through the old one is not disturbed
end -- (a bare zombie is not enough: zombies.kill looks for .z in it)
-- slow(who, "why", factor): walking speed; all reasons multiply. factor nil = over
local slows = {}
function S.slow(a, why, k)
  local key = a:GetAddress() local e = slows[key]
  if not e then if not k then return end e = {a = a, why = {}, base = a.moveSpeedMult} slows[key] = e end
  if e.why[why] == k then return end
  e.why[why] = k local f, n = 1, 0 for _, x in pairs(e.why) do f = f * x n = n + 1 end
  a.moveSpeedMult = e.base * f
  if n == 0 then slows[key] = nil end
end
function S.unslow() for _, e in pairs(slows) do if e.a:IsValid() then e.a.moveSpeedMult = e.base end end slows = {} end

---------------------------------------------------------------- sound: the game's own, by name; missing ones are simply quiet
local sounds
function S.sound(name, at, volume, pitch)
  if not sounds then sounds = {} for _, k in ipairs({"SoundWave", "SoundCue", "MetaSoundSource"}) do for _, s in ipairs(FindAllOf(k) or {}) do if s:IsValid() then sounds[s:GetFName():ToString()] = s end end end end
  local s = sounds[name] if not (s and s:IsValid()) then return false end
  pcall(function()
    if at then GS:PlaySoundAtLocation(UEHelpers.GetPlayer(), s, {X = at.X, Y = at.Y, Z = at.Z}, {Pitch = 0, Yaw = 0, Roll = 0}, volume or 1, pitch or 1, 0, nil, nil, nil, nil)
    else GS:PlaySound2D(UEHelpers.GetPlayer(), s, volume or 1, pitch or 1, 0, nil, nil, true) end
  end)
  return true
end

---------------------------------------------------------------- shots: bullets call no event, but guns do
S.shots = {}   -- functions(from, dirX, dirY, slot); return the distance at which it was hit to react
zcore.hooks.on("/Script/Exodus.PlayerCharacter:Multicast_FireWeapon", nil, function(self, slot, r)
  if not S.on() then return end
  local p = self:get() if not (p and p:IsValid()) then return end
  local l, a = p:K2_GetActorLocation(), rad(r:get().Yaw)
  for _, f in ipairs(S.shots) do f({X = l.X, Y = l.Y, Z = l.Z}, cos(a), sin(a), slot:get()) end
end)
-- hits(from, dx, dy, at, radius): does a shot pass this spot? -> distance
function S.hits(f, dx, dy, at, r) local x, y = at.X - f.X, at.Y - f.Y local along = x * dx + y * dy if along > 0 and along < 2600 and abs(x * dy - y * dx) < r then return along end end

---------------------------------------------------------------- the clock: parts register S.build / S.step / S.stop functions
local jobs, building
B.on("map_built", function(map)
  if map.def.id ~= S.ID then return end
  S.unslow() S.ground, S.puppets, S.live, S.ready = map.ground, {}, true, false
  S.terrain(map)                                               -- at once: somebody may land in the next moment
  jobs = {} for _, f in ipairs(S.builders) do f(function(j) jobs[#jobs+1] = j end) end building = 1
end)
B.on("frame", function()
  if not building then return end
  if not (S.ground and S.ground:IsValid()) then building = nil return end
  local t0 = os.clock()
  while os.clock() - t0 < .006 do local j = jobs[building] if not j then building, S.ready = nil, true B.emit("beach_ready") return end building = building + 1 B.guard(nil, "beach", j) end
end)
local function over() S.unslow() if not S.ready then return end for _, f in ipairs(S.stops) do B.guard(nil, "beach stop", f) end end
B.on("tick", function(dt)
  if not S.ready or dt <= 0 or not S.on() then return end
  for _, f in ipairs(S.steps) do B.guard(f, "beach " .. (f.name or "step"), f.fn, dt) end
  step_puppets(dt)
end)
B.on("map_leave", over) B.on("stop", over) do local function forget() S.ground, S.ready, S.live, S.puppets, sounds, building, slows, mine = nil, false, false, {}, nil, nil, {} end B.on("level", forget) B.on("map_gone", function(map) if map.def.id == "beach" then forget() end end) end
function S.step(name, fn) S.steps[#S.steps+1] = {name = name, fn = fn} end
