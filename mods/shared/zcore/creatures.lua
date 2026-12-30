-- zcore.creatures: original creatures (made with tools/creaturekit.py) wearing a zombie's AI, health and hit box.
-- Each creature is a set of parts hanging under one root. Poses are blended on every rendered frame.
--   creatures.put(zombie, path, {scale=, height=})   zcore.zombies does this for types with `creature`
--   creatures.play(handle, "special")               any animation the creature has; one that loops goes on until creatures.stop(handle)
--   creatures.look(handle, "BaselineEmissive", 2)   change its material (names: docs/GAME.md, M_ZombieMaterial)
--   creatures.part(handle, "hand")                  where a part is right now (its object name in the source file, or the start of it)
--   handle.rate = 1.3   plays everything faster     handle.soft = .3   flinches less when hit (big bodies)     handle.blush = .3   flashes less red when hit, and not
--   on every bullet (for bodies that are shot at for a minute: with 1 they would be plain red all the time)
--   An animation called "spawn" replaces climbing out of the ground (it starts as soon as the zombie appears, about 0.9 s before it can walk).
--   handle.tough = true: always dies with its own "death" animation, whatever the weapon (bosses).
-- SPEED: only parts that moved are handed to the engine, a body that lies still costs nothing, and from 7 creatures on, above 58 frames a second,
--   each one is posed on every second frame (still 60 poses a second at 120 fps). Outside the picture: every sixth frame. Channels an animation never moves
--   (most stretches, many positions) are left alone while it plays. Fewer parts in the Blender file is what helps most: 8 to 12 are plenty.
--   Measure with tests/core/profile.lua and creature_cost.lua.
-- Deaths: normal and axe play "death"; burn chars it while it falls; freeze stops it dead, ices it over and shatters it;
-- explode and volley burst it (as does having no "death" animation).
local C = {live = {}}
local A = require("zcore.assets")
local UEHelpers = require("UEHelpers")
local GS = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local PMC = StaticFindObject("/Script/ProceduralMeshComponent.ProceduralMeshComponent")
local IDENT = {Rotation = {X=0,Y=0,Z=0,W=1}, Translation = {X=0,Y=0,Z=0}, Scale3D = {X=1,Y=1,Z=1}}
C.RISE = 0.9         -- seconds a zombie takes to climb out of the ground
local BLEND = 0.15   -- seconds to melt from one animation into the next
local MANY, FAST = 6, 1 / 58   -- more creatures than this, and frames shorter than this: pose them in two groups, turn and turn about
local born, turn = 0, 0
local floor, sqrt, asin, atan, deg, min, max = math.floor, math.sqrt, math.asin, math.atan, 180 / math.pi, math.min, math.max

-- BODIES ARE USED AGAIN. Making the parts of a body takes the engine 2 to 6 ms, right in the middle of a fight. So they belong to an actor of ours,
-- and when a zombie is gone its body waits here, invisible, for the next one of its kind. It comes back with a new material and a full pose.
-- A body that still has something of a pack hanging on it is destroyed instead.
local bodies, keeper = {}, nil
local GONE = {IsValid = function() return false end}
C.SPARE = 6          -- bodies kept per kind
local function owner()
  if not (keeper and keeper:IsValid()) then
    keeper = UEHelpers.GetWorld():SpawnActor(StaticFindObject("/Script/Engine.CameraActor"), {X=0,Y=0,Z=-9000}, {Pitch=0,Yaw=0,Roll=0})
    bodies = {}
  end
  return keeper
end
local function empty_body(d)
  local a = owner()
  local b = {root = a:AddComponentByClass(PMC, true, IDENT, false), parts = {}, keeper = a}
  b.root:SetCollisionEnabled(0)
  b.mat = A.material(a, A.texture(d.png))
  return b
end
local function add_part(d, b, hidden)
  local i = #b.parts + 1
  local c = A.build(b.keeper, d.parts[i], b.mat)
  if hidden then c:SetVisibility(false, false) end
  c:K2_AttachToComponent(b.root, FName("None"), 2, 2, 2, false)
  b.parts[i] = c
end
local function new_body(d)
  local b = empty_body(d)
  for _ = 1, #d.parts do add_part(d, b) end
  return b
