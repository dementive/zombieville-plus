-- Rigor Morty's notes on the JOBS board of the pack "jobs". --mode hidden --start town
local M
step(function() local r = zc_load({"jobs", "market"}) equal(#r.failed, 0, "both packs load") for _, e in ipairs(r.failed) do note("failed", e) end M = zcore.market local S = M.S for _, id in ipairs(M.order) do S.gadget[id] = 1 end S.gadget.moon, S.nights = nil, 1 end) wait(2)
step(function() local l = {} for _, id in ipairs(zcore.missions.available()) do if zcore.missions.jobs[id].giver == "rigor" then l[#l+1] = id end end note("rigor's jobs", l) equal(#l, 6, "six of his jobs are open")
  for _, id in ipairs(l) do note(id, {zcore.missions.goal_text(zcore.missions.jobs[id].steps and zcore.missions.jobs[id].steps[1] or zcore.missions.jobs[id].goal)}) end
  for i = 1, 3 do zcore.missions.take(l[i + 1]) end zcore.stands.defs.jobs.open() end) wait(1) shot("board")
step(function() local m = zcore.ui.open_menu for i, e in ipairs(m.items) do if e.id == "market_demo" then m.at = i m.draw() break end end end) wait(.3) shot("board_note")
step(function() zcore.ui.open_menu.set_tab(2) end) wait(.3) shot("board_mine")
step(function() note("errors", zcore.bus.errors) check(next(zcore.bus.errors) == nil, "no errors") end)
