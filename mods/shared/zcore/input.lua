-- zcore.input: keyboard, mouse and gamepad.
--   input.action("armory", {"K", "Gamepad_DPad_Up"}, "Open the armory", function() ... end)
--        a named control. The player can change its keys (kept in the save file). Returns a handle; handle.off() removes it.
--        Without a function it is a control to ask about:  input.held("camera_left")  is it down now?
--        All of them are listed on the Keys page of the mod's settings, where the player can change them.
--        A key belongs to one control: when another one has it already, the new control comes without that key and bus.errors says so (tests
--        see it). `true` as fifth argument means "I know, we share it" (E at a stand and E at a cocoa machine: only one of them is near).
--   input.down("LeftAlt")    is a key held?       input.pressed("F")   did it go down this frame?
--   input.axis("MouseX")     mouse movement and gamepad sticks (Gamepad_RightX ...)
--   input.grab(fn) -> handle     while held, ONLY fn(key) hears key presses and the game's own controls are locked
--                                (menus use this). handle.off() gives the controls back. handle.all = true: hears every key there is
--   input.device()  -> "keyboard" or "gamepad", "xbox" / "playstation"     what the player used last
-- Key names are Unreal's: A-Z, Zero-Nine, F1-F12, SpaceBar, Enter, Escape, Tab, LeftShift, LeftControl, LeftAlt, Up Down
-- Left Right, LeftMouseButton, RightMouseButton, MiddleMouseButton, MouseScrollUp, MouseScrollDown, Gamepad_FaceButton_Bottom...
local I = {actions = {}}
local B = require("zcore.bus")
local UEHelpers = require("UEHelpers")
-- what the game itself uses during play; action() refuses these unless `force`
I.GAME = {}
for k in ("One Two Three Four Zero T LeftMouseButton SpaceBar E Escape X Z LeftShift RightMouseButton W A S D Up Down Left Right " ..
  "MouseScrollUp MouseScrollDown Gamepad_FaceButton_Left Gamepad_FaceButton_Bottom Gamepad_FaceButton_Right Gamepad_FaceButton_Top " ..
  "Gamepad_Special_Left Gamepad_Special_Right Gamepad_RightTrigger Gamepad_DPad_Down Gamepad_LeftShoulder Gamepad_LeftTrigger " ..
  "Gamepad_RightShoulder"):gmatch("%S+") do I.GAME[k] = true end

local names = {}
local function key(n) local k = names[n] if not k then k = {KeyName = FName(n)} names[n] = k end return k end
local pc
local function ctl() if not (pc and pc:IsValid()) then pc = UEHelpers.GetPlayerController() end return pc end
-- Every question to the engine costs about 3 millionths of a second and we ask some forty per frame. While the player uses the keyboard, nobody
-- needs to ask for the gamepad (the engine switches over the moment a button or stick of it moves, before our turn in that frame).
local common, pad_on, pad_at = nil, true, -1
local function common_input()                  -- player 1's: with a second player on this computer there are two, one each
  local p = ctl()
  local who = p:IsValid() and p.Player:IsValid() and p.Player:GetAddress()
  for _, s in ipairs(FindAllOf("CommonInputSubsystem") or {}) do
    if s:IsValid() and (not who or s:GetOuter():GetAddress() == who) then return s end
  end
end
local isnt_pad = setmetatable({}, {__index = function(t, n) local v = not n:find("^Gamepad") t[n] = v return v end})
local function pad_awake()
  if pad_at ~= B.frame then
    pad_at = B.frame
    if not (common and common:IsValid()) and B.frame % 60 == 0 then common = common_input() end
    pad_on = I.pads_live or not (common and common:IsValid()) or common:GetCurrentInputType() == 1      -- pads_live: couch co-op, where the game can miss that player 1 is on one
  end
  return pad_on
end
function I.pressed(n) return (isnt_pad[n] or pad_awake()) and ctl():WasInputKeyJustPressed(key(n)) end
function I.down(n) return (isnt_pad[n] or pad_awake()) and ctl():IsInputKeyDown(key(n)) end
function I.axis(n) return (isnt_pad[n] or pad_awake()) and ctl():GetInputAnalogKeyState(key(n)) or 0 end

function I.device()
  if not (common and common:IsValid()) then common = common_input() end
  if common and common:IsValid() and common:GetCurrentInputType() == 1 then
    local n = common:GetCurrentGamepadName():ToString():lower()
    return "gamepad", (n:find("ps") or n:find("play") or n:find("dual")) and "playstation" or "xbox"
  end
  return "keyboard"
