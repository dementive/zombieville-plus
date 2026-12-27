-- Everything of ours with a (pretend) gamepad: a stand, its board, a shop, the settings through the game's pause screen, the camera. Run with --mode hidden --start town
local ui, input, cam, set, m, bought, put, y0, v0 = nil, nil, nil, nil, nil, 0, 0
local ok
local ART = ZMOD .. "/art/fx/"
step(function() zc_load({"carnival"}) ui, input, cam, set = zcore.ui, zcore.input, zcore.camera, require("zcore.settings") zc_guns(false) zcore.money.add(5000) end) wait(3)
pad_stick(0, 0, 0, 0) wait(1) mouse_to(300, 900) -- A may arrive as a click of the pretend mouse, so that has to be inside the window
step(function() player():K2_SetActorLocation({X = 6560, Y = -7950, Z = 62}, false, {}, true) y0 = player():K2_GetActorLocation() end) wait(.6)
pad_stick(1, 0, 0, 0, .5) step(function() local l = player():K2_GetActorLocation() check((l.X - y0.X) ^ 2 + (l.Y - y0.Y) ^ 2 > 100 ^ 2, "the left stick walks") equal(input.device(), "gamepad", "the game knows it is a gamepad") end)
step(function() player():K2_SetActorLocation({X = 6640, Y = -7750, Z = 62}, false, {}, true) end) wait(1) shot("pad_stand")
pad("X") wait(.8) step(function() m = ui.open_menu check(m, "X opens the stand") end) shot("pad_board")
pad("Down") step(function() equal(m.at, 2, "DPad down") end) pad("Up") step(function() equal(m.at, 1, "DPad up") end)
pad_stick(0, -1, 0, 0, .15) step(function() equal(m.at, 2, "left stick down") end)
pad("B") wait(1) step(function() check(not ui.open_menu, "B closes") check(not input.grabbed() and not player().allInputLocked, "controls are back") end)
-- a shop
step(function() player():K2_SetActorLocation({X = 6955, Y = -8138, Z = 62}, false, {}, true)
  local l, own = {}, {}
  m = ui.shop{title = "PAD SHOP", tabs = {{label = "One", items = function() local l = {} for i = 1, 12 do l[i] = {label = "Thing " .. i, icon = ART .. "gear.png", price = 100, owned = own[i], buy = function() own[i] = true bought = bought + 1 end, pick = function() put = i end, alt = own[i] and function() own[i] = nil end or nil, alt_action = "Sell", detail = "It is a thing."} end return l end}, {label = "Two", items = {{label = "Other"}}}}} end) wait(.5) shot("pad_shop")
