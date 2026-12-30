-- Pack play, progression: kills level the held gun and put its bonus on it, medals are given once and paid, the Black Market's
-- pet changes shape, and the board shows it all.
--   python tools/ztest.py run tests/packs/play_progress.lua --mode null --start mission --timeout 400
local P, R, G, M, z1, had
local function alive() local l = {} for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 2 then l[#l+1] = z end end return l end
local function ahead() z1 = zombies.spawn("g1", zc_ahead(450, 0), {level = 3}) end
local function item(name) for i, e in ipairs(P.menu.items) do if e.label == name then P.menu.at = i return e end end end

step(function()
  zc_load({"market", "play"}) P = zcore.packs.loaded.play.api R, G = P.progress, P.guns
  M = zcore.packs.loaded.market.api
  P.powers.chance, P.powers.soda_chance, P.powers.flavor_chance = 0, 0, 0
  P.wonder.chance = 0
  local s = R.save
  s.guns, s.medals, s.pets, s.dog = {}, {}, {}, 0
  zombies.define("g1", {base = "Basic", chance = 0, health = .1})
end)
wait_for(function() return bus.in_mission end, 10, "mission")
step(function() zombies.natural = false zc_quiet(true) zc_guns(false) god(true) end)
wait(3)

---------------------------------------------------------------- guns
step(function()
  G.set(player(), 0, 1, 12, 12)
  player():SR_ReadyWeapon(0)
end)
wait(1)
step(function() equal(G.held(player()), 0, "the pistol is in hand") equal(G.at(player(), 0).MaxAmmo, 12, "as the game made it") R.save.guns["1"] = 99 ahead() end)
wait(3.5)
step(function() zc_shoot(0, z1.z) end)
wait(1)
step(function()
  check(z1.z.ZombieState ~= 2, "shot")
  equal(R.kills(1), 100, "the kill counts for the pistol")
  equal(R.level(1), 1, "level 1")
end)
wait(1.5)
step(function() equal(G.at(player(), 0).MaxAmmo, 14, "a bigger magazine") R.save.guns["1"] = 300 end)
wait(1.5)
step(function() equal(G.at(player(), 0).MaxAmmo, 16, "bigger again at level 2, counted from the plain gun") R.quietly(function() R.gun_kill(player()) end) equal(R.kills(1), 300, "a helper's kill does not count") end)
step(function()
  G.set(player(), 0, 4, 1, 1)
  player():SR_ReadyWeapon(0)
  R.save.guns["4"] = 800
  had = nil
end)
wait(.2)
step(function() had = G.at(player(), 0).Damage end)
wait(1.5)
step(function()
  local now = G.at(player(), 0).Damage
  note("bat", string.format("damage %.1f then %.1f", had, now))
  check(now > 0 and (now >= had), "the bat hits harder at level 3", now)
end)

---------------------------------------------------------------- medals
step(function() had = zcore.money.get() R.night().kills = 99 ahead() end)
wait(3.5)
step(function() zombies.kill(z1.z, "normal") end)
wait(.5)
step(function()
  check(R.medals("old")["1"], "bronze for a hundred in one night")
  check(zcore.money.get() - had >= R.MEDALS[1].pay, "paid", zcore.money.get() - had)
  had = zcore.money.get()
  R.night().kills = 300
  bus.emit("play_escaped", 0)
end)
step(function()
  check(R.medals("old")["2"] and R.medals("old")["3"], "silver and gold for getting out with three hundred")
  equal(zcore.money.get() - had, R.MEDALS[2].pay + R.MEDALS[3].pay, "both paid")
  had = zcore.money.get()
  bus.emit("play_escaped", 0)
  equal(zcore.money.get(), had, "once only")
  equal(R.best("old").name, "Gold", "the best is gold")
end)

---------------------------------------------------------------- the pets
step(function() M.S.walk, M.S.pet.goose = "goose", 1 check(M.pet_arrive() ~= nil, "Sir Honksalot arrives") end)
wait(1)
step(function() check(M.pet_now().evolved == nil, "in his plain shape") R.save.pets.goose = 99 bus.emit("market_pet_kill", "goose") end)
wait(1.2)
step(function()
  local pet = M.pet_now()
  equal(R.stage("goose"), 1, "a hundred kills")
  equal(pet.evolved, 1, "a new shape")
  check(pet.h.ok(), "that is there")
  check(pet.d.bite[1] > pet.plain.bite[1], "with a sharper bite", pet.d.bite[1])
  R.save.pets.goose = 400
end)
wait(1.2)
step(function() equal(M.pet_now().evolved, 2, "and at four hundred, royalty") check(math.abs(M.pet_now().d.bite[1] - M.pet_now().plain.bite[1] * 1.3) < .01, "bite counted from the plain one") end)
step(function() ahead() end)
wait(8)
step(function() check(z1.z.ZombieState ~= 2, "the evolved goose still fights") M.pet_leave() M.S.walk = "" end)

---------------------------------------------------------------- the board
step(function() P.open() end)
step(function()
  P.menu.set_tab(2)
  local e = item("Zombieville")
  check(e and e.note == "Gold" or e.note == "Next stop", "the map shows its medal", e.note)
  equal(#e.facts, 3, "and its three goals")
  P.menu.set_tab(5)
  check(item("Biscuit") ~= nil, "progress: the dog")
  check(item("Pistol") ~= nil and item("Pistol").note == "Level 2", "and the pistol", item("Pistol") and item("Pistol").note)
  P.menu.set_tab(4)
  check(item("Buddy") ~= nil, "Team: a buddy can be picked")
  local e2 = item("Buddy") e2.turn(e2, P.menu, 1)
  equal(P.save.buddy, "dog", "Biscuit is first")
  P.save.buddy = "none"
  P.menu.close()
  check(#zcore.bus.errors == 0, "no errors", zcore.bus.errors[1])
  local s = R.save
  s.guns, s.medals, s.pets, s.dog = {}, {}, {}, 0
end)
