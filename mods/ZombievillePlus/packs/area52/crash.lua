-- The crash is not over. One machine in five parts:
--   the scar      whoever stands in it weighs next to nothing: you leap over half the map. Every 25 seconds a pulse of light runs down it to the saucer,
--                 and every zombie it passes floats along behind it, upside down and harmless, until it drops
--   the orbit     a cow, a jeep, a sign, a toilet, two barrels and Private Snooze circle the saucer at head height. They knock over whoever they meet
--   the saucer    every pulse feeds it. At the fifth it hums, everything spins up, the red circle fills, and a shock wave empties the crater
--   the crystals  take three shots, then they burst: what stands next to them goes up into the air. They grow again
--   the circle    in the field shrinks zombies for a while. Too small to shoot well, small enough to step on
-- F.call("pulse"), F.call("wake"), F.call("crop") start one now.
local zcore, pack = ...
local F = zcore.area52
local K = F.kit
local bus, fx, maps, assets, danger, ui, gear, camera, hooks = zcore.bus, zcore.fx, zcore.maps, zcore.assets, zcore.danger, zcore.ui, zcore.gear, zcore.camera, zcore.hooks
local toy, sheet, lamp, disc, there, spot, tell, did, sound, host, strong, foil, ease, away = K.toy, K.sheet, K.lamp, K.disc, K.there, K.spot, K.tell, K.did, K.sound, K.host, K.strong, K.foil, K.ease, K.away
local GREEN, CYAN, VIOLET, FLOOR, PLAN = K.GREEN, K.CYAN, K.VIOLET, K.FLOOR, K.PLAN
local deg, sin, cos, atan, sqrt, max, min, abs, floor, rnd, pi = math.deg, math.sin, math.cos, math.atan, math.sqrt, math.max, math.min, math.abs, math.floor, math.random, math.pi
local UEHelpers = require("UEHelpers")
local S                                                     -- the same table as in features.lua: everything of the map that stands now
local C                                                     -- the middle of the saucer

-- whoever is held in the air: turns slowly, drifts, comes down by itself
local function float(e, secs, high, vx, vy)
  local turn, wob = (rnd() < .5 and -1 or 1) * (30 + rnd() * 70), rnd() * 6
  return gear.hold(e, secs, function(_, h, d)
    h.vx, h.vy = vx or h.vx * (1 - 2 * d), vy or h.vy * (1 - 2 * d)
    h.lift = h.lift + (high + 18 * sin(bus.now * 2 + wob) - h.lift) * min(1, 2.6 * d)
    h.roll, h.pitch = h.roll + turn * d, 16 * sin(bus.now * 1.6 + wob)
  end)
end
local function can_float(e) return not strong(e) and not foil(e) and not e.hold and not (e.rec and e.rec.data.asleep) end

---------------------------------------------------------------- the scar
local SPEED, UP = 1500, 4.6
local line                                                  -- its middle line in the world: {x, y, length so far, direction x, y}
local function build_scar()
  local p, n = {}, #PLAN.scar.line
  for i, q in ipairs(PLAN.scar.line) do local w = there(q[1], q[2]) p[i] = {x = w.X, y = w.Y, s = 0} end
  for i = 1, n - 1 do
    local a, b = p[i], p[i + 1] local dx, dy = b.x - a.x, b.y - a.y local d = sqrt(dx * dx + dy * dy)
    a.dx, a.dy, a.len, b.s = dx / d, dy / d, d, a.s + d
  end
  line = p
  S.scar = {long = p[n].s, wait = 12, charge = 0, men = {}, head = sheet(disc(), "comet", {.10, .95, .12}, 1, 1.3), tail = sheet(disc(), "comet", {.50, .10, 1}, .95, 1.3), shade = sheet(disc(), "pool", {0, 0, 0}, .75, 1), lamp = lamp(GREEN, 1000, 42000), t = 0}
end
local function on_scar(x, y)                                 -- -> how far down the scar, inside or not, its direction there
  local best, at, seg = 1e18, 0, line[1]
  for i = 1, #line - 1 do
    local a = line[i]
    local k = max(0, min(a.len, (x - a.x) * a.dx + (y - a.y) * a.dy))
    local d = (x - a.x - a.dx * k) ^ 2 + (y - a.y - a.dy * k) ^ 2
    if d < best then best, at, seg = d, a.s + k, a end
  end
  local half = (PLAN.scar.w1 + (PLAN.scar.w2 - PLAN.scar.w1) * at / S.scar.long) * 250
  return at, best < half * half, seg
end
F.on_scar = function(x, y) return on_scar(x, y) end
local function scar_point(s)
  for i = #line - 1, 1, -1 do local a = line[i] if s >= a.s then local k = min(s - a.s, a.len) return a.x + a.dx * k, a.y + a.dy * k, a end end
  return line[1].x, line[1].y, line[1]
