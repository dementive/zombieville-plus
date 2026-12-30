-- Pack play, Sandbag defense with two players on one screen: one camp and one stand for both, shopping for the team, a wave
-- that goes after both, the escape by chopper, and everything gone when the night ends.
--   python tools/ztest.py run tests/packs/play_sandbag_couch.lua --mode null --start town --timeout 300
local UEHelpers = require("UEHelpers")
local K, P, D, a, b
local function mode() return UEHelpers.GetGameModeBase() end
local function who() local _, ps, here = K.all() a, b = ps[1], ps[2] return here end
local function stand(p, at) p:K2_SetActorLocation({X = at.X, Y = at.Y, Z = (at.Z or 0) + 90}, false, {}, true) end
local function alive() local l = {} for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 2 then l[#l+1] = z end end return l end
local function count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
local function item(m, label) for i, e in ipairs(m.items) do if e.label == label then return e, i end end end
local function buy(label)
  local m = D.open()
  local e, i = item(m, label)
  if not e then check(false, label .. " is on the stand") m.close() return end
  m.at = i m.draw() m.pick() m.close()
end
local function medkit(p) local w = P.guns.at(p, 2) return w and w.MyEnum == P.guns.MEDKIT end

step(function()
  zc_load({"couch", "play"})
  K, P = zcore.packs.loaded.couch.api, zcore.packs.loaded.play.api
  D = P.sandbag
  P.powers.chance, P.powers.soda_chance, P.powers.flavor_chance = 0, 0, 0
  P.save.mode, P.save.way, P.save.start = "sandbag", "chopper", "own"
  zc_guns(false)
  HEAL = true
  bus.every(.1, function() if HEAL and who() then for _, p in ipairs({a, b}) do if not p.IsDead then p.CurrentHealth = math.max(p.CurrentHealth, 60) end end end end)
  K.join()
end)
wait_for(function() return K.on and who() ~= nil and town_ready() end, 60, "both in town")
wait(4)
step(function()
  who()
  local c = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation()
  stand(a, {X = c.X, Y = c.Y + 50}) stand(b, {X = c.X, Y = c.Y - 50})
end)
wait_for(function() return D.state() ~= nil end, 60, "the camp")
wait(6)
local had
step(function()
  who() zcore.money.add(5000)
  local S = D.state()
  stand(a, {X = S.camp.X, Y = S.camp.Y + 60, Z = S.camp.Z}) stand(b, {X = S.camp.X, Y = S.camp.Y - 60, Z = S.camp.Z})
  S.left = 600
  check(zcore.stands.defs.play_hardware ~= nil, "one stand for both")
  had = zcore.money.get()
  buy("Sandbags") buy("Ball Cannon") buy("Medkit")
  equal(count(S.walls), 1, "a wall") equal(count(S.towers), 1, "a cannon")
  check(had - zcore.money.get() > D.price.wall + D.price.cannon, "paid from the one wallet", had - zcore.money.get())
  check(medkit(a) and medkit(b), "a medkit for each")
end)
wait(1)
step(function() had = zcore.money.get() buy("Bring them on") end)
wait(14)
step(function()
  local S = D.state()
  equal(S.phase, "wave", "a wave is on")
  check(S.todo == 0, "the whole bunch has come", S.todo)
  for _, z in ipairs(alive()) do zombies.kill(z, "normal") end
end)
wait(4)
step(function()
  local S = D.state()
  for _, z in ipairs(alive()) do zombies.kill(z, "normal") end
  equal(S.phase, "break", "and a break after it")
  check(zcore.money.get() - had >= 150, "with pay", zcore.money.get() - had)
  check(#bus.errors == 0, "no errors", bus.errors[1])
  P.chopper.state().left = 0                    -- the night's chopper: no need to wait four minutes for it
end)
local C
local function both_in(at) who() stand(a, {X = at.X, Y = at.Y + 40, Z = at.Z}) stand(b, {X = at.X, Y = at.Y - 40, Z = at.Z}) end
wait_for(function() C = P.chopper return C.state() and C.state().phase == "ready" end, 30, "the ring")
step(function() both_in(C.state().at) end)
wait_for(function() return C.state() and C.state().phase == "called" end, 10, "the call")
wait(1)
step(function() equal(D.state().phase, "over", "once it is called, the waves stop coming") end)
wait_for(function() return C.state() and C.state().phase == "boarding" end, 40, "the chopper")
step(function() both_in(C.state().at) end)
wait_for(function() return C.state() and C.state().phase == "leaving" end, 10, "boarding")
wait_for(function() return C.state() == nil and D.state() == nil end, 60, "home, camp packed up")
wait(3)
step(function()
  check(zcore.stands.defs.play_hardware == nil, "the stand is gone")
  equal(mode().SpawningEnabled, true, "the game spawns again")
  check(#bus.errors == 0, "no errors", bus.errors[1])
  P.save.mode = "classic"
end)
