-- The JOBS board in town: E opens it, take a job, give it up, wanted posters, challenges; everything with real keys. Makes the pictures too.
-- Run with --mode hidden --start town --timeout 240
local M, B, menu, a0
local function ammo() local t = {} player().EquippedWeapons:ForEach(function(_, w) w = w:get() t[#t+1] = w:IsValid() and w.CurrentAmmo or -1 end) return table.concat(t, ",") end
step(function() zc_load({"carnival", "jobs"}) M = zcore.missions B = zcore.packs.loaded.jobs.board end)
wait_for(function() return bus.in_town end, 15, "town")
wait(1)
step(function() a0 = ammo() hud(false) player():K2_SetActorLocation({X = 6900, Y = -7900, Z = 62}, false, {}, true) for _, w in ipairs(FindAllOf("WidgetComponent") or {}) do w:SetHiddenInGame(true, false) end end)
wait(1.5)
for i, v in ipairs({{-24, 21, 560}, {3, 26, 520}, {30, 21, 560}}) do step(function() look({X = 6640, Y = -7332, Z = 150}, {dist = v[3], pitch = v[2], yaw = v[1]}) end) wait(.5) shot("board_close" .. i) end
step(function() for _, w in ipairs(FindAllOf("WidgetComponent") or {}) do w:SetHiddenInGame(false, false) end look_normal() hud(true) player():K2_SetActorLocation({X = 6440, Y = -7640, Z = 62}, false, {}, true) end)
wait(1.5)
step(function() -- walk over to it
  WALKER = bus.on("tick", function() local l = player():K2_GetActorLocation() local dx, dy = 6540 - l.X, -7345 - l.Y local r = math.sqrt(dx * dx + dy * dy) if r > 40 then player():AddMovementInput({X = dx / r, Y = dy / r, Z = 0}, .7, true) end end, "walk")
end)
clip("walk_up", 3)
step(function() equal(zcore.stands.near and zcore.stands.near.id, "jobs", "the board notices the player") end) shot("board")
press("E", .15) wait(.8)
step(function() menu = zcore.ui.open_menu check(menu, "E opens the board") equal(#M.active(), 0, "no jobs yet") end) shot("notes")
press("Down") wait(.2) press("Down") wait(.3) shot("note")
press("Enter", .1) wait(.4)
step(function() equal(#M.active(), 1, "Enter takes the job") end) shot("taken")
press("Tab") wait(.4) shot("my_jobs")
press("Enter", .1) wait(.3)
step(function() equal(#M.active(), 1, "giving up asks first") end) shot("sure")
press("Enter", .1) wait(.4)
step(function() equal(#M.active(), 0, "the second time it is given up") end)
press("Tab") wait(.4) shot("wanted")
press("Tab") wait(.4) shot("challenges")
press("Enter", .1) wait(.3)
step(function() check(M.is_on("glass_jaw"), "Enter switches a challenge on") near(M.multiplier(), 1.6, .001, "and it pays") end)
press("Down") wait(.2) press("Enter", .1) wait(.3) step(function() check(M.is_on("big_head"), "two at once") near(M.multiplier(), 1.7, .001, "adds up") end) shot("challenges_on")
press("Up") wait(.2) press("Enter", .1) wait(.3) step(function() check(not M.is_on("glass_jaw"), "and off again") end)
press("Escape", .1) wait(1.2)
step(function() check(not zcore.ui.open_menu, "Esc closes") check(ammo() == a0, "no shot fired", ammo()) end)
-- every note must fit into its panel; look at the longest ones
step(function()
  local s = M.saved()
  local long = {}
  for _, id in ipairs(M.list) do long[#long+1] = {id, #M.jobs[id].text + #M.goal_text(M.jobs[id].steps[1])} end
  table.sort(long, function(x, y) return x[2] > y[2] end)
  note("longest", {long[1], long[2], long[3]})
  for _, id in ipairs(M.list) do s.done[id] = 1 end
  for i = 1, 3 do s.done[long[i][1]] = nil end
  B.open(1)
end)
wait(.6) press("Down") wait(.3) shot("longest1") press("Down") wait(.3) shot("longest2") press("Down") wait(.3) shot("longest3")
press("Escape", .1) wait(.6)
step(function() for _, id in ipairs(M.list) do M.saved().done[id] = 1 end for _, id in ipairs({"jobs_pete", "jobs_bertha", "jobs_gus5", "jobs_mayor"}) do M.saved().done[id] = nil end B.open(3) end)
wait(.6) press("Down") wait(.3) shot("wanted_open") press("Escape", .1) wait(.6)
-- a film of somebody reading the board
step(function() M.saved().done = {jobs_gus1 = 1, jobs_bob1 = 1} for _, id in ipairs(M.active()) do M.give_up(id) end M.switch("big_head", false) player():K2_SetActorLocation({X = 6440, Y = -7560, Z = 62}, false, {}, true) end)
wait(.8)
step(function()
  local m
  bus.after(2.6, function() m = B.open(1) end)
  for i = 1, 4 do bus.after(3.2 + i * .6, function() m.at = m.at + 1 m.draw() zcore.ui.sound("hover") end) end
  bus.after(6.4, function() m.items[m.at].pick(m.items[m.at], m) end)
  bus.after(7.6, function() m.set_tab(3) end) bus.after(8.4, function() m.at = 2 m.draw() end)
  bus.after(9.4, function() m.set_tab(4) end) bus.after(10.1, function() m.at = 2 m.draw() end) bus.after(10.6, function() m.at = 3 m.draw() end)
end)
clip("reading", 11.5)
step(function() local n = 0 for k in pairs(bus.errors) do n = n + 1 note("error " .. n, k) end equal(n, 0, "no errors") end)