end
local function step_down(m) if m.p:IsValid() then m.p.CharacterMovement.GravityScale = m.g end end
local function weigh(now)                                    -- the players: long leaps for as long as they run in it
  local R = S.scar
  for _, p in ipairs(danger.players()) do
    local l, a = p:K2_GetActorLocation(), p:GetAddress()
    local _, inside = on_scar(l.X, l.Y)
    local m, mv = R.men[a], p.CharacterMovement
    if inside then
      if not m then m = {p = p, g = mv.GravityScale} R.men[a] = m mv.GravityScale = m.g * .3 tell("scar", "LOW GRAVITY", "It leaks out of here. Run and see.", {color = VIOLET}) end
      m.out = nil
      local v = p:GetVelocity()                              -- blown up by something: come down like anybody, or it is over the wall for good
      if v.Z > 540 or v.X * v.X + v.Y * v.Y > 850 * 850 then m.heavy = true mv.GravityScale = m.g
      elseif m.heavy and mv.MovementMode == 1 then m.heavy = nil mv.GravityScale = m.g * .3 end
      if mv.MovementMode == 1 and now > (m.hop or 0) then
        local w = mv:GetCurrentAcceleration() local push = sqrt(w.X * w.X + w.Y * w.Y)
        if push > 50 then
          m.hop = now + .3
          local v = max(380, mv.MaxWalkSpeed * 1.15)
          p:LaunchCharacter({X = w.X / push * v, Y = w.Y / push * v, Z = 335}, true, true)
          fx.burst({X = l.X, Y = l.Y, Z = FLOOR + 10}, {shape = "shard", color = VIOLET, glow = 2, count = 6, clump = 2, size = {12, 24}, speed = {60, 160}, up = 1.5, gravity = -40, life = .8}) did("leap")
        end
      end
    elseif m then
      m.out = m.out or now
      if mv.MovementMode == 1 or now - m.out > 2.4 then step_down(m) R.men[a] = nil end       -- the leap ends where it ends, not at the edge of the scar
    end
  end
end
function F.start_pulse()
  local R = S.scar
  if R.s then return false end
  R.s, R.up, R.puff = 0, {}, 0
  R.head.show(true) R.tail.show(true)
  sound("ArcRifle/ArcRiflePowerUp_Meta", nil, .55, .7)
  return true
end
local function step_scar(dt, now)
  local R = S.scar
  local me = next(R.men) and UEHelpers.GetPlayer()            -- a shadow says how high you are
  local l = me and me:IsValid() and me:K2_GetActorLocation()
  if l and l.Z > 115 then R.shade.show(true) local s = max(34, 62 - l.Z * .05) R.shade.put(l.X, l.Y, FLOOR + 27, s, s, 1) else R.shade.show(false) end
  R.look = (R.look or 0) - dt
  if R.look <= 0 then
    R.look = .05
    if host() then weigh(now) end
    if now > (R.crumb or 0) then                                                      -- little stones that have forgotten to stay down
      R.crumb = now + .22
      local p = danger.players()[1]
      if p then
        local l = p:K2_GetActorLocation() local s = on_scar(l.X, l.Y) + (rnd() - .5) * 1700
        if s > 0 and s < R.long then
          local x, y, a = scar_point(s) local o = (rnd() - .5) * 420
          if (x - l.X) ^ 2 + (y - l.Y) ^ 2 < 1700 ^ 2 then fx.burst({X = x - a.dy * o, Y = y + a.dx * o, Z = FLOOR + 8}, {shape = "shard", colors = {VIOLET, {.30, .22, .28}, {.20, .15, .16}}, glow = 1.2, count = 2, size = {14, 30}, speed = {10, 40}, up = 3, gravity = -110, life = {1.3, 2}, rank = .5}) end
        end
      end
    end
  end
  if not R.s then return end
  local s0 = R.s
  R.s = s0 + SPEED * dt
  local x, y, a = scar_point(min(R.s, R.long)) local tx, ty, b = scar_point(max(0, R.s - 420))
  local k = 1 + .12 * sin(now * 31)
  R.head.put(x, y, FLOOR + 30, 560, 235 * k, 1, deg(atan(a.dy, a.dx))) R.tail.put(tx, ty, FLOOR + 26, 860, 330, 1, deg(atan(b.dy, b.dx)))
  R.lamp.put(x, y, 230) R.lamp.power(k)
  for _, c in ipairs(S.crystals) do if not c.gone and c.s and abs(c.s - R.s) < 260 and not c.lit then c.lit = now end end
  if now > R.puff then R.puff = now + .06 fx.burst({X = x + rnd(-90, 90), Y = y + rnd(-90, 90), Z = 40}, {shape = "bolt", colors = {GREEN, VIOLET}, glow = 6, count = 3, clump = 2, size = {30, 60}, speed = {120, 300}, gravity = 0, drag = 3, life = {.2, .4}, rank = .7}) end
  if host() then
    for _, e in ipairs(gear.crowd()) do
      if not R.up[e.a] and can_float(e) then
        local s, inside, d = on_scar(e.x, e.y)
        if inside and s <= R.s and s > s0 - 260 then
          R.up[e.a] = true
          local secs = UP + rnd() * .5
          if float(e, secs, 130 + rnd() * 110, d.dx * 150, d.dy * 150) then
            did("scar_lift")
            bus.after(secs + .5, function() if S and gear.alive(e) then fx.burst({X = e.x, Y = e.y, Z = 20}, {preset = "dust", count = 4, clump = 2}) gear.hurt(e, gear.unit() * .55) end end)
          end
        end
      end
    end
    for _, p in ipairs(danger.players()) do                                            -- it takes you up too
      local l, id = p:K2_GetActorLocation(), p:GetAddress()
      if R.men[id] and not R.up[id] then
        local s, inside, d = on_scar(l.X, l.Y)
        if inside and s <= R.s and s > s0 - 260 then R.up[id] = true R.men[id].hop = now + .5 p:LaunchCharacter({X = d.dx * 420, Y = d.dy * 420, Z = 520}, true, true) camera.shake(.5, .3) did("pulse_ride") end
      end
    end
  end
  if R.s >= R.long + 200 then
    R.s = nil R.head.show(false) R.tail.show(false) R.lamp.power(0)
    R.charge = R.charge + 1
    fx.flash({X = C.X, Y = C.Y, Z = 420}, {color = GREEN, size = 900}) camera.shake(.4, .3) did("pulse")
    if R.charge >= 5 then F.start_wake() end
  end
