-- Two things that come down a line and do not stop: the avalanche (the ski run, out onto the lake) and the snow plow (the road).
-- Both show the whole way they will take on the ground first.
local zcore, pack, F = ...
local bus, fx, danger, ui, camera, maps, assets = zcore.bus, zcore.fx, zcore.danger, zcore.ui, zcore.camera, zcore.maps, zcore.assets
local K, L = F.kit, F.L
local R, Z, put, size, show, bright, toy, snd, kill, ease, spray, lumps = K.R, K.Z, K.put, K.size, K.show, K.bright, K.toy, K.snd, K.kill, K.ease, K.spray, K.lumps
local ID, FLOOR = L.id, L.floor
local deg, sin, atan, sqrt, max, min, abs, floor, rnd = math.deg, math.sin, math.atan, math.sqrt, math.max, math.min, math.abs, math.floor, math.random

---------------------------------------------------------------- a line on the plan with a length: at(s) -> x, y, direction x, y
local function track(line)
  local t = {n = #line, X = {}, Y = {}, S = {}}
  for i, p in ipairs(line) do
    local a = maps.at(p[1], p[2], 0)
    t.X[i], t.Y[i] = a.X, a.Y
    t.S[i] = i == 1 and 0 or t.S[i - 1] + sqrt((a.X - t.X[i - 1]) ^ 2 + (a.Y - t.Y[i - 1]) ^ 2)
  end
  t.len = t.S[t.n]
  local function point(s)
    local lo, hi = 1, t.n
    while hi - lo > 1 do local m = floor((lo + hi) / 2) if t.S[m] <= s then lo = m else hi = m end end
    local k = (s - t.S[lo]) / max(.001, t.S[hi] - t.S[lo])
    return t.X[lo] + (t.X[hi] - t.X[lo]) * k, t.Y[lo] + (t.Y[hi] - t.Y[lo]) * k
  end
  function t.at(s, soft)
    local x, y = point(s)
    local a, b = point(max(0, s - (soft or 60))) local c, d = point(min(t.len, s + (soft or 60)))
    local l = max(.001, sqrt((c - a) ^ 2 + (d - b) ^ 2))
    return x, y, (c - a) / l, (d - b) / l
  end
  function t.near(x, y) local best, at = 1e18, 0 for s = 0, t.len, 40 do local a, b = point(s) local d = (a - x) ^ 2 + (b - y) ^ 2 if d < best then best, at = d, s end end return at end
  return t
end
-- how far the band reaches to each side: in a tight bend the inner edge stays short of the middle of the bend, or it would fold over itself
local function reach(t, wide)
  local n = math.ceil(t.len / 50)
  local raw, out = {[-1] = {}, [1] = {}}, {[-1] = {}, [1] = {}}
  for i = 0, n do
    local s = t.len * i / n
    local _, _, a, b = t.at(max(0, s - 170), 90) local _, _, c, d = t.at(min(t.len, s + 170), 90)
    local bend = math.asin(max(-1, min(1, a * d - b * c))) / 340            -- > 0: it turns to side 1
    for k = -1, 1, 2 do raw[k][i] = bend * k > 0 and min(wide / 2, .9 / abs(bend)) or wide / 2 end
  end
  for k = -1, 1, 2 do for i = 0, n do local sum = 0 for j = -4, 4 do sum = sum + raw[k][max(0, min(n, i + j))] end out[k][i] = sum / 9 end end
  return function(s, k) local q = s / t.len * n local i = min(n - 1, floor(q)) return out[k][i] + (out[k][i + 1] - out[k][i]) * (q - i) end
end
-- the library's warning lane is straight; this one follows a line (same pictures, same colours)
local UP = {X = 0, Y = 0, Z = 1}
local function ribbon(name, t, from, to, wide, picture, flat, alpha, glow)
  local m, n = {name = "frost_ribbon_" .. name, v = {}, n = {}, uv = {}, t = {}}, max(1, math.ceil((to - from) / 50))
  t.reach = t.reach or reach(t, wide)
  for i = 0, n do
    local s = from + (to - from) * i / n
    local x, y, ux, uy = t.at(s, 90)
    for k = -1, 1, 2 do
      local far = t.reach(s, k)
      m.v[#m.v+1] = {X = x - uy * k * far, Y = y + ux * k * far, Z = FLOOR + (flat and 15 or 13.5)}
      m.n[#m.n+1] = UP m.uv[#m.uv+1] = {X = (k + 1) / 2, Y = flat and 0 or -(s - from) / wide}
    end
    if i > 0 then local b = #m.v - 4 for _, q in ipairs({b, b + 1, b + 2, b + 1, b + 3, b + 2, b, b + 2, b + 1, b + 1, b + 2, b + 3}) do m.t[#m.t+1] = q end end
  end
  local mat = assets.material(R.map.ground, nil, "/Game/MasterMaterials/M_BasicParticle.M_BasicParticle")
  mat:SetTextureParameterValue(FName("Shape"), assets.texture(zcore.root .. "/art/danger/" .. picture .. ".png"))
  mat:SetVectorParameterValue(FName("MainColor"), {R = danger.RED[1], G = danger.RED[2], B = danger.RED[3], A = alpha})
  mat:SetScalarParameterValue(FName("MainColorMult"), glow)
  local c = assets.build(R.map.ground, m, mat)
  c:SetCastShadow(false) K.attach(c, 3)
  local o = {parts = {c}, mat = mat, shown = true}
  show(o, false)
  return o
end

---------------------------------------------------------------- the avalanche
local A = {state = "wait"}
R.avalanche = A
local WARN, SPEED, HALF, PIECES = 5.5, 1550, 480, 16
local function slope(x) local d = x - A.foot return d > 0 and 83.7 * (d / 135) ^ 1.18 or 0 end      -- how high the gully is there
local function still() -- everything back to quiet
  A.state = "wait"
  show(A.wave, false) for _, b in ipairs(A.balls) do show(b, false) end
  show(A.rim, false) for _, f in ipairs(A.fill) do show(f, false) end
  for _, s in ipairs(R.sirens) do bright(s, .5) end
end
function F.avalanche()
  if A.state ~= "wait" then return false end
  A.state, A.t, A.beep, A.filled = "warn", 0, 0, 0
  ui.toast("AVALANCHE!", "Get off the ski run. The zombies don't know yet.", {color = ui.RED, seconds = 4})
  snd("Rumble", nil, .9, .8)
  show(A.rim, true) A.rim.mat:SetScalarParameterValue(FName("MainColorMult"), 2.2)
  return true
end
local function flags(dt) -- they go up when the mountain moves
  local want = A.state == "wait" and 0 or 1
  if A.up == want and want == 0 then return end
  A.up = A.up < want and min(want, A.up + dt * 1.1) or max(want, A.up - dt * .5)
  local k = ease(A.up)
  for i, f in ipairs(R.flags) do put(f, f.X, f.Y, FLOOR + 205 * k, f.a + sin(bus.now * 5 + i) * 13 * k, 0, sin(bus.now * 7 + i * 2) * 5 * k) end
end
-- slalom gates: they bend when somebody brushes past, and lie flat when the mountain does
local function gates(dt)
  local wave = A.state == "run" and A.s
  for _, g in ipairs(R.gates) do
    if wave and abs(wave + 200 - g.s) < 260 then g.push, g.hold, g.dx, g.dy = 86, bus.now + 3.5 + g.i * .15, 1, 0
    elseif bus.now > g.look then
      g.look = bus.now + .12
      local near = 95 ^ 2
      for _, e in pairs(Z) do local d = (e.x - g.X) ^ 2 + (e.y - g.Y) ^ 2 if d < near and not e.dead then near, g.ex, g.ey = d, e.x, e.y end end
      for _, l in ipairs(K.people()) do local d = (l.X - g.X) ^ 2 + (l.Y - g.Y) ^ 2 if d < near and l.Z < FLOOR + 150 then near, g.ex, g.ey = d, l.X, l.Y end end
      if near < 95 ^ 2 and bus.now > g.hold then g.push, g.hold = 62, bus.now + .25 local ahead = (g.X - g.ex) * g.ux + (g.Y - g.ey) * g.uy g.dx = ahead >= 0 and 1 or -1 end
    end
    if bus.now > g.hold then g.push = 0 end
    if g.push ~= 0 or abs(g.lean) > .3 or abs(g.speed) > 1 then      -- a spring
      g.speed = g.speed + ((g.push * g.dx - g.lean) * 140 - g.speed * 9) * min(dt, .03)
      g.lean = max(-88, min(88, g.lean + g.speed * min(dt, .03)))
      put(g, g.X, g.Y, FLOOR, g.a, -g.lean, 0)
    end
  end
end
local function avalanche(dt)
  flags(dt) gates(dt)
  if A.state == "wait" then
    if bus.now > A.due then F.avalanche() end
    return
  end
  A.t = A.t + dt
  if A.state == "warn" then
    local n = min(PIECES, floor(A.t / (WARN - .4) * PIECES) + 1)
    while A.filled < n do A.filled = A.filled + 1 show(A.fill[A.filled], true) end
    if A.t > A.beep then
      A.beep = A.beep + .5
      snd("Siren", nil, .5, floor(A.t * 2) % 2 == 0 and 1 or .75)
      camera.shake(.15 + A.t * .07, .4)
      local x, y = A.track.at(A.from + rnd(0, 700))
      spray({X = x, Y = y + rnd(-280, 280), Z = slope(x) + 40}, 8, {60, 120}, {80, 260})                            -- powder comes first
      A.flash = not A.flash
      for _, s in ipairs(R.sirens) do bright(s, A.flash and 7 or .3) end
    end
    if A.t > WARN - 1.4 and floor(A.t * 12) ~= A.blink then A.blink = floor(A.t * 12) A.rim.mat:SetScalarParameterValue(FName("MainColorMult"), A.blink % 2 == 0 and 5 or 2.2) end
    if A.t >= WARN then
      A.state, A.t, A.s, A.kills, A.burst, A.hit = "run", 0, A.from, 0, 0, {}
      show(A.wave, true) for _, b in ipairs(A.balls) do show(b, true) end
      snd("Rumble", nil, 1.2, .6)
    end
    return
  end
  -- it rolls
  A.s = A.s + SPEED * dt
  local x, y, ux, uy = A.track.at(A.s, 260)
  local yaw = deg(atan(uy, ux))
  local grow = ease(A.t / .45) * (1 - ease((A.s - A.track.len + 420) / 420) * .8)
  put(A.wave, x, y, FLOOR + slope(x) * .95 - 14 + sin(A.t * 17) * 7, yaw + sin(A.t * 9) * 1.5, sin(A.t * 13) * 3 - (x > A.foot and 26 or 0))
  size(A.wave, 1.02 + .05 * sin(A.t * 15), 1.03, max(.05, grow * (1 + .10 * sin(A.t * 11))))
  for i, b in ipairs(A.balls) do
    local q = b.q
    local s = min(A.track.len, A.s + q.ahead + 60 * sin(A.t * 3 + i))
    local bx, by, bu, bv = A.track.at(s, 200)
    local side = q.side + 40 * sin(A.t * 4 + i * 2)
    put(b, bx - bv * side, by + bu * side, FLOOR + slope(bx) + q.r * grow + abs(sin(A.t * q.hop + i)) * q.high, deg(atan(bv, bu)), -deg(A.t * SPEED / q.r) % 360, q.tilt)
    size(b, max(.05, grow) * q.size)
  end
  while A.gone < PIECES and A.first + (A.gone + .5) * A.piece < A.s do A.gone = A.gone + 1 show(A.fill[A.gone], false) end
  if A.t > A.burst then
    A.burst = A.t + .05
    for _ = 1, 2 do local w = rnd(-430, 430) spray({X = x + ux * 190 - uy * w, Y = y + uy * 190 + ux * w, Z = slope(x) + 60}, 8, {70, 160}, {200, 520}) end
    local w = rnd(-400, 400) spray({X = x - ux * 260 - uy * w, Y = y - uy * 260 + ux * w, Z = slope(x) + 40}, 4, {90, 190}, {60, 160}, {gravity = 40, life = {.8, 1.5}, alpha = .8})
    if rnd() < .5 then w = rnd(-420, 420) lumps({X = x + ux * 220 - uy * w, Y = y + uy * 220 + ux * w, Z = FLOOR + 20}, 2, {.3, .8}, {400, 900}) end
    camera.shake(.9, .15)
  end
  for _, e in pairs(Z) do
    if (e.x - x) ^ 2 + (e.y - y) ^ 2 < 750 ^ 2 and not e.dead and e.z:IsValid() and e.z.ZombieState == 2 then
      local q = e.z:K2_GetActorLocation()
      local a, b = q.X - x, q.Y - y
      local ahead, side = a * ux + b * uy, b * ux - a * uy
      if abs(side) < HALF + 20 and ahead > -200 and ahead < 330 and kill(e, "normal", {X = ux * 1300 - uy * rnd(-400, 400), Y = uy * 1300 + ux * rnd(-400, 400), Z = 700}) then A.kills = A.kills + 1 end
    end
  end
  for _, p in ipairs(danger.players()) do
    local l = p:K2_GetActorLocation()
    local a, b = l.X - x, l.Y - y
    local ahead, side = a * ux + b * uy, b * ux - a * uy
    if not A.hit[p:GetAddress()] and abs(side) < HALF - 10 and ahead > -140 and ahead < 330 and l.Z < FLOOR + 230 then
      A.hit[p:GetAddress()] = true
      danger.hurt(p, 95, {})
      local s = side >= 0 and 620 or -620
      p:LaunchCharacter({X = ux * 1050 - uy * s, Y = uy * 1050 + ux * s, Z = 620}, true, true)
      F.cold = min(1, (F.cold or 0) + .4)
      snd("Smash", nil)
    end
  end
  if A.s >= A.track.len then
    spray({X = x, Y = y, Z = FLOOR + 60}, 40, {90, 200}, {200, 700}, {radius = 300})
    still()
    local h = R.ice.smash(x + ux * 90, y + uy * 90, 265)                                                                     -- and the lake gives way
    A.broke = h ~= nil
    A.due, A.done = bus.now + 100 + rnd() * 50, (A.done or 0) + 1
    if A.kills >= 5 then ui.toast("SNOWED UNDER", A.kills .. " zombies are part of the piste now", {seconds = 3}) end
  end
end

---------------------------------------------------------------- the snow plow
local S = {state = "parked"}
R.plow = S
function F.plow()
  if S.state ~= "parked" then return false end
  S.state, S.t, S.v, S.kills, S.hit, S.puff = "start", 0, 0, 0, {}, 0
  if not S.told then S.told = true ui.toast("SNOW BIZ", "Stand back. No brakes, and the driver has no eyes.", {seconds = 3}) end
  snd("Engine", nil, .7, 1.3)
  show(S.way[1], true)
  return true
end
local function stand(shake, roll) S.x, S.y, S.ux, S.uy = S.track.at(S.s, 150) put(S.toy, S.x, S.y, S.z + (shake or 0), deg(atan(S.uy, S.ux)), 0, roll or 0) end
local function plow(dt)
  if S.state == "parked" then
    if bus.now > S.due then                                    -- now and then he does his job without being asked, if somebody is there to see it
      local _, d = danger.nearest({X = S.x, Y = S.y, Z = 60})
      S.due = bus.now + 20
      if d and d < 2600 then S.due = bus.now + 95 + rnd() * 50 F.plow() end
    end
    return
  end
  S.t = S.t + dt
  local lamp = sin(S.t * 14) > 0 and 6 or .4
  if lamp ~= S.lamp then S.lamp = lamp bright(S.toy, lamp) for _, w in ipairs(S.way) do if w.shown then w.mat:SetScalarParameterValue(FName("MainColorMult"), lamp > 1 and 3.2 or 1.6) end end end
  if S.state == "start" then
    stand(rnd() * 3, sin(S.t * 40) * .8)
    if S.t > S.puff then S.puff = S.t + .1 fx.burst({X = S.x - S.ux * 220, Y = S.y - S.uy * 220, Z = 90}, {shape = {"smoke", "puff2"}, soft = true, colors = {{.12, .12, .14}, {.22, .22, .25}}, count = 4, clump = 4, size = {40, 80}, speed = {40, 120}, up = 1.5, gravity = -80, life = {.6, 1.1}, grow = .8, fade = true}) end
    if S.t > 1.7 then S.state, S.t, S.puff = "go", 0, 0 S.box:SetCollisionEnabled(0) end
    return
  end
  if S.state == "away" then
    if S.t > 2 and not S.way[2].shown then show(S.way[2], true) snd("Engine", nil, .5, 1.3) end
    if S.t > 4 then S.state, S.t, S.s, S.v = "back", 0, S.first, 700 show(S.toy, true) end
    return
  end
  if S.state == "rest" then if S.t > 35 then S.state = "parked" bright(S.toy, 1.6) end return end
  local stop = S.home - S.s
  if S.state == "go" then S.v = min(1500, S.v + 1300 * dt) else S.v = stop < 420 and max(90, 700 * sqrt(max(0, stop) / 420)) or 700 end
  S.s = S.s + S.v * dt
  if S.state == "back" and S.s >= S.home then
    S.s, S.state, S.t = S.home, "rest", 0
    stand() S.box:SetCollisionEnabled(3) bright(S.toy, .4) show(S.way[2], false)
    if S.kills >= 4 then ui.toast("ROAD CLEARED", S.kills .. " obstructions removed", {seconds = 3}) end
    S.runs = (S.runs or 0) + 1
    return
  end
  S.x, S.y, S.ux, S.uy = S.track.at(S.s, 150)
  put(S.toy, S.x, S.y, S.z + abs(sin(S.t * 19)) * 4, deg(atan(S.uy, S.ux)) + sin(S.t * 5) * 1.2, sin(S.t * 15) * .8, sin(S.t * 11) * .9)
  local ux, uy = S.ux, S.uy
  if S.t > S.puff then
    S.puff = S.t + .045
    for _, s in ipairs({-1, 1}) do spray({X = S.x + ux * 250 - uy * s * 130, Y = S.y + uy * 250 + ux * s * 130, Z = 40}, 8, {50, 110}, {300, 620}, {dir = {X = ux * .5 - uy * s, Y = uy * .5 + ux * s, Z = .6}, spread = .35}) end
    if rnd() < .4 then local s = rnd() < .5 and -140 or 140 lumps({X = S.x + ux * 270 - uy * s, Y = S.y + uy * 270 + ux * s, Z = FLOOR + 10}, 1, {.25, .5}, {300, 600}) end
  end
  for _, e in pairs(Z) do
    if (e.x - S.x) ^ 2 + (e.y - S.y) ^ 2 < 560 ^ 2 and not e.dead and e.z:IsValid() and e.z.ZombieState == 2 then
      local q = e.z:K2_GetActorLocation()
      local a, b = q.X - S.x, q.Y - S.y
      local ahead, side = a * ux + b * uy, b * ux - a * uy
      if abs(side) < 185 and ahead > -230 and ahead < 330 then
        local s = side > 0 and 500 or -500
        if kill(e, "normal", {X = ux * 1100 - uy * s, Y = uy * 1100 + ux * s, Z = 650}) then S.kills = S.kills + 1 snd("Smash", q, .7) end
      end
    end
  end
  for _, p in ipairs(danger.players()) do
    local l = p:K2_GetActorLocation()
    local a, b = l.X - S.x, l.Y - S.y
    local ahead, side = a * ux + b * uy, b * ux - a * uy
    if not S.hit[p:GetAddress()] and abs(side) < 175 and ahead > -230 and ahead < 320 then
      S.hit[p:GetAddress()] = true
      danger.hurt(p, 55, {})
      local s = side > 0 and 900 or -900
      p:LaunchCharacter({X = ux * 700 - uy * s, Y = uy * 700 + ux * s, Z = 480}, true, true)
    end
  end
  if S.state == "go" and S.s > S.last then S.state, S.t, S.puff, S.hit = "away", 0, 0, {} show(S.toy, false) show(S.way[1], false) end
end

---------------------------------------------------------------- built with the map
local BALLS = {{ahead = 330, side = -230, r = 120, size = 1, hop = 5, high = 60, tilt = 8}, {ahead = 300, side = 250, r = 118, size = 1, hop = 4, high = 45, tilt = -12}, {ahead = 460, side = 30, r = 85, size = 1, hop = 6, high = 80, tilt = 20}, {ahead = 250, side = 60, r = 105, size = 1.2, hop = 4.4, high = 30, tilt = -5}}
local M = {}
F.slide = M
function M.build()
  local function at(p) return maps.at(p[1], p[2], FLOOR) end
  -- avalanche: from high up in the gully to the end of the run and a little further
  A.track = track(L.slide) A.foot = maps.at(1, L.chute[2], 0).X - 607
  A.from, A.up, A.gone = 60, 1, 0
  A.wave, A.balls, A.fill = toy("wave"), {}, {}
  for i, q in ipairs(BALLS) do local b = toy(i < 3 and "roller" or "roller_b") b.q = q A.balls[i] = b end
  local first = 0 while A.track.at(first) > A.foot - 40 do first = first + 40 end      -- the flat part, where somebody can stand
  A.rim = ribbon("slide", A.track, first, A.track.len, HALF * 2, "lane", false, 1, 2.2)
  A.piece = (A.track.len - first) / PIECES
  for i = 1, PIECES do A.fill[i] = ribbon("slide" .. i, A.track, first + (i - 1) * A.piece, first + i * A.piece, HALF * 2, "lanefill", true, .6, 1.3) end
  A.first = first
  R.sirens = {} for i, s in ipairs(L.sirens) do R.sirens[i] = toy("siren", at(s), s[3]) end
  R.flags = {} for i, f in ipairs(L.flags) do local a = at(f) toy("flagpole", a, f[3]) local t = toy("flag", a, f[3]) t.X, t.Y, t.a = a.X, a.Y, f[3] R.flags[i] = t end
  R.gates = {}
  for i, g in ipairs(L.gates) do
    local a = at(g) local t = toy(g[4], a, g[3])
    local w = math.rad(g[3])
    t.X, t.Y, t.a, t.i, t.ux, t.uy, t.s, t.lean, t.speed, t.push, t.hold, t.look, t.dx = a.X, a.Y, g[3], i, math.cos(w), sin(w), A.track.near(a.X, a.Y), 0, 0, 0, 0, i * .02, 1
    R.gates[i] = t
  end
  still()
  -- plow
  S.track = track(L.road) S.z = 0
  S.home = S.track.near(maps.at(L.plow[1], L.plow[2], 0).X, maps.at(L.plow[1], L.plow[2], 0).Y)
  S.first, S.last, S.state, S.s, S.puff, S.told, S.due = S.track.len * .10, S.track.len * .90, "parked", S.home, 0, false, bus.now + 70
  S.toy = toy("plow") stand()
  S.box = K.box({X = S.x + S.ux * 10, Y = S.y + S.uy * 10, Z = 90}, {X = 260, Y = 105, Z = 110}, deg(atan(S.uy, S.ux)))
  S.way = {ribbon("road1", S.track, S.home + 260, S.last, 380, "lane", false, .8, 2), ribbon("road2", S.track, S.first, S.home - 200, 380, "lane", false, .8, 2)}
end
function M.arrive() A.due, S.due, S.told = bus.now + 55 + rnd() * 25, bus.now + 60 + rnd() * 40, false end
function M.leave()                                             -- also the plow goes home: nobody wants to find it still on the road next mission
  still()
  if S.state ~= "parked" then
    S.state, S.s = "parked", S.home
    stand() S.box:SetCollisionEnabled(3) show(S.toy, true) bright(S.toy, 1.6) show(S.way[1], false) show(S.way[2], false)
  end
end
function M.step(dt) if A.state == "warn" then A.gone = 0 end avalanche(dt) plow(dt) end
