-- A pretend mouse and gamepad for test games (tools/testpad). Nothing of the player's own mouse or gamepad is touched. Hidden mode is needed for
-- the mouse; the gamepad works in null mode too. Each call is a queued step like in harness.lua:
--   mouse_to(960, 540)            move the mouse, in the 1920 x 1080 screen that zcore.ui uses
--   click(960, 540)               move there and press the left button
--   pad("A")  pad({"X"}, .5)      press gamepad buttons (A B X Y LB RB LT RT Up Down Left Right Start Back LS RS), hold for seconds
--   pad_stick(lx, ly, rx, ry [, seconds])   hold the sticks (-1..1, up is +1); without seconds they stay until the next call
--   pad_off()                     unplug it
-- Inside a step the same things work at once with PAD.set{lx = 1, buttons = {"A"}, x = 960, y = 540}.
PAD = {on = false, x = -1, y = -1, lx = 0, ly = 0, rx = 0, ry = 0, buttons = {}}
local BIT = {Up = 1, Down = 2, Left = 4, Right = 8, Start = 16, Back = 32, LS = 64, RS = 128, LB = 256, RB = 512, A = 4096, B = 8192, X = 16384, Y = 32768}
local loaded
local function write()
  local n, lt, rt = 0, 0, 0
  for _, b in ipairs(PAD.buttons) do if b == "LT" then lt = 255 elseif b == "RT" then rt = 255 else n = n + (BIT[b] or error("no gamepad button " .. b)) end end
  local function a(v) return math.floor(math.max(-1, math.min(1, v)) * 32767) end
  local f = assert(io.open(LAB .. "/pad.txt", "r+") or io.open(LAB .. "/pad.txt", "w"))
  f:write(string.format("%d %d %d %d %d %d %d %d %d %d          ", PAD.x, PAD.y, PAD.on and 1 or 0, n, lt, rt, a(PAD.lx), a(PAD.ly), a(PAD.rx), a(PAD.ry))) f:close()
  if not loaded then
    loaded = true
    local fn, err = package.loadlib(ZMOD .. "/tools/testpad/testpad.dll", "start")
    if not fn then error("test pad: " .. tostring(err)) end
    fn()
  end
end
function PAD.set(o)
  for k, v in pairs(o) do PAD[k] = v end
  if o.x then local v = StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary"):GetViewportSize(player()) PAD.x, PAD.y = math.floor(o.x * v.X / 1920 + .5), math.floor(o.y * v.Y / 1080 + .5) T.mouse = {PAD.x, PAD.y} end
  if o.lx or o.ly or o.rx or o.ry or o.buttons then PAD.on = true end
  write()
end
-- wait for so many seconds, but at least a few pictures: a busy computer draws only a few a second, and a short press falls in between
local KSL = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
local function hold_for(secs)
  local t0, f0
  wait_for(function() t0, f0 = t0 or os.clock(), f0 or KSL:GetFrameCount() return os.clock() - t0 >= secs and KSL:GetFrameCount() - f0 >= 4 end, secs + 20, "a few pictures")
end
function mouse_to(x, y) step(function() PAD.set{x = x, y = y} end) wait(.35) end
function click(x, y) if x then mouse_to(x, y) end press("LeftMouseButton", .1) wait(.1) end
function pad(b, hold) step(function() PAD.set{buttons = type(b) == "table" and b or {b}} end) hold_for(hold or .12) step(function() PAD.set{buttons = {}} end) hold_for(.12) end
function pad_stick(lx, ly, rx, ry, secs) step(function() PAD.set{lx = lx or 0, ly = ly or 0, rx = rx or 0, ry = ry or 0} end) if secs then hold_for(secs) step(function() PAD.set{lx = 0, ly = 0, rx = 0, ry = 0} end) hold_for(.1) end end
function pad_off() step(function() PAD.on = false write() end) wait(.2) end
return "pad loaded"
