-- Granny Smithy's stand in pictures, with keys, the pretend mouse and the pretend gamepad. --mode hidden --start town --timeout 330
local A, M, ui, money, input, m, cam, y0
local function at(x, y, yaw) step(function() player():K2_SetActorLocation({X = x, Y = y, Z = 62}, false, {}, true) if yaw then player():K2_SetActorRotation({Pitch = 0, Yaw = yaw, Roll = 0}, false) end end) wait(.9) end
local function middle(i) local c = m.cells[i - m.top + 1] return c.x + c.w / 2, c.y + c.h / 2 end
local function on(i) step(function() local x, y = middle(i) PAD.set{x = x, y = y} end) wait(.4) end
local function dollars(n) local h = money.get() if h > n then money.spend(h - n) else money.add(n - h) end end
step(function() local r = zc_load({"juice", "jobs", "market", "armor"}) equal(#r.failed, 0, "all four packs load") A, M, ui, money, input, cam = require("zcore.armor"), zcore.armor_shop, zcore.ui, zcore.money, zcore.input, zcore.camera zc_guns(false) dollars(12000) end) wait(4)
shot("town_arrival")
at(6480, -8470, 0) wait(1) shot("town_at_the_stand")
at(6560, -8640, 180) wait(1) shot("town_between_market")
at(6480, -8470, 0)
-- keys
press("E") wait(1.6)
step(function() m = ui.open_menu check(m and m.title == "GRANNY SMITHY" or m, "E opens the shop") equal(m.at, 1, "the first set is selected") check(A.on and A.on.rank == 1, "it is on the body") end) shot("window_1")
for n = 2, 5 do press(n == 4 and "Down" or "Right") wait(.7) step(function() note("selected after key " .. n, m.at) end) end
for n = 2, 5 do step(function() m.at = n m.draw() end) wait(1.3) step(function() equal(A.on and A.on.rank, n, "tried on: " .. n) end) shot("window_" .. n) end
step(function() m.at = 1 m.draw() end) press("Enter") wait(.6)
step(function() equal(A.rank, 1, "Enter buys") equal(money.get(), 9500, "paid") end) shot("window_bought")
press("Escape") wait(1.6)
step(function() check(not ui.open_menu, "Escape closes") check(not input.grabbed() and not player().allInputLocked, "the controls are back") equal(player().CameraBoom.TargetOffset.Y, 0, "the camera is back") equal(A.on and A.on.rank, 1, "wears what was bought") end) shot("town_after")
-- mouse
press("E") wait(1.2) step(function() m = ui.open_menu check(m, "open again") end)
mouse_to(300, 1000) wait(.2) on(4) step(function() equal(m.at, 4, "the mouse selects") end) wait(.5) step(function() equal(A.on and A.on.rank, 4, "and it is tried on") end)
on(2) step(function() equal(m.at, 2, "second set") end)
click() wait(.7) step(function() equal(A.rank, 2, "a click buys") equal(money.get(), 1500, "paid") end)
on(3) click() wait(.5) step(function() equal(A.rank, 2, "too expensive: nothing happens") equal(money.get(), 1500, "no money gone") end) shot("window_too_expensive")
on(6) click() wait(.7) step(function() equal(A.hidden, true, "a click on the switch hides it") equal(#A.live, 0, "nothing to see") end) shot("window_hidden")
click() wait(.7) step(function() equal(A.hidden, false, "and shows it again") equal(A.on and A.on.rank, 2, "there it is") end) shot("window_shown")
press("Escape") wait(1.4) step(function() check(not ui.open_menu, "closed") dollars(20000) end)
-- gamepad
pad_stick(0, 0, 0, 0) wait(.6) mouse_to(300, 1000)
at(6480, -8470, 0)
step(function() local l = player():K2_GetActorLocation() note("before X", {zcore.stands.near and zcore.stands.near.id or "no stand near", math.floor(l.X), math.floor(l.Y), input.device(), tostring(zcore.bus.in_town), ui.open_menu and "menu open" or "no menu", input.grabbed() and "grabbed" or "free"})
  M.seen = {} M.watch = zcore.bus.on("frame", function() if input.pressed("Gamepad_FaceButton_Left") then M.seen[#M.seen + 1] = "X" end end) end)
for i = 1, 3 do -- the pretend gamepad can lose a press while several test games run; the note tells how many it took and how many arrived
  step(function() if not ui.open_menu then M.presses = i PAD.set{buttons = {"X"}} end end) wait(.3) step(function() PAD.set{buttons = {}} end) wait(1.2)
end
step(function() M.watch.off() note("X: pressed, arrived", {M.presses, #M.seen}) equal(#M.seen, 1, "every X that arrives opens the shop at once") end)
step(function() m = ui.open_menu check(m, "X opens the shop") equal(m.at, 3, "at the next set") end) shot("pad_window")
pad("Right") step(function() check(m.at ~= 3, "DPad selects", m.at) m.at = 3 m.draw() end) wait(.3)
pad("A") wait(.7) step(function() equal(A.rank, 3, "A buys") equal(money.get(), 0, "paid") end)
pad("B") wait(1.4) step(function() check(not ui.open_menu, "B closes") check(not player().allInputLocked, "the controls are back") equal(player().CameraBoom.TargetOffset.Y, 0, "the camera is back") end) pad_off()
-- other people in the same window
for skin, name in pairs({[10] = "Princess", [18] = "Santa"}) do
  step(function() player():SetSkinEnum(skin) end) wait(.6) step(function() m = M.open() m.at = 4 m.draw() end) wait(1.2) shot("window_" .. name .. "_1") wait(1.6) shot("window_" .. name) step(function() m.close() end) wait(1.2)
end
-- the neighbours still open
for id, p in pairs({market = {6440, -8820}, jobs = {6530, -7330}}) do at(p[1], p[2], 0) step(function() equal(zcore.stands.near and zcore.stands.near.id, id, id .. " still answers") end) end
at(6955, -8138, 180) wait(.5) step(function() check(not zcore.stands.near, "nothing where the player arrives") end)
step(function() for k, e in pairs(zcore.bus.errors) do note("error", k .. " x" .. tostring(e)) end equal(next(zcore.bus.errors), nil, "no errors") end)