end

---------------------------------------------------------------- what circles the saucer
local ROUND, HEAD = PLAN.orbit, 128                          -- how far from the middle, how high
local JUNK = {{"cow", 1.0, 105}, {"junk_barrel", 1.15, 66}, {"junk_jeep", 1.0, 135}, {"junk_toilet", 1.2, 80}, {"junk_barrel", 1.15, 66}, {"junk_cot", 1.05, 110}, {"junk_sign", 1.1, 100}}
local GAPS = {0, .84, 1.62, 2.66, 3.50, 4.22, 5.30}            -- uneven: it is junk, not a merry-go-round
local SCENE = StaticFindObject("/Script/Engine.SceneComponent")
local IDENT = {Rotation = {X = 0, Y = 0, Z = 0, W = 1}, Translation = {X = 0, Y = 0, Z = 0}, Scale3D = {X = 1, Y = 1, Z = 1}}
local spin, seat, tilt, big = {Pitch = 0, Yaw = 0, Roll = 0}, {X = 0, Y = 0, Z = 0}, {Pitch = 0, Yaw = 0, Roll = 0}, {X = 1, Y = 1, Z = 1}
local function build_orbit()                                 -- everything hangs on one axle in the middle: turning it turns them all
  local O = {turn = rnd() * 6, w = .21, hits = {}, list = {}, boost = 1, high = 0, axle = S.map.ground:AddComponentByClass(SCENE, true, IDENT, false)}
  O.axle:SetMobility(2)
  O.axle:K2_SetWorldLocation({X = C.X, Y = C.Y, Z = FLOOR}, false, {}, true)
  for i, j in ipairs(JUNK) do
    local g = {t = toy(j[1], j[2]), r = j[3], a = GAPS[i], ca = cos(GAPS[i]), sa = sin(GAPS[i]), out = 0, v = 0, yaw = rnd() * 360, spin = (i % 2 == 0 and -1 or 1) * (16 + rnd() * 16), kick = 0, w = i * 1.7, shade = sheet(disc(), "pool", {0, 0, 0}, .5, 1), name = j[1], due = 0}
    for _, c in ipairs{g.t.c, g.shade.c} do c:K2_AttachToComponent(O.axle, FName("None"), 0, 0, 1, false) end
    seat.X, seat.Y, seat.Z = g.ca * ROUND, g.sa * ROUND, 5 tilt.Pitch, tilt.Yaw, tilt.Roll = 0, 0, 0
    g.shade.c:K2_SetRelativeLocationAndRotation(seat, tilt, false, {}, true) big.X, big.Y = g.r * 1.15, g.r * 1.15 g.shade.c:SetWorldScale3D(big)
    g.t.show(true) g.shade.show(true)
    O.list[i] = g
  end
  S.orbit = O
