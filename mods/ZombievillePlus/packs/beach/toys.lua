-- Dead Beach, part 3: things to play with. Each one helps you and can hurt you, and each one shows beforehand what is coming.
--   HOT TUB heals, until the piranhas come   BOOM BOX makes everybody dance   TIKI TORCHES fall over into spilled rum   BEACH BALLS flatten
--   HARPOON on the lifeguard's stage: fire your own gun up there and it fires too
local zcore, pack, S = ...
local B, fx, ui, D, cam, C, Z = zcore.bus, zcore.fx, zcore.ui, zcore.danger, zcore.camera, zcore.creatures, zcore.zombies
local sin, cos, min, max, abs, pi, floor, sqrt, rad, deg, atan, rnd = math.sin, math.cos, math.min, math.max, math.abs, math.pi, math.floor, math.sqrt, math.rad, math.deg, math.atan, math.random
local P = S.plan
local ease = S.ease
local T = {} S.toys = T
local function up(p, h) return {X = p.X, Y = p.Y, Z = p.Z + (h or 0)} end
-- hold(z, true, "why"): this zombie neither walks nor bites; hold(z, false, "why") lets it go again, when nobody else holds it
local held = {}
function S.held(z, why) local e = held[z:GetAddress()] return e and (not why or e.why[why]) or false end
function S.held_at(key, why) local e = held[key] return e and e.why[why] or false end      -- the same for somebody who knows the address already
function S.hold(z, on, why)
  why = why or "own"
  local key = z:GetAddress() local e = held[key]
  if on then
    if not e then e = {z = z, why = {}, v = z.CharacterMovement.MaxWalkSpeed, r = z.AttackRange} held[key] = e z.CharacterMovement.MaxWalkSpeed = 0 z.AttackRange = 0 end
    e.why[why] = true
  elseif e then e.why[why] = nil if next(e.why) then return end held[key] = nil if z:IsValid() then z.CharacterMovement.MaxWalkSpeed = e.v z.AttackRange = e.r end end
