-- The skull is awake. What it does itself, all of it with a warning, never two things at once:
--   the eyes    follow you, blink, squint; now and then one of them cries a wave of swamp down the cheek. It washes zombies away, and you if you let it
--   the crack   glows, pulses, then opens: whoever stands on it is swallowed, zombies or you. That tickles: the nose sneezes them all out again
--   the jaw     the teeth chatter, then they bite. Everybody between the rows: zombies burst, you are spat out with a dent
--   old graves  open near you and somebody climbs out
--   the hearse  races past the chin, outside, and loses coffins over the gate. They are not empty
local zcore, pack, G = ...
local bus, fx, zombies, maps, danger, ui, camera = zcore.bus, zcore.fx, zcore.zombies, zcore.maps, zcore.danger, zcore.ui, zcore.camera
local rad, deg, sin, cos, atan, sqrt, max, min, abs, floor, exp, rnd, pi = math.rad, math.deg, math.sin, math.cos, math.atan, math.sqrt, math.max, math.min, math.abs, math.floor, math.exp, math.random, math.pi
local M, R, T, snd, ease = G.map, G.R, G.tools, G.snd, G.ease
local toy, put, size, show, bright, at, on, face, wall, pay, level = T.toy, T.put, T.size, T.show, T.bright, T.at, T.on, T.face, T.wall, T.pay, T.level
local OWN, GREEN, RED = "graves", {.40, 1, .10}, {1, .16, .04}
local DOWN = 180                                                                 -- yaw of "down the screen" on a map that is not turned
G.big = nil                                                                      -- which of the big things is going on: "cry", "crack", "jaw" or "rod" (features.lua)

local function where(c, r, up) return maps.at(c, r, up or 13) end
local function boss(e) return e.rec and e.rec.boss end
local function lying(a) return a.CapsuleComponent:GetScaledCapsuleHalfHeight() end

---------------------------------------------------------------- the eyes
local EYES, FRAMES = {}, 7
local mood = {lid = 0, wide = 1}                                                 -- what both eyes do together: how far shut, how big the pupils
local function build_eyes(i)
  local side = i == 1 and "l" or "r"
  local e = {n = i, mid = at(M.eyes[i], 13.5), x = 0, y = 0, lids = {}, frame = 0, squint = 0, k = 1}
  e.iris = toy("iris", e.mid, face(M.eyes[i]))
  for k = 1, FRAMES do e.lids[k] = toy("lid" .. side .. k, {X = e.mid.X, Y = e.mid.Y, Z = 13}, face(M.eyes[i])) show(e.lids[k], false) end
  EYES[i] = e
end
local function lid(e, v)                                                         -- 0 open, 1 shut
  local f = floor(max(0, min(1, v)) * FRAMES + .5)
  if f == e.frame then return end
  if e.lids[e.frame] then show(e.lids[e.frame], false) end
  if e.lids[f] then show(e.lids[f], true) end
  e.frame = f
  show(e.iris, f < FRAMES - 1)
end
local BLINK = .24
local function eyes(dt)
  R.blink = (R.blink or 3) - dt
  if R.blink < -BLINK then R.blink = rnd() < .2 and .12 or 2.6 + rnd() * 4 end   -- sometimes twice
  local b = R.blink < 0 and sin(min(1, -R.blink / BLINK) * pi) * 1.25 or 0
  for _, e in ipairs(EYES) do
    local p, r = G.nearest(e.mid)
    local tx, ty = 0, 0
    if G.sneezing then local n = where(9, 9.6) tx, ty, r = n.X - e.mid.X, n.Y - e.mid.Y, 900                           -- cross-eyed: something tickles
    elseif p then local l = p:K2_GetActorLocation() tx, ty = l.X - e.mid.X, l.Y - e.mid.Y end
    local d = sqrt(tx * tx + ty * ty)
    if d > 1 then                                                                -- an oval that keeps the whole pupil on the water
      local k = min(1, 1 / sqrt((tx / 200) ^ 2 + (ty / 345) ^ 2))
      tx, ty = tx * k, ty * k
    end
    local f = 1 - exp(-dt * 5)
    e.x, e.y = e.x + (tx - e.x) * f, e.y + (ty - e.y) * f
    local want = mood.wide * (e.squint > .1 and .72 or 1) * (r and r < 700 and .86 or 1)
    e.k = e.k + (want - e.k) * (1 - exp(-dt * 7))
    if e.frame < FRAMES - 1 then
      put(e.iris, e.mid.X + e.x, e.mid.Y + e.y, e.mid.Z, e.iris.yaw)
      if abs(e.k - (e.shown or 0)) > .004 then e.shown = e.k size(e.iris, e.k, e.k, 1) end
    end
    lid(e, max(b, mood.lid, e.squint))
  end