-- a diary of what arrives while A is pressed, for the case that it does not work
local diary = {}
step(function() bus.on("frame", function() if not diary then return end for _, k in ipairs({"Gamepad_FaceButton_Bottom", "LeftMouseButton"}) do
  if input.pressed(k) then diary[#diary+1] = "+" .. k end if pc():WasInputKeyJustReleased({KeyName = FName(k)}) then diary[#diary+1] = "-" .. k end end end) end)
pad("A") wait(.2) step(function() note("diary", table.concat(diary, " ") .. " | " .. input.device()) equal(bought, 1, "A buys") end) pad("A") wait(.2) step(function() equal(put, 1, "A puts it on") end) wait(.2) shot("pad_owned")
pad("X") wait(.2) step(function() check(not m.item().owned, "X sells") end)
-- the window has lost hold of the mouse and the mouse was moved last: the game eats the first press, every press must still count exactly once
local had
for i = 1, 3 do
  step(function() StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary"):SetInputMode_GameAndUIEx(pc(), CreateInvalidObject(), 0, false, false) end) wait(.2)
  mouse_to(i % 2 == 1 and 960 or 300, 1000) step(function() m.at = 3 + i m.draw() had, diary = bought, {} end) wait(.2)
  pad("A") wait(.3) step(function() note("diary eaten " .. i, table.concat(diary, " ") .. " | " .. input.device()) equal(bought - had, 1, "A after the mouse, round " .. i) end)
end
step(function() m.at = 1 m.draw() diary = nil end)
pad("Right") step(function() equal(m.at, 2, "DPad right") end) pad_stick(1, 0, 0, 0, .15) step(function() equal(m.at, 3, "stick right") end)
pad("RB") wait(.2) step(function() equal(m.tab, 2, "RB: next tab") end) pad("LB") wait(.2) step(function() equal(m.tab, 1, "LB: tab before") end)
local been = {}
step(function() been.watch = bus.on("frame", function() local k = m.on_exit and "exit" or m.at if been.last ~= k then been.last = k been[#been+1] = k end end) end)
pad_stick(0, -1, 0, 0, 1.3) step(function() been.watch.off() been.watch = nil check(#been > 4, "holding the stick runs on by itself", been) end)
pad("B") wait(.8) step(function() check(not ui.open_menu, "B closes the shop") end)
-- the settings, through the game's own pause screen
pad("Start") wait(1.5) shot("pad_pause") step(function() check(set.pause_button and set.pause_button:IsValid(), "Start opens the pause screen, our button is on it") end)
local function ours() local b = set.pause_button return b and b:IsValid() and (b:HasKeyboardFocus() or b:HasUserFocus(pc()) or b:IsHovered()) end
-- One press after the other, each let go as soon as the row has changed: a button that stays down for .2 s runs on to the next row (the game's
-- own way), and on a busy computer a press of a fixed time gets that long.
local function row() local p = FindFirstOf("WBP_PauseScreen_C") for i, b in ipairs({p.Button_ReturnToGame, p.Button_Options, set.pause_button, p.Button_ExitToTitle}) do if b:HasKeyboardFocus() or b:HasUserFocus(pc()) then return i end end return 0 end
for i = 1, 3 do
  local from, t0
  step(function() from, t0 = row(), os.clock() note("row" .. i, from) if not ours() then PAD.set{buttons = {"Down"}} end end)
  wait_for(function() return ours() or row() ~= from or os.clock() - t0 > 1.5 end, 10, "the next row")
  step(function() PAD.set{buttons = {}} end) wait(.35)
end
shot("pad_pause_ours") step(function() ok = ours() check(ok, "DPad reaches our button") end)
step(function() if not ok then PAD.set{buttons = {"B"}} else PAD.set{buttons = {"A"}} end end) wait(.12) step(function() PAD.set{buttons = {}} end) wait(1) shot("pad_settings") step(function() m = ui.open_menu check(m, "A opens the settings") v0 = cam.get().zoom end)
pad("Down") pad("Right") pad("Right") wait(.2) step(function() check(cam.wanted().zoom > v0 + .01, "DPad right moves the slider", cam.wanted().zoom) end)
pad("RB") pad("RB") wait(.3) shot("pad_keys") pad("Down") pad("A") wait(.3) shot("pad_new_key") pad("Up") wait(.4) shot("pad_new_key_done")
pad("X") wait(.2) pad("B") wait(1) step(function() check(not ui.open_menu, "B closes the settings") check(not StaticFindObject("/Script/Engine.Default__GameplayStatics"):IsGamePaused(player()), "the game runs on") v0 = cam.wanted() v0 = {view = v0.view, yaw = v0.yaw} end)
-- the camera
pad("RS") wait(.5) step(function() check(cam.wanted().view ~= v0.view, "right stick click: next view", {cam.wanted().view, v0.view}) end)
step(function() PAD.set{buttons = {"RS"}, rx = 1} end) wait(.7) step(function() PAD.set{buttons = {}, rx = 0} end) wait(.4)
step(function() check(math.abs(cam.wanted().yaw - v0.yaw) > 20, "right stick held and pushed: the camera turns", cam.wanted().yaw) end) shot("pad_turned")
-- nothing broke
pad_off() step(function() local n = 0 for k in pairs(bus.errors) do n = n + 1 note("error" .. n, k) end equal(n, 0, "no errors") end)
