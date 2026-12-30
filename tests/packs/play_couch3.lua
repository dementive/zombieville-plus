-- Pack play, step 3 with two players: both start with a bat, what player 1 buys both get, the moves go from both, a can is
-- its finder's, a downed player loses their sodas and keeps none when helped up, and each gets their own guns back.
--   python tools/ztest.py run tests/packs/play_couch3.lua --mode null --start town --timeout 400
local K, P, S, U, W, G, a, b
local mine = {}
local function who() local _, ps, here = K.all() a, b = ps[1], ps[2] return here end
local function stand(p, at) p:K2_SetActorLocation({X = at.X, Y = at.Y, Z = (at.Z or 0) + 90}, false, {}, true) end
local function guns(p) local l = {} for i = 0, 3 do l[#l+1] = G.enum(p, i) end return table.concat(l, ",") end
local function alive() local l = {} for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 2 then l[#l+1] = z end end return l end
local function near(p, d, turned)
  local l = p:K2_GetActorLocation()
  local r = math.rad(turned or 0)
  zombies.spawn("s3", {X = l.X + math.cos(r) * d, Y = l.Y + math.sin(r) * d, Z = l.Z}, {level = 3})
end
local function clear_all() for _, z in ipairs(alive()) do zombies.kill(z, "normal") end end

step(function()
  zc_load({"couch", "play"})
  K, P = zcore.packs.loaded.couch.api, zcore.packs.loaded.play.api
  S, U, W, G = P.sodas, P.ultimate, P.powers, P.guns
  W.chance, W.soda_chance, W.flavor_chance = 0, 0, 0
  P.save.start, P.save.sodas, P.save.ultimate, P.save.flavors, P.save.way, P.save.powers = "bat", "machines", "stomp", true, "stay", false
  zombies.define("s3", {base = "Basic", chance = 0})
  zc_guns(false)
  HEAL = true
  bus.every(.1, function() if HEAL and who() and not b.IsDead then b.CurrentHealth = b.MaxHealth end end)
  K.join()
end)
wait_for(function() return K.on and who() ~= nil and town_ready() end, 60, "both in town")
wait(4)
step(function()
  who() mine.a, mine.b, mine.health = guns(a), guns(b), b.MaxHealth
  local c = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation()
  stand(a, {X = c.X, Y = c.Y + 50}) stand(b, {X = c.X, Y = c.Y - 50})
end)
wait_for(function() return mission_ready() end, 50, "mission")
step(function() god(true) zc_quiet(true) zombies.natural = false end)
wait(5)
step(function()
  who()
  equal(guns(a), "4,0,0,0", "player 1 has a bat") equal(guns(b), "4,0,0,0", "player 2 has a bat")
  zcore.money.add(5000)
  local m = P.shops.open_guns() m.at = 1 m.draw() m.pick() m.close()
  m = P.shops.open_sodas() m.at = 1 m.draw() m.pick() m.close()
end)
wait(1.5)
step(function()
  who()
  equal(G.enum(a, 1), 1, "player 1 got the pistol") equal(G.enum(b, 1), 1, "and so did player 2")
  check(S.has(a, "gulp") and S.has(b, "gulp"), "one soda bought, both drank")
  U.charge = U.need
  stand(b, zcore.missions.spot{min = 1300, max = 1900, clear = 250})            -- well out of reach of player 1's stomp
end)
wait(1)
step(function() who() near(a, 300, 0) near(a, 300, 180) near(b, 300, 90) end)
wait(3.5)
step(function()
  who()
  local function by(p) local n = 0 for _, z in ipairs(alive()) do if zcore.missions.dist(p:K2_GetActorLocation(), z:K2_GetActorLocation()) < 600 then n = n + 1 end end return n end
  check(by(a) > 0 and by(b) > 0, "zombies by each of them", by(a) .. " and " .. by(b))
  U.fire()
end)
wait(1)
step(function() equal(#alive(), 0, "the stomp goes off around each of them") end)

-- a can is for whoever walks into it
step(function() who() local at = b:K2_GetActorLocation() W.spawn("zoomy", {X = at.X + 300, Y = at.Y, Z = at.Z - 90}) end)
wait(.5)
step(function() who() stand(b, W.lying().at) end)
wait(1)
step(function() who() check(S.has(b, "zoomy") and not S.has(a, "zoomy"), "player 2 drank it, player 1 did not") end)

-- down and up again: the sodas are gone
step(function() who() HEAL = false god(false) b.CurrentHealth = 1 zcore.danger.grace(0) zcore.danger.hurt(b, 100) god(true) end)
wait(1)
step(function() who() check(b.IsDead, "player 2 is down") check(not S.has(b, "gulp") and not S.has(b, "zoomy"), "and has lost the sodas") check(S.has(a, "gulp"), "player 1 keeps theirs") end)
step(function() god(false) HEAL = false who() a:SR_Die() end)
wait_for(function() return in_town() and who() and not a.IsDead and not b.IsDead end, 60, "home")
wait(5)
step(function()
  who()
  equal(guns(a), mine.a, "player 1 has their own guns again") equal(guns(b), mine.b, "player 2 too")
  equal(math.floor(b.MaxHealth), math.floor(mine.health), "health as before")
  check(#bus.errors == 0, "no errors", bus.errors[1])
end)
