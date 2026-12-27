-- The stand, the dealer, the shop and the trophies in town. Run with --mode hidden --start town --timeout 240
local M, S, ui
local function stand_at(x, y, yaw) player():K2_SetActorLocation({X = x, Y = y, Z = player():K2_GetActorLocation().Z}, false, {}, true) player():K2_SetActorRotation({Pitch = 0, Yaw = yaw or 0, Roll = 0}, false) end
step(function() local r = zc_load({"market"}) equal(#r.failed, 0, "the pack loads") for _, e in ipairs(r.failed) do note("failed", e) end M = zcore.market S, ui = M.S, zcore.ui end) wait(2)
step(function() if zcore.money.get() < 300000 then zcore.money.add(300000) end check(M.dealer_now() and M.dealer_now().ok(), "the dealer is there") check(zcore.stands.defs.market.actor:IsValid(), "the van is there") S.walk, S.pet.goose = "goose", 1 end) wait(1.5)
step(function() stand_at(6700, -8300, -120) end) wait(1.2) shot("from_far")
step(function() stand_at(6420, -8790, -20) end) clip("hello", 5) shot("at_the_stand")
step(function() equal(zcore.stands.near and zcore.stands.near.id, "market", "close enough to press E") end)
step(function() hud(false) stand_at(6700, -8300, 0) look({X = 6500, Y = -8820, Z = 110}, {dist = 620, yaw = 8, pitch = 42, fov = 45}) end) shot("close_front")
step(function() look({X = 6530, Y = -8820, Z = 110}, {dist = 620, yaw = -52, pitch = 24, fov = 45}) end) shot("close_side")
step(function() look({X = 6500, Y = -8820, Z = 100}, {dist = 300, yaw = -62, pitch = 10, fov = 45}) M.dealer_now().play("show") end) clip("dealer", 3.4)
step(function() look_normal() hud(true) M.S.gadget = M.S.gadget for i, id in ipairs(M.order) do S.gadget[id] = i % 4 end S.gadget.moon = nil S.trinket.pig, S.trinket.watch, S.worn1 = true, true, "pig" S.slot1, S.slot2 = "gnome", "mower" S.pet.goose, S.kills, S.since, S.uses = 2, 320, 320, 40 shop = M.open() shop.at = 7 shop.draw() end) wait(.6) shot("shop_gadgets")
step(function() shop.at = 11 shop.draw() end) wait(.2) shot("shop_max")
step(function() shop.set_tab(2) end) wait(.3) shot("shop_trinkets") step(function() shop.set_tab(3) shop.at = 2 shop.draw() end) wait(.3) shot("shop_pets") step(function() shop.set_tab(4) end) wait(.3) shot("shop_glory")
step(function() shop.at = 3 shop.draw() end) wait(.2) shot("shop_trophy") step(function() shop.set_tab(1) shop.at = 7 shop.draw() end) wait(.2) step(function() shop.pick() end) wait(.4) shot("carry") step(function() ui.open_menu.at = 4 ui.open_menu.draw() ui.open_menu.pick() end) wait(.4) shot("keys")
step(function() while ui.open_menu do ui.open_menu.close() end end) wait(.5)
step(function() for _, t in ipairs(M.trophies) do S.trophy[t.id] = true end S.rank, S.gadget.moon = 7, 1 M.build_trophies() for _, t in ipairs(M.trophies) do check(M.trophy_now(t.id), t.id .. " stands in town") end check(M.trophy_now("moon_leash"), "the Moon is on its leash") end) wait(1)
step(function() stand_at(6950, -8300, 0) end) wait(1) shot("town_1") step(function() stand_at(6950, -7900, 0) end) wait(1) shot("town_2") step(function() stand_at(6900, -8650, 0) end) wait(1) shot("town_3")
step(function() zcore.camera.view("wide") stand_at(6950, -8250, 0) end) wait(2) shot("town_wide")
step(function() zcore.camera.view("classic") hud(false) look({X = 7060, Y = -8300, Z = 60}, {dist = 2100, yaw = 0, pitch = 38, fov = 55}) end) shot("town_all")
for _, id in ipairs({"gary", "goose_statue", "disco_pole", "brain_fountain", "throne", "moon_leash"}) do
  step(function() local b = M.trophy_now(id) stand_at(6750, -8000, 0) look({X = b.x, Y = b.y, Z = b.z + (id == "gary" and 210 or id == "moon_leash" and 230 or 130)}, {dist = (id == "gary" or id == "moon_leash") and 900 or 640, yaw = id == "throne" and -28 or id == "goose_statue" and 24 or 14, pitch = 18, fov = 45}) end)
  if id == "gary" or id == "disco_pole" then clip(id, 4) else shot("t_" .. id) end
end
step(function() look({X = 6830, Y = -8110, Z = 10}, {dist = 700, yaw = 0, pitch = 45, fov = 50}) end) shot("stars")
step(function() look_normal() hud(true) stand_at(6800, -8300, 0) S.rank = 7 M.retire() end) clip("retire", 5)
step(function() equal(S.rank, 8, "retired once more") zcore.stop() end) wait(.5)
step(function() note("errors", zcore.bus.errors) check(next(zcore.bus.errors) == nil, "no errors") end)
