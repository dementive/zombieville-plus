-- A stand in town: E opens it, no shot is fired by accident, and the shops of the game still work.
local function ammo() local t = {} player().EquippedWeapons:ForEach(function(_, w) w = w:get() t[#t+1] = w:IsValid() and w.CurrentAmmo or -1 end) return table.concat(t, ",") end
local function sel() local s = player().SelectedVendor return s and s:IsValid() and s:GetFullName():match("^%S+") or "none" end
local a0
step(function() zc_load({"carnival"}) end) wait(2)
step(function() a0 = ammo() note("sel far", sel()) player():K2_SetActorLocation({X = 6640, Y = -7750, Z = 62}, false, {}, true) end) wait(1)
step(function() note("sel near", sel()) end)
for i = 1, 3 do
  press("E", .15) wait(.8) step(function() check(zcore.ui.open_menu, "E opens the board " .. i) end)
  press(i == 2 and "E" or "Escape", .1) wait(1.2) step(function() check(not zcore.ui.open_menu, "closed " .. i) check(ammo() == a0, "no shot fired " .. i, ammo()) end)
end
step(function() player():K2_SetActorLocation({X = 6955, Y = -8138, Z = 62}, false, {}, true) end) wait(.6)
step(function() check(not player().firingLocked, "the gun works again after walking away") player():K2_SetActorLocation({X = 7480, Y = -8150, Z = 62}, false, {}, true) end) wait(1)
step(function() check(sel():find("PerkVendor"), "the game's own shop still works", sel()) end) press("E", .15) wait(1.2) shot("perks")
step(function() local g = FindFirstOf("WBP_PerkStore_C") check(g and g:IsValid(), "perk screen open") end)
