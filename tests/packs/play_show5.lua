-- Sandbag defense and One-type madness in pictures: the board, the camp, the stand and its menu, a wave, a gnome night.
--   python tools/ztest.py run tests/packs/play_show5.lua --mode hidden --start town --timeout 450
local P, D
local function pick_row(m, name) for i, e in ipairs(m.items) do if e.label == name then m.at = i m.draw() return e end end end
local function go() local c = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation() player():K2_SetActorLocation({X = c.X, Y = c.Y, Z = 90}, false, {}, true) end
local function walk(dx, dy) local c = D.state().camp player():K2_SetActorLocation({X = c.X + dx, Y = c.Y + dy, Z = c.Z + 90}, false, {}, true) end

step(function()
  zc_load({"carnival", "frost", "graves", "area52", "freaks", "play"})
  P = zcore.packs.loaded.play.api
  D = P.sandbag
  P.powers.chance, P.powers.soda_chance, P.powers.flavor_chance = 0, 0, 0
  P.save.mode, P.save.start, P.save.sodas, P.save.way, P.save.powers = "sandbag", "own", "off", "stay", false
  zc_guns(false) god(true)
end)
wait_for(function() return town_ready() end, 60, "town")
wait(3)
step(function() local m = P.open() pick_row(m, "Sandbag defense") end)
wait(1) shot("board_sandbag")
step(function() P.menu.close() go() end)
wait_for(function() return D.state() ~= nil end, 60, "the camp")
step(function() god(true) end)
wait(5) shot("camp_start")
step(function()
  zcore.money.add(5000)
  D.state().left = 900
  walk(0, 0)
  for _ = 1, 4 do D.buy("wall") end
  D.buy("cannon") D.buy("zapper") D.buy("cannon")
  for _ = 1, 4 do D.buy("trap") end
end)
wait(2) shot("camp_built")
step(function() walk(150, 0) end) wait(1.5) shot("camp_north")
step(function() walk(-150, 0) end) wait(1.5) shot("camp_south")
step(function() walk(110, -110) end) wait(1.5) shot("stand")
step(function() D.open() end) wait(1) shot("stand_menu")
step(function() zcore.ui.open_menu.close() walk(0, 0) D.skip() end)
wait(1) shot("here_they_come")
wait(7) shot("wave")
wait(3) shot("wave_later")
step(function() walk(200, 0) end) wait(2) shot("wave_wall")
step(function() walk(-200, 100) end) wait(2) shot("wave_wall2")
step(function() for _, z in ipairs(zcore.missions.living()) do zombies.kill(z, "normal") end end)
wait(3.5) shot("breather")
step(function() god(false) player():SR_Die() end)
-- town_ready() is already true on the death screen, so wait until we are up again
wait_for(function() return require("UEHelpers").GetGameModeBase().CurrentGamePhase == 0 and not player().IsDead end, 60, "home")
wait(5)
step(function() P.save.mode, P.save.creature = "madness", "gnome" local m = P.open() pick_row(m, "One-type madness") end)
wait(1) shot("board_madness")
step(function() P.menu.close() deploy() end)
wait_for(function() return mission_ready() end, 60, "gnome night")
step(function() god(true) end)
wait(4) shot("gnomes_start")
wait(14) shot("gnomes")
wait(8) shot("gnomes_later")
step(function() P.save.mode = "classic" check(#zcore.bus.errors == 0, "no errors", zcore.bus.errors[1]) end)
