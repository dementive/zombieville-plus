-- Pack play: the PLAY board, the four power-ups, and a whole escape by chopper with the next mission after it.
--   python tools/ztest.py run tests/packs/play.lua --mode null --start mission --timeout 400
local P, C, W
local died, escaped, paid = 0, 0, 0
local function alive()
  local l = {} for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 2 then l[#l+1] = z end end return l
end
local function item(label) for i, e in ipairs(P.menu.items) do if e.label == label then P.menu.at = i return e end end end
local function stand_in(at) local p = player() p:K2_SetActorLocation({X = at.X, Y = at.Y, Z = (at.Z or 0) + 90}, false, {}, true) end

step(function()
  local r = zc_load({"frost", "jobs", "couch", "play"})
  check(not r.failed.play, "the pack loads", r.failed.play)
  P = zcore.packs.loaded.play.api C, W = P.chopper, P.powers
  C.minutes, C.hold = .05, 9                   -- the ring after 3 seconds, a short wait for the chopper
  W.chance, W.soda_chance, W.flavor_chance = 0, 0, 0    -- drops only when the test asks
  bus.on("player_died", function() died = died + 1 end)
  bus.on("play_escaped", function(n) escaped, paid = escaped + 1, n end)
end)
wait_for(function() return bus.in_mission end, 8, "mission")
step(function() god(true) zc_guns(false) end)

---------------------------------------------------------------- the board
step(function()
  check(zcore.stands.defs.maps.open == P.open, "the old map board opens PLAY")
  local m = P.open()
  check(m.open and #m.items == 4, "four modes on the first page", #m.items)
  check(item("Sandbag defense") and not item("Sandbag defense").locked and not item("One-type madness").locked, "every mode can be picked")
  m.set_tab(2) check(#P.menu.items >= 2, "maps are listed")
  m.set_tab(3)
  equal(P.save.way, "chopper", "chopper is on to begin with")
  local e = item("Way out") e.turn(e, P.menu, 1) equal(P.save.way, "stay", "way out switched")
  P.menu.refresh() e = item("Way out") e.turn(e, P.menu, 1) equal(P.save.way, "chopper", "and back")
  P.menu.refresh() e = item("Chopper comes after") local was = P.save.after e.turn(e, P.menu, 1) check(P.save.after ~= was, "minutes change")
  P.save.after = 4
  P.menu.refresh() e = item("Power-ups") e.pick(e, P.menu) equal(P.save.powers, false, "power-ups off") P.save.powers = true
  m.set_tab(4) check(item("Players") ~= nil, "players are on the team page")
  m.set_tab(5) check(item("Gun mastery") ~= nil and item("Biscuit") ~= nil, "a page for what has been earned")
  m.set_tab(6) check(#P.menu.items >= 10, "challenges are listed", #P.menu.items)
  local first = P.menu.items[1] first.pick(first, P.menu) check(P.summary():find("1 challenge"), "the top line counts it", P.summary())
  P.menu.refresh() first = P.menu.items[1] first.pick(first, P.menu)
  P.menu.close()
end)
wait(1)

---------------------------------------------------------------- power-ups
step(function() zombies.natural = false zc_quiet(true) end) wait(2)
step(function() for i = 1, 6 do zombies.define("play_dummy", {base = "Basic", chance = 0}) zombies.spawn("play_dummy", zc_ahead(700 + 60 * i, -300 + 110 * i), {level = 3}) end end)
wait(3.5)
step(function()
  note("zombies for coffee", #alive())
  local z = alive()[1]
  note("health before", z and z.ZcoreHealth or -1)
  W.take("coffee")
end)
wait(1)
step(function()
  local most = 0 for _, z in ipairs(alive()) do most = math.max(most, z.ZcoreHealth) end
  check(#alive() > 0 and most <= 1, "angry coffee: everybody has 1 health", most)
  W.take("button")
end)
wait(2.5)
step(function() equal(#alive(), 0, "big red button: nobody is left") end)
step(function()
  player().EquippedWeapons:ForEach(function(_, w) w = w:get() if w:IsValid() then w.CurrentAmmo = 1 end end)
  W.take("ammo")
  local full = true
  player().EquippedWeapons:ForEach(function(_, w) w = w:get() if w:IsValid() and w.CurrentAmmo ~= w.MaxAmmo then full = false end end)
  check(full, "full pockets: every gun is full")
  zc_guns(false)
end)
local before
step(function() W.take("coupon") end) wait(.3)
step(function() before = zcore.money.get() zcore.money.add(100) end) wait(.5)
step(function() equal(zcore.money.get() - before, 200, "double coupon: 100 counts as 200") end)
-- a drop on the ground is picked up by walking into it
step(function() local at = zc_ahead(500) W.spawn("ammo", {X = at.X, Y = at.Y, Z = at.Z - 90}) check(W.lying() ~= nil, "a drop lies there") end)
wait(1)
step(function() stand_in(W.lying().at) end) wait(.6)
step(function() check(W.lying() == nil, "walked into it: taken") end)
-- and a kill can leave one
step(function() W.chance = 1 zombies.spawn("play_dummy", zc_ahead(600, 100), {level = 3}) end) wait(3.5)
step(function() W.chance = 1 local z = alive()[1] if z then zombies.kill(z, "normal") end end) wait(1)
step(function() check(W.lying() ~= nil, "a dead zombie can leave a drop") W.chance = 0 end)

---------------------------------------------------------------- the escape
wait_for(function() return C.state() and C.state().phase == "ready" end, 30, "the ring")
step(function() check(C.state().at ~= nil, "the ring has a place") stand_in(C.state().at) end)
wait_for(function() return C.state() and C.state().phase == "called" end, 8, "the call")
wait_for(function() return C.state() and C.state().phase == "boarding" end, 20, "the chopper")
step(function()
  check(C.state().heli and C.state().heli.actor:IsValid(), "the chopper is there")
  before = zcore.money.get()
  stand_in(C.state().at)
end)
wait_for(function() return C.state() and C.state().phase == "leaving" end, 8, "boarding")
wait_for(function() return C.state() == nil end, 30, "home")
wait(2)
step(function()
  local p, g = player(), UEHelpers.GetGameModeBase()
  equal(g.CurrentGamePhase, 0, "the mission is over")
  check(not p.IsDead and not p.IsAGhost, "the player is alive in town")
  check(p:GetDistanceTo(FindFirstOf("BP_MissionStartCircle_C")) < 4000, "and really in town")
  check(not p.bHidden, "and can be seen")
  check(not p.allInputLocked, "and can move")
  equal(died, 0, "no pack was told of a death")
  equal(escaped, 1, "one escape")
  check(paid > 0 and zcore.money.get() - before >= paid, "the bonus was paid", paid)
  note("bonus", paid)
end)
local from
step(function() from = player():K2_GetActorLocation() end)
step(function() player():K2_AddActorWorldOffset({X = 0, Y = 0, Z = 5}, false, {}, true) end)

---------------------------------------------------------------- and once more
step(function() zombies.natural = true zc_quiet(false) C.minutes = .05 god(false) end)
step(function() local a = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation() stand_in({X = a.X - 260, Y = a.Y, Z = player():K2_GetActorLocation().Z - 90}) end)
wait(.6)
step(function() local a = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation() stand_in({X = a.X, Y = a.Y, Z = player():K2_GetActorLocation().Z - 90}) end)
wait_for(function() return bus.in_mission end, 40, "the next mission")
step(function() god(true) check(player().CharacterMovement.MovementMode == 1, "walking again", player().CharacterMovement.MovementMode) end)
wait_for(function() return C.state() and C.state().phase == "ready" end, 30, "the ring again")
-- and dying after all still works as before
step(function() god(false) player().CurrentHealth = 0 player():SR_Die() end) wait(2)
step(function() equal(died, 1, "a real death is still a death") check(C.state() == nil, "and takes the chopper with it") end)
step(function() check(#bus.errors == 0, "no errors", bus.errors[1]) end)
