-- ui + input: every ready-made display, a menu driven by real key presses, and our own named controls. Run with --mode hidden --start mission
local m, picked, closed, hits = nil, {}, false, 0
step(function() zc_load({}) ui, input = zcore.ui, zcore.input end)
wait_for(function() return bus.in_mission end, 5, "bus to notice the mission")
step(function()
  zc_quiet(true) zc_guns(false)
  ui.toast("Armor found!", "Leather vest: 10% less damage", {icon = ZMOD .. "/art/fx/star5.png", tint = {1, .8, .1}, seconds = 5})
  ui.toast("Level up", nil, {color = ui.GREEN, seconds = 5})
  ui.toast("They came to eat", "They stayed to dance. And then they stayed some more, because nobody told them to go home, and the music was good.", {seconds = 5})
  ui.track("a", "Pop slimes", 3, 20) ui.track("b", "Survive without damage", 41, 60)
  ui.banner("BOSS INCOMING", "The Lava King", {color = ui.RED, seconds = 4})
  bus.every(.3, function() ui.pop(zc_ahead(math.random(-200, 300), math.random(-300, 300)), tostring(math.random(50, 400)), {}) end)
end)
wait(1)
step(function()
  -- the long one: both lines inside the box
  local g = ui.last_toast local a, b = g.title.measure(), g.sub.measure()
  check(g.title.text == "They came to eat" and g.width <= 860 and g.title.x + a <= g.width - 20 and g.sub.x + b <= g.width - 20, "a long message stays in its box", {g.width, g.title.x + a, g.sub.x + b, g.sub.text})
end)
step(function() note("toast_y", ui.current_banner.a) check(ui.current_banner.a > .95, "banner faded in", ui.current_banner.a) end)
shot("messages")
wait(4)
step(function()
  check(not ui.current_banner.ok(), "banner went away")
  ui.boss("The Lava King", .62) ui.track("a", "Pop slimes", 20, 20) ui.untrack("a", true)
end)
shot("boss_bar")
step(function()
  ui.boss(nil)
  input.action("t_key", {"K"}, "Test control", function() hits = hits + 1 end)
end)
if T.mode ~= "null" then
  press("K") press("K")
  wait(.3)
  step(function() equal(hits, 2, "named control heard twice") input.rebind("t_key", "J") end)
  press("K") press("J")
  wait(.3)
  step(function() equal(hits, 3, "changed key works, old key does not") input.rebind("t_key", nil) end)
end
step(function()
  local items = {}
  for i, n in ipairs({"Leather vest", "Riot shield", "Knight helmet", "Bomb suit", "Robot legs", "Magic cape", "Dragon scales", "Moon boots", "Golden pants"}) do
    items[i] = {label = n, detail = "Blocks " .. i * 5 .. "% of all damage", note = "$" .. i * 1500, off = i == 3, icon = i % 2 == 1 and ZMOD .. "/art/fx/gear.png" or nil,
      pick = function(e) picked[#picked+1] = e.label end}
  end
  m = ui.menu{title = "ARMORY", text = "You have $20321", items = items, close = function() closed = true end, pause = true}
  check(input.grabbed(), "menu takes the controls") check(player().allInputLocked, "the game's controls are locked")
end)
if T.mode ~= "null" then
  wait(.3)
  press("Down") press("S") press("Enter")          -- row 3 is off: nothing may happen
  step(function() equal(m.at, 3, "moved to row 3") equal(#picked, 0, "a greyed-out row cannot be picked") end)
  press("Down") press("Enter")
  step(function() equal(picked[1], "Bomb suit", "picked with Enter") end)
  shot("menu")
  press("Up") press("Up") press("Up") press("Up")
  step(function() equal(m.at, 9, "wraps round to the last row") end)
  shot("menu_end")
  press("Escape")
  wait(.3)
  step(function() check(closed, "Esc closes") end)
else step(function() m.at = 4 m.pick() equal(picked[1], "Bomb suit", "pick") m.close() end) end
wait(.5)
step(function()
  check(not input.grabbed(), "controls given back") check(not player().allInputLocked, "the game's controls are free")
  local g = StaticFindObject("/Script/Engine.Default__GameplayStatics") check(not g:IsGamePaused(player()), "not paused any more")
  for _, w in ipairs(FindAllOf("WBP_PauseScreen_C") or {}) do check(not w:IsInViewport(), "the game's own pause screen stayed closed") end
  local e = {} for k, v in pairs(bus.errors) do e[#e+1] = k .. " x" .. v end
  equal(#e, 0, "no errors inside the library: " .. table.concat(e, " | "))
end)