end
-- the game sets the walking speed again by itself now and then (after climbing out, when it gets harder): keep them held
S.step("hold", function()
  for key, e in pairs(held) do
    if not e.z:IsValid() then held[key] = nil
    elseif e.z.ZombieState ~= 2 then held[key] = nil e.z.CharacterMovement.MaxWalkSpeed = e.v e.z.AttackRange = e.r
    else local m = e.z.CharacterMovement if m.MaxWalkSpeed > 0 then e.v = m.MaxWalkSpeed m.MaxWalkSpeed = 0 end end
  end
end)
S.stops[#S.stops+1] = function() for _, e in pairs(held) do if e.z:IsValid() then e.z.CharacterMovement.MaxWalkSpeed = e.v e.z.AttackRange = e.r end end held = {} end

---------------------------------------------------------------- palms: trunks stand still, crowns sway
S.builders[#S.builders+1] = function(job)
  T.crowns = {}
  for i, p in ipairs(P.palms) do
    job(function() local b = i % 2 == 0 S.piece(b and "palm_b" or "palm_a", S.at(p[1], p[2]), p[3], 1) end)
    job(function()
      local b, a, at = i % 2 == 0, rad(p[3]), S.at(p[1], p[2]) local out = b and 170 or 100
      T.crowns[#T.crowns+1] = S.piece(b and "crown_b" or "crown_a", {X = at.X + cos(a) * out, Y = at.Y + sin(a) * out, Z = at.Z + (b and 420 or 520)}, i * 77)
    end)
  end
  local INK = {drag = {.16, .02, .015, .72}, prints = {.15, .07, .05, .55}, court = {.16, .30, .36, .85}, dashes = {.95, .62, .30, .8}, compass = {.95, .74, .58, .8}}
  job(function() -- everything painted on the ground, one mesh per picture
    for _, pic in ipairs({"prints", "drag", "court", "dashes", "compass"}) do
      local m = {name = "beach_" .. pic, v = {}, n = {}, uv = {}, t = {}}
      local o = S.at(P.middle[1], P.middle[2])
      for _, q in ipairs(P.decals) do if q[1] == pic then
        local at, a, b = S.at(q[2], q[3]), rad(q[4]), #m.v
        local hi, wi = q[5] or 300, q[6] or 100
        for k, c in ipairs({{hi, -wi}, {hi, wi}, {-hi, wi}, {-hi, -wi}}) do m.v[b + k] = {X = at.X - o.X + c[1] * cos(a) - c[2] * sin(a), Y = at.Y - o.Y + c[1] * sin(a) + c[2] * cos(a), Z = 2.6 + b * .01} m.n[b + k] = {X = 0, Y = 0, Z = 1} m.uv[b + k] = {X = (k == 2 or k == 3) and 1 or 0, Y = k > 2 and 1 or 0} end
        for _, i in ipairs({0, 1, 2, 0, 2, 3, 0, 2, 1, 0, 3, 2}) do m.t[#m.t+1] = b + i end
      end end
      if #m.v > 0 then S.sheet(m, S.paint(pic, INK[pic]), o, 0) end
    end
  end)
end
S.step("palms", function() for i, c in ipairs(T.crowns) do if (i + B.frame) % 3 == 0 and S.near(c.at, 300) then local t = B.now + i * 1.7 S.put(c, nil, {Pitch = 3.2 * sin(t * 1.1) + 1.2 * sin(t * 2.7), Yaw = i * 77 + 2.5 * sin(t * .8), Roll = 3.0 * cos(t * .9)}) end end end)

---------------------------------------------------------------- hot tub
local TUB = P.tub
S.builders[#S.builders+1] = function(job)
  T.tub = {state = "ready", t = 0, fish = {}}
  local at = S.at(TUB[1], TUB[2], TUB[4]) T.tub.at = at
  job(function() S.piece("hottub", at, TUB[3]) end) job(function() S.piece("tubsign", at, TUB[3]) end)
  job(function() T.tub.water = S.piece("tubwater", up(at, 36), 0) T.tub.mat = T.tub.water.parts[1]:GetMaterial(0) end)
  job(function() T.tub.duck = S.piece("duck", up(at, 38), 0, 1.3) end)
  for i = 1, 5 do job(function() local h = S.puppet("beach_piranha", up(at, -300), 0, 1.25) h.loop = "snap" h.show(false) T.tub.fish[i] = h end) end
end
S.stops[#S.stops+1] = function()
  local u = T.tub
  if u then u.state, u.t, u.used = "ready", 0, 0 for _, h in ipairs(u.fish) do h.show(false) end end
end
S.step("tub", function(dt)
  local u = T.tub
  u.t = u.t + dt
  local at = u.at
  local inside, bather = {}, false
  for _, p in ipairs(S.people()) do if S.dist(p, at) < 165 then inside[#inside+1] = p bather = true end end
  local boil = 0
  if u.state == "ready" then
    boil = .5
    if bather then
      u.used = (u.used or 0) + dt boil = 1
      u.tick = (u.tick or 0) + dt
      if u.tick > .5 then u.tick = 0 for _, p in ipairs(inside) do if S.host() and S.heal(p, .045) then fx.burst(up(p, 60), {preset = "hearts", count = 2}) end end end
      if u.used > 5.5 then u.state, u.t = "warn", 0 ui.pop(up(at, 190), "Something nibbles...", {color = {1, .45, .35}}) S.sound("CountdownBeep_Meta", at, 1, .5) end
    elseif u.used and u.used > 0 then u.used = max(0, u.used - dt * .5) end
  elseif u.state == "warn" then boil = 1.6 if u.t > 1.6 then u.state, u.t, u.bite = "feast", 0, 0 for i, h in ipairs(u.fish) do h.show(true) h.off = i * .19 end end
  elseif u.state == "feast" then
    boil = 2 u.bite = u.bite - dt
    if u.bite <= 0 then u.bite = .5
      for _, p in ipairs(inside) do D.hurt(p.a, 11) S.sound("Bite" .. rnd(5), at, .8, 1.5) end
      if S.host() then for _, z in ipairs(S.zombies()) do if S.dist(z, at) < 185 then S.kill(z, "axe", {X = 0, Y = 0, Z = 350}) ui.pop(up(at, 170), "YUM!", {color = {1, .35, .3}}) break end end end
    end
    if u.t > 5 then u.state, u.t, u.used = "cold", 0, 0 for _, h in ipairs(u.fish) do h.show(false) end end
  elseif u.t > 22 then u.state, u.t = "ready", 0 fx.burst(up(at, 60), {preset = "bubbles", count = 12}) end
  local red = u.state == "warn" and min(1, u.t) or u.state == "feast" and 1 or u.state == "cold" and max(0, 1 - u.t / 6) or 0
  if red ~= u.red and u.mat and u.mat:IsValid() then u.red = red u.mat:SetVectorParameterValue(FName("ColorAdjust"), {R = 1 + 4 * red, G = 1 - .75 * red, B = 1 - .75 * red, A = 1}) end
  if not S.near(at) then return end
  if rnd() < dt * 9 * boil then local a, r = rnd() * 6.28, sqrt(rnd()) * 130 fx.burst({X = at.X + cos(a) * r, Y = at.Y + sin(a) * r, Z = at.Z + 42}, {preset = "bubbles", count = 2, color = red > .5 and {.8, .15, .1} or nil, rank = .6}) end
  if rnd() < dt * 1.5 * boil then fx.burst(up(at, 50), {shape = "puff", soft = true, fade = true, color = {.9, .86, .84}, alpha = .16, count = 1, size = {90, 150}, speed = {20, 50}, up = 2, gravity = -40, life = {1.4, 2.2}, grow = 1, radius = 80, rank = .5}) end
  local t, turn = B.now, B.frame % 3
  if turn == 0 then S.put(u.water, up(at, 36 + 1.5 * sin(t * 3)), {Pitch = .8 * sin(t * 2.1), Yaw = t * 9 % 360, Roll = .8 * cos(t * 1.7)}) elseif turn == 1 then
  S.put(u.duck, {X = at.X + 95 * cos(t * .35), Y = at.Y + 95 * sin(t * .35), Z = at.Z + 35 + 3 * sin(t * 2.6)}, {Pitch = 6 * sin(t * 2), Yaw = deg(t * .35) + 90, Roll = 5 * sin(t * 1.6)}) end
  if u.state == "feast" then for i, h in ipairs(u.fish) do -- out of the water, over it, back in, again and again
    local k = ((u.t + h.off) / .85) local n = floor(k) k = k - n
    local a = n * 2.4 + i * 1.26 local x, y = cos(a), sin(a) local s = (k - .5) * 210
    h.at = {X = at.X - y * 40 * (i % 3 - 1) + x * s, Y = at.Y + x * 40 * (i % 3 - 1) + y * s, Z = at.Z + 10 + 480 * k * (1 - k) * (.7 + .1 * i)} h.yaw, h.pitch = deg(a), 65 - 130 * k
  end end
end)

---------------------------------------------------------------- the boom box
local FLOOR = P.floor
local COLORS = {{1, .10, .32}, {.06, .72, .85}, {1, .50, .12}, {.50, .16, 1}}      -- the notes
local LAMPS = {{.85, .03, .22}, {.02, .50, .60}, {.90, .34, .05}, {.32, .06, .95}} -- the floor
S.builders[#S.builders+1] = function(job)
  local at = S.at(FLOOR[1], FLOOR[2], FLOOR[3]) T.dj = {state = "ready", t = 0, at = at, tiles = {}, cones = {}, crowd = {}, wait = 0}
  for i = 0, 3 do job(function() T.dj.tiles[i + 1] = S.piece("floor" .. i, at, 0) end) end
  local box = S.at(P.box[1], P.box[2], P.box[3])
  job(function() T.dj.box = S.piece("boombox", box, 180) end)
  for _, s in ipairs({1, -1}) do job(function() T.dj.cones[#T.dj.cones+1] = S.piece("woofer", {X = box.X - 64, Y = box.Y + s * 142, Z = box.Z + 98}, 180) end) end
  job(function() T.dj.dj = S.piece("dj", {X = box.X + 6, Y = box.Y, Z = box.Z + 160}, 180, 1.15) end)
end
local function party_over(v)
  for _, d in pairs(v.crowd) do local z = d.z
    if z:IsValid() then S.hold(z, false, "dance") if z.ZombieState == 2 then z.CustomTimeDilation = 1.35 v.hyped[#v.hyped+1] = z if d.mesh and d.mesh:IsValid() then d.mesh:K2_SetRelativeLocation(d.base, false, {}, true) end end if d.h then d.h.drop, d.h.fat, d.h.tall = nil, 1, 1 end end
  end
  v.crowd = {}
end
local BEAT = .46
-- everybody gets a place in the ring around the floor: the nearest free one, seen from where they come. (Not in front of the speakers.)
local function place(v, z)
  local best, far = nil, 1e9
  for ring = 0, 2 do for k = 0, 11 + 3 * ring do
    local a, r = (k + .5 * (ring % 2)) / (12 + 3 * ring) * 2 * pi, 400 + 105 * ring
    local x, y = cos(a) * r, sin(a) * r
    if x < 250 then local id = ring * 100 + k
      local d = (v.at.X + x - z.X) ^ 2 + (v.at.Y + y - z.Y) ^ 2
      if d < far and not v.taken[id] then best, far = {X = v.at.X + x, Y = v.at.Y + y, id = id}, d end
    end
  end if best then break end end
  if best then v.taken[best.id] = true end
  return best
end
S.step("dj", function(dt)
  local v = T.dj
  v.t = v.t + dt
  local on = v.state == "party"
  local beat = (B.now / BEAT) % 1
  local thump = on and (1 - beat) ^ 3 or 0
  if v.state == "ready" then
    for _, p in ipairs(S.people()) do if abs(p.X - v.at.X) < 285 and abs(p.Y - v.at.Y) < 285 then
      v.state, v.t, v.n, v.hyped, v.taken = "party", 0, 0, {}, {} on = true
      ui.toast("Party time!", "Nobody bites while DJ RIP plays", {seconds = 3}) S.sound("Applause_Meta", nil, .7)
      break
    end end
  elseif on then
    if S.host() and v.t < 7.6 then for _, z in ipairs(S.zombies()) do
      local key = z.a:GetAddress()
      if not v.crowd[key] and S.dist(z, v.at) < 1250 and not (Z.record(z.a) and Z.record(z.a).boss) then
        local r = Z.record(z.a)
        v.crowd[key] = {z = z.a, h = r and r.creature, yaw = z.a:K2_GetActorRotation().Yaw, off = rnd(0, 1), kind = rnd(3), to = place(v, z)} S.hold(z.a, true, "dance")
        if not (r and r.creature) then local d = v.crowd[key] d.mesh = z.a.Mesh local q = d.mesh.RelativeLocation d.base = {X = q.X, Y = q.Y, Z = q.Z} end
        fx.burst(up(z, 110), {shape = "note", colors = COLORS, count = 2, size = {26, 40}, speed = {60, 120}, up = 3, gravity = -60, life = {.7, 1.1}, sway = 60, glow = 2})
      end
    end end
    local count = 0
    for key, d in pairs(v.crowd) do local z = d.z count = count + 1
      if not z:IsValid() or z.ZombieState ~= 2 then       -- shot mid-dance: give it its legs, its speed and its feet on the floor back
        if z:IsValid() then z.CustomTimeDilation = 1 S.hold(z, false, "dance") if d.mesh and d.mesh:IsValid() then d.mesh:K2_SetRelativeLocation(d.base, false, {}, true) end end
        if d.h then d.h.drop, d.h.fat, d.h.tall = nil, 1, 1 end
        v.crowd[key] = nil
      else -- hop on the beat, turn on every other one
        local b = (B.now / BEAT + d.off) local n, f = floor(b), b % 1
        local yaw = d.yaw + (d.kind == 1 and (n * 90 + 90 * ease(f * 2.2)) or d.kind == 2 and 55 * sin(b * pi) or (n % 4 < 2 and 1 or -1) * 35 * sin(b * pi) + (n % 8 == 7 and 360 * ease(f) or 0))
        local p = d.to and (not d.there or (B.frame + count) % 6 == 0) and z:K2_GetActorLocation()      -- who has arrived is only looked after now and then
        if p then -- first they conga over to the floor
          local dx, dy = d.to.X - p.X, d.to.Y - p.Y local far = sqrt(dx * dx + dy * dy)
          if far > 25 and v.t < 7 then d.there = nil
            local k = min(1, 430 * dt * (1 - f * .8) / far) -- in a crowd they stand in each other's way: whoever is stuck near the floor may squeeze through
            local through = (d.stuck or 0) > .2 and S.dist(p, v.at) < 1000
            z:K2_SetActorLocation({X = p.X + dx * k, Y = p.Y + dy * k, Z = p.Z}, not through, {}, false)
            local q = z:K2_GetActorLocation() d.stuck = (q.X - p.X) ^ 2 + (q.Y - p.Y) ^ 2 < (far * k * .3) ^ 2 and (d.stuck or 0) + dt or through and d.stuck or 0
            yaw = deg(atan(dy, dx)) + 30 * sin(b * pi)
          elseif not d.there then d.there, d.yaw = true, deg(atan(v.at.Y - p.Y, v.at.X - p.X)) end
        end
        z:K2_SetActorRotation({Pitch = 0, Yaw = yaw, Roll = 0}, true)
        z.CustomTimeDilation = .35 + 1.3 * (1 - f) ^ 2
        local hop = 34 * 4 * f * (1 - f)
        if d.h then d.h.drop = -hop d.h.fat, d.h.tall = 1 + .10 * thump, 1 - .12 * thump
        elseif d.mesh:IsValid() then d.mesh:K2_SetRelativeLocation({X = d.base.X, Y = d.base.Y, Z = d.base.Z + hop}, false, {}, true) end
      end
    end
    local n = floor(B.now / BEAT)
    if n ~= v.n then v.n = n
      cam.shake(.18, .12)
      for _, c in ipairs(v.cones) do fx.burst({X = c.at.X - 40, Y = c.at.Y, Z = c.at.Z}, {shape = "note", colors = COLORS, count = 1, size = {30, 52}, speed = {120, 260}, dir = {X = -1, Y = 0, Z = .8}, spread = .5, gravity = -40, life = {.8, 1.4}, sway = 90, glow = 2}) end
      for i, q in ipairs(v.tiles) do local c, k = LAMPS[(i + n) % 4 + 1], (i + n) % 2 == 0 and 1 or .12 S.glow(q, i == 1 and 2 or 1, {c[1] * k, c[2] * k, c[3] * k}) end
    end
    if v.t > 8 then v.state, v.t = "tired", 0 party_over(v) ui.pop(up(v.at, 160), "ONE MORE SONG!", {color = {1, .3, .5}}) end
  else
    if v.hyped and v.t > 5 then for _, z in ipairs(v.hyped) do if z:IsValid() and z.CustomTimeDilation > 1.3 then z.CustomTimeDilation = 1 end end v.hyped = nil end
    if v.t > 38 then v.state, v.t = "ready", 0 v.lit = nil S.sound("CountdownBeep_Meta", v.at, .8, 1.4) end
  end
  if not on and v.lit ~= v.state then v.lit = v.state for i, q in ipairs(v.tiles) do local c, k = LAMPS[i], v.state == "ready" and .3 or .03 S.glow(q, i == 1 and 2 or 1, {c[1] * k, c[2] * k, c[3] * k}) end end
  if v.state == "ready" and floor(B.now * 1.6) ~= v.pulse then v.pulse = floor(B.now * 1.6) for i, q in ipairs(v.tiles) do local c, k = LAMPS[i], (i + v.pulse) % 4 == 0 and .55 or .16 S.glow(q, i == 1 and 2 or 1, {c[1] * k, c[2] * k, c[3] * k}) end end
  if not on and (B.frame % 3 ~= 0 or not S.near(v.at)) then return end
  local idle = v.state == "ready" and .25 * max(0, sin(B.now * 5)) ^ 3 or 0
  local pump = max(thump, idle)
  if pump ~= v.pump then v.pump = pump for _, c in ipairs(v.cones) do S.put(c, nil, 180, {X = 1 + .9 * pump, Y = 1 + .10 * pump, Z = 1 + .10 * pump}) end end
  if v.dj then local w = B.now / BEAT * pi local k = on and 1 or .18 S.put(v.dj, {X = v.dj.at.X, Y = v.dj.at.Y, Z = v.box.at.Z + 160 + 14 * thump}, {Pitch = 14 * k * sin(w * 2), Yaw = 180 + 22 * k * sin(w), Roll = 10 * k * sin(w)}) end
end)
S.stops[#S.stops+1] = function() local v = T.dj if v then v.hyped = v.hyped or {} party_over(v) for _, z in ipairs(v.hyped) do if z:IsValid() then z.CustomTimeDilation = 1 end end v.hyped = nil v.state, v.t = "ready", 0 end end

---------------------------------------------------------------- tiki torches and the rum somebody spilled
-- {col, row, yaw}: the oil runs along `yaw`, 6 m of it, the torch stands at its beginning
local FIRES = P.fires
S.builders[#S.builders+1] = function(job)
  T.fires = {}
  for i, f in ipairs(FIRES) do job(function()
    local at, a = S.at(f[1], f[2]), rad(f[3])
    local e = {at = at, yaw = f[3], a = a, state = "ready", t = 0, tilt = 0, puff = 0, mid = {X = at.X + cos(a) * 330, Y = at.Y + sin(a) * 330, Z = at.Z}}
    e.torch = S.piece("torch", at, 180) e.oil = S.piece("oil", e.mid, f[3] - 90) T.fires[i] = e
  end) end
end
local function kick(e) if e.state == "ready" then e.state, e.t = "fall", 0 S.sound("CountdownBeep_Meta", e.at, .5, .4) end end
T.kick = kick
S.step("fires", function(dt)
  for _, e in ipairs(T.fires) do
    e.t = e.t + dt
    local head, seen = {X = e.at.X, Y = e.at.Y, Z = e.at.Z + 190}, S.near(e.at)
    if e.state == "ready" then
      for _, p in ipairs(S.people()) do if S.dist(p, e.at) < 78 then kick(e) end end
      if seen and rnd() < dt * 9 then fx.burst(head, {shape = "puff", colors = {{1, .55, .12}, {1, .30, .06}, {1, .80, .30}}, glow = 2.5, count = 1, size = {18, 34}, speed = {20, 60}, up = 3, gravity = -140, life = {.3, .6}, rank = .5}) end
    elseif e.state == "fall" then
      local k = min(1, e.t / .75) e.tilt = 88 * k ^ 2.4 + (k >= 1 and 0 or 0)
      if e.t > .75 then e.state, e.t = "burn", 0 cam.shake(.5, .25) fx.burst(up(e.mid, 30), {preset = "sparks", count = 14}) fx.flash(up(e.mid, 90), {color = {1, .5, .15}}) e.run = 0 end
    elseif e.state == "burn" then
      e.run = min(1, e.t / .55)
      local L = 640 * e.run
      e.puff = e.puff + dt
      if e.puff > .035 and e.t < 8 then e.puff = 0 for _ = 1, 2 do
        local s = rnd() * L fx.burst({X = e.at.X + cos(e.a) * s + rnd(-22, 22), Y = e.at.Y + sin(e.a) * s + rnd(-22, 22), Z = e.at.Z + 14}, {shape = "puff", colors = {{1, .50, .10}, {1, .26, .04}, {1, .78, .26}}, glow = 2.6, count = 3, clump = 3, size = {34, 80}, speed = {10, 60}, up = 4, gravity = -330, life = {.35, .75}, rank = .8}) end end
      if e.t < 8 then
        e.hot = (e.hot or 0) - dt
        local function on_line(p) local x, y = p.X - e.at.X, p.Y - e.at.Y local s = x * cos(e.a) + y * sin(e.a) return s > -20 and s < L and abs(y * cos(e.a) - x * sin(e.a)) < 84 end
        if S.host() then for _, z in ipairs(S.zombies()) do if z.Z < e.at.Z + 170 and on_line(z) then S.kill(z, "burn", {X = 0, Y = 0, Z = 120}) end end end
        if e.hot <= 0 then e.hot = .45 for _, p in ipairs(S.people()) do if on_line(p) and p.Z < e.at.Z + 130 then D.hurt(p.a, 12) end end end
      elseif e.t > 8 then e.state, e.t = "ash", 0 S.show(e.oil, false) end
    elseif e.t > 30 then e.state, e.t, e.tilt = "ready", 0, 0 S.show(e.oil, true) fx.burst(head, {preset = "sparks", count = 8})
    elseif e.t > 28 then e.tilt = 88 * (1 - ease((e.t - 28) / 1.5)) end
    if e.tilt ~= e.was then e.was = e.tilt S.put(e.torch, nil, {Pitch = -e.tilt, Yaw = e.yaw, Roll = 0}) end
  end
end)

---------------------------------------------------------------- beach balls
local PLACES, SIZE = P.balls, 78
S.builders[#S.builders+1] = function(job)
  T.balls, T.x0 = {}, nil
  for i, p in ipairs(PLACES) do job(function() local at = S.at(p[1], p[2], 80) T.balls[i] = {x = at.X, y = at.Y, z = at.Z, vx = 0, vy = 0, vz = 0, q = {X = 0, Y = 0, Z = 0, W = 1}, piece = S.piece("ball", at, 0), home = at, idle = 0, hit = 0} end) end
end
local function spin(q, ax, ay, a) -- turn a quaternion around a horizontal axis
  local s, c = sin(a / 2), cos(a / 2) local x, y = ax * s, ay * s
  return {X = c * q.X + x * q.W + y * q.Z, Y = c * q.Y - x * q.Z + y * q.W, Z = c * q.Z + x * q.Y - y * q.X, W = c * q.W - x * q.X - y * q.Y}
end
local function turned(q) -- the same turn as pitch, yaw, roll
  local x, y, z, w = q.X, q.Y, q.Z, q.W local l = 1 / sqrt(x * x + y * y + z * z + w * w) x, y, z, w = x * l, y * l, z * l, w * l
  return {Pitch = deg(math.asin(max(-1, min(1, 2 * (z * x - w * y))))), Yaw = deg(atan(2 * (w * z + x * y), 1 - 2 * (y * y + z * z))), Roll = deg(atan(-2 * (w * x + y * z), 1 - 2 * (x * x + y * y)))}
end
S.turned = turned
local function boing(b, k) b.squash = 1 S.sound("CoinPickup_Meta", {X = b.x, Y = b.y, Z = b.z}, .35, .35 + .1 * rnd()) if k > 500 then fx.burst({X = b.x, Y = b.y, Z = b.z - 50}, {preset = "dust", count = 4}) end end
-- They bounce off whatever stands there: three looks ahead, the way they roll and a bit to both sides.
local function bump(b, v, dt, ground)
  local yaw, p = deg(atan(b.vy, b.vx)), {X = b.x, Y = b.y, Z = ground - 35}
  local x1, y1, x2, y2, near, side, n
  for _, off in ipairs({-42, 0, 42}) do
    local d, hit = D.wall(p, yaw + off, SIZE + (off == 0 and v * dt or 0))
    if hit then
      local a = rad(yaw + off) local x, y = cos(a) * d, sin(a) * d
      if not x1 then x1, y1 = x, y else x2, y2 = x, y end
      if not near or d < near then near, side = d, a end
    end
  end
  if not near then return end
  local nx, ny = -cos(side), -sin(side)          -- one look hit: straight back from there. Two: the wall runs through both points
  if x2 then
    local l = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
    if l > 5 then nx, ny = -(y2 - y1) / l, (x2 - x1) / l if nx * b.vx + ny * b.vy > 0 then nx, ny = -nx, -ny end end
  end
  n = b.vx * nx + b.vy * ny
  if near < SIZE then b.x, b.y = b.x + nx * (SIZE - near), b.y + ny * (SIZE - near) end
  if n < 0 then b.vx, b.vy = b.vx - 1.75 * n * nx, b.vy - 1.75 * n * ny boing(b, -n) end
end
S.shots[#S.shots+1] = function(f, dx, dy, slot)
  for _, b in ipairs(T.balls or {}) do if S.hits(f, dx, dy, {X = b.x, Y = b.y}, 90) then local k = slot == 0 and 520 or 700 b.vx, b.vy, b.vz = b.vx + dx * k, b.vy + dy * k, max(b.vz, 170) b.idle = 0 boing(b, 0) end end
  for _, e in ipairs(T.fires or {}) do if S.hits(f, dx, dy, e.at, 34) then kick(e) end end
end
local ONE = {X = 1, Y = 1, Z = 1}
S.step("balls", function(dt)
  local x0, x1, y0, y1 = T.x0, T.x1, T.y0, T.y1
  if not x0 then x0, x1, y0, y1 = S.at(1, P.field[4]).X, S.at(1, P.field[3]).X, S.at(P.field[1], 1).Y, S.at(P.field[2], 1).Y T.x0, T.x1, T.y0, T.y1 = x0, x1, y0, y1 end
  for _, b in ipairs(T.balls) do
    if b.still and b.vx == 0 and b.vy == 0 and b.vz == 0 and b.squash == 0 and b.dry == S.sea.tide then    -- it lies still: is somebody coming?
      local near = false for _, p in ipairs(S.people()) do if abs(b.x - p.X) < 160 and abs(b.y - p.Y) < 160 then near = true end end
      if not near and b.idle < 45 then b.idle = b.idle + dt goto on end
    end
    do
    local deep = S.depth(b.x, b.y) local ground = S.height(b.x, b.y) + 80 + deep * .75
    local v = sqrt(b.vx * b.vx + b.vy * b.vy)
    b.idle = b.idle + dt
    for _, p in ipairs(S.people()) do
      local x, y = b.x - p.X, b.y - p.Y local d = sqrt(x * x + y * y)
      if d < 118 and abs(p.Z - b.z) < 150 and d > 1 then
        local w = p.a:GetVelocity() local into = -(b.vx * x + b.vy * y) / d
        if into > 620 and B.now - b.hit > 1 then b.hit = B.now D.hurt(p.a, 6, {push = 620, from = {X = b.x, Y = b.y}}) b.vx, b.vy = -b.vx * .5, -b.vy * .5 boing(b, 600) -- your own goal
        elseif into > -250 then local k = 330 + 1.35 * sqrt(w.X * w.X + w.Y * w.Y) b.vx, b.vy, b.vz = x / d * k, y / d * k, max(b.vz, 210) b.idle = 0 boing(b, k) end
      end
    end
    if v > 60 or b.z > ground + 2 or b.vz ~= 0 or deep > 3 then
      if deep > 3 then local gx, gy = S.uphill(b.x, b.y) b.vx, b.vy = b.vx + 130 * gx * dt, b.vy + 130 * gy * dt end                       -- the sea always brings them back
      b.vz = b.vz - 1150 * dt b.x, b.y, b.z = b.x + b.vx * dt, b.y + b.vy * dt, b.z + b.vz * dt
      if b.z < ground then b.z = ground if b.vz < -140 then if b.vz < -260 then boing(b, 0) end b.vz = -b.vz * .62 else b.vz = 0 end end
      local drag = 1 - dt * (b.z > ground + 5 and .12 or .55) b.vx, b.vy = b.vx * drag, b.vy * drag
      if b.x < x0 and b.vx < 0 or b.x > x1 and b.vx > 0 then b.vx = -b.vx * .8 boing(b, 0) end
      if b.y < y0 and b.vy < 0 or b.y > y1 and b.vy > 0 then b.vy = -b.vy * .8 boing(b, 0) end
      b.x, b.y = max(x0, min(x1, b.x)), max(y0, min(y1, b.y))
      b.look = not b.look if v > 60 and (b.look or v * dt > 30) then bump(b, v, v * dt > 30 and dt or dt * 2, ground) end
      if v > 1 then b.q = spin(b.q, -b.vy / v, b.vx / v, v * dt / 80) end
      if S.host() and v > 260 then for _, z in ipairs(S.zombies()) do local x, y = z.X - b.x, z.Y - b.y if x * x + y * y < 125 * 125 and b.z < ground + 170 and x * b.vx + y * b.vy > 0 then
        S.kill(z, "normal", {X = b.vx * .8, Y = b.vy * .8, Z = 380}) fx.burst(up(z, 40), {preset = "stars", count = 6}) boing(b, v) b.vx, b.vy, b.vz = b.vx * .90, b.vy * .90, max(b.vz, 160) end end end
    elseif b.idle > 45 and v < 5 then local me = S.me() if me and S.dist(me, {X = b.x, Y = b.y}) > 1600 then b.x, b.y, b.z = b.home.X, b.home.Y, b.home.Z b.idle = 0 end end
    b.squash = max(0, (b.squash or 0) - dt * 4)
    local s = b.squash > 0 and .16 * sin(b.squash * pi * 2) * b.squash or 0
    local still = b.x + b.y + b.z + s if still ~= b.still then b.still = still for _, c in ipairs(b.piece.parts) do if c:IsValid() then S.move(c, {X = b.x, Y = b.y, Z = b.z}, turned(b.q), s ~= 0 and {X = 1 + s, Y = 1 + s, Z = 1 - s} or ONE) end end end
    if b.vx * b.vx + b.vy * b.vy <= 3600 and b.vz == 0 and deep <= 0 and b.z <= ground + 2 and b.idle > 1 then b.vx, b.vy = 0, 0 b.dry = S.sea.tide else b.dry = nil end
    end
    ::on::
  end
end)

---------------------------------------------------------------- the lifeguard's harpoon
local POST = P.guard             -- where it stands, and which way the stage looks
local RELOAD, FULL = 1.1, 8
S.builders[#S.builders+1] = function(job)
  local at, a = S.at(POST[1], POST[2]), rad(POST[3])
  T.gun = {at = at, mid = {X = at.X + cos(a) * 62, Y = at.Y + sin(a) * 62, Z = at.Z + 25}, yaw = POST[3], left = FULL, cool = 0, flying = {}, t = 0}
  job(function() S.piece("guard", at, POST[3]) S.piece("guardseat", at, POST[3]) end)
  job(function() T.gun.piece = S.piece("harpoon", T.gun.mid, POST[3]) end)
  for i = 1, 3 do job(function() T.gun.flying[i] = {piece = S.piece("spear", {X = at.X, Y = at.Y, Z = at.Z - 900}, 0, 1.25)} end) end
end
local function aboard(g) for _, p in ipairs(S.people()) do local x, y = p.X - g.at.X, p.Y - g.at.Y local a = rad(POST[3]) if abs(x * cos(a) + y * sin(a)) < 150 and abs(y * cos(a) - x * sin(a)) < 150 then return p end end end
function T.shoot(yaw)
  local g = T.gun
  if g.cool > 0 or g.left <= 0 then return false end
  local f for _, q in ipairs(g.flying) do if not q.on then f = q end end
  if not f then return false end
  g.cool, g.left, g.kick = RELOAD, g.left - 1, 1
  local a = rad(yaw)
  f.on, f.x, f.y, f.yaw, f.gone, f.n = true, g.mid.X + cos(a) * 90, g.mid.Y + sin(a) * 90, yaw, 0, 0
  cam.shake(.7, .2) S.sound("Thunder_Meta", g.mid, .5, 2.2) fx.burst({X = f.x, Y = f.y, Z = g.mid.Z + 90}, {preset = "dust", count = 6})
  if g.left == 0 then ui.pop(up(g.mid, 170), "EMPTY", {color = {1, .4, .3}}) g.t = 0 end
  return true
end
S.shots[#S.shots+1] = function(_, dx, dy) local g = T.gun if g and g.piece and aboard(g) then T.shoot(deg(atan(dy, dx))) end end
S.step("harpoon", function(dt)
  local g = T.gun
  g.cool, g.t, g.kick = max(0, g.cool - dt), g.t + dt, max(0, (g.kick or 0) - dt * 5)
  if g.left <= 0 and g.t > 25 then g.left = FULL ui.pop(up(g.mid, 170), "HARPOONS!", {color = {.4, .9, .9}}) end
  local p = aboard(g)
  local want = p and p.a:K2_GetActorRotation().Yaw or POST[3] + 35 * sin(B.now * .4)
  if p and not g.told then g.told = true ui.toast("Harpoon", "Shoot. It shoots too.", {seconds = 3}) end
  local e = (want - g.yaw + 540) % 360 - 180 g.yaw = g.yaw + e * min(1, dt * (p and 14 or 2))
  local a = rad(g.yaw)
  if (p or g.kick > 0 or B.frame % 2 == 0) and S.near(g.mid) then S.put(g.piece, {X = g.mid.X - cos(a) * 22 * g.kick, Y = g.mid.Y - sin(a) * 22 * g.kick, Z = g.mid.Z}, {Pitch = 4 * g.kick, Yaw = g.yaw, Roll = 0}) end
  for _, f in ipairs(g.flying) do if f.on then
    local d, b = 3000 * dt, rad(f.yaw)
    f.gone = f.gone + d local ox, oy = f.x, f.y f.x, f.y = f.x + cos(b) * d, f.y + sin(b) * d
    if S.host() then for _, z in ipairs(S.zombies()) do local x, y = z.X - ox, z.Y - oy local s = x * cos(b) + y * sin(b) if s > -40 and s < d + 40 and abs(y * cos(b) - x * sin(b)) < 92 then f.n = f.n + 1 S.kill(z, "axe", {X = cos(b) * 900, Y = sin(b) * 900, Z = 240}) fx.burst(up(z, 20), {preset = "gore", count = 8}) end end end
    S.put(f.piece, {X = f.x, Y = f.y, Z = g.mid.Z + 84 - 30 * (f.gone / 2600)}, f.yaw)
    if f.gone > 2600 then f.on = false S.put(f.piece, {X = f.x, Y = f.y, Z = -900}) if f.n > 2 then ui.pop(up(g.mid, 200), f.n .. " ON A STICK!", {color = {1, .7, .3}}) end end
  end end
end)
