-- Pack play, Mutation run in pictures: the board, the pick screen, and the upgrades at work.
--   python tools/ztest.py run tests/packs/play_show4.lua --mode hidden --start town --timeout 450
local P, M, G
local H = require("UEHelpers")
local function slow(x) H.GetGameplayStatics():SetGlobalTimeDilation(H.GetWorld(), x) end
local function alive() local l = {} for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 2 then l[#l+1] = z end end return l end
local function put(d, turned)
  local p = player()
  local l, yaw = p:K2_GetActorLocation(), math.rad(p:K2_GetActorRotation().Yaw + (turned or 0))
  zombies.spawn("s4", {X = l.X + math.cos(yaw) * d, Y = l.Y + math.sin(yaw) * d, Z = l.Z}, {level = 3})
end
local function clear_all() for _, z in ipairs(alive()) do zombies.kill(z, "normal") end end
local function only(id, n) for k in pairs(M.got) do M.got[k] = nil end if id then for _ = 1, n or 1 do M.give(id) end end end

step(function()
  zc_load({"couch", "play"})
  P = zcore.packs.loaded.play.api
  M, G = P.mutations, P.guns
  P.powers.chance, P.powers.soda_chance, P.powers.flavor_chance = 0, 0, 0
  P.save.mode, P.save.start, P.save.sodas, P.save.ultimate, P.save.way, P.save.powers = "mutation", "own", "off", "stomp", "stay", false
  zombies.define("s4", {base = "Basic", chance = 0})
  zc_guns(false) god(true)
end)
wait_for(function() return town_ready() end, 60, "town")
wait(3)
step(function() P.open() end) wait(1) shot("board_mode")
step(function() P.menu.close() local c = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation() player():K2_SetActorLocation({X = c.X, Y = c.Y, Z = 90}, false, {}, true) end)
wait_for(function() return mission_ready() end, 50, "mission")
step(function() god(true) zc_quiet(true) zombies.natural = false end)
wait(4) shot("start")
local home
step(function() local l = player():K2_GetActorLocation() home = {X = l.X, Y = l.Y, Z = l.Z} end)
local function back() step(function() player():K2_SetActorLocation(home, false, {}, true) end) wait(1) end
step(function() M.got = {pinball = 1} M.waiting = 1 end)
wait(1.8) shot("pick")
step(function() M.menu.at = 3 M.menu.draw() end) wait(.6) shot("pick_third")
step(function() M.menu.at = 1 M.menu.pick() M.next = 1e9 end)                  -- no more screens in the way of the pictures
wait(.4) shot("picked")
wait(2)

step(function() only("flamingo", 3) M.world().t = 0 end)
wait(1.5) shot("flamingos")
step(function() put(230) put(240, 120) put(240, 240) end)
wait(3.6) shot("flamingos_bonk")
step(function() only() for _, b in pairs(M.world().birds) do b:K2_DestroyActor() end M.world().birds = {} clear_all() end)
wait(2)

step(function() only("gnome") for i = 1, 10 do M.world().gnome_kills = 9 end end)
step(function() bus.emit("kill", {z = player()}) end)
wait(.3)
step(function() local l = player():K2_GetActorLocation() player():K2_SetActorLocation({X = l.X + 260, Y = l.Y, Z = l.Z}, false, {}, true) end)
wait(1.5) shot("gnome")
step(function() local g = M.world().gnomes[1] zombies.spawn("s4", {X = g.at.X + 100, Y = g.at.Y, Z = g.at.Z + 60}, {level = 3}) end)
wait_for(function() if #M.world().gnomes == 0 then slow(.1) return true end end, 8, "the bang")
wait(1) shot("gnome_bang")
step(function() slow(1) only() clear_all() end)
wait(2)

step(function() only("hotfeet", 3) end)
for i = 1, 8 do
  step(function() local l = player():K2_GetActorLocation() player():K2_SetActorLocation({X = l.X - 125, Y = l.Y + (i > 4 and 60 or 0), Z = l.Z}, false, {}, true) end)
  wait(.15)
end
wait(.4) shot("hot_feet")
step(function() only() M.world().patches = {} end)
wait(4)

back()
step(function() only("pinball", 3) for i = 1, 4 do put(320 + 90 * i, -40 + i * 22) end end)
wait(3.6)
step(function() slow(.08) zombies.kill(alive()[1], "normal") end)
wait(3) shot("pinball")
step(function() slow(1) only() clear_all() end)
wait(2)

back()
step(function() only("popcorn", 3) M.pop_chance[3] = 1 put(330) put(380, 8) put(380, -8) put(430) end)
wait(4)
step(function() slow(.1) zombies.kill(alive()[1], "normal") end)
wait(4) shot("popcorn")
step(function() slow(1) M.pop_chance[3] = .55 only() clear_all() end)
wait(2)

step(function() only("chill", 3) for i = 1, 4 do put(330, i * 90) end end)
wait(4.5) shot("cold")
step(function() only() for _, z in pairs(M.world().chilled) do z.CustomTimeDilation = 1 end clear_all() end)
wait(2)

step(function() only("sneeze", 3) M.world().sneeze = 30 for i = 1, 6 do put(280, i * 60) end end)
wait(3.6)
step(function() slow(.1) M.world().sneeze = 0 end)
wait(1.5) shot("sneeze")
step(function() slow(1) only() clear_all() end)
wait(2)

-- linebacker is not here: it needs a real sprint, which only works in a short run (play_mutation_sprint.lua)
step(function() check(#bus.errors == 0, "no errors", bus.errors[1]) end)
