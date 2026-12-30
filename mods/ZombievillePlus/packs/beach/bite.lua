-- Dead Beach, part 5: what happens at the landmarks. Each one helps you and can hurt you, and shows beforehand what is coming.
--   THE SHIP    walk between its halves and it creaks: a moment later it bites shut and crushes whoever is still in the gap
--   THE CASTLE  stay at the pole and the king's flag goes up: for ten seconds the towers throw sand at zombies, and at you if you stand too close to one
--   THE ISLAND  hold it through a high tide and the chest opens; but everybody who can float comes for you
local zcore, pack, S = ...
local B, fx, ui, D, cam, Z, maps = zcore.bus, zcore.fx, zcore.ui, zcore.danger, zcore.camera, zcore.zombies, zcore.maps
local sin, cos, min, max, abs, floor, sqrt, rad, deg, atan, rnd = math.sin, math.cos, math.min, math.max, math.abs, math.floor, math.sqrt, math.rad, math.deg, math.atan, math.random
local P, ease = S.plan, S.ease
local K = {} S.bite = K
local function up(p, h) return {X = p.X, Y = p.Y, Z = p.Z + (h or 0)} end
local function push_to(p, x, y) local a = p.a if a:IsValid() then a:K2_SetActorLocation({X = x, Y = y, Z = max(p.Z, S.height(x, y) + 60)}, false, {}, true) end end

