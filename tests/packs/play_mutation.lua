-- Pack play, Mutation run: the board, the milestones, the pick screen, every upgrade doing its thing, and everything gone after.
--   python tools/ztest.py run tests/packs/play_mutation.lua --mode null --start town --timeout 500
local P, M, U, W, G
local function alive() local l = {} for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 2 then l[#l+1] = z end end return l end
local function put(d, turned)                  -- a dummy zombie d from the player, turned by so many degrees from where they look
  local p = player()
  local l, yaw = p:K2_GetActorLocation(), math.rad(p:K2_GetActorRotation().Yaw + (turned or 0))
  zombies.spawn("s4", {X = l.X + math.cos(yaw) * d, Y = l.Y + math.sin(yaw) * d, Z = l.Z}, {level = 3})
end
local function clear_all() for _, z in ipairs(alive()) do zombies.kill(z, "normal") end end
local function only(id, n) for k in pairs(M.got) do M.got[k] = nil end if id then for _ = 1, n or 1 do M.give(id) end end end
local function health() local h = 0 for _, z in ipairs(alive()) do h = h + z.ZcoreHealth end return h end
local function where(label)                      -- for the log, when something is off
  local p = player()
  local l, all = p:K2_GetActorLocation(), {}
  for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState > 0 then all[#all+1] = z.ZombieState end end
  note(label, string.format("at %.0f %.0f %.0f health %.0f mission %s zombies %s", l.X, l.Y, l.Z, p.CurrentHealth, tostring(bus.in_mission), table.concat(all, "")))
end
local function item(m, label) for i, e in ipairs(m.items) do if e.label == label then m.at = i return e end end end

step(function()
  local r = zc_load({"play"})
  check(not r.failed.play, "the pack loads", r.failed.play)
  P = zcore.packs.loaded.play.api
  M, U, W, G = P.mutations, P.ultimate, P.powers, P.guns
  W.chance, W.soda_chance, W.flavor_chance = 0, 0, 0
  P.save.mode, P.save.start, P.save.sodas, P.save.ultimate, P.save.flavors, P.save.way, P.save.powers = "classic", "own", "off", "stomp", true, "stay", false
  zombies.define("s4", {base = "Basic", chance = 0})
  zc_guns(false)
end)
wait_for(function() return town_ready() end, 60, "town")
wait(3)

---------------------------------------------------------------- the board
step(function()
  local m = P.open()
  local e = item(m, "Mutation run")
  check(e and not e.locked, "Mutation run can be picked")
  m.pick()
  equal(P.save.mode, "mutation", "and is")
  equal(item(m, "Mutation run").note, "Picked", "it says so")
  check(P.summary():find("Mutation run") ~= nil, "the line under PLAY says so", P.summary())
  m.close()
  local c = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation()
  player():K2_SetActorLocation({X = c.X, Y = c.Y, Z = 90}, false, {}, true)
end)
wait_for(function() return mission_ready() end, 60, "mission")
step(function() god(true) zc_quiet(true) zombies.natural = false end)
wait(3)

local HOME
local function home() player():K2_SetActorLocation(HOME, false, {}, true) end
step(function() local l = player():K2_GetActorLocation() HOME = {X = l.X, Y = l.Y, Z = l.Z} end)

---------------------------------------------------------------- milestones and the screen
step(function()
  check(M.active(), "a mutation night")
  equal(M.next, 12, "the first one is 12 kills away")
  for i = 1, 11 do bus.emit("kill", {z = nil}) end
  equal(M.waiting, 0, "not yet")
  bus.emit("kill", {z = nil})
end)
wait(1.6)
step(function()
  local m = M.menu
  check(m and m.open, "at 12 the screen comes up")
  equal(#m.items, 3, "three to choose from")
  check(m.items[1].label ~= m.items[2].label and m.items[2].label ~= m.items[3].label and m.items[1].label ~= m.items[3].label, "all different")
  check(UEHelpers.GetGameplayStatics():IsGamePaused(player()), "the game stands still")
  equal(M.next, 30, "the next one is further off")
  FIRST = m.items[2].label
  m.at = 2 m.pick()
  check(not m.open, "picking closes it")
end)
wait(.5)
step(function()
  local got, n = nil, 0
  for id, l in pairs(M.got) do got, n = id, n + 1 equal(l, 1, "at level 1") end
  equal(n, 1, "one upgrade")
  equal(got and M.list[got].name, FIRST, "the one picked")
  check(not UEHelpers.GetGameplayStatics():IsGamePaused(player()), "the game goes on")
  for i = 1, 18 do bus.emit("kill", {z = nil}) end
end)
wait(1.6)
step(function() check(M.menu and M.menu.open, "the second one at 30") M.menu.close() end)    -- as with "Surprise me"
wait(.5)
step(function()
  local n = 0 for _, l in pairs(M.got) do n = n + l end
  equal(n, 2, "leaving without picking still gives one")
  only()
  M.next = 1e9                                 -- or the kills below bring up a screen, which stops the game under the test
end)

---------------------------------------------------------------- the upgrades, one by one
-- popcorn: one death hurts the neighbours
local before
step(function() only("popcorn", 3) M.pop_chance[3] = 1 put(500) put(560, 3) put(560, -3) end)
wait(4.5)
step(function()
  local l = alive()
  equal(#l, 3, "three in a huddle")
  before = health() - l[1].ZcoreHealth
  zombies.kill(l[1], "normal")
end)
wait(1.5)
step(function() check(health() < before - 100, "Popcorn hurts the neighbours", math.floor(health()) .. " of " .. math.floor(before)) M.pop_chance[3] = .55 only() clear_all() end)
wait(2)
-- pinball
step(function() only("pinball", 3) put(500) put(560, 20) put(560, -20) put(650) end)
wait(3.5)
step(function() before = health() zombies.kill(alive()[1], "normal") end)
wait(.1)
step(function() check(#M.world().balls >= 1, "a steel ball is off") end)
wait(1.5)
step(function()
  check(health() < before * .5, "it bounces and hurts", math.floor(health()) .. " of " .. math.floor(before))
  equal(#M.world().balls, 0, "and is gone when it is done")
  only() clear_all()
end)
wait(2)
-- flamingos
step(function() only("flamingo", 3) put(180) put(180, 180) end)
wait(5)
step(function()
  local n = 0 for _, b in pairs(M.world().birds) do if b:IsValid() then n = n + 1 end end
  equal(n, 3, "three flamingos")
  check(#alive() == 0 or health() < 300, "they bonk what comes close", #alive() .. " left")
end)
step(function() only() M.world().t = 0 for _, b in pairs(M.world().birds) do b:K2_DestroyActor() end M.world().birds = {} clear_all() end)
wait(2)
-- gnomes
step(function() only("gnome", 1) for i = 1, 10 do bus.emit("kill", {z = player()}) end end)
wait(.3)
step(function() end)
step(function() only("gnome", 1) for i = 1, 10 do put(3000, i * 36) end end)
wait(3.5)
step(function() clear_all() end)                -- ten real kills: a gnome
wait(1.5)
step(function()
  check(#M.world().gnomes >= 1, "ten kills drop a gnome", #M.world().gnomes)
  local g = M.world().gnomes[#M.world().gnomes]
  if g then zombies.spawn("s4", {X = g.at.X + 90, Y = g.at.Y, Z = g.at.Z + 60}, {level = 3}) end
end)
wait(5)
step(function() equal(#M.world().gnomes, 0, "it blew up in a face") equal(#alive(), 0, "and the face is gone") only() end)
wait(2)
-- hot feet
step(function() only("hotfeet", 2) end)
step(function() local p = player() local l = p:K2_GetActorLocation() FROM = l p:K2_SetActorLocation({X = l.X + 200, Y = l.Y, Z = l.Z}, false, {}, true) end)
wait(.3)
step(function()
  check(#M.world().patches >= 1, "fire where you run", #M.world().patches)
  local q = M.world().patches[#M.world().patches]
  zombies.spawn("s4", {X = q.at.X, Y = q.at.Y, Z = q.at.Z + 60}, {level = 3})
end)
wait(2.6)
step(function() M.world().patches[#M.world().patches+1] = {at = {X = alive()[1] and alive()[1]:K2_GetActorLocation().X or 0, Y = alive()[1] and alive()[1]:K2_GetActorLocation().Y or 0, Z = 0}, left = 3, lick = 0} before = health() end)
wait(1)
step(function() check(health() < before, "it burns them", math.floor(health()) .. " of " .. math.floor(before)) only() M.world().patches = {} clear_all() end)
wait(2)
-- cold shoulder
step(function() only("chill", 3) put(350) end)
wait(3.8)
step(function()
  local z = alive()[1]
  check(z and math.abs(z.CustomTimeDilation - .3) < .01, "slow motion near you", z and z.CustomTimeDilation)
  player():K2_SetActorLocation({X = z:K2_GetActorLocation().X + 1500, Y = z:K2_GetActorLocation().Y, Z = 90}, false, {}, true)
  FAR_ONE = z
end)
wait(.6)
step(function() equal(FAR_ONE.CustomTimeDilation, 1, "and normal again further off") only() clear_all() home() end)
wait(2)
-- sneeze
step(function() only("sneeze", 3) M.world().sneeze = 30 put(280) put(280, 180) end)
wait(3.5)
step(function() for _, z in ipairs(alive()) do D = D or {} D[#D+1] = {z = z, at = z:K2_GetActorLocation()} end M.world().sneeze = 0 end)
wait(.6)
step(function()
  local p, out = player():K2_GetActorLocation(), 0
  for _, e in ipairs(D or {}) do
    local q = e.z:K2_GetActorLocation()
    if (q.X - p.X) ^ 2 + (q.Y - p.Y) ^ 2 > (e.at.X - p.X) ^ 2 + (e.at.Y - p.Y) ^ 2 + 100 ^ 2 then out = out + 1 end
  end
  check(D and out == #D, "a sneeze blows them away", out .. " of " .. #(D or {}))
  check(M.world().sneeze > 5, "and it takes a while for the next")
  only() clear_all()
end)
wait(2)
-- vampire, goblin, tips
step(function()
  where("before the snack")
  god(false) only("vampire", 3) player().CurrentHealth = 100 bus.emit("kill", {z = player()})
  equal(math.floor(player().CurrentHealth), 107, "a kill is a snack")     -- at once: nothing else gets a say
  god(true) only()
end)
step(function()
  only("goblin", 3) player():SR_ReadyWeapon(0)
end)
wait(1)
step(function()
  local w = G.at(player(), G.held(player()))
  w.CurrentAmmo = 10
  bus.emit("kill", {z = player()})
  check(w.CurrentAmmo > 10, "a kill puts bullets back", w.CurrentAmmo)
  only("tips", 2)
  local had = zcore.money.get()
  bus.emit("kill", {z = player()})
  equal(zcore.money.get() - had, 6, "the tip")
  only()
end)
-- linebacker needs a real sprint: play_mutation_sprint.lua
wait(2)
-- bubble wrap
step(function() god(false) only("bubble", 1) end)
wait(.3)
step(function() player().CurrentHealth = player().MaxHealth - 80 end)
wait(.3)
step(function() equal(math.floor(player().CurrentHealth), math.floor(player().MaxHealth), "the bubble takes the bite") player().CurrentHealth = player().MaxHealth - 80 end)
wait(.3)
step(function() check(player().CurrentHealth < player().MaxHealth - 40, "but not the next one") god(true) only() end)
-- lucky duck and short fuse
step(function()
  M.give("lucky") M.give("fuse")
  equal(W.luck, 2, "drops twice as often")
  equal(U.need, 30, "the move charges faster")
  equal(M.give("fuse") and M.give("fuse"), true, "up to three times")
  equal(M.give("fuse"), false, "and no more")
  P.rules.ultimate = "off"
  for _ = 1, 40 do for _, id in ipairs(M.offer()) do if id == "fuse" then FUSE_OFFERED = true end end end
  check(not FUSE_OFFERED, "no fuse without an ultimate move")
  P.rules.ultimate = "stomp"
  M.give("flamingo") M.give("chill")
end)
wait(1)

---------------------------------------------------------------- and it is all taken away
step(function() M.next = M.kills + 1 bus.emit("kill", {z = player()}) end)
wait(1.6)
step(function()
  check(M.menu and M.menu.open, "a screen is up")
  BIRDS = {} for _, b in pairs(M.world().birds) do BIRDS[#BIRDS+1] = b end
  bus.emit("mission_end")
  check(not M.menu or not M.menu.open, "the end of a mission closes it")
  local n = 0 for _ in pairs(M.got) do n = n + 1 end
  equal(n, 0, "the upgrades are gone")
  equal(W.luck, 1, "drops as usual")
  equal(U.need, 40, "the move as usual")
  check(not UEHelpers.GetGameplayStatics():IsGamePaused(player()), "and the game runs")
end)
wait(.5)
step(function()
  local left = 0 for _, b in ipairs(BIRDS) do if b:IsValid() and not b.bActorIsBeingDestroyed then left = left + 1 end end
  check(#BIRDS > 0 and left == 0, "the flamingos have flown", left .. " of " .. #BIRDS)
end)
step(function() P.rules.mode = "classic" for i = 1, 40 do bus.emit("kill", {z = player()}) end end)
wait(1.5)
step(function()
  check(not (M.menu and M.menu.open), "no mutations in a Classic night")
  check(#bus.errors == 0, "no errors", bus.errors[1])
end)