end
local function store(path, b)
  b.mat = nil                                       -- only for building: every zombie that wears the body brings its own
  local l = bodies[path] or {}
  bodies[path] = l
  l[#l+1] = b
end
-- stock(path, n): read a creature, give it to the engine and have n bodies of it ready in this level (n = 0 or nothing: only read it).
-- Done ahead of time in small pieces, a little on every frame. (No coroutines: the mod loader cannot reach the game from one.)
local jobs = {}
function C.stock(path, n) jobs[#jobs+1] = {path = path, n = n or 0, i = 0} end
function C.waiting() return #jobs end
local function piece(j)                                         -- one small piece of work; true = this job is done
  local d = A.creature(j.path)
  if j.i < #d.parts then j.i = j.i + 1 A.prepare(d.parts[j.i]) return false end
  owner()
  if j.body and j.body.keeper ~= keeper then j.body = nil end
  if not j.body then
    if #(bodies[j.path] or {}) >= j.n then return true end
    j.body = empty_body(d)        -- and its first part at once: nothing but a part keeps the material from being swept away
  end
  add_part(d, j.body, true)
  if #j.body.parts == #d.parts then store(j.path, j.body) j.body = nil end
  return false
end
local function work()
  local t = os.clock()
  while jobs[1] do
    local j = jobs[1]
    local ok, done = pcall(piece, j)
    if not ok then require("zcore.bus").log("getting " .. j.path .. " ready failed: " .. tostring(done)) end
    if done or not ok then table.remove(jobs, 1) end
    if os.clock() - t > .0006 then return end
  end
end

-- put(zombie, "folder/name", {scale=, height=}) -> handle. The zombie's own body is hidden, nothing else changes.
function C.put(z, path, o)
  o = o or {}
  local d = A.creature(path)
  local h = {z = z, d = d, path = path, scale = o.scale or 1, parts = {}, now = {}, phase = 0, nudge = 0}
  born = born + 1 h.group = born % 6
  h.base = (o.height or 0) - z.CapsuleComponent:GetUnscaledCapsuleHalfHeight()
  owner()
  local l, b = bodies[path], nil
  while l and #l > 0 and not b do b = table.remove(l) if not b.root:IsValid() then b = nil end end
  b = b or new_body(d)
  h.body, h.root, h.parts = b, b.root, b.parts
  h.root:K2_AttachToComponent(z.CapsuleComponent, FName("None"), 2, 2, 2, false)
  h.mat = o.material or A.material(owner(), A.texture(d.png))
  for _, c in ipairs(h.parts) do c:SetMaterial(0, h.mat) c:SetVisibility(true, false) end
  for i = 1, #d.parts * 10 do h.now[i] = d.pose[i] end
  -- the outline that shows zombies behind walls
  local outline = z.Mesh.bRenderCustomDepth
  local v = outline and z.Mesh.CustomDepthStencilValue or nil
  if b.outline ~= v then b.outline = v for _, c in ipairs(h.parts) do c:SetRenderCustomDepth(outline) if v then c:SetCustomDepthStencilValue(v) end end end
  z.Mesh:SetHiddenInGame(true, true)
  C.live[#C.live+1] = h
  if d.anims.spawn and z.ZombieState < 2 then h.enter = true C.play(h, "spawn") end
  C.show(h)
  return h
end

-- h.undress(h): somebody's own things hang on this body (pack people). Called once, before the body is hidden or stored, so that they can be taken off.
local function bare(h) local f = h.undress if f then h.undress = nil require("zcore.bus").guard(nil, "undress", f, h) end end
function C.remove(h)
  if h.dead then return end
  h.dead = true
  bare(h)
  if h.root:IsValid() then
    local l = bodies[h.path]
    local again = h.body and keeper and keeper:IsValid() and #(l or {}) < C.SPARE
    for _, c in ipairs(h.parts) do if not c:IsValid() or c:GetNumChildrenComponents() > 0 then again = false end end
    if again then
      for _, c in ipairs(h.parts) do c:SetVisibility(false, false) end
      h.root:K2_DetachFromComponent(1, 1, 1, false)
      store(h.path, h.body)
    else
      for _, c in ipairs(h.parts) do if c:IsValid() then c:K2_DestroyComponent(c) end end
      h.root:K2_DestroyComponent(h.root)
    end
  end
  h.parts, h.root, h.body = {}, GONE, nil                      -- whoever still holds this handle must not touch the next zombie's body
  if h.z:IsValid() then
    h.z.Mesh:SetHiddenInGame(false, true)
  end
end

-- play(handle, "attack"): run a one-shot animation now; walking or idling resumes afterwards ("death" stays down).
function C.play(h, name) if h.d.anims[name] then h.once, h.restart = name, true return true end return false end
function C.stop(h) if h.once ~= "death" then h.once = nil end end
function C.part(h, name)
  for pass = 1, 2 do
    for i, p in ipairs(h.d.parts) do
      if p.name == name or pass == 2 and p.name:sub(1, #name) == name then
        local c = h.parts[i]
        if not c:IsValid() then return nil end
        local q = c:K2_GetComponentLocation()
        return {X = q.X, Y = q.Y, Z = q.Z}
      end
    end
  end
end

function C.look(h, name, value) if h.dead then return end h.mat:SetScalarParameterValue(FName(name), value) end
-- hurt: flash and wobble, like the game's own zombies when hit
function C.hurt(h) if not (h.blush and h.flash) then h.flash = 1 end if not h.once then C.play(h, "hurt") end end
-- The game's own shatter effect leaves a pale sheet of frost on the ground. Its ice chunks cover that; for our creatures the chunks are hidden,
-- so the effect goes far under the map before it has begun. (Moved, not switched off: the game uses the same few again and again.)
local NIAGARA = StaticFindObject("/Script/Niagara.NiagaraComponent")
local function no_frost_sheet(p)
  local w = UEHelpers.GetWorldSettings()
  if not (w and w:IsValid() and NIAGARA:IsValid()) then return end
  local l = w:K2_GetComponentsByClass(NIAGARA)
  for i = 1, #l do
    local c = l[i]:get()
    if c:IsValid() and c.Asset:IsValid() and c.Asset:GetFName():ToString() == "NS_ShatterDeath" then
      local q = c:K2_GetComponentLocation()
      if (q.X - p.X) ^ 2 + (q.Y - p.Y) ^ 2 < 900 and q.Z > p.Z - 1000 then c:K2_SetWorldLocation({X = q.X, Y = q.Y, Z = q.Z - 20000}, false, {}, true) end
    end
  end
end
-- die: play "death" (or pop), with the weapon's own effect: burn chars it, freeze ices it, energy dissolves it
function C.die(h, style)
  h.dying, h.style, h.since_death = true, style, 0
  local fx = require("zcore.fx")
  local p = h.root:K2_GetComponentLocation()
  local at = {X = p.X, Y = p.Y, Z = p.Z + 50}
  if h.tough and h.d.anims.death then C.play(h, "death")
  elseif style == "explode" or style == "volley" or not h.d.anims.death then
    fx.burst(at, {preset = h.d.name:find("slime") and "slime" or "gore", count = 22})
    bare(h)
    for _, c in ipairs(h.parts) do if c:IsValid() then c:SetVisibility(false, false) end end
    h.gone = true
  elseif style == "freeze" then -- stands there like a statue for a moment, then falls to pieces (see one())
    C.look(h, "FreezeAmount", 1)
    pcall(no_frost_sheet, p)
    fx.burst(at, {preset = "frost", count = 10})
  else
    C.play(h, "death")
    fx.burst(at, {preset = "gore", count = 8})
  end
end

-- sample: the pose at a moment, blended from the two stored poses around it (positions, turns and stretches).
local function sample(d, a, phase, out)
  local x = phase * (a.loop and a.n or a.n - 1)
  local i = floor(x)
  local f = x - i
  local k0, k1 = i, i + 1
  if a.loop then k0, k1 = i % a.n, (i + 1) % a.n else k0, k1 = min(i, a.n - 1), min(i + 1, a.n - 1) end
  local w = #d.parts * 10
  local p, q, src = (a.first + k0) * w, (a.first + k1) * w, d.pose
  for o = 0, w - 10, 10 do
    for c = 1, 10 do local u = src[p+o+c] out[o+c] = u + (src[q+o+c] - u) * f end
    if src[p+o+4]*src[q+o+4] + src[p+o+5]*src[q+o+5] + src[p+o+6]*src[q+o+6] + src[p+o+7]*src[q+o+7] < 0 then -- turn the short way
      for c = 4, 7 do local u = src[p+o+c] out[o+c] = u + (-src[q+o+c] - u) * f end
    end
  end
end
local function mix(from, to, t, w) -- to := between from and to
  t = t * t * (3 - 2 * t)
  for o = 0, w - 10, 10 do
    local s = from[o+4]*to[o+4] + from[o+5]*to[o+5] + from[o+6]*to[o+6] + from[o+7]*to[o+7] < 0 and -1 or 1
    for c = 1, 10 do
      local u, v = from[o+c], to[o+c]
      if c > 3 and c < 8 then v = v * s end
      to[o+c] = u + (v - u) * t
    end
  end
end

-- moving: which parts an animation moves at all, and whether they shift, turn or stretch. Worked out once per animation.
local function moving(d, a)
  local w, src, first, m = #d.parts * 10, d.pose, a.first * #d.parts * 10, {}
  for o = 0, w - 10, 10 do
    local does = {false, false, false}
    for k, r in ipairs({{1, 3}, {4, 7}, {8, 10}}) do
      for f = 1, a.n - 1 do for c = r[1], r[2] do
        if math.abs(src[first + f * w + o + c] - src[first + o + c]) > 1e-6 then does[k] = true end
      end if does[k] then break end end
    end
    if does[1] or does[2] or does[3] then m[#m+1] = {o = o, i = floor(o / 10) + 1, loc = does[1], rot = does[2], scl = does[3]} end
  end
  a.moves = m
  return m
end
local loc, rot, scl = {X=0,Y=0,Z=0}, {Pitch=0,Yaw=0,Roll=0}, {X=1,Y=1,Z=1}
local function nudge(h)
  h.nudge = 1 - h.nudge
  loc.X, loc.Y, loc.Z = 0, 0, h.base - (h.sink or 0) - (h.drop or 0)
  h.root.RelativeLocation = loc
  local k = h.scale
  scl.X, scl.Y, scl.Z = k * (h.fat or 1) + h.nudge * 1e-5, k * (h.fat or 1), k * (h.tall or 1)
  h.root:SetRelativeScale3D(scl)
end
-- glide: sample and show in one, only for what the animation moves. The rest already stands where it belongs.
local function glide(h, d, a, phase)
  local x = phase * (a.loop and a.n or a.n - 1)
  local k0 = floor(x)
  local f, k1 = x - k0, k0 + 1
  if a.loop then k0, k1 = k0 % a.n, k1 % a.n else k0, k1 = min(k0, a.n - 1), min(k1, a.n - 1) end
  local w = #d.parts * 10
  local p0, q0, src, now, parts = (a.first + k0) * w, (a.first + k1) * w, d.pose, h.now, h.parts
  for _, m in ipairs(a.moves or moving(d, a)) do
    local o, c = m.o, parts[m.i]
    local p, q = p0 + o, q0 + o
    if m.loc then
      local x, y, z = src[p+1], src[p+2], src[p+3]
      x, y, z = x + (src[q+1] - x) * f, y + (src[q+2] - y) * f, z + (src[q+3] - z) * f
      now[o+1], now[o+2], now[o+3] = x, y, z
      loc.X, loc.Y, loc.Z = x, y, z
      c.RelativeLocation = loc
    end
    if m.rot then
      local x, y, z, w = src[p+4], src[p+5], src[p+6], src[p+7]
      local x1, y1, z1, w1 = src[q+4], src[q+5], src[q+6], src[q+7]
      if x*x1 + y*y1 + z*z1 + w*w1 < 0 then x1, y1, z1, w1 = -x1, -y1, -z1, -w1 end
      x, y, z, w = x + (x1 - x) * f, y + (y1 - y) * f, z + (z1 - z) * f, w + (w1 - w) * f
      now[o+4], now[o+5], now[o+6], now[o+7] = x, y, z, w
      local l = 1 / sqrt(x*x + y*y + z*z + w*w)
      x, y, z, w = x*l, y*l, z*l, w*l
      rot.Yaw = atan(2 * (w*z + x*y), 1 - 2 * (y*y + z*z)) * deg
      rot.Pitch = asin(max(-1, min(1, 2 * (z*x - w*y)))) * deg
      rot.Roll = atan(-2 * (w*x + y*z), 1 - 2 * (x*x + y*y)) * deg
      c.RelativeRotation = rot
    end
    if m.scl then
      local x, y, z = src[p+8], src[p+9], src[p+10]
      x, y, z = x + (src[q+8] - x) * f, y + (src[q+9] - y) * f, z + (src[q+10] - z) * f
      now[o+8], now[o+9], now[o+10] = x, y, z
      scl.X, scl.Y, scl.Z = x, y, z
      c.RelativeScale3D = scl
    end
  end
  h.last = nil                                                 -- a full show() afterwards compares with nothing and writes everything once
  nudge(h)
end

-- show: hand the pose to the engine. Writing the properties and then nudging the root once is about 30 times cheaper
-- than calling a move function for every part.
function C.show(h)
  local s, last = h.now, h.last or {}
  for i, c in ipairs(h.parts) do
    local o = (i - 1) * 10
    local p1, p2, p3 = s[o+1], s[o+2], s[o+3]
    if p1 ~= last[o+1] or p2 ~= last[o+2] or p3 ~= last[o+3] then
      last[o+1], last[o+2], last[o+3] = p1, p2, p3
      loc.X, loc.Y, loc.Z = p1, p2, p3
      c.RelativeLocation = loc
    end
    local x, y, z, w = s[o+4], s[o+5], s[o+6], s[o+7]
    if x ~= last[o+4] or y ~= last[o+5] or z ~= last[o+6] or w ~= last[o+7] then
      last[o+4], last[o+5], last[o+6], last[o+7] = x, y, z, w
      local l = 1 / sqrt(x*x + y*y + z*z + w*w)
      x, y, z, w = x*l, y*l, z*l, w*l
      local t = max(-1, min(1, 2 * (z*x - w*y)))
      rot.Yaw = atan(2 * (w*z + x*y), 1 - 2 * (y*y + z*z)) * deg
      rot.Pitch = asin(t) * deg
      rot.Roll = atan(-2 * (w*x + y*z), 1 - 2 * (x*x + y*y)) * deg
      c.RelativeRotation = rot
    end
    if s[o+8] ~= last[o+8] or s[o+9] ~= last[o+9] or s[o+10] ~= last[o+10] then
      last[o+8], last[o+9], last[o+10] = s[o+8], s[o+9], s[o+10]
      scl.X, scl.Y, scl.Z = s[o+8], s[o+9], s[o+10]
      c.RelativeScale3D = scl
    end
  end
  h.last = last
  nudge(h)
end

-- step(dt): every tick. Chooses animations from what the zombie is doing and matches leg speed to ground speed.
local function one(h, dt, state)
  local z, d = h.z, h.d
  if h.seen ~= state then h.seen, h.since = state, 0 end
  h.since = h.since + dt
  if state == 1 and not h.enter then -- climbing out of the ground
    local up = min(1, h.since / C.RISE)
    h.sink = (1 - up * up * (3 - 2 * up)) * d.height * h.scale
  else h.sink = 0 end
  dt = dt * z.CustomTimeDilation * (h.rate or 1)
  local v = z:GetVelocity()
  local vx, vy = v.X, v.Y                              -- every look into an engine value costs: once each
  local speed = sqrt(vx * vx + vy * vy)
  local attacking = z.Attacking
  if attacking and not h.attacking then C.play(h, "attack") end
  h.attacking = attacking
  if h.flash then
    h.flash = max(0, h.flash - dt * 6)
    C.look(h, "DamageFlash", h.flash * (h.blush or 1))
    local soft = h.soft or 1
    h.fat, h.tall = 1 + .10 * h.flash * soft, 1 - .12 * h.flash * soft
    if h.flash == 0 then h.flash = nil end
  end
  if h.dying then
    if h.gone then return end
    h.since_death = h.since_death + dt
    speed = 0
    if h.style == "freeze" and not h.tough then
      if h.since_death > .75 then
        local fx = require("zcore.fx")
        local p = h.root:K2_GetComponentLocation()
        for k = 0, 1 do fx.burst({X = p.X, Y = p.Y, Z = p.Z + d.height * h.scale * (.3 + .4 * k)}, {shape = {"spark", "puff"}, colors = {{.55,.80,1}, {.80,.94,1}, {.32,.55,.80}}, glow = 1.6, count = 12, size = {16, 40}, speed = {180, 460}, gravity = 1200, life = {.4, .8}, floor = p.Z}) end
        bare(h)
        for _, c in ipairs(h.parts) do if c:IsValid() then c:SetVisibility(false, false) end end
        h.gone = true
      end
      return
    end
    if h.style == "burn" then C.look(h, "CharAmount", min(1, h.since_death * 2.2)) end
    local left = 4.2 - h.since_death -- the game reuses the zombie after 5 seconds; melt away before that
    if left < 1.2 then
      if h.style == "burn" or h.style == "energy" then C.look(h, "Erode", min(1, 1 - left / 1.2)) else h.sink = (1 - max(0, left) / 1.2) * d.height * h.scale * .8 end
    end
  end
  local want = h.once or (speed > 12 and "walk") or (d.anims.idle and "idle") or "walk"
  if want ~= h.anim or h.restart then
    if h.anim then h.from = h.from or {} for i = 1, #h.now do h.from[i] = h.now[i] end h.blend = 0 end
    h.anim, h.phase, h.restart = want, want == "walk" and (h.walked or 0) or 0, nil
  end
  local a = d.anims[h.anim]
  local rate = 1 / a.secs
  if h.anim == "walk" and d.stride > 0 then
    h.asked = (h.asked or 0) - 1                      -- the zombie's own size hardly ever changes: look now and then
    if h.asked < 0 then h.asked, h.size = 20, z:GetActorScale3D().X end
    rate = min(max(speed, 25) / (d.stride * h.scale * h.size), 3 / a.secs)
  end
  h.phase = h.phase + dt * rate
  if a.loop then h.phase = h.phase % 1
  elseif h.phase >= 1 then h.phase = 1 if h.once ~= "death" then h.once = nil end end
  if h.anim == "walk" then h.walked = h.phase end
  local rest = h.dying and h.anim == "death" and h.phase == 1 and not h.blend and not h.flash
  if rest and h.rest and h.sink == h.sunk and h.drop == h.dropped then return end -- lies there and does not move
  h.rest, h.sunk, h.dropped = rest, h.sink, h.drop
  if not h.blend and h.pure == a then return glide(h, d, a, h.phase) end
  sample(d, a, h.phase, h.now)
  if h.blend then
    h.blend = h.blend + dt / BLEND
    if h.blend >= 1 then h.blend = nil else mix(h.from, h.now, h.blend, #d.parts * 10) end
  end
  h.pure = not h.blend and a or nil                    -- from now on only what this animation moves
  C.show(h)
end
function C.step(dt)
  if jobs[1] then work() end
  turn = turn + 1
  local halves = dt > 0 and dt < FAST and #C.live > MANY
  for i = #C.live, 1, -1 do
    local h = C.live[i]
    if h.dead then table.remove(C.live, i)
    else
      h.owed = (h.owed or 0) + dt
      local go = not halves or (turn + h.group) % 2 == 0
      if h.unseen and dt > 0 then go = (turn + h.group) % 6 == 0 end
      if go or h.restart then
        local t = h.owed
        h.owed = 0
        if not h.z:IsValid() or not h.root:IsValid() then table.remove(C.live, i)
        else
          local state = h.z.ZombieState
          if state == 0 then C.remove(h) table.remove(C.live, i) -- the game took this zombie back for reuse
          else
            h.look = (h.look or h.group) - 1
            if h.unseen or h.look < 0 then h.look = 12 local c = h.parts[1] h.unseen = c and c:IsValid() and not c:WasRecentlyRendered(.4) end
            one(h, t, state)
          end
        end
      end
    end
  end
end

-- install(): run with the shared loop (zcore.start does this).
function C.install()
  if C.installed then return end
  C.installed = true
  local B = require("zcore.bus")
  B.on("tick", C.step, "creatures")
  B.on("level", function() C.live, jobs, bodies, keeper = {}, {}, {}, nil end, "creatures")
end
return C