---------------------------------------------------------------- the ship
local OPEN, SHUT = P.ship[2], P.ship[3]
S.builders[#S.builders+1] = function(job)
  local a, b = maps.at(OPEN[1], OPEN[2], -70), maps.at(SHUT[1], SHUT[2], -10)
  K.ship = {state = "ready", t = 0, k = 0, a = a, b = b, mid = {X = (a.X + b.X) / 2, Y = (a.Y + b.Y) / 2, Z = b.Z}, at = a, yaw = OPEN[3]}
  job(function()
    local glass = require("zcore.seethrough") local add = glass.add     -- the library would take one tall box that never moves; the ship brings its own (glass_box). Never two for the same parts: they would swap each other's materials
    glass.add = function() return {off = function() end} end
    local ok, e = pcall(S.piece, "ship_stern", a, OPEN[3]) glass.add = add if not ok then error(e) end
    K.ship.piece = e K.glass_box(true)
  end)
end
function K.glass_box(on)                                       -- turns to glass when it hides you, but only while it lies still
  local s, glass = K.ship, require("zcore.seethrough")
  for _, e in ipairs(s.boxes or {}) do e.off() end s.boxes = {}
  if on then s.boxes[1] = glass.add(s.piece.parts, s.at, s.yaw, {-1120, -270, 0, 20, 270, 330}) end
end
local function to_ship(s, p) local x, y, a = p.X - s.at.X, p.Y - s.at.Y, rad(s.yaw) return x * cos(a) + y * sin(a), y * cos(a) - x * sin(a) end  -- where is p, seen from the bitten end? hull = x below 0
local function from_ship(s, x, y) local a = rad(s.yaw) return s.at.X + x * cos(a) - y * sin(a), s.at.Y + x * sin(a) + y * cos(a) end
function K.horn()                                              -- two long notes and steam
  local s = K.ship if not s then return end
  for i, note in ipairs({.22, .165}) do S.sound("CountdownBeep_Meta", nil, 1, note) B.after(.9 * i, function() if S.on() then S.sound("CountdownBeep_Meta", nil, .9, note) end end) end
  s.steam = 2.2 cam.shake(.3, .6)
end
function K.snap() local s = K.ship if s.state ~= "ready" then return end
  s.state, s.t, s.hit, s.n = "creak", 0, {}, 0
  local z = S.me() local a = {X = s.a.X, Y = s.a.Y, Z = z and z.Z or s.b.Z + 50}
  D.warn({at = a, yaw = deg(atan(s.b.Y - s.a.Y, s.b.X - s.a.X)), length = S.dist(s.a, s.b) + 60, width = 520}, 1.45, {owner = "beach_ship"})
  S.sound("ChainsawStop_Meta", s.mid, .8, .35) cam.shake(.3, 1.3)
end
S.step("ship", function(dt)
  local s = K.ship if not s or not s.piece then return end
  s.t = s.t + dt
  local rock, was = 0, s.k
  if s.state == "ready" then s.k = 0
    for _, p in ipairs(S.people()) do if S.dist(p, s.mid) < 200 then K.snap() break end end
  elseif s.state == "creak" then rock = 5 * sin(s.t * 30) * min(1, s.t) s.k = -.03 * ease(s.t / 1.2)
    if s.t > 1.45 then s.state, s.t = "snap", 0 K.glass_box(false) S.sound("Thunder_Meta", s.mid, 1, 1.3) end
  elseif s.state == "snap" then s.k = min(1, s.t / .36) ^ 2.2
    if s.t > .36 then s.state, s.t = "shut", 0 cam.shake(1.6, .5) S.sound("Bite1", s.mid, 1.4, .45) S.sound("Shatter_Meta", s.mid, .8, .6)
      local x, y = from_ship({at = s.b, yaw = SHUT[3]}, 0, 0) for i = -1, 1 do fx.burst({X = x, Y = y + i * 160, Z = s.b.Z + 170}, {shape = "puff", colors = {{.46, .36, .26}, {.85, .82, .74}}, count = 12, clump = 3, size = {30, 90}, speed = {160, 520}, up = 1.4, gravity = 500, life = {.5, 1}}) end
      if s.n > 0 then ui.pop(up(s.mid, 330), s.n > 2 and "CRUNCH! x" .. s.n or "CRUNCH!", {color = {1, .35, .3}}) end end
  elseif s.state == "shut" then s.k = 1 if s.t > .9 and #s.boxes == 0 then K.glass_box(true) end rock = 3 * sin(s.t * 26) * max(0, 1 - s.t * 2) if s.t > 2.4 then s.state, s.t = "open", 0 K.glass_box(false) end
  elseif s.state == "open" then s.k = 1 - ease(s.t / 5) rock = 1.2 * sin(s.t * 7) if s.t > 5 then s.state, s.t = "rest", 0 K.glass_box(true) end
  elseif s.t > 14 then s.state, s.t = "ready", 0 end
  local k, t = s.k, B.now local float = 1 - max(0, k)
  s.at = {X = s.a.X + (s.b.X - s.a.X) * k, Y = s.a.Y + (s.b.Y - s.a.Y) * k, Z = s.a.Z + (s.b.Z - s.a.Z) * max(0, k) + float * (26 * max(0, S.sea.tide) + 4 * sin(t * .9))}
  s.yaw = OPEN[3] + (SHUT[3] - OPEN[3]) * max(0, k)
  if s.state ~= "ready" and s.state ~= "rest" or S.near(s.at, 700) then S.put(s.piece, s.at, {Pitch = float * (1.5 * sin(t * .8)) + (s.state == "snap" and 5 * sin(k * 3.14) or 0), Yaw = s.yaw, Roll = float * 1.8 * sin(t * .63 + 1) + rock}) end
  if k > .02 then                                              -- nobody stands inside the hull: hit once when it bites, pushed aside afterwards
    local bites = s.state == "snap" or s.state == "shut" and s.t < .12
    for _, p in ipairs(S.people()) do local x, y = to_ship(s, p)
      if x > -1180 and x < (bites and 190 or 60) and abs(y) < 315 and p.Z < s.at.Z + 420 then local id = p.a:GetAddress()
        if bites and not s.hit[id] then s.hit[id] = true D.hurt(p.a, 42, {push = 500, from = {X = s.mid.X, Y = s.mid.Y}}) end
        push_to(p, from_ship(s, x, y < 0 and -355 or 355))
      end end
    if S.host() then for _, z in ipairs(S.zombies()) do local x, y = to_ship(s, z) if x > -1150 and x < (bites and 230 or 20) and abs(y) < 300 then s.n = s.n + 1 S.kill(z, bites and "explode" or "normal", {X = 0, Y = (y < 0 and -1 or 1) * 500, Z = 320}) end end end
  end
  if (s.steam or 0) > 0 then s.steam = s.steam - dt
    local x, y = from_ship(s, -640, 0) if rnd() < dt * 30 then fx.burst({X = x, Y = y, Z = s.at.Z + 545}, {shape = "puff", soft = true, fade = true, color = {.95, .90, .86}, alpha = .5, count = 2, size = {60, 130}, speed = {60, 160}, up = 5, gravity = -120, life = {.8, 1.5}, grow = 1}) end end
end)
S.stops[#S.stops+1] = function() D.clear("beach_ship") D.clear("beach_king") if K.ship then K.ship.state, K.ship.t, K.ship.k = "ready", 0, 0 end if K.king then K.king.state, K.king.t, K.king.k = "ready", 0, 0 end end

---------------------------------------------------------------- the castle
S.builders[#S.builders+1] = function(job)
  local at, c = S.at(P.king[1], P.king[2]), maps.at(P.castle[1], P.castle[2]) K.king = {state = "ready", t = 0, k = 0, n = 0, at = at, castle = c, towers = {}, tower = 1}
  for i = 0, 3 do local a = rad(P.castle[3] + 45 + 90 * i) K.king.towers[i + 1] = {X = c.X + cos(a) * 415, Y = c.Y + sin(a) * 415, Z = c.Z + 520} end
  job(function() S.piece("flagpole", at, 0) end) job(function() K.king.flag = S.piece("kingflag", up(at, 95), 180) end)
  job(function() K.king.ring = S.sheet(S.quad("kingring", 100, 100), S.paint("ringfoam", {1, .62, .18, .55}, 1.2), up(at, 3), 0) end)
end
S.step("castle", function(dt)
  local g = K.king if not g or not g.ring then return end
  g.t = g.t + dt
  if g.state == "ready" then
    local here = false for _, p in ipairs(S.people()) do if S.dist(p, g.at) < 150 then here = true end end
    local was = g.k g.k = max(0, min(1, g.k + (here and dt / 1.8 or -dt / 1.2)))
    if floor(g.k * 5) > floor(was * 5) then S.sound("CountdownBeep_Meta", g.at, .6, .8 + g.k) end
    if g.k >= 1 then g.state, g.t, g.next, g.n = "fire", 0, .5, 0 ui.toast("Long live the king!", "The castle throws sand. Keep your distance", {seconds = 3}) S.sound("Applause_Meta", nil, .6) end
  elseif g.state == "fire" then g.next = g.next - dt
    if g.next <= 0 then g.next = .5
      local l = {} for _, z in ipairs(S.zombies()) do local d = S.dist(z, g.castle) if d < 2300 then l[#l+1] = {z = z, d = d} end end table.sort(l, function(a, b) return a.d < b.d end)
      local q = l[rnd(min(5, max(1, #l)))]
      if q then q = q.z local v = q.a:GetVelocity() g.tower = g.tower % 4 + 1 local from = g.towers[g.tower]
        fx.burst(from, {shape = "puff", color = {.62, .46, .30}, count = 7, clump = 3, size = {24, 60}, speed = {90, 260}, up = 1.5, gravity = 400, life = {.4, .8}}) S.sound("GrenadeThrow_Meta", from, .7, .7)
        D.lob({from = from, to = {X = q.X + v.X * .8, Y = q.Y + v.Y * .8, Z = q.Z}, secs = .95, height = 380, model = S.model("sandball"), size = 1, spin = 300, radius = 150, damage = 16, push = 620, owner = "beach_king", on_land = function(at)
          fx.burst(up(at, 20), {shape = "puff", colors = {{.62, .46, .30}, {.50, .36, .23}}, count = 18, clump = 4, size = {30, 90}, speed = {160, 460}, up = 1.6, gravity = 700, life = {.4, .9}}) cam.shake(.35, .2) S.sound("BaseballBat_Hit_Meta", at, .7, .6)
          if S.host() and S.on() then for _, z in ipairs(S.zombies()) do if S.dist(z, at) < 175 then g.n = g.n + 1 S.kill(z, "normal", {X = (z.X - at.X) * 3, Y = (z.Y - at.Y) * 3, Z = 420}) end end end
        end})
      end
    end
    if g.t > 10 then g.state, g.t = "rest", 0 if g.n > 4 then ui.pop(up(g.at, 420), g.n .. " BURIED!", {color = {1, .75, .35}}) end end
  else g.k = max(0, g.k - dt / 2.5) if g.t > 30 then g.state, g.t = "ready", 0 end end
  local t = B.now
  if g.flag and S.near(g.at) then S.put(g.flag, up(g.at, 100 + 340 * ease(g.k)), {Pitch = 3 * sin(t * 2.3), Yaw = 180 + 14 * sin(t * 1.3) + (g.state == "fire" and 10 * sin(t * 6) or 0), Roll = 4 * sin(t * 1.9)}) end
  local on = g.state == "ready" S.show(g.ring, on) on = on and S.near(g.at) if on then S.put(g.ring, nil, t * 25 % 360, 3.6 + .16 * sin(t * 3) + .9 * g.k) end
end)

---------------------------------------------------------------- the island at high tide
local HOME = P.island
function S.on_island(p) local c, r = S.tile(p.X, p.Y) return ((c - HOME[1]) / 1.75) ^ 2 + ((r - 8.87) / 1.48) ^ 2 < 1 and S.wet(p) < 14 end
S.builders[#S.builders+1] = function(job)
  local at = S.at(P.chest[1], P.chest[2]) K.chest = {at = at, yaw = P.chest[3], open = 0, held = 0, all = 0, t = 0, wave = 0}
  job(function() K.chest.box = S.piece("chest", at, P.chest[3]) end) job(function() K.chest.lid = S.piece("chestlid", at, P.chest[3]) end)
  K.signs, K.floats = {}, {}
  for i, q in ipairs(P.tidesigns) do job(function() K.signs[i] = S.piece("tidesign", S.at(q[1], q[2]), q[3]) end) end
  for i, q in ipairs(P.floats) do job(function() local p = S.piece(q[1], S.at(q[2], q[3]), q[4], q[5]) p.home, p.turn = p.at, q[4] K.floats[i] = p end) end
end
S.stops[#S.stops+1] = function() local c = K.chest if c then c.held, c.all, c.wave, c.want = 0, 0, 0, 0 end end

local WAVES = {{"floatie", "floatie", "crab"}, {"surfer", "floatie", "floatie"}, {"tourist", "floatie", "crab", "floatie"}}
local function board(n) if not S.host() then return end
  local from = rnd() * 360
  for i, kind in ipairs(WAVES[n]) do B.after(i * .35, function() if S.on() and S.host() and S.sea.state == "high" then
    local a = rad(from + i * 360 / #WAVES[n]) local p = S.at(HOME[1] + sin(a) * 1.62, 8.87 - cos(a) * 1.30, 78)
    fx.burst(p, {preset = "bubbles", count = 10}) Z.spawn("beach_" .. kind, p, {alone = true, hurry = .5})
  end end) end
end
S.step("island", function(dt)
  local c, sea = K.chest, S.sea if not c or not c.lid then return end
  c.t = c.t + dt
  local state, on = sea.state, false
  if state == "rise" or state == "high" then
    for _, p in ipairs(S.people()) do if S.on_island(p) then on = true end end
    c.all = c.all + dt if on then c.held = c.held + dt end
    if state == "high" then local past = sea.long - sea.left
      if on and c.wave < #WAVES and past > 1 + 7.5 * c.wave then c.wave = c.wave + 1 if c.wave == 1 then ui.toast("They can float!", "Hold the island until the water goes", {seconds = 3}) end board(c.wave) end end
  elseif state == "ebb" and c.all > 0 then
    local good = c.held > c.all * .75 for _, p in ipairs(S.people()) do if S.on_island(p) then on = true end end
    c.all, c.held, c.wave = 0, 0, 0
    if good and on and c.open == 0 then c.want, c.t = 1, 0
      local at = up(c.at, 110) fx.burst(at, {preset = "stars", count = 26}) S.sound("Money_Large_Meta", at, 1) cam.shake(.4, .3)
      if S.host() then zcore.money.add(P.treasure) ui.pop(at, "+" .. zcore.money.text(P.treasure), {color = ui.GOLD}) for _, p in ipairs(S.people()) do if S.on_island(p) and S.heal(p, .5) then fx.burst(up(p, 60), {preset = "hearts", count = 9}) end end end
      ui.toast("Island king!", "The chest is yours", {seconds = 3})
    end
  elseif state == "calm" then c.wave = 0 end
  if c.want == 1 and c.t > 12 then c.want = 0 end
  c.open = c.open + max(-dt * 1.5, min(dt * 3.5, (c.want or 0) - c.open))
  local shake = state == "high" and on and 3 * sin(B.now * 34) * max(0, sin(B.now * 2.2)) ^ 4 or 0
  local a, k = rad(c.yaw), 1 - (1 - c.open) ^ 2
  local moved = c.open + shake if moved ~= c.moved then c.moved = moved S.put(c.lid, {X = c.at.X - cos(a) * 50, Y = c.at.Y - sin(a) * 50, Z = c.at.Z + 63}, {Pitch = 105 * k + abs(shake), Yaw = c.yaw, Roll = 0}) end
  -- the lamps on the tide signs: dark while the bars are dry, flashing when the water is on its way, steady while it is high
  local lit = (state == "warn" or state == "rise") and floor(B.now * 4) % 2 == 0 or state == "high" if lit ~= K.lit then K.lit = lit for _, s in pairs(K.signs) do S.glow(s, 1, lit and {3.2, .20, .06} or {.10, .01, .006}) end end
  for i, f in pairs(K.floats) do if S.near(f.home) then local t = B.now + i * 2.1 S.put(f, {X = f.home.X + 30 * sin(t * .3), Y = f.home.Y + 30 * cos(t * .23), Z = sea.top() - 14 + 5 * sin(t * 1.3)}, {Pitch = 3 * sin(t * 1.1), Yaw = f.turn + 20 * sin(t * .17), Roll = 3 * cos(t * .9)}) end end
end)
