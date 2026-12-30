-- Equipping one of Dex's guns must not leave anything lying on the ground.
--   python tools/ztest.py run tests/packs/dex_drop.lua --mode null --start mission --timeout 150
assert(loadfile(ZMOD .. "/tests/dex_kit.lua", "t", _ENV))()
local function count() local n = 0 for _, x in ipairs(FindAllOf("BP_WeaponPickup_C") or {}) do if x:IsValid() and not x.bHidden and x:K2_GetActorLocation().Z > -5000 then n = n + 1 end end return n end
local before
dex_start()
step(function() before = count() dex_gun("chrono") end)
wait(1.5)
step(function() equal(count(), before, "nothing dropped when it takes a slot") player().EquippedWeapons[1].CurrentAmmo = 3 dex_gun("chrono") end)
wait(1)
step(function()
  equal(count(), before, "nothing dropped when given twice")
  equal(player().EquippedWeapons[1].CurrentAmmo, 12, "given twice = filled up")
  equal(zcore.dex.holding(player(), 0), "chrono", "still ours")
  check(next(zcore.bus.errors) == nil, "no errors", next(zcore.bus.errors))
end)
