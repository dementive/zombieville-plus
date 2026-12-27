-- The lake. It carries everybody who keeps moving: cracks open behind you and heal again. Whoever stands and fights on it hears it creak,
-- sees the lines spread, and falls in. A crowd that follows you over your own cracks breaks them. Three dark places are thin: twice as fast.
--   zombies fall in and are gone      you get a cold bath, lose some health and climb out      the hole freezes over again
local zcore, pack, F = ...
local bus, fx, danger, ui, camera = zcore.bus, zcore.fx, zcore.danger, zcore.ui, zcore.camera
local K, L = F.kit, F.L
local R, Z, put, size, show, toy, snd, kill, chill, ease = K.R, K.Z, K.put, K.size, K.show, K.toy, K.snd, K.kill, K.chill, K.ease
local ID, FLOOR = L.id, L.floor
local sin, sqrt, max, min, rnd = math.sin, math.sqrt, math.max, math.min, math.random
local ICE = {{.55, .80, 1}, {.80, .94, 1}, {.32, .55, .80}}
local CARRY, HEAL = 6, .05                                     -- so many seconds it carries one man standing still; so much of a crack closes in a second
local PLACES, HOLES, WIDE = 10, 4, 205                         -- cracks at once, open holes at once, radius of a hole
local LAST, OPEN, CLOSE = 1.15, 11, 2                          -- seconds: last warning, open, freezing over
local I = {spots = {}, holes = {}, baths = {}, falling = {}, broken = 0, caught = 0, bathed = 0}
R.ice = I

local function drops(at, n, k) fx.burst(at, {shape = "drop", colors = ICE, count = n, clump = 3, size = {24, 54 * k}, speed = {220, 520 * k}, up = 2.1, gravity = 1400, life = {.45, .9}}) end
local function clear(s) s.state, s.s, s.load = "free", 0, 0 show(s.crack, false) if s.hole then show(s.hole.toy, false) s.hole.busy = false s.hole = nil end if s.ring then s.ring.off() s.ring = nil end end

---------------------------------------------------------------- where it can break: never under the shore, the island or what stands on the ice
local function settle(x, y, r)
  local c, d = F.sheet(x, y)
  for _ = 1, 7 do
    local fine = true
    for i, far in ipairs({F.def.exact.lake, F.def.exact.island}) do
      local s, want = i == 1 and -1 or 1, r + 25
      local q = far(c, d) * s
      if q < want then
        fine = false
        local gx, gy = far(c + 10, d) - far(c - 10, d), far(c, d + 10) - far(c, d - 10)
        local l = max(.001, sqrt(gx * gx + gy * gy))
        c, d = c + gx / l * s * (want - q + 2), d + gy / l * s * (want - q + 2)
      end
    end
    for _, q in ipairs(L.firm or {}) do
      local gx, gy = c - q[1] * 500, d - q[2] * 500
      local l, want = max(.001, sqrt(gx * gx + gy * gy)), r + q[3] * 500
      if l < want then fine = false c, d = c + gx / l * (want - l + 2), d + gy / l * (want - l + 2) end
    end
    if fine then return F.world(c, d) end
  end
end
local function open_near(x, y, r, but) for _, s in ipairs(I.spots) do if s ~= but and (s.state == "open" or s.state == "last") and (s.x - x) ^ 2 + (s.y - y) ^ 2 < (s.rad + r) ^ 2 then return s end end end
local function thin_at(x, y) for _, t in ipairs(I.thin) do if (t.X - x) ^ 2 + (t.Y - y) ^ 2 < t.r * t.r then return t end end end
local function find(x, y) -- the crack somebody stands on
  local best, near
  for _, s in ipairs(I.spots) do
    if s.state ~= "free" then local d = (s.x - x) ^ 2 + (s.y - y) ^ 2 if d < (s.rad + 45) ^ 2 and (not near or d < near) then best, near = s, d end end
  end
  return best
