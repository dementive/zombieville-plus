-- Shops and lists: the look, prices, buying, locked and owned things, tabs, long texts, mouse, keys. Run with --mode hidden --start town
local m, bought, sold, wore, g0 = nil, {}, 0, 0, nil
local ART = ZMOD .. "/art/fx/"
local PICS = {"gear", "star5", "skull", "heart", "leaf", "bone", "drop", "flake", "bolt", "note", "bubble", "ring"}
local LONG = "This one has a very long story. It was knitted by a grandmother in the first week of the outbreak, out of tin cans, dental floss and pure spite, and it has been bitten four hundred times since then without ever complaining about it. Wash cold, do not tumble dry, do not feed after midnight."
local own = {}
local function items()
  local l = {}
  for i = 1, 33 do
    local e = {label = i == 2 and "The Extraordinarily Long Winded Helmet of Uncle Bartholomew" or "Thing " .. i, icon = i ~= 5 and ART .. PICS[i % #PICS + 1] .. ".png" or nil,
      detail = i == 2 and LONG .. " " .. LONG or i == 3 and LONG or "Blocks " .. i .. "% of all damage.", price = i * 1700, owned = own[i], facts = i % 2 == 0 and {{"Armor", "+" .. i .. "%"}, {"Speed", "-5%", zcore.ui.RED}, {"Smell", "strong"}} or nil,
      buy = function(e) own[i] = true bought[#bought+1] = e.label end, pick = function() wore = i end, worn = wore == i, alt = own[i] and function() sold = sold + 1 own[i] = nil end or nil, alt_action = "Sell"}
    if i == 4 then e.locked = "Survive to 5 skulls on any map without losing your hat" end
    if i == 7 then e.levels, e.level = 5, 3 end
    if i == 8 then e.levels, e.level, e.owned = 3, 2, true end
    if i == 9 then e.levels, e.level, e.worn = 1, 1, true end
    if i == 6 then e.note, e.price, e.buy = "NEW", nil, nil end
    l[i] = e
  end
  return l
end
local function click(x, y) step(function() local WL = StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary") real_mouse = real_mouse or WL end) end
step(function() zc_load({}) ui, input, money = zcore.ui, zcore.input, zcore.money end) wait(1)
step(function() g0 = money.get() if g0 < 20000 then money.add(20000 - g0) end g0 = money.get() m = ui.shop{title = "ARMORY", items = items, close = function() closed = true end} end) wait(.5) shot("shop")
step(function() local function squares(i) local n, lit = 0, 0 for _, d in ipairs(m.cells[i].dots or {}) do if d.w:GetVisibility() ~= 1 then n = n + 1 if d.lit then lit = lit + 1 end end end return lit .. " of " .. n end
  equal(squares(7), "3 of 5", "five levels: five squares") equal(squares(8), "2 of 3", "three levels: three squares") equal(squares(9), "1 of 1", "one level: one square") end)
step(function() check(input.grabbed(), "the menu has the controls") equal(m.items[1].label, "Thing 1", "items from a function") m.pick() equal(bought[1], "Thing 1", "bought") equal(money.get(), g0 - 1700, "the menu took the money")
  check(m.item().owned, "owned after buying") m.pick() equal(wore, 1, "put on") end) wait(.3) shot("bought")
if T.mode ~= "null" then
  press("Right") press("Right") step(function() equal(m.at, 3, "two to the right") end) shot("long_text")
  press("Left") wait(.2) shot("longer_text") press("Right") press("Right") wait(.2) shot("locked") press("Enter") step(function() equal(#bought, 1, "locked things cannot be bought") end) wait(.1) shot("locked_say")
  press("Down") step(function() equal(m.at, 11, "one row down") end) press("Down") press("Down") step(function() equal(m.at, 25, "third row") end) press("Enter") wait(.1) shot("too_expensive")
  step(function() equal(#bought, 1, "too expensive") equal(money.get(), g0 - 1700, "no money taken") end)
  press("Down") step(function() equal(m.at, 32, "last row") check(not m.on_exit, "not on exit yet") end) wait(.2) shot("scrolled")
  press("Down") step(function() check(m.on_exit, "Exit comes after the last row") end) wait(.2) shot("on_exit") press("Up") step(function() check(not m.on_exit, "and back") end)
  press("Up", 1.2) step(function() check(m.at < 8, "holding the key runs up", m.at) m.at = 1 m.draw() end)
  press("R") step(function() equal(sold, 1, "R sells") check(not m.item().owned, "sold") end)
  press("Escape") wait(.4) step(function() check(closed and not input.grabbed(), "Esc closes") check(not player().allInputLocked, "controls are back") end) wait(.3) shot("closed")
else step(function() m.close() end) end
-- tabs, and a list with a panel
step(function() m = ui.shop{title = "BLACK MARKET", text = "No refunds. No questions. No receipts.", tabs = {{label = "Hats", items = items}, {label = "Suspicious meat", items = {{label = "Mystery Kebab", detail = "It was a good dog.", price = 250, buy = function() end}}}, {label = "Empty", items = {}}}} end) wait(.4) shot("tabs")
press("Tab") wait(.3) shot("tab2") step(function() if T.mode ~= "null" then equal(m.tab, 2, "Tab goes on") end m.set_tab(3) end) wait(.2) shot("tab_empty")
step(function() m.close()
  local l = {} for i = 1, 9 do l[i] = {label = i == 2 and LONG or "Job " .. i, detail = LONG, icon = ART .. PICS[i] .. ".png", note = i == 1 and "Running" or "$" .. i * 1000, facts = {{"Pay", "$" .. i * 1000}, {"Where", "The Carnevil"}}, pick = function() end, action = "Take the job", locked = i == 5 and "Finish job 4 first"} end
  m = ui.menu{title = "JOBS", panel = true, items = l} end) wait(.4) shot("jobs")
step(function() m.close() local on, v = true, .4
  m = ui.menu{title = "OPTIONS", items = function() return {{head = true, label = "Camera"}, {label = "Fade roofs", detail = "Things between you and the camera become see-through.", on = on, turn = function() on = not on end}, {label = "Zoom", detail = LONG, value = v, note = math.floor(v * 100) .. "%", turn = function(e, _, d, to) v = to or math.max(0, math.min(1, v + d * .1)) end},
    {label = LONG, detail = LONG, price = 1e6, icon = ART .. "gear.png"}, {label = "Short", note = "hello", off = true}, {label = "Locked", locked = "Not yet"}, {label = "Mine", owned = true, detail = "Yes"}, {label = "Worn", worn = true}} end} end) wait(.4)
step(function() equal(m.at, 2, "headings are skipped") end) shot("options")
if T.mode ~= "null" then press("Left") wait(.1) press("Down") press("Right") press("Right") wait(.2) step(function() equal(m.items[2].on, false, "switch") near(m.items[3].value, .6, .01, "slider") end) shot("options2") end
step(function() -- a question on top of a menu
  local q = ui.menu{title = "Really?", rows = 2, w = 600, items = {{label = "Yes", pick = function(_, x) x.close() end}, {label = "No"}}} check(ui.open_menu == q, "second menu on top") q.pick() check(ui.open_menu == m, "back to the first") m.close() check(not ui.open_menu, "all closed")
  local e = {} for k, v in pairs(bus.errors) do e[#e+1] = k .. " x" .. v end
  equal(#e, 0, "no errors inside the library: " .. table.concat(e, " | "))
end)