end

-- every key a control can be put on
I.ALL = {}
for k in ("A B C D E F G H I J K L M N O P Q R S T U V W X Y Z Zero One Two Three Four Five Six Seven Eight Nine F1 F2 F3 F4 F5 F6 F7 F8 F9 F10 F11 F12 " ..
  "Up Down Left Right SpaceBar Enter Tab BackSpace CapsLock LeftShift RightShift LeftControl RightControl LeftAlt RightAlt Insert Delete Home End PageUp PageDown " ..
  "NumPadZero NumPadOne NumPadTwo NumPadThree NumPadFour NumPadFive NumPadSix NumPadSeven NumPadEight NumPadNine Multiply Add Subtract Decimal Divide " ..
  "Hyphen Equals Comma Period Slash Semicolon Apostrophe LeftBracket RightBracket Backslash Tilde MiddleMouseButton ThumbMouseButton ThumbMouseButton2 LeftMouseButton RightMouseButton " ..
  "Gamepad_FaceButton_Bottom Gamepad_FaceButton_Right Gamepad_FaceButton_Left Gamepad_FaceButton_Top Gamepad_LeftShoulder Gamepad_RightShoulder Gamepad_LeftTrigger Gamepad_RightTrigger " ..
  "Gamepad_DPad_Up Gamepad_DPad_Down Gamepad_DPad_Left Gamepad_DPad_Right Gamepad_LeftThumbstick Gamepad_RightThumbstick Gamepad_Special_Left Gamepad_Special_Right"):gmatch("%S+") do I.ALL[#I.ALL+1] = k end

local function saved() return require("zcore.save").get("controls") end
function I.action(id, keys, label, fn, force)
  if type(keys) == "string" then keys = {keys} end
  for _, k in ipairs(keys) do assert(force or not I.GAME[k], id .. ": the game already uses " .. k) end
  local own = {}
  for _, k in ipairs(keys) do
    local who, both
    if not force then for o, x in pairs(I.actions) do if o ~= id and not x.shared then for _, q in ipairs(I.keys(o)) do if q == k then who = x end end end end end
    if who then
      for _, q in ipairs(who.default) do both = both or q == k end
      local line = "control '" .. id .. "': " .. k .. " belongs to '" .. who.id .. "' already"
      B.log(line)
      if both then B.errors[line] = (B.errors[line] or 0) + 1 end                     -- not when the player has put the other one there
    else own[#own+1] = k end
  end
  local a = {id = id, default = own, label = label, fn = fn, owner = B.owner or "core", shared = force}
  a.off = function() I.actions[id] = nil end
  I.actions[id] = a
  return a
end
function I.keys(id) local s = saved()[id] if type(s) == "table" and #s > 0 then return s end return type(s) == "string" and {s} or I.actions[id].default end
function I.held(id) if I.actions[id] and not I.actions[id].dead then for _, k in ipairs(I.keys(id)) do if I.down(k) then return true end end end return false end
local function pad(k) return k:find("^Gamepad") ~= nil end
-- rebind("armory", "K"): the control moves to that key; its gamepad button stays (and the other way round). nil = back to default.
-- Another control of ours that had the key gets the old key in exchange; returns that control, or nil and the reason when the game uses the key.
function I.rebind(id, k)
  local s, other = saved(), nil
  if k == nil then                                             -- back to its own key; a control that has taken that key meanwhile goes back too
    s[id] = nil
    for o in pairs(I.actions) do if o ~= id and s[o] ~= nil then
      local hit for _, x in ipairs(I.keys(o)) do for _, q in ipairs(I.actions[id] and I.actions[id].default or {}) do hit = hit or x == q end end
      if hit then I.rebind(o, nil) end
    end end
    require("zcore.save").soon()
    return
  end
  if I.GAME[k] then return nil, I.name(k) .. " is taken by the game" end
  local function move(who, from, to)
    local l, done = {}, false
    for _, x in ipairs(I.keys(who)) do if x == from then x, done = to, true end if x then l[#l+1] = x end end
    if not done and to then l[#l+1] = to end
    s[who] = l
  end
  local was for _, x in ipairs(I.keys(id)) do if pad(x) == pad(k) then was = x break end end
  if was == k then return end
  for o, a in pairs(I.actions) do if o ~= id then for _, x in ipairs(I.keys(o)) do if x == k then other = a move(o, k, was) break end end end end
  move(id, was, k)
  require("zcore.save").soon()
  return other
end
I.NICE = {LeftMouseButton = "Left mouse", RightMouseButton = "Right mouse", MiddleMouseButton = "Middle mouse", LeftControl = "Ctrl", RightControl = "Right Ctrl", LeftShift = "Shift", LeftAlt = "Alt",
  SpaceBar = "Space", Gamepad_DPad_Up = "DPad up", Gamepad_DPad_Down = "DPad down", Gamepad_DPad_Left = "DPad left", Gamepad_DPad_Right = "DPad right", Gamepad_FaceButton_Bottom = "Pad A", Gamepad_FaceButton_Right = "Pad B", Gamepad_FaceButton_Left = "Pad X", Gamepad_FaceButton_Top = "Pad Y", Gamepad_LeftShoulder = "Pad LB",
  Gamepad_RightShoulder = "Pad RB", Gamepad_LeftTrigger = "Pad LT", Gamepad_RightTrigger = "Pad RT", Gamepad_LeftThumbstick = "Left stick", Gamepad_RightThumbstick = "Right stick",
  Zero = "0", One = "1", Two = "2", Three = "3", Four = "4", Five = "5", Six = "6", Seven = "7", Eight = "8", Nine = "9"}
function I.name(k) return not k and "no key" or I.NICE[k] or (k:gsub("^Gamepad_", "Pad "):gsub("FaceButton_", ""):gsub("(%l)(%u)", "%1 %2"):gsub("_", " ")) end

-- grab: menus take over
local WATCH = {"Up", "Down", "Left", "Right", "W", "A", "S", "D", "Enter", "SpaceBar", "E", "Escape", "Tab", "BackSpace", "Q",
  "LeftMouseButton", "RightMouseButton", "MouseScrollUp", "MouseScrollDown", "Gamepad_DPad_Up", "Gamepad_DPad_Down", "Gamepad_DPad_Left",
  "Gamepad_DPad_Right", "Gamepad_FaceButton_Bottom", "Gamepad_FaceButton_Right", "Gamepad_LeftShoulder", "Gamepad_RightShoulder",
  "R", "PageUp", "PageDown", "Home", "End", "Delete", "Gamepad_FaceButton_Left", "Gamepad_FaceButton_Top"}
local AGAIN = {"Up", "Down", "Left", "Right", "W", "A", "S", "D", "Gamepad_DPad_Up", "Gamepad_DPad_Down", "Gamepad_DPad_Left", "Gamepad_DPad_Right",
  "Gamepad_LeftStick_Up", "Gamepad_LeftStick_Down", "Gamepad_LeftStick_Left", "Gamepad_LeftStick_Right"} -- held down, these repeat
local grabs = {}
local saw, quiet = false, 0                    -- see late()
local function controls_of(pc)                 -- the input system of that player (there is one for each local player)
  local who = pc:IsValid() and pc.Player:IsValid() and pc.Player:GetAddress()
  for _, s in ipairs(FindAllOf("EnhancedInputLocalPlayerSubsystem") or {}) do
    if s:IsValid() and (not who or s:GetOuter():GetAddress() == who) then return s end
  end
end
local function lock(on)
  local p = UEHelpers.GetPlayer()
  if p:IsValid() then pcall(function()
    p.allInputLocked = on p.firingLocked = on
    -- A key that is down now is let go inside the menu, where the game cannot hear it, and would stay "pressed" (the gun fires on).
    -- So let go of everything for it, both when the menu opens and when the controls come back.
    if p:GetClass():GetFName():ToString() == "BP_PlayerCharacter_C" then
      p:SR_SetAutoFiring(false)
      for i = 1, #p.InputStates do if p.InputStates[i] then p.InputStates[i] = false p:SR_InputChange(false, i - 1) end end
    end
  end) end
  -- Locking alone still lets Esc open the game's own pause screen, so its key list is taken away too.
  local sub, list = controls_of(ctl()), ctl().DefaultMappingContext
  if sub and sub:IsValid() and list:IsValid() then
    if on then sub:RemoveMappingContext(list, {}) else sub:AddMappingContext(list, 0, {}) end
  end
  ctl().bShowMouseCursor = on or I.had_cursor or false
end
function I.grab(fn)
  local g = {fn = fn, owner = B.owner or "core", since = B.frame}
  g.off = function()
    if g.dead then return end
    g.dead = true
    for i = #grabs, 1, -1 do if grabs[i] == g then table.remove(grabs, i) end end
    if #grabs == 0 then I.release = .25 end -- the key that closed the menu must not also do something in the game
  end
  if #grabs == 0 and I.release then I.release = nil elseif #grabs == 0 then I.had_cursor = ctl().bShowMouseCursor lock(true) end
  if #grabs == 0 then saw, quiet = I.down("LeftMouseButton") or I.down("Gamepad_FaceButton_Bottom"), os.clock() end   -- held since before the menu: letting go means nothing
  grabs[#grabs+1] = g
  return g
end
function I.grabbed() return #grabs > 0 end

-- With a gamepad, the game's menu system often keeps the A button and the left stick for itself, as a pretend mouse: A arrives as a click of the
-- left mouse button wherever the pointer is, the stick not at all (seen in about every second test, whenever the window does not hold the
-- mouse). So in a menu a click while the gamepad is in use IS the A button, and the stick is read from its position.
local leaning
local function lean()                                          -- the stick has just been pushed: "Gamepad_LeftStick_Up" ...
  local x, y = I.axis("Gamepad_LeftX"), I.axis("Gamepad_LeftY")
  local far = math.max(math.abs(x), math.abs(y))
  local k = far > (leaning and .35 or .5) and (math.abs(x) > math.abs(y) and (x > 0 and "Gamepad_LeftStick_Right" or "Gamepad_LeftStick_Left") or (y > 0 and "Gamepad_LeftStick_Up" or "Gamepad_LeftStick_Down")) or nil
  local new = k ~= leaning and k or nil
  leaning = k
  return new
end
-- And when the mouse was touched last, the game uses the first press (A or the mouse button) only to take hold of the mouse: we never hear of it,
-- just of the letting go. So letting go without a press before it counts as the press. One button with two names: it can be pressed as a click and
-- let go as A, that is still one press.
local function late()
  local now, down, up = os.clock(), I.pressed("LeftMouseButton") or I.pressed("Gamepad_FaceButton_Bottom"), nil
  if down then saw, quiet = true, now end
  for _, k in ipairs({"LeftMouseButton", "Gamepad_FaceButton_Bottom"}) do if ctl():WasInputKeyJustReleased(key(k)) then up = up or k end end
  if not up then return end
  local lost = not saw and now - quiet > .15
  saw, quiet = false, now
  return lost and up or nil
end
function I.step(dt)
  local g = grabs[#grabs]
  if g then
    local up = late()
    if B.frame <= g.since then return end
    local function real(k) return k == "LeftMouseButton" and I.device() == "gamepad" and "Gamepad_FaceButton_Bottom" or k end
    if up then B.guard(g, "menu key", g.fn, real(up)) return end
    if g.all then for _, k in ipairs(I.ALL) do if I.pressed(k) then B.guard(g, "menu key", g.fn, real(k)) return end end return end
    if not g.began then g.began, leaning = true, nil lean() end                         -- a stick that was pushed before the menu came does not count
    local pushed = lean()
    if pushed then
      g.held, g.wait = pushed, .4
      B.guard(g, "menu key", g.fn, pushed)
      if g.dead or grabs[#grabs] ~= g then return end
    end
    for _, k in ipairs(WATCH) do if I.pressed(k) then
      k = real(k)
      g.held, g.wait = k, .4
      B.guard(g, "menu key", g.fn, k)
      if g.dead or grabs[#grabs] ~= g then return end
    end end
    if g.held then
      local ok = false for _, k in ipairs(AGAIN) do if k == g.held then ok = k:find("LeftStick") and k == leaning or not k:find("LeftStick") and I.down(k) break end end
      if not ok then g.held = nil
      else g.wait = g.wait - dt if g.wait <= 0 then g.wait = .11 B.guard(g, "menu key", g.fn, g.held, true) end end
    end
    return
  end
  if I.release then
    I.release = I.release - dt
    if I.release > 0 then return end
    I.release = nil lock(false)
  end
  for id, a in pairs(I.actions) do
    if a.fn and not a.dead then for _, k in ipairs(I.keys(id)) do if I.pressed(k) then B.guard(a, "control " .. id, a.fn, k) break end end end
  end
end
function I.install()
  if I.installed then return end
  I.installed = true
  B.on("frame", I.step, "input")
  B.on("level", function() grabs, pc, I.release = {}, nil, nil end, "input")
  B.on("stop", function() if #grabs > 0 or I.release then grabs, I.release = {}, nil lock(false) end end, "input")
end
return I