end
local function crack(x, y, start)
  local thin = thin_at(x, y)
  local rad = thin and WIDE * 1.15 or WIDE
  if thin then x, y = thin.X, thin.Y end
  x, y = settle(x, y, rad)
  if not x or open_near(x, y, rad + 60) then return end
  local free
  for _, s in ipairs(I.spots) do if s.state == "free" then free = s break elseif s.state == "strain" and (not free or s.s < free.s) then free = s end end
  if not free then return end
  if free.state ~= "free" then clear(free) end
  free.state, free.x, free.y, free.rad, free.s, free.load, free.thin, free.heard, free.turn = "strain", x, y, rad, start or 0, 0, thin and 2 or 1, start and 1 or 0, rnd(360)
  put(free.crack, x, y, FLOOR, free.turn)
  return free
end

---------------------------------------------------------------- it breaks
local function sink(e, s)
  if e.dead or e.falls or not K.host() or not e.z:IsValid() or e.z.ZombieState ~= 2 then return false end
  local q = e.z:K2_GetActorLocation()
  e.falls = {t = 0, x = q.X, y = q.Y, z = q.Z, s = s, seed = rnd() * 6}
  I.falling[#I.falling+1] = e
  e.cm:DisableMovement()
  drops({X = q.X, Y = q.Y, Z = FLOOR + 20}, 12, 1) snd("Splash", q, .8, .8 + rnd() * .4)
  return true
end
local function back(e) if e.z:IsValid() and e.cm:IsValid() then e.cm:SetMovementMode(1, 0) end e.falls = nil end
local function falling(dt)
  for i = #I.falling, 1, -1 do
    local e = I.falling[i]
    local f = e.falls
    if not f or not e.z:IsValid() or e.z.ZombieState ~= 2 then if f then back(e) end table.remove(I.falling, i)
    else
      f.t = f.t + dt
      local k = min(1, f.t / .85)
      local pull = ease(k) * .45                               -- towards the middle, arms up, then gone
      e.z:K2_SetActorLocation({X = f.x + (f.s.x - f.x) * pull, Y = f.y + (f.s.y - f.y) * pull, Z = f.z - 165 * k ^ 1.7 + sin(f.t * 22 + f.seed) * 5 * (1 - k)}, false, {}, true)
      if k >= 1 then
        back(e) table.remove(I.falling, i)
        if kill(e, "normal", {X = 0, Y = 0, Z = 0}) then I.caught, f.s.catch, f.s.look = I.caught + 1, (f.s.catch or 0) + 1, bus.now + .5 fx.burst({X = f.s.x, Y = f.s.y, Z = FLOOR + 14}, {shape = "bubble", color = {.6, .85, 1}, count = 5, size = {10, 24}, speed = {20, 80}, up = 1, gravity = -60, life = {.4, .9}, radius = 60}) end
      end
    end
  end
end
-- What they had in their pockets comes up again at the edge of the hole. (The game puts the money where a zombie dies: down there.)
local function wallets(s)
  local n = 0
  for _, a in ipairs(FindAllOf("BP_MoneyPickup_C") or {}) do
    if a:IsValid() and a.IsLive then
      local l = a:K2_GetActorLocation()
      if l.Z < FLOOR - 40 and (l.X - s.x) ^ 2 + (l.Y - s.y) ^ 2 < (s.rad + 200) ^ 2 then
        n = n + 1
        local w = s.turn + n * 2.4
        local x, y = s.x + math.cos(w) * (s.rad + 45), s.y + sin(w) * (s.rad + 45)
        a:K2_SetActorLocation({X = x, Y = y, Z = FLOOR + 3}, false, {}, true)
        drops({X = x, Y = y, Z = FLOOR + 20}, 6, .7)
      end
    end
  end
  I.floated = (I.floated or 0) + n
end
local function bathe(p, s)
  local key = p:GetAddress()
  if I.baths[key] or p.IsDead or not (K.host() or p:IsLocallyControlled()) then return end
  local l, v = p:K2_GetActorLocation(), p:GetVelocity()
  local x, y = v.X, v.Y                                        -- out on the side you were heading for, not back into their arms
  if x * x + y * y < 120 ^ 2 then x, y = l.X - s.x, l.Y - s.y end
  local d = sqrt(x * x + y * y)
  if d < 1 then x, y, d = 1, 0, 1 end
  local way = {x / d, y / d}
  for k = 0, 11 do                                             -- and not into the next hole
    local a = math.floor((k + 1) / 2) * (k % 2 == 0 and 1 or -1) * .52
    local c, q = math.cos(a), sin(a)
    local ux, uy = x / d * c - y / d * q, x / d * q + y / d * c
    if not open_near(s.x + ux * (s.rad + 120), s.y + uy * (s.rad + 120), 50, s) then way = {ux, uy} break end
  end
  danger.hurt(p, 25, {}) danger.grace(1.9)
  I.baths[key] = {p = p, t = 0, x = l.X, y = l.Y, z = l.Z, tx = s.x + way[1] * (s.rad + 120), ty = s.y + way[2] * (s.rad + 120), mx = s.x + (l.X - s.x) * .6, my = s.y + (l.Y - s.y) * .6}
  p.CharacterMovement:StopMovementImmediately() p.CharacterMovement:DisableMovement()
  F.cold = min(1, (F.cold or 0) + .35)
  I.bathed = I.bathed + 1
  drops({X = l.X, Y = l.Y, Z = FLOOR + 20}, 26, 1.3) snd("Splash", l, 1.2)
  camera.shake(.5, .3)
  if I.bathed == 1 then ui.toast("COLD BATH", "Stand still on ice and it stops being ice", {seconds = 4}) end
end
local function out(key, b) I.baths[key] = nil if b.p:IsValid() then b.p.CharacterMovement:SetMovementMode(1, 0) end end
local function bathing(dt)
  for key, b in pairs(I.baths) do
    if not b.p:IsValid() or b.p.IsDead then out(key, b)
    else
      b.t = b.t + dt
      local t, x, y, z = b.t, b.mx, b.my, -64
      if t < .28 then local k = ease(t / .28) x, y, z = b.x + (b.mx - b.x) * k, b.y + (b.my - b.y) * k, -64 * k
      elseif t < 1.05 then z = -64 + sin(t * 13) * 7 x = x + sin(t * 47) * 2.5                  -- up to the neck, shivering
      else local k = min(1, (t - 1.05) / .45) x, y, z = b.mx + (b.tx - b.mx) * k, b.my + (b.ty - b.my) * k, -64 * (1 - k) + 300 * k * (1 - k) if not b.up then b.up = true drops({X = b.mx, Y = b.my, Z = FLOOR + 20}, 14, 1) snd("Splash", b.p:K2_GetActorLocation(), .7, 1.4) end end
      b.p:K2_SetActorLocation({X = x, Y = y, Z = b.z + z}, false, {}, true)
      if t >= 1.5 then out(key, b) drops({X = b.tx, Y = b.ty, Z = FLOOR + 40}, 10, .8) end
    end
  end
end
local function hole_for(s) for _, h in ipairs(I.holes) do if not h.busy then h.busy = true s.hole = h return true end end return false end
local function burst(s)
  local at = {X = s.x, Y = s.y, Z = FLOOR + 20}
  s.state, s.t, s.catch = "open", 0, 0
  if s.ring then s.ring.off() s.ring = nil end
  I.broken = I.broken + 1
  show(s.crack, false) show(s.hole.toy, true) size(s.hole.toy, s.rad / 225) put(s.hole.toy, s.x, s.y, FLOOR, s.turn)
  snd("Crack", at, 1.2, .7) snd("Splash", at)
  fx.burst(at, {shape = {"drop", "puff"}, colors = ICE, count = 34, clump = 3, size = {30, 70}, speed = {300, 760}, up = 2.2, gravity = 1500, life = {.6, 1.1}, radius = 120})
  K.lumps(at, 8, {.2, .45})
  local _, d = danger.nearest(at)
  if d and d < 1500 then camera.shake(.6, .35) end
end
function I.smash(x, y, rad) -- at once and without asking: the avalanche arrives
  x, y = settle(x, y, rad)
  if not x then return end
  for _, s in ipairs(I.spots) do if s.state ~= "free" and s.state ~= "open" and (s.x - x) ^ 2 + (s.y - y) ^ 2 < (s.rad + rad) ^ 2 then clear(s) end end
  if open_near(x, y, rad * .6) then return end
  local s = crack(x, y, 1)
  if not s then return end
  s.x, s.y, s.rad = x, y, rad
  if hole_for(s) then burst(s) return s end
  clear(s)
end
function I.stress(x, y, much) -- something heavy lands on it
  if not F.on_ice(x, y) then return end
  local s = find(x, y) or crack(x, y, .01)
  if s and s.state == "strain" then s.s = min(1, s.s + much) snd("Crack", {X = x, Y = y}, .7, 1.2) end
  return s
end

---------------------------------------------------------------- who weighs on it
local function weigh()
  for _, l in ipairs(K.people()) do
    local p = l.p
    if not I.baths[p:GetAddress()] and l.Z < FLOOR + 160 and F.on_ice(l.X, l.Y) then
      local v = p:GetVelocity()
      local fast = sqrt(v.X ^ 2 + v.Y ^ 2)
      local w = fast < 130 and 1 or fast < 280 and .5 or .12
      local s = find(l.X, l.Y)
      if s then s.load = s.load + w
      elseif fast < 280 then s = crack(l.X, l.Y) if s then s.load = w end end
      if fast >= 280 then                                      -- the ice cracks behind you
        local m = I.mark
        if not m or (m.X - l.X) ^ 2 + (m.Y - l.Y) ^ 2 > 330 ^ 2 then
          if m and m.on and not find(m.X, m.Y) then crack(m.X, m.Y, .34) snd("Crack", m, .35, 1.3 + rnd() * .5) end
          I.mark = {X = l.X, Y = l.Y, on = true}
        end
      end
    elseif I.mark and not F.on_ice(l.X, l.Y) then I.mark = nil end
  end
  local made = false
  for _, e in pairs(Z) do
    if e.on and not e.dead and not e.falls then
      local s = find(e.x, e.y)
      if s then s.load = s.load + .3
      elseif not made and K.crowd(e.x, e.y, 210) >= 4 then made = true s = crack(e.x, e.y) if s then s.load = .3 end end
    end
  end
end
local CREAK = {.22, .5, .78}
local function strain(s, dt)
  if s.load > 0 then s.s = s.s + s.load * s.thin * dt / CARRY else s.s = s.s - HEAL * dt end
  s.load = 0
  if s.s <= 0 then clear(s) return end
  show(s.crack, s.s > .16)
  local k = .30 + .62 * min(1, s.s)
  if s.k ~= k then s.k = k size(s.crack, k, k, 1) end
  local step = CREAK[s.heard + 1]
  if step and s.s > step then
    s.heard = s.heard + 1
    snd("Crack", {X = s.x, Y = s.y}, .35 + s.heard * .2, 1.7 - s.heard * .28)
    fx.burst({X = s.x, Y = s.y, Z = FLOOR + 8}, {shape = {"shard", "spark"}, colors = ICE, count = 5 + s.heard * 3, size = {10, 24}, speed = {120, 320}, up = 1.2, gravity = 900, life = {.3, .6}, radius = 90 * k})
    if not I.told then I.told = true ui.toast("THIN ICE", "Keep moving. Let them do the standing.", {seconds = 5}) end
  end
  if s.s >= 1 then
    if not hole_for(s) then s.s = .97 return end
    s.state, s.t = "last", 0
    snd("Crack", {X = s.x, Y = s.y}, 1, .85)
    for _, e in pairs(Z) do if (e.x - s.x) ^ 2 + (e.y - s.y) ^ 2 < s.rad ^ 2 and not e.dead then chill(e, .08) e.warm = bus.now + LAST + .1 end end      -- they stop and look down
    s.ring = danger.warn({at = {X = s.x, Y = s.y, Z = FLOOR + 50}, radius = s.rad}, LAST, {owner = ID, color = {.35, .75, 1}})
  end
end
local since = 0
function I.step(dt)
  since = since + dt
  if since >= .2 then
    weigh()
    for _, s in ipairs(I.spots) do if s.state == "strain" then strain(s, since) end end
    since = 0
  end
  for _, s in ipairs(I.spots) do
    if s.state == "last" then
      s.t = s.t + dt
      local k = .92 + .26 * ease(s.t / LAST)
      size(s.crack, k, k, 1) put(s.crack, s.x + sin(s.t * 60) * 2, s.y, FLOOR, s.turn)
      if s.t >= LAST then burst(s) end
    elseif s.state == "open" then
      s.t = s.t + dt
      local k = s.rad / 225
      put(s.hole.toy, s.x, s.y, FLOOR + sin(bus.now * 2 + s.turn) * 1, s.turn)
      if s.t > OPEN then local q = max(.02, k * (1 - ease((s.t - OPEN) / CLOSE))) size(s.hole.toy, q, q, 1) end
      if s.t < OPEN + .4 then
        local r = s.rad * .86
        for _, e in pairs(Z) do
          if not e.falls and not e.dead and (e.x - s.x) ^ 2 + (e.y - s.y) ^ 2 < (r + 130) ^ 2 and e.z:IsValid() and e.z.ZombieState == 2 then
            local q = e.z:K2_GetActorLocation()
            if (q.X - s.x) ^ 2 + (q.Y - s.y) ^ 2 < r * r and q.Z < FLOOR + 170 then if e.cold then chill(e, 1) end sink(e, s) end
          end
        end
        for _, l in ipairs(K.people()) do
          if l.Z < FLOOR + 110 and (l.X - s.x) ^ 2 + (l.Y - s.y) ^ 2 < (s.rad * .84) ^ 2 then bathe(l.p, s) end
        end
      elseif s.t > OPEN + CLOSE then
        if s.catch >= 4 then ui.toast("ICE FISHING", "You caught " .. s.catch .. " of them", {seconds = 3}) end
        clear(s)
      end
    end
  end
  for _, s in ipairs(I.spots) do if s.look and bus.now > s.look then s.look = nil if K.host() then wallets(s) end end end
  falling(dt) bathing(dt)
end

---------------------------------------------------------------- built with the map, cleaned up when you leave
function I.build()
  I.spots, I.holes, I.baths, I.falling, I.mark = {}, {}, {}, {}, nil
  I.thin = {}
  for i, h in ipairs(L.shape.holes) do local a = zcore.maps.at(h[1], h[2], 0) I.thin[i] = {X = a.X, Y = a.Y, r = 500 * (h[3] + h[4]) * .5} end
  for i = 1, PLACES do local s = {crack = toy("pond_crack")} I.spots[i] = s clear(s) end
  for i = 1, HOLES do local h = {toy = toy("pond_hole"), busy = false} I.holes[i] = h show(h.toy, false) end
end
function I.reset()
  for key, b in pairs(I.baths) do out(key, b) end
  for _, e in ipairs(I.falling) do if e.falls then back(e) end end
  I.falling, I.mark, I.told, I.broken, I.caught, I.bathed = {}, nil, false, 0, 0, 0
  if R.ready and R.map.ground:IsValid() then for _, s in ipairs(I.spots) do clear(s) end end
end
