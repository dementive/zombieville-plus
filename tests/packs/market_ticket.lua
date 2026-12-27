-- The Golden Ticket from the shop to the last bite. Run with --mode null --start town --timeout 240
local M, S, money, g0, m, r
step(function() local l = zc_load({"market"}) equal(#l.failed, 0, "the pack loads") for _, e in ipairs(l.failed) do note("failed", e) end M = zcore.market S, money = M.S, zcore.money M.NIGHT = 14 end) wait(2)
step(function() if money.get() < 100000 then money.add(100000) end g0 = money.get() m = M.open(4) equal(m.items[1].label, "Golden Ticket", "on sale") m.pick() equal(g0 - money.get(), M.TICKET, "paid") equal(S.ticket, 1, "ticket in hand") check(not zcore.ui.open_menu, "the shop closes") end)
wait_for(function() return bus.in_mission end, 40, "the helicopter") step(function() god(true) zc_guns(false) r = M.ticket_run() check(r, "the ticket counts") end)
wait_for(function() return r.n == 1 end, 8, "night 1") wait(8) step(function() check(#zcore.missions.living() >= 3, "guests", #zcore.missions.living()) note("level night 1", UEHelpers.GetGameModeBase().DifficultyLevel) end)
wait_for(function() return zcore.ui.open_menu ~= nil end, 20, "the question")
step(function() equal(r.pot, 2500, "pot after one night") equal(#zcore.missions.living(), 0, "sunrise burned them all") equal(S.nights, 1, "best night") M.ask_menu.at = 2 M.ask_menu.draw() M.ask_menu.pick() end) wait(.5)
step(function() equal(r.n, 2, "night 2") check(UEHelpers.GetGameModeBase().DifficultyLevel >= 11, "meaner", UEHelpers.GetGameModeBase().DifficultyLevel) end)
wait_for(function() return zcore.ui.open_menu ~= nil end, 25, "the second question")
step(function() equal(r.pot, 7500, "pot after two nights") g0 = money.get() M.ask_menu.at = 1 M.ask_menu.draw() M.ask_menu.pick() equal(money.get() - g0, 7500, "cashed out") check(not M.ticket_run(), "over") equal(S.ticket, 0, "ticket used") check(UEHelpers.GetGameModeBase().SpawningEnabled, "the mission goes on") equal(S.nights, 2, "best night") end)
wait(1)
-- a second ticket: dying keeps a quarter
step(function() S.ticket = 1 bus.emit("mission") end) wait(3.5) step(function() r = M.ticket_run() check(r and r.n == 1, "again") r.pot = 10000 g0 = money.get() god(false) M.use("gnome", 1) player().CurrentHealth = 0 player():SR_Die() end) wait(1.5)
step(function() equal(money.get() - g0, 2500, "a quarter of the pot") check(not M.ticket_run(), "the run is over") equal(#M.runs, 0, "gadgets gone") end)
wait_for(function() return bus.in_town end, 40, "home again") wait(2)
step(function() check(M.dealer_now().ok(), "the dealer is still there") equal(#M.hud_now(), 0, "no gadget pictures in town") note("errors", zcore.bus.errors) check(next(zcore.bus.errors) == nil, "no errors") end)
