-- Pack play, Mutation run with two players on one screen: the screen stops the time for both, and both get what is picked.
--   python tools/ztest.py run tests/packs/play_mutation_couch.lua --mode null --start town --timeout 400
local K, P, M, a, b
local H = require("UEHelpers")
local function who() local _, ps, here = K.all() a, b = ps[1], ps[2] return here end
local function stand(p, at) p:K2_SetActorLocation({X = at.X, Y = at.Y, Z = (at.Z or 0) + 90}, false, {}, true) end
local function alive() local l = {} for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 2 then l[#l+1] = z end end return l end
local function paused() return H.GetGameplayStatics():IsGamePaused(a) end
local function only(id, n) for k in pairs(M.got) do M.got[k] = nil end if id then for _ = 1, n or 1 do M.give(id) end end end
local function count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end

step(function()
  zc_load({"couch", "play"})
  K, P = zcore.packs.loaded.couch.api, zcore.packs.loaded.play.api
  M = P.mutations
  P.powers.chance, P.powers.soda_chance, P.powers.flavor_chance = 0, 0, 0
  P.save.mode, P.save.start, P.save.sodas, P.save.ultimate, P.save.way = "mutation", "own", "found", "stomp", "stay"
  zombies.define("s4", {base = "Basic", chance = 0})
  zc_guns(false)
  HEAL = true
  bus.every(.1, function() if HEAL and who() and not b.IsDead then b.CurrentHealth = math.max(b.CurrentHealth, 50) end end)
  K.join()
end)
wait_for(function() return K.on and who() ~= nil and town_ready() end, 60, "both in town")
wait(4)
step(function()
  who()
  local c = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation()
  stand(a, {X = c.X, Y = c.Y + 50}) stand(b, {X = c.X, Y = c.Y - 50})
end)
wait_for(function() return mission_ready() end, 50, "mission")
step(function() god(true) zc_quiet(true) zombies.natural = false end)
wait(5)

step(function() who() M.next = M.kills + 1 bus.emit("kill", {z = a}) end)
wait_for(function() return M.menu ~= nil end, 10, "the screen comes up")
wait(.3)
step(function() who() check(paused(), "time stands still for both") M.next = 1e9 M.menu.at = 1 M.menu.pick() end)
wait(.5)
step(function()
  who()
  local n = 0 for _ in pairs(M.got) do n = n + 1 end
  equal(n, 1, "one pick for the team") check(not paused(), "and time runs again")
  only("flamingo", 1)
end)
wait(.5)
step(function() equal(count(M.world().birds), 2, "a flamingo each") only("gnome", 3) M.world().gnome_kills = 5 bus.emit("kill", {z = a}) end)
wait(.2)
step(function() equal(#M.world().gnomes, 2, "and a gnome each") only("vampire", 3) who() a.CurrentHealth, b.CurrentHealth = 100, 100 god(false) bus.emit("kill", {z = a})
  equal(math.floor(a.CurrentHealth), 107, "a snack for player 1") equal(math.floor(b.CurrentHealth), 107, "and for player 2") god(true) end)
step(function() only("hotfeet", 1) who() stand(a, {X = a:K2_GetActorLocation().X + 200, Y = a:K2_GetActorLocation().Y, Z = a:K2_GetActorLocation().Z - 90}) end)
wait(.4)
step(function() who() stand(a, {X = a:K2_GetActorLocation().X + 200, Y = a:K2_GetActorLocation().Y, Z = a:K2_GetActorLocation().Z - 90})
  stand(b, {X = b:K2_GetActorLocation().X, Y = b:K2_GetActorLocation().Y + 250, Z = b:K2_GetActorLocation().Z - 90}) end)
wait(.4)
step(function() check(#M.world().patches >= 2, "fire behind both", #M.world().patches) only("chill", 3) end)
step(function() who() for _, p in ipairs({a, b}) do local l = p:K2_GetActorLocation() zombies.spawn("s4", {X = l.X + 300, Y = l.Y, Z = l.Z}, {level = 3}) end end)
wait(4)
step(function()
  local n = 0 for _, z in ipairs(alive()) do if z.CustomTimeDilation < 1 then n = n + 1 end end
  check(n > 0 and n == #alive(), "slow near either of them", n .. " of " .. #alive())
  only() for _, z in ipairs(alive()) do zombies.kill(z, "normal") end
end)
wait(1)
step(function() M.next = M.kills + 1 bus.emit("kill", {z = a}) end)
wait_for(function() return M.menu ~= nil end, 10, "a second screen")
step(function() M.next = 1e9 M.menu.at = 1 M.menu.pick() end)
wait(.5)
step(function() check(not paused(), "time runs after the second pick too") who() HEAL = false god(false) b.CurrentHealth = 1 zcore.danger.grace(0) zcore.danger.hurt(b, 100) god(true) end)
wait(1)
step(function() who() check(b.IsDead, "player 2 is down") only("flamingo", 1) end)
wait(.5)
step(function() check(#bus.errors == 0, "no errors with one player down", bus.errors[1]) who() god(false) a:SR_Die() end)
wait_for(function() return in_town() and who() and not a.IsDead and not b.IsDead end, 60, "home")
wait(3)
step(function()
  who()
  check(M.menu == nil and not paused() and next(M.got) == nil, "all gone at home, nothing left open")
  equal(P.ultimate.need, P.ultimate.base, "the move charges as always")
  check(#bus.errors == 0, "no errors", bus.errors[1])
end)