end

---------------------------------------------------------------- a wave of tears
local CRY = {}
local LONG, WIDE = 1090, 560
local function build_cry()
  CRY = {next = 45, state = "wait", wave = toy("tear")}
  show(CRY.wave, false)
end
local SAD = {"SNIFF", "SOB", "DON'T LOOK AT ME", "IT'S JUST ALLERGIES"}
local function cry(dt)
  if CRY.state == "wait" then
    CRY.next = CRY.next - dt
    if CRY.next > 0 or G.big then return end
    local best, d                                                                -- the eye that has something to look at below it
    for i, q in ipairs(M.tears) do local _, r = G.nearest(where(q[1], q[2] + 1)) if r and (not d or r < d) then best, d = i, r end end
    if not best or d > 2600 then CRY.next = 4 return end
    G.big, CRY.state, CRY.t, CRY.eye = "cry", "warn", 0, best
    local q = M.tears[best]
    CRY.from = where(q[1], q[2], 14)
    danger.warn({at = {X = CRY.from.X, Y = CRY.from.Y, Z = 40}, yaw = DOWN, length = LONG, width = WIDE}, 2.6, {owner = OWN, color = GREEN})
    ui.pop({X = CRY.from.X, Y = CRY.from.Y, Z = 160}, SAD[rnd(#SAD)], {color = {.6, 1, .35}})
    snd("gurgle", CRY.from, 1, .5)
    return
  end
  CRY.t = CRY.t + dt
  local e, a = EYES[CRY.eye], CRY.from
  if CRY.state == "warn" then
    e.squint = min(.62, CRY.t * .8) + sin(CRY.t * 31) * .07
    if floor(CRY.t * 12) ~= CRY.puff then CRY.puff = floor(CRY.t * 12) fx.burst({X = a.X + rnd(20, 90), Y = a.Y + rnd(-230, 230), Z = 30}, {preset = "bubbles", count = 2}) end
    if CRY.t > 2.6 then
      CRY.state, CRY.t, CRY.go, CRY.hit, CRY.n = "roll", 0, -60, {}, 0
      show(CRY.wave, true) snd("splash", a, 1, .45) camera.shake(.7, .5)
    end
    return
  elseif CRY.state == "roll" then
    e.squint = .85
    CRY.go = CRY.go + 760 * dt
    local x, k = a.X - CRY.go, min(1, .35 + CRY.t * 3)
    local f = max(0, min(1, (LONG - CRY.go) / 260))                              -- it runs out at the end
    size(CRY.wave, .85 + .25 * k, k * .86, max(.05, k * (.35 + .65 * f) * (1 + .07 * sin(CRY.t * 19))))
    put(CRY.wave, x, a.Y, a.Z, DOWN)
    if floor(CRY.t * 20) ~= CRY.puff then
      CRY.puff = floor(CRY.t * 20)
      fx.burst({X = x - 90, Y = a.Y + rnd(-250, 250), Z = 90 * f + 20}, {preset = "slime", count = 2, speed = {80, 260}, up = 1.3})
    end
    local box = {at = {X = x + 150, Y = a.Y, Z = 40}, yaw = DOWN, length = 260, width = WIDE}
    for _, p in ipairs(G.players()) do
      local key = p:GetAddress()
      if not CRY.hit[key] and danger.inside(box, p:K2_GetActorLocation(), 20) and not G.flying(p) then
        CRY.hit[key] = true
        danger.hurt(p, 9, {push = 950, lift = 260, from = {X = x + 300, Y = p:K2_GetActorLocation().Y}})
        ui.pop(p, "THERE, THERE", {color = {.6, 1, .35}})
      end
    end
    if G.host() then
      for key, z in pairs(G.Z) do
        if not CRY.hit[key] and abs(z.x - x) < 330 and abs(z.y - a.Y) < WIDE and z.z:IsValid() and z.z.ZombieState == 2 and not boss(z) and not (z.rec and z.rec.type == "graves_bog") and danger.inside(box, z.z:K2_GetActorLocation(), 10) then
          CRY.hit[key] = true
          if G.kill(z.z, "normal", {X = -1050, Y = rnd(-250, 250), Z = 420}) then CRY.n = CRY.n + 1 end
        end
      end
    end
    if CRY.go > LONG then
      show(CRY.wave, false)
      CRY.state, CRY.t = "dry", 0
      local q = {X = a.X - LONG, Y = a.Y, Z = 30}
      fx.burst(q, {preset = "slime", count = 22, speed = {250, 620}, up = 1.6}) snd("splat", q, 1, .6)
      if CRY.n > 0 then pay({X = q.X + 200, Y = q.Y, Z = 160}, CRY.n * (5 + level()), CRY.n .. " WASHED AWAY") end
      for k = 1, 3 do danger.zone{at = {X = a.X - LONG * (k - .5) / 3, Y = a.Y + rnd(-60, 60), Z = 20}, radius = 175, secs = 8 + k, slow = .62, color = {.22, .75, .08}, owner = OWN} end
    end
    return
  end
  e.squint = max(0, .85 - CRY.t * .9)
  if CRY.t > 1 then e.squint, CRY.state, CRY.next, G.big = 0, "wait", 60 + rnd() * 35, nil R.blink = 0 end
end
G.cry_now = function() CRY.next = 0 end

---------------------------------------------------------------- the crack and the sneeze
local CK = {}
local PULSE, FULL = 3.2, 12                                                      -- seconds of warning; how many zombies fit in
local function build_crack()
  CK = {next = 18, state = "wait", glow = toy("glowcrack", at(M.crack, 13.5), face(M.crack)), wide = toy("crackwide", at(M.crack, 13.5), face(M.crack)), line = {}, snot = {}}
  show(CK.wide, false)
  for i, q in ipairs(M.crackline) do CK.line[i] = where(q[1], q[2], 40) end
  for i, q in ipairs(M.nostrils) do local p = where(q[1], q[2], 13) CK.snot[i] = {at = p, toy = toy("snot", p, DOWN)} show(CK.snot[i].toy, false) end
end
local HALF = 135                                                                 -- how far from the middle of the crack it still gets you
local function on_crack(x, y, extra)
  for i = 1, #CK.line - 1 do
    local a, b = CK.line[i], CK.line[i + 1]
    local dx, dy = b.X - a.X, b.Y - a.Y
    local t = max(0, min(1, ((x - a.X) * dx + (y - a.Y) * dy) / (dx * dx + dy * dy)))
    if (x - a.X - dx * t) ^ 2 + (y - a.Y - dy * t) ^ 2 < (HALF + (extra or 0)) ^ 2 then return a.X + dx * t, a.Y + dy * t end
  end
end
local function nose(up) return where(M.nose[1], M.nose[2], up) end
local function gulp(a, who, x, y)
  local h = lying(a)
  local n = {a = a, who = who, seat = #CK.belly}
  CK.belly[#CK.belly+1] = n
  if who == "player" then danger.grace(5) end
  G.fly(a, {X = x, Y = y, Z = 13 - h - 60}, .38, 30, function()
    if not a:IsValid() then return end
    local q = nose(13 - h - 60)
    if who == "zombie" then q = {X = q.X + 260 + 130 * floor(n.seat / 4), Y = q.Y + (n.seat % 4 - 1.5) * 170, Z = q.Z - 220} end      -- each has a seat of its own: on the same spot they would bite, even with a reach of 0
    a:K2_SetActorLocation(q, false, {}, true)
    G.fly(a, q, 30, 0)                                                           -- waits in the dark until the sneeze lets go
  end)
end
local function belly_out(n, i, all)
  local a = n.a
  if not a:IsValid() or n.who == "zombie" and a.ZombieState ~= 2 then return end
  G.drop(a)
  local h, spread = lying(a), all > 1 and (i - .5) / all * 2 - 1 or 0
  local to
  if n.who == "player" then to = where(9 + spread * .8, 13.35, 13 + h) else to = where(9 + spread * 2.1 + (rnd() - .5) * .3, 12.95 + rnd() * .65, 13 + h) end
  local q = n.who == "player" and nose(13) or CK.snot[i % #CK.snot + 1].at                 -- never two on the same spot, see gulp()
  a:K2_SetActorLocation({X = q.X + (n.who == "player" and 0 or 60 * floor(i / 2)), Y = q.Y, Z = 13 + h}, false, {}, true)
  G.fly(a, to, .85 + rnd() * .2, 330 + rnd(0, 120), function()
    fx.burst({X = to.X, Y = to.Y, Z = 20}, {preset = "slime", count = 6, speed = {120, 320}})
    if n.who == "player" then
      danger.grace(1)
      ui.pop(to, "BLESS YOU", {color = {.6, 1, .35}})
      G.sneezed = (G.sneezed or 0) + 1
    elseif rnd() < .5 then G.kill(a, "normal", {X = 0, Y = 0, Z = 200})
    else G.speed(a, "sick", .3) bus.after(1.4, function() G.speed(a, "sick", nil) end) end
  end)
end
local function achoo()
  local n = nose(40)
  for _, s in ipairs(CK.snot) do
    show(s.toy, false)
    fx.burst({X = s.at.X, Y = s.at.Y, Z = 110}, {preset = "slime", count = 16, speed = {300, 800}, up = 1.1})
  end
  fx.burst({X = n.X - 60, Y = n.Y, Z = 90}, {shape = {"cloud", "smoke"}, colors = {{.35, .60, .22}, {.55, .75, .40}}, alpha = .5, count = 7, size = {120, 240}, speed = {250, 520}, up = .4, gravity = 0, life = {.5, .9}, grow = 2})
  snd("boom", n, .8, 1.5) snd("splat", n, 1, .6) camera.shake(1.5, .4)
  ui.pop({X = n.X, Y = n.Y, Z = 240}, "CHOO!", {color = {.75, 1, .4}})
  local cone, kills = CK.cone, 0
  if G.host() then
    G.crowd(n, 700, function(e) if kills < FULL and not boss(e) and not G.flying(e.z) and danger.inside(cone, e.z:K2_GetActorLocation(), 0) and G.kill(e.z, "normal", {X = -1200, Y = (e.y - n.Y) * 2.4, Z = 480}) then kills = kills + 1 end end)
    if kills > 1 then pay({X = n.X - 250, Y = n.Y, Z = 170}, kills * (4 + level()), "GESUNDHEIT x" .. kills) end
  end
  for _, p in ipairs(G.players()) do if not G.flying(p) and danger.inside(cone, p:K2_GetActorLocation(), 0) then danger.hurt(p, 8, {push = 900, lift = 250, from = {X = n.X + 200, Y = n.Y}}) end end
  for i, b in ipairs(CK.belly) do belly_out(b, i, #CK.belly) end
  CK.blessed = kills
end
local function crack(dt)
  CK.age = (CK.age or 0) + dt
  if CK.state == "wait" then
    for _, c in ipairs(CK.glow.parts) do bright(c, 1.0 + .4 * sin(CK.age * 1.7)) end
    CK.next = CK.next - dt
    if CK.next > 0 or G.big then return end
    local _, r = G.nearest(at(M.crack))
    if not r or r > 2400 then CK.next = 3 return end
    G.big, CK.state, CK.t, CK.belly = "crack", "pulse", 0, {}
    snd("gurgle", at(M.crack), 1, .4)
    for i = 1, #CK.line - 1 do
      local a, b = CK.line[i], CK.line[i + 1]
      danger.warn({at = {X = a.X, Y = a.Y, Z = 40}, yaw = deg(atan(b.Y - a.Y, b.X - a.X)), length = G.flat(a, b), width = HALF * 2}, PULSE, {owner = OWN, color = GREEN})
    end
    return
  end
  CK.t = CK.t + dt
  if CK.state == "pulse" then
    local beat = CK.t * (1.6 + CK.t * 1.1)
    for _, c in ipairs(CK.glow.parts) do bright(c, .7 + 3.2 * max(0, sin(beat * 2 * pi)) ^ 2) end
    if floor(beat) ~= CK.beat then
      CK.beat = floor(beat) camera.shake(.15 + CK.t * .12, .15) snd("bell", at(M.crack), .35, .25)
      local k = rnd(#CK.line - 1) local a, b, f = CK.line[k], CK.line[k + 1], rnd()
      fx.burst({X = a.X + (b.X - a.X) * f, Y = a.Y + (b.Y - a.Y) * f, Z = 20}, {preset = "dust", count = 3, colors = {{.45, .42, .36}, {.55, .50, .42}}})
    end
    if CK.t > PULSE then CK.state, CK.t = "open", 0 show(CK.glow, false) show(CK.wide, true) snd("crack", at(M.crack), 1, .45) snd("boom", at(M.crack), .5, .5) camera.shake(1.1, .5) end
    return
  elseif CK.state == "open" then                                                 -- .8 s: whoever is on it falls in
    for _, c in ipairs(CK.wide.parts) do bright(c, 1.6 + sin(CK.t * 30) * .5) end
    for _, p in ipairs(G.players()) do
      if not G.flying(p) then local l = p:K2_GetActorLocation() local x, y = on_crack(l.X, l.Y) if x and l.Z < 130 then gulp(p, "player", x, y) end end
    end
    if G.host() then
      for _, e in pairs(G.Z) do
        if #CK.belly >= FULL then break end
        if e.z:IsValid() and e.z.ZombieState == 2 and not boss(e) and not G.flying(e.z) and on_crack(e.x, e.y, 60) then
          local l = e.z:K2_GetActorLocation() local x, y = on_crack(l.X, l.Y) if x then gulp(e.z, "zombie", x, y) end
        end
      end
    end
    if CK.t > .8 then
      show(CK.wide, false) show(CK.glow, true) snd("bite", at(M.crack), 1, .5)
      if #CK.belly == 0 then CK.state, CK.next, G.big = "wait", 26 + rnd() * 16, nil
      else
        CK.state, CK.t, CK.ah, G.sneezing = "tickle", 0, 0, true
        CK.cone = {at = nose(40), yaw = DOWN, radius = 640, degrees = 100}
        danger.warn(CK.cone, 1.9, {owner = OWN, color = GREEN})
        for _, s in ipairs(CK.snot) do size(s.toy, .05) show(s.toy, true) end
      end
    end
    return
  elseif CK.state == "tickle" then                                               -- ah ... aaah ... aaaaah
    local k = CK.t / 1.9
    mood.lid, mood.wide = min(.55, k * .7) + sin(CK.t * 27) * .05, 1 - .3 * k
    for i, s in ipairs(CK.snot) do local g = max(.05, .15 + .85 * abs(sin(k * pi * 2.5)) * (.35 + .65 * k)) * (i == 1 and 1 or .82) size(s.toy, g * .8, g * .8, g * .85) end
    local n = floor(k * 3) + 1
    if n ~= CK.ah and n <= 3 then CK.ah = n local q = nose(210 + 20 * n) ui.pop(q, ({"AH...", "AAAH...", "AAAAAAH..."})[n], {color = {.7, 1, .45}}) snd("whoosh", q, .5, .5 + n * .15) end
    if CK.t > 1.9 then CK.state, CK.t, mood.lid, mood.wide = "blown", 0, 1, 1 achoo() end
    return
  end
  if CK.t > .4 then G.sneezing = nil mood.lid = max(0, 1 - (CK.t - .4) * 3) end   -- nobody can sneeze with open eyes
  if CK.t > 1.4 then CK.state, CK.next, CK.belly, mood.lid, G.big = "wait", 28 + rnd() * 16, {}, 0, nil end
end
G.crack_now = function() CK.next = 0 end
local function crack_stop()                                                      -- the map ends in the middle of it: nobody stays in the dark
  for _, b in ipairs(CK.belly or {}) do if b.a:IsValid() and G.flying(b.a) then G.drop(b.a) b.a:K2_SetActorLocation(where(9, 13.35, 80), false, {}, true) end end
  CK.belly, CK.state, G.sneezing = {}, "wait", nil
  for _, s in ipairs(CK.snot or {}) do show(s.toy, false) end
  if CK.wide then show(CK.wide, false) show(CK.glow, true) end
end

---------------------------------------------------------------- the jaw
local JW = {}
local CHATTER, SNAP = 3.8, .13
local function build_teeth(i)
  local q = M.teeth[i]
  local up = q[4] == "u"
  local t = {up = up, at = at(q, 12), yaw = face(q), toy = toy(q[5], at(q, 12), face(q)), way = up and -1 or 1, beat = rnd() * 6}
  t.reach = (q.gap / 2 - .015) * 500                                             -- both rows meet in the middle
  local b = on(q, up and -1.8 or 1.8, 0, (up and 2.25 or 1.66) / 2)
  t.box, t.bx = wall(b, {X = 48, Y = 142, Z = up and 112 or 83}, t.yaw), b
  JW.teeth[i] = t
end
local function build_jaw() JW = {next = 80, state = "wait", teeth = {}, food = {}} end
local function bite_to(k, solid)                                                 -- 0 open, 1 shut
  for _, t in ipairs(JW.teeth) do
    local d = t.way * t.reach * k
    put(t.toy, t.at.X + d, t.at.Y, t.at.Z, t.yaw)
    if solid and t.box:IsValid() then t.box:K2_SetWorldLocation({X = t.bx.X + d, Y = t.bx.Y, Z = t.bx.Z}, false, {}, true) end
  end
end
-- between the rows? -> column, row
local function in_mouth(l)
  local c, r = G.plan(l)
  local a = (c - 9) / 2.79
  if abs(a) < 1.12 and r > 12.02 - a * a * .5 and r < 14.70 - a * a * .75 then return c, r end
end
local function spit(p, c, r)                                                     -- over the teeth and out, to the nearer side
  local h = lying(p)
  local to = r < 13.5 and where(max(6.4, min(11.6, c)), 11.28, 13 + h) or where(max(8.1, min(9.9, c)), 15.35, 13 + h)
  G.fly(p, to, .6, 260, function() fx.burst({X = to.X, Y = to.Y, Z = 20}, {preset = "dust", count = 5}) end)
end
local BITTEN = {"PTOOEY", "TOO CHEWY", "NEEDS SALT", "FLOSS THAT"}
local function jaw(dt)
  if #JW.food > 0 then                                                           -- a few per frame, or thirty of them burst in one
    for _ = 1, 4 do local z = table.remove(JW.food) if not z then break end if G.kill(z, "explode", {X = 0, Y = rnd(-300, 300), Z = 500}) then JW.n = JW.n + 1 end end
    if #JW.food == 0 and JW.n > 1 then pay(where(9, 13.2, 190), JW.n * (4 + level()), "CHOMP x" .. JW.n) end
  end
  if JW.state == "wait" then
    JW.next = JW.next - dt
    if JW.next > 0 or G.big then return end
    local _, r = G.nearest(where(9, 13.3))
    if not r or r > 3000 then JW.next = 5 return end
    G.big, JW.state, JW.t, JW.clack = "jaw", "chatter", 0, nil
    for i = -2, 2 do
      local a = i / 2.25
      local top, low = 12.12 - a * a * .5, 14.60 - a * a * .75
      danger.warn({at = where(9 + i * 1.24, top, 40), yaw = DOWN, length = (low - top) * 500, width = 620}, CHATTER, {owner = OWN, color = RED})
    end
    ui.pop(where(9, 13.2, 200), "CHATTER CHATTER", {color = {1, .85, .6}})
    return
  end
  JW.t = JW.t + dt
  if JW.state == "chatter" then
    local k = JW.t / CHATTER
    local beat = JW.t * (5 + 5 * k)
    for _, t in ipairs(JW.teeth) do                                              -- each one rattles for itself
      local v = abs(sin(beat * pi + (t.up and 0 or .4) + t.beat * .05))
      put(t.toy, t.at.X + t.way * (6 + 26 * k) * v, t.at.Y + sin(beat * 7 + t.beat) * 3 * k, t.at.Z + v * 7 * k, t.yaw + sin(beat * 5 + t.beat) * 1.6 * k)
    end
    if floor(beat) ~= JW.clack then JW.clack = floor(beat) snd("crack", where(9, 13.2), .18 + .3 * k, 1.9 - .5 * k) snd("bell", where(9, 13.2), .12 + .2 * k, 2.2) end
    if JW.t > CHATTER then JW.state, JW.t = "snap", 0 mood.wide = 1.18 end
    return
  elseif JW.state == "snap" then
    local k = min(1, JW.t / SNAP)
    bite_to(k * k, k >= 1)
    if k < 1 then return end
    JW.state, JW.t, JW.n = "shut", 0, 0
    snd("bite", where(9, 13.2), 1, .45) snd("boom", where(9, 13.2), .7, .7) camera.shake(2, .45)
    for i = -3, 3 do fx.burst(where(9 + i * .9, 13.36 - (i / 3) ^ 2 * .6, 30), {preset = "dust", count = 4, colors = {{.60, .56, .46}, {.40, .30, .36}}}) end
    for _, p in ipairs(G.players()) do
      local c, r = in_mouth(p:K2_GetActorLocation())
      if c and not G.flying(p) then
        danger.hurt(p, 36, {}) G.bitten = (G.bitten or 0) + 1
        ui.pop(p, BITTEN[rnd(#BITTEN)], {color = {1, .8, .5}})
        if not p.IsDead then spit(p, c, r) end
      end
    end
    if G.host() then for _, e in pairs(G.Z) do if e.z:IsValid() and e.z.ZombieState == 2 and not boss(e) and not G.flying(e.z) and in_mouth(e.z:K2_GetActorLocation()) then JW.food[#JW.food+1] = e.z end end end
    return
  elseif JW.state == "shut" then
    if JW.t > .55 then JW.state, JW.t = "open", 0 snd("gurgle", where(9, 13.2), .6, .6) end
    return
  end
  local k = min(1, JW.t / 1.3)
  bite_to(1 - ease(k), true)
  if k >= 1 then JW.state, JW.next, mood.wide, G.big = "wait", 130 + rnd() * 60, 1, nil end
end
G.jaw_now = function() JW.next = 0 end

---------------------------------------------------------------- old graves open near you
local OG = {}
local WHO = {"graves_bones", "graves_bones", "graves_hand", "graves_ghost"}
local function build_old() OG = {next = 14} end
local function old_graves(dt)
  OG.next = OG.next - dt
  if OG.dig then
    local g = OG.dig
    g.t = g.t + dt
    if floor(g.t * 9) ~= g.puff then g.puff = floor(g.t * 9) fx.burst({X = g.at.X + rnd(-55, 55), Y = g.at.Y + rnd(-40, 40), Z = 18}, {preset = "dust", count = 1, size = {24, 52}, colors = {{.24, .16, .13}, {.34, .25, .20}}}) end
    if g.t > 1.5 then
      OG.dig = nil
      fx.burst({X = g.at.X, Y = g.at.Y, Z = 20}, {preset = "dust", count = 8, colors = {{.24, .16, .13}, {.34, .25, .20}}}) snd("splat", g.at, .8, .7)
      if G.here() then zombies.spawn(WHO[rnd(#WHO)], {X = g.at.X, Y = g.at.Y, Z = 65}) end
    end
    return
  end
  if OG.next > 0 or not G.host() then return end
  OG.next = 11 + rnd() * 9
  local pick = {}
  for _, q in ipairs(M.graves) do local p = on(q, 1.35, 0, .05) local _, r = G.nearest(p) if r and r > 260 and r < 950 then pick[#pick+1] = p end end
  if #pick == 0 then OG.next = 4 return end
  OG.dig = {at = pick[rnd(#pick)], t = 0}
  danger.warn({at = {X = OG.dig.at.X, Y = OG.dig.at.Y, Z = 40}, radius = 95}, 1.5, {owner = OWN, color = GREEN})
  snd("gurgle", OG.dig.at, .5, 1.2)
end

---------------------------------------------------------------- the hearse outside
local HX = {}
local CALLS = {"BURY & SONS: WE DELIVER", "BURY & SONS: SAME DAY SERVICE", "BURY & SONS: MIND THE GATE"}
local function build_hearse()
  HX = {next = 26, state = "wait", path = {}, long = 0, car = toy("hearse"), beam = toy("beam")}
  show(HX.car, false) show(HX.beam, false)
  for i, q in ipairs(M.road) do local p = where(q[1], q[2], 14) if i > 1 then HX.long = HX.long + G.flat(HX.path[i - 1], p) end p.s = HX.long HX.path[i] = p end
end
local function along(s)                                                          -- a place on the road and the way it goes there
  local P = HX.path
  local i = HX.i or 1
  while i < #P - 1 and P[i + 1].s < s do i = i + 1 end
  while i > 1 and P[i].s > s do i = i - 1 end
  HX.i = i
  local a, b = P[i], P[i + 1]
  local k = (s - a.s) / max(1, b.s - a.s)
  return a.X + (b.X - a.X) * k, a.Y + (b.Y - a.Y) * k, deg(atan(b.Y - a.Y, b.X - a.X))
end
local function lose_coffin(x, y)
  local best, d
  for _, q in ipairs(M.drops) do local p = where(q[1], q[2], 14) local e = abs(p.Y - y) + rnd() * 150 if not d or e < d then best, d = p, e end end
  if not best then return end
  snd("whoosh", best, .9, .6)
  danger.lob{model = pack.art("map/graves_shell"), from = {X = x, Y = y, Z = 200}, to = best, secs = 1.35, height = 420, size = 1.5, radius = 130, damage = 12, push = 350, owner = OWN,
    on_land = function(q) fx.burst(q, {preset = "dust", count = 8}) snd("crack", q, .8, .6) camera.shake(.4, .2) if G.here() and G.host() then zombies.spawn("graves_coffin", {X = q.X, Y = q.Y, Z = 65}) end end}
end
local function hearse(dt)
  HX.next = HX.next - dt
  if HX.state == "wait" then
    if HX.next > 0 then return end
    local _, r = G.nearest(where(9, 15.3))
    if not r or r > 2600 then HX.next = 5 return end                             -- nobody there to see it
    HX.state, HX.t, HX.dir, HX.left = "drive", 0, rnd() < .5 and 1 or -1, 2
    HX.s = HX.dir > 0 and 0 or HX.long
    snd("horn", where(9, 15.3), .8, .6) snd("engine", where(9, 15.3), .5, 1.5)
    show(HX.car, true) show(HX.beam, true)
    return
  end
  HX.t = HX.t + dt
  HX.s = HX.s + HX.dir * 1350 * dt
  if HX.s < 0 or HX.s > HX.long then HX.state, HX.next, HX.i = "wait", 40 + rnd() * 25, nil show(HX.car, false) show(HX.beam, false) return end
  local x, y, yaw = along(HX.s)
  if HX.dir < 0 then yaw = yaw + 180 end
  local a, b = rad(yaw), sin(HX.t * 23)
  put(HX.car, x, y, 14 + abs(b) * 4, yaw + sin(HX.t * 5) * 1.6, b * .8, sin(HX.t * 9) * 1.8)
  put(HX.beam, x + cos(a) * 270, y + sin(a) * 270, 16, yaw)
  if floor(HX.t * 14) ~= HX.puff then HX.puff = floor(HX.t * 14) fx.burst({X = x - cos(a) * 280, Y = y - sin(a) * 280, Z = 30}, {shape = {"puff", "smoke"}, colors = {{.20, .16, .26}, {.32, .26, .40}}, count = 1, size = {50, 110}, speed = {40, 140}, gravity = -60, life = {.5, .9}}) end
  local gate = (y - where(9, 15).Y) * (HX.dir > 0 and 1 or -1)                    -- negative before the gate, positive behind it
  if HX.left == 2 and gate > -520 then HX.left = 1 lose_coffin(x, y) ui.pop(where(9, 15.2, 200), CALLS[rnd(#CALLS)], {color = {.85, .70, 1}})
  elseif HX.left == 1 and gate > 180 then HX.left = 0 lose_coffin(x, y) end
end
G.hearse_now = function() HX.next = 0 end

---------------------------------------------------------------- hooked into features.lua: built with the rest, moved with the rest
for i = 1, 2 do G.builders[#G.builders+1] = function() build_eyes(i) end end
for _, f in ipairs({build_cry, build_crack, build_jaw}) do G.builders[#G.builders+1] = f end
for i = 1, #M.teeth do G.builders[#G.builders+1] = function() build_teeth(i) end end
for _, f in ipairs({build_old, build_hearse}) do G.builders[#G.builders+1] = f end
for _, f in ipairs({eyes, cry, crack, jaw, old_graves, hearse}) do G.steps[#G.steps+1] = f end
function G.wake()                                                                -- everybody has landed: all clocks start again
  G.big, mood.lid, mood.wide, G.sneezing = nil, 0, 1, nil
  CRY.state, CRY.next, CK.state, CK.next, JW.state, JW.next, OG.next, OG.dig, HX.next = "wait", 48, "wait", 20, "wait", 85, 14, nil, 30
end
function G.sleep()
  crack_stop()
  if CRY.wave then show(CRY.wave, false) end
  if JW.teeth then JW.food = {} bite_to(0, true) end
  if HX.car then show(HX.car, false) show(HX.beam, false) HX.state = "wait" end
  for _, e in ipairs(EYES) do e.squint = 0 end
  G.big, mood.lid, mood.wide = nil, 0, 1
end
G.state = function() return {busy = G.big, cry = CRY, crack = CK, jaw = JW, hearse = HX, eyes = EYES, old = OG, mood = mood} end      -- for the tests
do local function forget() EYES, CRY, CK, JW, OG, HX, G.big, G.sneezing = {}, {}, {}, {}, {}, {}, nil, nil end bus.on("level", forget) bus.on("map_gone", function(map) if map.def.id == "graves" then forget() end end) end
