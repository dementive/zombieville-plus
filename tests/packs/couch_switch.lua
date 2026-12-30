-- Couch co-op the way a player turns it on and off: "Players" on the settings screen, opened both ways.
--   python tools/ztest.py run tests/packs/couch_switch.lua --mode hidden --start town --timeout 200
local K, set, ui, input, m
local function errors(when)
  local n = 0 for k in pairs(zcore.bus.errors) do n = n + 1 note("error " .. when .. " " .. n, k) end
  check(n == 0, "no errors " .. when)
end
local function row()                            -- show the "Players" row
  for t = 1, 8 do
    m.set_tab(t)
    for i, e in ipairs(m.items) do if e.label == "Players" then m.at = i m.draw() return true end end
  end
end
local function two_in_town() local _, _, here = K.all() return K.on and K.count == 2 and here and town_ready() end

step(function() zc_load({"couch"}) K = zcore.packs.loaded.couch.api set, ui, input = zcore.settings, zcore.ui, zcore.input zc_guns(false) end)
wait(2)
-- on: F10, one step to "2", close
press("F10") wait(.6)
step(function() m = ui.open_menu check(m, "F10 opens the settings") check(row(), "there is a Players row") end)
wait(.3)
shot("switch")
press("Right") wait(.3)
press("Escape")
wait_for(two_in_town, 60, "player 2 joins")
wait(5)
step(function()
  check(not ui.open_menu and not input.grabbed(), "no menu is left behind")
  local _, ps = K.all()
  local a, b = ps[1], ps[2]
  check(not a.allInputLocked and not b.allInputLocked, "both can move")
  errors("after switching on")
end)
pad_stick(0, 1, 0, 0, 1)
shot("on")
-- off: through the game's own pause screen
mouse_to(300, 900) press("Escape") wait(1.5)
mouse_to(957, 612) wait(.5) press("LeftMouseButton", .15) wait(1)
step(function() m = ui.open_menu check(m, "the pause screen opens the settings") if m then check(row(), "and the row is there") end end)
wait(.3)
press("Left") wait(.3)
press("Escape") wait(.6)
step(function() if ui.open_menu then ui.open_menu.close() end end)
wait(1)
wait_for(function() return not K.on and town_ready() end, 60, "player 2 leaves")
wait(5)
step(function()
  check(player():IsValid() and not player().allInputLocked, "player 1 can move")
  check(not StaticFindObject("/Script/Engine.Default__GameplayStatics"):IsGamePaused(player()), "the game is not left paused")
  errors("after switching off")
end)
shot("off")
