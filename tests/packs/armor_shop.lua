-- Granny Smithy's stand: buying, the order, trying on, hiding, saving, another character, a mission and back. Runs together with juice, jobs and market.
-- Run with --mode null --start town --timeout 330        (pictures, mouse, keys and gamepad: armor_town.lua)
local M, A, S, ui, money, save, m, had
local function item(n) m.at = n m.draw() return m.items[n] end
local function shown() local k = 0 for _, e in ipairs(A.live) do if e.c:IsValid() and e.c:IsVisible() then k = k + 1 end end return k end
local function cash(n) local h = money.get() if h > n then money.spend(h - n) else money.add(n - h) end end
local function near(x, y) player():K2_SetActorLocation({X = x, Y = y, Z = 62}, false, {}, true) end
step(function() local r = zc_load({"juice", "jobs", "market", "armor"}) equal(#r.failed, 0, "all four packs load") for _, e in ipairs(r.failed) do note("failed", e) end
  M, A, ui, money, save = zcore.armor_shop, require("zcore.armor"), zcore.ui, zcore.money, zcore.save S = save.get("armor", {}) end) wait(2)
step(function()
  local d = zcore.stands.defs.armor
  check(d and d.actor and d.actor:IsValid(), "the stand is there") check(d.person and d.person:IsValid(), "Granny is there") check(M.granny and #M.granny >= 3, "and she wears her own work")
  local kind = d.person.SkeletalMeshComponent:GetSkeletalMeshAsset():GetFName():ToString() note("Granny's body", kind)
  for id, e in pairs(zcore.stands.defs) do if id ~= "armor" then local r = math.sqrt((e.at[1] - d.at[1]) ^ 2 + (e.at[2] - d.at[2]) ^ 2) note("distance to " .. id, math.floor(r)) check(r > 280, id .. " has its own place") end end
  check(math.sqrt((7092 - d.at[1]) ^ 2 + (-7362 - d.at[2]) ^ 2) > 600, "READY is far away") equal(A.rank, nil, "nothing worn at first")
end)
step(function() near(6480, -8470) end) wait(.6)
step(function() equal(zcore.stands.near and zcore.stands.near.id, "armor", "close enough for E") near(6950, -8138) end) wait(.6)
step(function() check(not zcore.stands.near, "not from the arrival point") near(6480, -8470) cash(2499) m = M.open() end) wait(.3)
step(function()
  equal(#m.items, 6, "five sets and the switch") equal(m.at, 1, "the next one is selected") equal(#A.live, 3, "it is tried on at once") equal(A.rank, nil, "but not owned") equal(A.soften(100), 100, "and does not protect")
  for n = 1, 5 do local e = m.items[n] check(e.label == A.title(n) and #e.detail > 20 and e.icon and io.open(e.icon, "rb"), "set " .. n .. ": name, joke, picture") equal(e.facts[1][2], n * 10 .. "% of damage", "set " .. n .. ": what it stops") end
  equal(m.items[1].price, 2500, "price") check(m.items[2].locked and m.items[5].locked and m.items[6].locked, "the rest is locked")
  m.pick() equal(A.rank, nil, "a dollar short: no armor") equal(money.get(), 2499, "and no money gone")
  item(3) m.pick() equal(A.rank, nil, "cannot skip") end) wait(.3)
step(function() equal(A.fitting, 3, "but trying it on is free") equal(A.on.rank, 3, "seen on the body") item(6) end) wait(.3)
step(function() equal(#A.live, 0, "on the switch: what is really worn") m.close() end) wait(.3)
for n = 1, 5 do
  step(function() cash(M.PRICE[n]) m = M.open() equal(m.at, n, "opens at the next set") m.pick() equal(A.rank, n, "bought: " .. A.title(n)) equal(S.rank, n, "written down") equal(money.get(), 0, "paid exactly") check(math.abs(A.soften(100) - (100 - n * 10)) < .01, "it protects", A.soften(100)) end) wait(.3)
  step(function() check(m.items[n].worn, "marked as yours") check(n == 1 or m.items[n - 1].owned and not m.items[n - 1].worn, "the old one is outgrown") money.add(500000) item(n) m.pick() equal(money.get(), 500000, "nobody pays twice") m.close() end) wait(.3)
  step(function() equal(A.on and A.on.rank, n, "worn after the window") check(shown() >= 3, "and seen") cash(0) end)
end
-- the switch
step(function() m = M.open() item(6) m.pick() equal(A.hidden, true, "hidden") equal(A.soften(100), 50, "protects all the same") end) wait(.3)
step(function() equal(#A.live, 0, "nothing to see") item(2) end) wait(.3)
step(function() equal(A.on and A.on.rank, 2, "trying on works while hidden") m.close() end) wait(.3)
step(function() equal(#A.live, 0, "hidden again after the window") player():SetSkinEnum(10) end) wait(.5)
step(function() equal(#A.live, 0, "another character: still hidden") A.hide(false) end) wait(.3)
step(function() equal(A.on and A.on.skin, 10, "shown, in the Princess's size") player():SetSkinEnum(18) end) wait(.5)
step(function() equal(A.on and A.on.skin, 18, "and in Santa's") A.hide(true) end)
-- a restart of the game: only the file remains
step(function() check(save.now(), "saved") local file = save.file save.data = nil save.open(file) A.rank, A.hidden = nil, false zcore.bus.emit("level") end) wait(.5)
step(function() equal(A.rank, 5, "after a restart: still rank 5") equal(A.hidden, true, "still hidden") equal(save.get("armor", {}).rank, 5, "in the file") A.hide(false) end) wait(.4)
-- a mission and back
step(deploy)
wait_for(mission_ready, 60, "the mission") wait(3)
step(function() equal(A.rank, 5, "worn in the mission") check(shown() >= 3, "and seen") check(not zcore.bus.in_town and not zcore.stands.near and not zcore.ui.open_menu, "no shop in the mission") god(false) zc_quiet(false) player().CurrentHealth = 0 player():SR_Die() end)
wait_for(function() return in_town() and not player().IsDead and UEHelpers.GetGameModeBase().CurrentGamePhase == 0 end, 90, "back in town") wait(3)
step(function() local d = zcore.stands.defs.armor check(d.actor and d.actor:IsValid() and d.person:IsValid(), "the stand is back") check(#M.granny >= 3 and M.granny[1].c:IsValid(), "Granny is dressed again") equal(A.rank, 5, "still owned") check(shown() >= 3, "still worn") near(6480, -8470) end) wait(.6)
step(function() equal(zcore.stands.near and zcore.stands.near.id, "armor", "open for business") m = M.open() check(m.items[5].worn and m.items[4].owned, "she remembers") m.close() end) wait(1.5)
step(function() check(player().CameraBoom.TargetOffset.Y == 0, "the camera is back") zcore.stop() end) wait(.4)
step(function() equal(#A.live, 0, "all gone when the mod stops") for k, e in pairs(zcore.bus.errors) do note("error", k .. " x" .. tostring(e)) end equal(next(zcore.bus.errors), nil, "no errors") end)