end
local function bonk(g, x, y, z) fx.burst({X = x, Y = y, Z = z}, {preset = "stars", count = 6, clump = 2}) sound("BaseballBat/BaseballBat_Hit_Meta", {X = x, Y = y, Z = z}, .9, .8 + rnd() * .3) g.kick = (g.kick > 0 and 1 or -1) * 320 end
local function step_orbit(dt, now)
  local O, W = S.orbit, S.wake
  O.turn = (O.turn + O.w * O.boost * dt) % (2 * pi)
  local T = S.truck and S.truck.go and S.truck.mode ~= "road" and S.truck.toy
  local near = F.seen(C.X, C.Y) or S.all_seen or O.boost > 2
  if not near and S.frame % 4 ~= 0 then return end            -- nobody near enough to see it: a quarter of the work
  spin.Yaw = deg(O.turn) O.axle:K2_SetWorldRotation(spin, false, {}, true)
  local fast = O.w * O.boost * ROUND
  for i, g in ipairs(O.list) do
    local a = O.turn + g.a
    g.due = g.due + dt
    local wild = g.out ~= 0 or g.v ~= 0
    if wild or T or O.boost > 2 or (S.frame + i) % 3 == 0 then  -- bobbing and tumbling: slow, so every third frame is enough
      local dt = g.due g.due = 0
      if wild then                                             -- thrown out by the wave, pulled back again
        g.v = g.v - (g.out * 5.5 + g.v * 1.7) * dt g.out = g.out + g.v * dt
        if abs(g.out) < 1 and abs(g.v) < 4 then g.out, g.v = 0, 0 end
      end
      g.kick = g.kick * (1 - min(1, 1.1 * dt))
      g.yaw = (g.yaw + (g.spin * O.boost + g.kick) * dt) % 360
      local r, z = ROUND + g.out + 26 * sin(now * .5 + g.w), HEAD + O.high + 15 * sin(now * 1.3 + g.w)
      if T and T.x then z = z + 330 * ease(1.25 - sqrt((C.X + cos(a) * r - T.x) ^ 2 + (C.Y + sin(a) * r - T.y) ^ 2) / 620) end   -- over the truck, not through it
      g.far, g.z, g.hot = r, FLOOR + z, z < HEAD + 130
      seat.X, seat.Y, seat.Z = g.ca * r, g.sa * r, z tilt.Pitch, tilt.Yaw, tilt.Roll = 13 * sin(now * .8 + g.w), g.yaw, 17 * sin(now * .63 + g.w * 2)
      g.t.c:K2_SetRelativeLocationAndRotation(seat, tilt, false, {}, true)
      if wild or g.wild then seat.Z, tilt.Pitch, tilt.Yaw, tilt.Roll = 5, 0, 0, 0 g.shade.c:K2_SetRelativeLocationAndRotation(seat, tilt, false, {}, true) end
      g.wild = wild
    end
    g.x, g.y = C.X + cos(a) * (g.far or ROUND), C.Y + sin(a) * (g.far or ROUND)
  end
  if not host() then return end
  local reach = ROUND + 330
  for _, e in ipairs(gear.crowd()) do
    local dx, dy = e.x - C.X, e.y - C.Y local d2 = dx * dx + dy * dy
    if d2 < reach * reach and d2 > (ROUND - 330) ^ 2 and now > (O.hits[e.a] or 0) and not (e.hold and e.hold.lift > 160) then
      for _, g in ipairs(O.list) do
        if g.hot and (e.x - g.x) ^ 2 + (e.y - g.y) ^ 2 < (g.r + 34) ^ 2 then
          O.hits[e.a] = now + 1.6
          bonk(g, e.x, e.y, g.z)
          local d = sqrt(d2) local a = O.turn + g.a
          local vx, vy = -sin(a) * .8 + dx / d * .7, cos(a) * .8 + dy / d * .7
          if gear.hurt(e, gear.unit() * (strong(e) and .3 or .6), {push = {X = vx * 700, Y = vy * 700, Z = 450}}) then did("orbit_kill") else gear.push(e, {X = vx, Y = vy}, 480 + fast * .6, {dir = true, up = 430, spin = rnd() < .5 and -420 or 420}) end
          did("bonk")
          break
        end
      end
    end
  end
  if S.frame % 2 ~= 0 then return end
  for _, p in ipairs(danger.players()) do
    local l, id = p:K2_GetActorLocation(), p:GetAddress()
    local dx, dy = l.X - C.X, l.Y - C.Y local d = max(1, sqrt(dx * dx + dy * dy))
    if d < reach and l.Z < 260 and now > (O.hits[id] or 0) then
      for _, g in ipairs(O.list) do
        if g.hot and (l.X - g.x) ^ 2 + (l.Y - g.y) ^ 2 < (g.r + 30) ^ 2 then
          O.hits[id] = now + 1.8
          bonk(g, l.X, l.Y, g.z) danger.hurt(p, 9, {}) camera.shake(1.2, .25)
          local a = O.turn + g.a
          p:LaunchCharacter({X = (-sin(a) * .5 + dx / d) * 520, Y = (cos(a) * .5 + dy / d) * 520, Z = 330}, true, true)
          tell("orbit", g.name == "cow" and "HIT BY A COW" or "MIND YOUR HEAD", "The saucer collects things. Zombies fall for it too.") did("bonk_player")
          break
        end
      end
    end
  end
end

