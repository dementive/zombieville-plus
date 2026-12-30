-- Pack play, Sandbag defense: the camp and its stand, buying each thing, the waves and the breaks, walls that hold and give way,
-- the cannon, the zapper and the trap, and everything gone afterwards.
--   python tools/ztest.py run tests/packs/play_sandbag.lua --mode null --start town --timeout 500
local UEHelpers = require("UEHelpers")
local P, D, fit
local function mode() return UEHelpers.GetGameModeBase() end
local function alive() local l = {} for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 2 then l[#l+1] = z end end return l end
local function count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
local function clear_all() for _, z in ipairs(alive()) do zombies.kill(z, "normal") end end
local function item(m, label) for i, e in ipairs(m.items) do if e.label == label then return e, i end end end
local function buy(label)
  local m = D.open()
  local e, i = item(m, label)
  if not e then check(false, label .. " is on the stand") m.close() return end
  m.at = i m.draw() m.pick() m.close()
end
local function put(a, r)                        -- a zombie at this side of the camp
  local c = D.state().camp
  return zombies.spawn("s6", {X = c.X + math.cos(math.rad(a)) * r, Y = c.Y + math.sin(math.rad(a)) * r, Z = c.Z + 60}, {level = 3})
end
local function out(z, a) local c, q = D.state().camp, z:K2_GetActorLocation() return (q.X - c.X) * math.cos(math.rad(a)) + (q.Y - c.Y) * math.sin(math.rad(a)) end

step(function()
  zc_load({"play"}) P = zcore.packs.loaded.play.api D = P.sandbag
  P.powers.chance, P.powers.soda_chance, P.powers.flavor_chance = 0, 0, 0
  P.save.mode, P.save.way, P.save.start = "classic", "stay", "own"
  zombies.define("s6", {base = "Basic", chance = 0, health = 4})
  zc_guns(false)
end)
wait_for(function() return town_ready() end, 60, "town")
wait(3)
step(function()
  local m = P.open()
  local e = item(m, "Sandbag defense")
  check(e and not e.locked, "Sandbag defense can be picked")
  e.pick()
  equal(P.save.mode, "sandbag", "and is")
  m.close()
  local c = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation()
  player():K2_SetActorLocation({X = c.X, Y = c.Y, Z = 90}, false, {}, true)
end)
-- not mission_ready(): that waits for the game to be spawning, which this mode switches off
wait_for(function() return D.state() ~= nil end, 60, "the camp")
step(function() god(true) zc_guns(false) zcore.money.add(5000) end)
wait(8)
step(function()
  local S = D.state()
  equal(S.phase, "break", "the night starts with a break")
  check(zcore.stands.defs.play_hardware ~= nil, "the DEFENSE stand is out")
  equal(mode().SpawningEnabled, false, "the game sends nobody by itself")
  equal(#alive(), 0, "and nobody has come")
  local me = player():K2_GetActorLocation()
  note("camp", string.format("%.0f from the start", zcore.missions.dist(me, S.camp)))
  local ways = 0
  for a = 0, 270, 90 do
    if zcore.missions.clear_line(S.camp, {X = S.camp.X + math.cos(math.rad(a)) * 850, Y = S.camp.Y + math.sin(math.rad(a)) * 850}) then ways = ways + 1 end
  end
  check(ways >= 2, "the camp is open to the zombies", ways)
  note("ways in", tostring(ways))
  note("room", string.format("walls %d, towers %d, traps %d", D.room("wall"), D.room("tower"), D.room("trap")))
  check(D.room("wall") >= 3 and D.room("tower") >= 2 and D.room("trap") >= 3, "the camp has room")
  fit = D.room("wall")
  player():K2_SetActorLocation({X = S.camp.X, Y = S.camp.Y, Z = S.camp.Z + 60}, false, {}, true)      -- walk into the camp
  S.left = 600                                  -- a long break while we shop
  local had = zcore.money.get()
  buy("Sandbags") buy("Sandbags") buy("Ball Cannon") buy("Bug Zapper") buy("Jumbo Mouse Trap")
  equal(count(S.walls), 2, "two walls") equal(count(S.towers), 2, "a cannon and a zapper") equal(count(S.traps), 1, "a trap")
  equal(had - zcore.money.get(), 2 * D.price.wall + D.price.cannon + D.price.zapper + D.price.trap, "paid for")
  for _, w in pairs(S.walls) do check(w.block:IsValid(), "a wall is solid") end
  equal(D.room("wall"), fit - 2, "two fewer walls to fit")
  player():K2_SetActorLocation({X = S.camp.X, Y = S.camp.Y, Z = S.camp.Z + 60}, false, {}, true)
  for _ = 3, fit do D.buy("wall") end
  equal(count(S.walls), fit, "every wall the stand promised goes up")
end)
wait(1)
-- a wall holds them out and wears down (the towers rest while we look)
local towers, snares, side, z1
step(function()
  local S = D.state()
  towers, S.towers = S.towers, {}
  snares, S.traps = S.traps, {}                 -- a trap would get them first
  for a in pairs(S.walls) do side = a break end
  z1 = put(side, D.WALL_AT + 220)
end)
wait(1)
wait(8)
step(function()
  local S = D.state()
  check(z1 and z1.z.ZombieState == 2, "a zombie came")
  check(out(z1.z, side) > D.WALL_AT + 20, "and is stuck outside the wall", math.floor(out(z1.z, side)))
  check(S.walls[side].hp < 95, "wearing it down", math.floor(S.walls[side].hp))
  S.walls[side].hp = 1
end)
wait(4)
step(function()
  local S = D.state()
  check(S.walls[side] == nil, "until it gives way")
  check(out(z1.z, side) < D.WALL_AT - 40, "and they walk in", math.floor(out(z1.z, side)))
  clear_all()
  S.towers, S.traps = towers, snares
end)
wait(2)
-- the trap
local trap_side
step(function() local S = D.state() local t, c = S.towers, nil S.towers = {} towers = t for a in pairs(S.traps) do trap_side = a end local q = S.traps[trap_side].at z1 = zombies.spawn("s6", {X = q.X, Y = q.Y, Z = q.Z + 60}, {level = 3}) end)
wait(5)
step(function()
  local S = D.state()
  check(S.traps[trap_side] and S.traps[trap_side].left < 3, "the trap has snapped", S.traps[trap_side] and S.traps[trap_side].left)
  check(z1.dead or z1.z.ZombieState ~= 2, "on somebody")
  clear_all()
  S.towers = towers
end)
wait(2)
-- the waves
local had
step(function() had = zcore.money.get() buy("Bring them on") end)
wait(.5)
step(function() local S = D.state() equal(S.phase, "wave", "Bring them on starts a wave") equal(S.n, 1, "the first one") end)
wait(14)
step(function()
  local S = D.state()
  note("wave", string.format("%d to come, %d alive, cannon %d balls, zaps %d", S.todo, #alive(), S.towers[next(S.towers)] and S.towers[next(S.towers)].left or -1, count(S.towers)))
  check(S.todo == 0, "the whole bunch has come", S.todo)
  local fired, zapped
  for _, t in pairs(S.towers) do if t.kind == "cannon" then fired = t.left < 80 else zapped = t.left < 24 end end
  check(fired, "the cannon has been throwing balls")
  note("zapper", tostring(zapped))
  check(#bus.errors == 0, "no errors", bus.errors[1])
end)
step(function() clear_all() end)
wait(4)
step(function()
  local S = D.state()
  clear_all()
  equal(S.phase, "break", "a break when the bunch is gone")
  check(zcore.money.get() - had >= 150, "with pay", zcore.money.get() - had)
  equal(mode().SpawningEnabled, false, "still nobody by themselves")
  god(false)
  player():SR_Die()
end)
wait_for(function() return town_ready() end, 60, "home")
wait(3)
step(function()
  check(D.state() == nil, "the camp is packed up")
  check(zcore.stands.defs.play_hardware == nil, "and the stand")
  equal(mode().SpawningEnabled, true, "the game spawns again")
  local left = 0
  for _, a in ipairs(FindAllOf("BP_Blocker_C") or {}) do if a:IsValid() and not a.bActorIsBeingDestroyed and a:GetActorScale3D().Y == 3.8 then left = left + 1 end end
  equal(left, 0, "no walls left behind")
  check(#bus.errors == 0, "no errors", bus.errors[1])
  P.save.mode = "classic"
end)
