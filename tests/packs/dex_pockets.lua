-- Moving one of Dex's guns between pockets, and leaving it at home, hands the own gun back at once.
--   python tools/ztest.py run tests/packs/dex_pockets.lua --mode null --start mission --timeout 150
assert(loadfile(ZMOD .. "/tests/dex_kit.lua", "t", _ENV))()
local own = {}
local function enum(i) return player().EquippedWeapons[i].MyEnum end
dex_start()
step(function()
  own = {enum(1), enum(2), player().EquippedWeapons[1].MaxAmmo}
  zcore.dex.carry("chrono", 1)
end)
wait(1)
step(function() equal(enum(1), 28, "in slot 1") zcore.dex.carry("chrono", 2) end)
wait(1)
step(function()
  equal(enum(1), own[1], "slot 1 has the own gun again")
  equal(player().EquippedWeapons[1].MaxAmmo, own[3], "with its own ammo")
  check(not player().EquippedWeapons[1].RHandMesh.bHiddenInGame, "and it can be seen")
  equal(zcore.dex.holding(player(), 1), "chrono", "ours moved to slot 2")
  zcore.dex.carry("chrono", 2)
end)
wait(1)
step(function() equal(zcore.dex.holding(player(), 1), "chrono", "same pocket twice keeps it") zcore.dex.carry("chrono", 0) end)
wait(1)
step(function()
  equal(enum(2), own[2], "left at home: the own gun is back")
  equal(zcore.dex.holding(player(), 1), nil, "nothing of ours left")
  check(next(zcore.bus.errors) == nil, "no errors", next(zcore.bus.errors))
end)