---------------------------------------------------------------- it wakes up
local HUM, WAVE, RED_R, WIDE = 4.6, .95, 1650, 2700
function F.start_wake()
  local W = S.wake
  if W.mode then return false end
  W.mode, W.t, W.hit, W.kills, S.scar.charge = "hum", 0, {}, 0, 0
  W.hum = gear.loop("Minigun/MinigunSpinLoop_Meta", nil, .55, .35)
  sound("Helicopter/HelicopterTakeoff_Meta", nil, .7, .5)
  W.edge.show(true) W.clock.show(true)
  ui.toast("IT IS WAKING UP", "Leave the crater. Let them stay.", {color = CYAN})
  S.quiet = bus.now + HUM + 3
  return true
end
local function step_wake(dt, now)
  local W, O = S.wake, S.orbit
  local charge = S.scar.charge
  if not W.mode then
    O.boost = O.boost + (1 + .22 * charge - O.boost) * min(1, 1.5 * dt) O.high = O.high * (1 - min(1, 1.2 * dt)) S.power = .8 + .35 * charge
    return
  end
  W.t = W.t + dt
  if W.mode == "hum" then
    local k = min(1, W.t / HUM)
    O.boost, O.high, S.power = 1 + 7 * k * k, 70 * k, 1.5 + 4 * k
    if W.hum and W.hum.c and W.hum.c:IsValid() then W.hum.c:SetPitchMultiplier(.35 + 1.1 * k * k) W.hum.c:SetVolumeMultiplier(.5 + .6 * k) end
    local red = RED_R / .955                       -- the line is what counts: outside of it you are fine. The second one closes in on it
    W.edge.put(C.X, C.Y, FLOOR + 34, red, red, 1, (now * 9) % 360) W.edge.color(danger.RED, .62 + .3 * sin(now * (6 + 10 * k)), 1.5)
    local r = (700 + (RED_R - 700) * k) / .955 W.clock.put(C.X, C.Y, FLOOR + 32, r, r, 1, (now * -14) % 360) W.clock.color(danger.RED, .55, 1.2)
    W.lamp.put(C.X, C.Y, 520) W.lamp.power(k * (.5 + .5 * abs(sin(now * (6 + 14 * k)))))
    if now > (W.shook or 0) then W.shook = now + .3 camera.shake(.2 + .7 * k, .32)
      local a = rnd() * 2 * pi fx.burst({X = C.X + cos(a) * 900, Y = C.Y + sin(a) * 900, Z = 30}, {preset = "dust", count = 6, clump = 3, size = 90}) end
    if k >= 1 then
      W.mode, W.t = "wave", 0 W.edge.show(false) W.clock.show(false)
      if W.hum then W.hum.stop() W.hum = nil end
      W.ring.show(true) W.ring2.show(true)
      sound("RocketLauncher/RPG_Explosion_Meta", nil, 1, .55) sound("Weather/Thunder_Meta", nil, .8, .8) camera.shake(3, .8)
      fx.flash({X = C.X, Y = C.Y, Z = 380}, {color = CYAN, power = 2, reach = 2600, seconds = .3})
      for i, g in ipairs(O.list) do g.v = 1500 + rnd() * 500 g.kick = 500 end
    end
    return
  end
  local k = min(1, W.t / WAVE)
  local r, r2 = 650 + (WIDE - 650) * (1 - (1 - k) ^ 2), 650 + (WIDE - 650) * max(0, k - .12)
  local glow = 1 - k * k
  W.ring.put(C.X, C.Y, FLOOR + 60, r / .955, r / .955, 1, (now * 60) % 360) W.ring.color(CYAN, max(.02, glow), 1.6) W.ring2.put(C.X, C.Y, FLOOR + 40, r2, r2, 1, (now * -50) % 360) W.ring2.color(VIOLET, max(.02, glow * .85), 1.6)
  W.lamp.power(glow * 1.6) S.power = 1 + 6 * glow O.boost = 1 + 7 * glow O.high = 70 * glow
  if now > (W.puff or 0) then W.puff = now + .05 for i = 1, 3 do local a = rnd() * 2 * pi fx.burst({X = C.X + cos(a) * r, Y = C.Y + sin(a) * r, Z = 30}, {preset = "dust", count = 6, clump = 3, size = 120, speed = 420, dir = {X = cos(a), Y = sin(a), Z = .2}, spread = .4, rank = .8}) end end
  if host() then
    for _, e in ipairs(gear.crowd()) do
      local dx, dy = e.x - C.X, e.y - C.Y local d = sqrt(dx * dx + dy * dy)
      if d < r and not W.hit[e.a] then
        W.hit[e.a] = true
        local weak = d > RED_R
        if not weak and gear.hurt(e, gear.unit() * 1.6, {style = "explode", push = {X = dx / d * 1300, Y = dy / d * 1300, Z = 700}}) then W.kills = W.kills + 1 did("wave_kill")
        else gear.push(e, {X = dx, Y = dy}, weak and 520 or 1000, {dir = true, up = weak and 260 or 620, spin = rnd() < .5 and -500 or 500}) end
        did("wave_hit")
      end
    end
    for _, p in ipairs(danger.players()) do
      local l, id = p:K2_GetActorLocation(), p:GetAddress() local d = away(l, C)
      if d < r and not W.hit[id] then
        W.hit[id] = true
        if d < RED_R then danger.hurt(p, 30, {push = 1150, lift = 560, from = C}) did("wave_player") else p:LaunchCharacter({X = (l.X - C.X) / d * 380, Y = (l.Y - C.Y) / d * 380, Z = 180}, true, true) end
      end
    end
  end
  if k >= 1 then
    W.mode = nil W.ring.show(false) W.ring2.show(false) W.lamp.power(0) did("wake")
    if W.kills >= 4 then ui.toast("CRATER CLEARED", W.kills .. " zombies, zero bullets.", {color = CYAN}) end
  end
end

---------------------------------------------------------------- the crystals
local function shine(c, k) for i = 2, #c.t.parts do c.t.glow(i, k) end end      -- the first part is the painted stone, the others glow
local TOUGH, AGAIN = 3, 38
local ACTOR = StaticFindObject("/Script/Engine.StaticMeshActor")
local function build_crystals()
  S.crystals = {}
  for i, c in ipairs(PLAN.crystals) do
    local q = there(c[2], c[3])
    local a = UEHelpers.GetWorld():SpawnActor(ACTOR, q, {Pitch = 0, Yaw = 0, Roll = 0})
    a.StaticMeshComponent:SetMobility(2)                     -- an actor of its own: then one switch turns its walls off
    S.map.actors[#S.map.actors+1] = a
    local t = toy(c[1], c[5] or 1, a, q, c[4])
    local at = on_scar(q.X, q.Y)
    S.crystals[i] = {t = t, actor = a, x = q.X, y = q.Y, s = at, left = TOUGH, k = 1, r = 78 * (c[5] or 1)}
  end
end
local function shatter(c)
  c.gone, c.swell = 0, nil
  local at = {X = c.x, Y = c.y, Z = 90}
  c.t.show(false) c.actor:SetActorEnableCollision(false)
  fx.burst(at, {shape = "shard", colors = {VIOLET, {.45, .20, .85}, {.85, .70, 1}}, glow = 2.2, count = 34, clump = 3, size = {22, 60}, speed = {260, 620}, up = 1.3, gravity = 800, life = {.6, 1.1}}) fx.burst({X = c.x, Y = c.y, Z = 20}, {preset = "shock", ground = true, color = VIOLET})
  fx.flash({X = c.x, Y = c.y, Z = 200}, {color = VIOLET, size = 700}) sound("Cryogun/Shatter_Meta", at, 1, .8) camera.shake(1, .25) did("crystal")
  tell("crystal", "CRYSTALS BURST", "Three shots. Whoever stands next to one goes up.", {color = VIOLET})
  if not host() then return end
  for _, e in ipairs(gear.near(at, 340)) do
    if gear.hurt(e, gear.unit() * (strong(e) and .8 or 1.1), {style = "explode", push = {X = (e.x - at.X) * 2, Y = (e.y - at.Y) * 2, Z = 900}}) then did("crystal_kill")
    elseif can_float(e) then float(e, 2.6 + rnd() * .5, 190 + rnd() * 80) did("crystal_lift") end
  end
  for _, p in ipairs(danger.players()) do if away(p:K2_GetActorLocation(), at) < 230 then danger.hurt(p, 12, {push = 420, lift = 640, from = at}) did("crystal_player") end end
end
local function crack(c)
  if c.gone or c.swell then return end
  c.left, c.jolt = c.left - 1, bus.now
  fx.burst({X = c.x, Y = c.y, Z = 100}, {shape = "shard", color = VIOLET, glow = 2, count = 6, clump = 2, size = {14, 30}, speed = {160, 360}, gravity = 800, life = .5})
  sound("Cryogun/CryogunHit_Meta", {X = c.x, Y = c.y, Z = 60}, .7, 1.3 - .15 * c.left) shine(c, 3 + 2 * (TOUGH - c.left))
  if c.left <= 0 then c.swell = 0 end                        -- half a second to step back
end
local function step_crystals(dt, now)
  for _, c in ipairs(S.crystals) do
    if c.gone then
      c.gone = c.gone + dt
      if c.gone > AGAIN then
        if not c.back then c.back = 0 c.t.show(true) shine(c, 4) end
        c.back = min(1, c.back + dt / 5)
        if c.back < 1 then c.t.size(max(.05, ease(c.back)))
        else
          local _, d = danger.nearest({X = c.x, Y = c.y, Z = 60})
          if not d or d > 190 then c.t.size(1) shine(c, 1.6) c.gone, c.back, c.left = nil, nil, TOUGH c.actor:SetActorEnableCollision(true) end
        end
      end
    elseif c.swell then
      c.swell = c.swell + dt
      c.t.size(1 + .28 * ease(c.swell / .5) + .04 * sin(now * 60)) shine(c, 4 + 18 * c.swell)
      if c.swell >= .5 then c.t.size(1) shatter(c) end
    elseif c.jolt then
      local t = (now - c.jolt) / .25
      c.t.size(t < 1 and 1 + .09 * (1 - t) * sin(t * 25) or 1) if t >= 1 then c.jolt = nil end
    elseif c.lit then
      local t = (now - c.lit) / .9
      shine(c, 1.6 + 5 * max(0, 1 - t)) if t >= 1 then c.lit = nil end
    end
  end
end
local function shot(p, yaw, reach)                           -- bullets call no event, but guns do: what stands in the line of fire?
  if not (S and S.crystals and maps.on_map and maps.live == S.map) then return end
  local l, a = p:K2_GetActorLocation(), math.rad(yaw)
  local cx, cy, best, bd = cos(a), sin(a), nil, 1e9
  for _, c in ipairs(S.crystals) do if not c.gone then
    local dx, dy = c.x - l.X, c.y - l.Y
    local f, s = dx * cx + dy * cy, abs(dy * cx - dx * cy)
    if f > -20 and f < reach and s < c.r and f < bd then best, bd = c, f end
  end end
  if best then crack(best) end
end
F.shoot = shot
hooks.on("/Script/Exodus.PlayerCharacter:Multicast_FireWeapon", nil, function(self, _, r) shot(self:get(), r:get().Yaw, 1400) end)
hooks.on("/Script/Exodus.PlayerCharacter:Multicast_BeginMelee", nil, function(self) local p = self:get() shot(p, p.desiredFacing.Yaw, 200) end)

---------------------------------------------------------------- the circle in the field: small, smaller, squish
local TINY, SMALL, R0 = .42, 13, 500
local small = {}
local function build_crop() local q = spot("crop") S.crop = {at = {X = q.X, Y = q.Y, Z = 60}, t = 0, mode = "rest", zone = sheet(disc(), "zone", VIOLET, .7, 1.6), lamp = lamp(VIOLET, 1100, 16000)} end
function F.start_crop()
  local c = S.crop
  if c.mode ~= "rest" then return false end
  c.mode, c.t = "warn", 0 c.zone.show(true) sound("Helicopter/HelicopterTakeoff_Meta", c.at, .5, 1.8)
  tell("crop", "THE CIRCLE HUMS", "Whatever is in there gets small. Then step on it.", {color = VIOLET})
  return true
end
local function whole(m, z) if z:IsValid() then z:SetActorScale3D(m.size) end end
local function all_big() for a, m in pairs(small) do whole(m, m.e.z) small[a] = nil end end
local function step_crop(dt, now)
  local c = S.crop
  if c.mode == "warn" then
    c.t = c.t + dt
    local k = min(1, c.t / 2.6)
    c.zone.put(c.at.X, c.at.Y, FLOOR + 12, R0 * k, R0 * k, 1, (now * 40) % 360) c.lamp.put(c.at.X, c.at.Y, 260) c.lamp.power(k * (.4 + .3 * sin(now * 20)))
    if k >= 1 then
      c.mode, c.t = "flash", 0 did("crop") camera.shake(1, .4) sound("ArcRifle/ArcRifleShot_Meta", c.at, .9, .6) fx.flash({X = c.at.X, Y = c.at.Y, Z = 300}, {color = VIOLET, reach = 1200, seconds = .3})
      if host() then for _, e in ipairs(gear.near(c.at, R0)) do
        if can_float(e) and not small[e.a] and not K.growing()[e.a] then
          local s = e.z:GetActorScale3D() small[e.a] = {e = e, t = 0, size = {X = s.X, Y = s.Y, Z = s.Z}} did("shrunk")
          fx.burst({X = e.x, Y = e.y, Z = 80}, {shape = "puff2", color = VIOLET, glow = 1.5, count = 6, clump = 2, size = 40, speed = 90, life = .5})
        end
      end end
    end
  elseif c.mode == "flash" then
    c.t = c.t + dt
    local k = min(1, c.t / .5) c.zone.put(c.at.X, c.at.Y, FLOOR + 12, R0 * (1 - k), R0 * (1 - k), 1, (now * 300) % 360) c.lamp.power(1.4 * (1 - k))
    if k >= 1 then c.mode = "rest" c.zone.show(false) c.lamp.power(0) end
  end
  for a, m in pairs(small) do
    local z = m.e.z
    if not z:IsValid() then small[a] = nil
    elseif z.ZombieState ~= 2 then m.dead = (m.dead or 0) + dt if m.dead > 3 or z.ZombieState == 0 then whole(m, z) small[a] = nil end
    else
      m.t = m.t + dt
      local k = m.t < .3 and 1 - (1 - TINY) * m.t / .3 or m.t > SMALL and min(1, TINY + (1 - TINY) * (m.t - SMALL) / .5) or TINY
      if k ~= m.k then m.k = k K.scale(z, m.size.X * k, m.size.Y * k, m.size.Z * k) end
      if k >= 1 then whole(m, z) small[a] = nil
      elseif k == TINY then
        for _, p in ipairs(danger.players()) do local l = p:K2_GetActorLocation() if (l.X - m.e.x) ^ 2 + (l.Y - m.e.y) ^ 2 < 74 ^ 2 and l.Z < 230 then
          fx.burst({X = m.e.x, Y = m.e.y, Z = 25}, {preset = "gore", count = 12, clump = 3, speed = 320}) fx.splat({X = m.e.x, Y = m.e.y, Z = FLOOR + 5}, {shape = "splat", color = {.36, .03, .03}, size = 70, life = 10})
          sound("ZombieSpit/ZombieSpit_Impact_Meta", nil, .9, 1.4) camera.shake(.3, .1) ui.pop({X = m.e.x, Y = m.e.y, Z = 40}, "SQUISH", {up = 90, color = {1, .25, .2}}) did("stomp")
          zcore.zombies.kill({z = z}, "normal", {X = 0, Y = 0, Z = 20}) break
        end end
      end
    end
  end
end

---------------------------------------------------------------- the desert goes on until the night begins
local function build_far()
  local n, half, tile = 18, 18 * 500, 1150                    -- a larger picture than under your feet, or the repeats show up there as stripes
  local up = {X = 0, Y = 0, Z = 1}
  local m = {name = "area52_far", v = {}, n = {}, uv = {}, t = {}}
  for i = 0, n do for j = 0, n do local k = #m.v + 1 m.v[k], m.n[k], m.uv[k] = {X = (i / n * 2 - 1) * half, Y = (j / n * 2 - 1) * half, Z = 0}, up, {X = i * 1000 / tile, Y = j * 1000 / tile} end end
  for i = 0, n - 1 do for j = 0, n - 1 do local a = i * (n + 1) + j for _, q in ipairs{a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1, a, a + n + 1, a + 1, a + 1, a + n + 1, a + n + 2} do m.t[#m.t+1] = q end end end
  local c = assets.build(S.map.ground, m, S.map.lawn)
  c:SetCastShadow(false)
  local mid = there((S.map.def.w + 1) / 2, (S.map.def.h + 1) / 2)
  c:K2_SetWorldLocation({X = mid.X, Y = mid.Y, Z = FLOOR - 9}, false, {}, true)
  local soot = sheet(disc(), "blast", {.035, .018, .016}, .8, 1)                         -- painted over all three rings, so that they belong together
  soot.put(C.X, C.Y, FLOOR + 14, 2500, 2500, 1) soot.show(true)
end

---------------------------------------------------------------- one clock
local function calm()
  if not S then return end
  if S.scar then for a, m in pairs(S.scar.men) do step_down(m) S.scar.men[a] = nil end end
  local W = S.wake
  if W then if W.hum then W.hum.stop() W.hum = nil end W.mode = nil for _, k in ipairs{"ring", "ring2", "edge", "clock"} do W[k].show(false) end W.lamp.power(0) end
  all_big()
end
F.on_hush[#F.on_hush+1] = calm
bus.on("map_built", function(map)
  if map.def.id ~= "area52" then return end
  S = F.state
  C = spot("wreck") C.Z = 60
  build_far() build_scar() build_crystals() build_orbit() build_crop()
  S.wake = {ring = sheet(disc(), "wave", CYAN, 1, 1), ring2 = sheet(disc(), "wave", VIOLET, 1, 1), edge = sheet(disc(), "wave", danger.RED, 1, 1), clock = sheet(disc(), "wave", danger.RED, 1, 1), lamp = lamp(CYAN, 1900, 60000)}
end)
local steps = {{"wake", step_wake}, {"orbit", step_orbit}, {"scar", step_scar}, {"crystals", step_crystals}, {"crop", step_crop}}
F.steps[#F.steps+1] = steps
bus.on("tick", function(dt)
  if not (S and S.wake and maps.on_map and maps.live == S.map) or dt <= 0 then return end
  local now = bus.now
  for i = 1, #steps do steps[i][2](dt, now) end
  if not (bus.in_mission and F.auto and host()) or zcore.bosses and zcore.bosses.current then return end
  local R = S.scar
  R.wait = R.wait - dt
  if R.wait <= 0 and not S.wake.mode then R.wait = 22 + rnd() * 6 F.start_pulse() end
end)
do local function forget() S, line, small = nil, nil, {} end bus.on("level", forget) bus.on("map_gone", function(map) if map.def.id == "area52" then forget() end end) end
