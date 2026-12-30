-- zcore.camera: zoom out, turn and tilt the view; walking and aiming turn with it, and whatever stands between the camera and the
-- player turns to glass (zcore/seethrough.lua).
--   Player controls (rebindable): hold LeftControl + mouse wheel = zoom    Q / R = turn    hold middle mouse = turn and tilt
--                                 PageUp / PageDown = zoom    V = next view (roomy, wide, high, close, classic)
--                                 gamepad: press the right stick = next view, hold it down and move it = turn and tilt
--   camera.view("wide")                 go to a ready-made view
--   camera.set{zoom=, yaw=, pitch=}     zoom 1 = the game's own distance, 2.2 = furthest; degrees
--   camera.shake(1, .4)                 strength 0.3 (thump) to 3 (earthquake), seconds
--   camera.look_at(where, seconds)      glide over to something (a boss arriving), then back
--   camera.fly{at = where, height = 11000, pitch = -84, fov = 60, hold = 1.4, secs = 3, done = fn}      start high above `at`, stand still for
--                                       `hold` seconds (after `black` seconds of a dark screen), then glide down to the player. Any key skips it. Nobody can hurt the player meanwhile.
--                                       Maps do this by themselves on arrival: `flight` in maps.define. camera.flying() = is it on?
--   camera.get()                        what is on screen now: {zoom=, yaw=, pitch=}
local C = {on = true, MIN = .55, MAX = 2.2}
local B, I = require("zcore.bus"), require("zcore.input")
local UEHelpers = require("UEHelpers")
local BASE, FOV = 2000, 35
local rad, sin, cos, min, max, abs, exp = math.rad, math.sin, math.cos, math.min, math.max, math.abs, math.exp
C.VIEWS = {
  roomy = {zoom = 1.35, yaw = 0, pitch = -36}, classic = {zoom = 1, yaw = 0, pitch = -30}, wide = {zoom = 1.7, yaw = 0, pitch = -42},
  high = {zoom = 1.9, yaw = 0, pitch = -58}, close = {zoom = .7, yaw = 0, pitch = -26}}
C.ORDER = {"roomy", "wide", "high", "close", "classic"}
local S                                        -- the player's choice, kept in the save file
local now = {zoom = 1, yaw = 0, pitch = -30}   -- what is on screen: glides towards S
local opt = {turn = 1, shake = 1, glass = true, flight = true}
local shakes, pan = {}, nil
local fly                                      -- the opening flight, see C.fly

local sub, ctx, taken, catcher
local asked, answer
local function is_player(p)                    -- the name of a class costs, and a body does not change its own
  local a = p:GetAddress()
  if a ~= asked or B.frame % 60 == 0 then asked, answer = a, p:GetClass():GetFName():ToString() == "BP_PlayerCharacter_C" end
  return answer
end
local function subsystem()                     -- player 1's: with a second player on this computer there are two
  if not (sub and sub:IsValid()) then
    local who = UEHelpers.GetPlayerController().Player
    sub = nil
    for _, s in ipairs(FindAllOf("EnhancedInputLocalPlayerSubsystem") or {}) do
      if s:IsValid() and who:IsValid() and s:GetOuter():GetAddress() == who:GetAddress() then sub = s end
    end
  end
  return sub
end
-- The game turns keys into compass directions, so its own walking keys are unplugged and the same keys are fed in by
-- step(), turned with the camera. The mouse wheel likewise, so that it can zoom while LeftControl is held.
local function take_over()
  local pc = UEHelpers.GetPlayerController()
  ctx = pc.DefaultMappingContext
  if not ctx:IsValid() then return end
  if taken and #ctx.Mappings == taken then return end
  for _, a in ipairs({pc.MoveAction, pc.AimAction, pc.NextWeaponAction, pc.PreviousWeaponAction}) do ctx:UnmapAllKeysFromAction(a) end
  taken = #ctx.Mappings
  if not I.grabbed() then subsystem():RequestRebuildControlMappings({}, 1) end
end
local function stick(x, y)
  local l = math.sqrt(x * x + y * y)
  if l < .2 then return 0, 0 end
  local k = min(1, (l - .2) / .75) / l
  return x * k, y * k
end
local clicked                                  -- the right stick is held down: seconds, or false once it was used for turning
local function walk(dt)
  local pc = UEHelpers.GetPlayerController()
  local s = subsystem()
  if not s or not s:IsValid() then return end
  local function on(a, b) return (I.down(a) or I.down(b)) and 1 or 0 end
  local x, y = on("D", "Right") - on("A", "Left"), on("W", "Up") - on("S", "Down")
  local gx, gy = stick(I.axis("Gamepad_LeftX"), I.axis("Gamepad_LeftY"))
  if x == 0 and y == 0 then x, y = gx, gy end
  local a = rad(now.yaw)
  local c, d = cos(a), sin(a)
  if x ~= 0 or y ~= 0 then
    local l = math.sqrt(x * x + y * y)
    if l > 1 then x, y = x / l, y / l end
    s:InjectInputVectorForAction(pc.MoveAction, {X = x * c + y * d, Y = y * c - x * d, Z = 0}, {}, {})
  end
  local ax, ay = stick(I.axis("Gamepad_RightX"), -I.axis("Gamepad_RightY"))     -- the engine reports this one upside down
  if I.held("camera_stick") then
    if clicked == nil then clicked = 0 elseif clicked then clicked = clicked + dt end
    if ax ~= 0 or ay ~= 0 then
      clicked = false
      C.set{yaw = S.yaw + ax * 150 * opt.turn * dt, pitch = S.pitch + ay * 60 * dt}
    end
  else
    if clicked and clicked < .35 then C.next() end
    clicked = nil
    if ax ~= 0 or ay ~= 0 then s:InjectInputVectorForAction(pc.AimAction, {X = ax * c + ay * d, Y = ay * c - ax * d, Z = 0}, {}, {}) end
  end
  local up, down = I.pressed("MouseScrollUp"), I.pressed("MouseScrollDown")
  if up or down then
    if I.held("camera_wheel") then C.set{zoom = S.zoom * (up and .88 or 1.136)}
    else s:InjectInputVectorForAction(up and pc.NextWeaponAction or pc.PreviousWeaponAction, {X = 1, Y = 0, Z = 0}, {}, {}) end
  end
end

function C.set(o)
  if o.zoom then S.zoom = max(C.MIN, min(C.MAX, o.zoom)) end
  if o.yaw then S.yaw = o.yaw end
  if o.pitch then S.pitch = max(-80, min(-20, o.pitch)) end
  require("zcore.save").soon()
end
function C.view(name)
  local v = C.VIEWS[name]
  S.view = name
  C.set{zoom = v.zoom, pitch = v.pitch, yaw = math.floor(S.yaw / 360 + .5) * 360 + v.yaw}
end
function C.next()
  for i, n in ipairs(C.ORDER) do if n == S.view then C.view(C.ORDER[i % #C.ORDER + 1]) return end end
  C.view(C.ORDER[1])
end
function C.shake(k, secs) if opt.shake > 0 then shakes[#shakes+1] = {k = (k or 1) * opt.shake, t = 0, secs = secs or .4} end end
function C.look_at(p, secs) pan = {at = type(p) == "table" and p or p:K2_GetActorLocation(), left = secs or 2, w = 0} end
-- fly: the controls are locked until it is over; a key press shortens the rest to a third of a second
function C.fly(o)
  if not C.on or fly then return false end
  local p = UEHelpers.GetPlayer()
  if not p:IsValid() or not is_player(p) or I.grabbed() then return false end
  fly = {at = o.at, dist = o.height or 11000, pitch = o.pitch or -84, yaw = o.yaw, fov = o.fov or 60, hold = o.hold or 1.4, secs = o.secs or 3, black = o.black or 0, t = 0, w = 1, done = o.done, life = p.CurrentHealth}
  fly.keys = I.grab(function() if fly and not fly.skip and fly.black <= 0 and fly.t > .15 then fly.skip = {t = 0, w = fly.w} end end)
  fly.keys.all = true
  UEHelpers.GetPlayerController().bShowMouseCursor = false
  return true
end
function C.flying() return fly ~= nil end
function C.likes_flights() return opt.flight end
local function land(p, boom)                   -- over, or something went wrong: everything back to normal
  local f = fly
  fly = nil
  f.keys.off()
  boom.TargetOffset = {X = 0, Y = 0, Z = 0}
  if f.cam and f.cam:IsValid() then f.cam:SetFieldOfView(f.normal) end
  if f.lag ~= nil then boom.bEnableCameraLag = f.lag end
  if f.done then B.guard(nil, "flight", f.done) end
end
local function flight(p, boom, l, dt)          -- weight 1 = up there, 0 = the normal view
  local f = fly
  if not f.cam then
    f.cam = p.TopDownCameraComponent
    f.normal, f.lag = f.cam.FieldOfView, boom.bEnableCameraLag
    boom.bEnableCameraLag = false
  end
  if p.IsDead or not B.in_mission and f.t > 1 and B.in_town then return land(p, boom) end
  f.black = f.black - min(dt, .05)             -- the game fades in from black: the clock starts when there is something to see
  if f.black <= 0 then f.t = f.t + min(dt, .05) end
  if f.skip then f.skip.t = f.skip.t + dt f.w = f.skip.w * max(0, 1 - f.skip.t / .35)
  else local k = max(0, min(1, (f.t - f.hold) / f.secs)) f.w = 1 - k * k * k * (k * (k * 6 - 15) + 10) end
  if B.host() and p.CurrentHealth < f.life then p.CurrentHealth = f.life end
  if f.w <= 0 then return land(p, boom) end
  local w = f.w
  boom.TargetArmLength = math.exp(math.log(BASE * now.zoom) * (1 - w) + math.log(f.dist) * w)   -- even to the eye, near and far
  local yaw = now.yaw + ((f.yaw or now.yaw) - now.yaw) * w
  boom:K2_SetWorldRotation({Pitch = now.pitch + (f.pitch - now.pitch) * w, Yaw = yaw, Roll = 0}, false, {}, true)
  local side = w ^ .6                          -- drifts over to the player late, so that the middle of the map stays in the picture
  boom.TargetOffset = {X = (f.at.X - l.X) * side, Y = (f.at.Y - l.Y) * side, Z = 0}
  f.cam:SetFieldOfView(f.normal + (f.fov - f.normal) * w)
  return true
end
function C.get() return now end
function C.wanted() return S end

-- The READY arrow and the countdown over the helicopter circle are flat plates that face the game's own camera: they turn along with ours.
local plates
local function turn_plates()
  if not B.in_town then plates = nil return end
  if not plates then
    if B.frame % 40 ~= 0 then return end
    local c = FindFirstOf("BP_MissionStartCircle_C")
    if not (c and c:IsValid()) then return end
    plates = {c.Widget, c.CountdownWidget}
  end
  if plates.yaw == now.yaw and plates.pitch == now.pitch then return end
  plates.yaw, plates.pitch = now.yaw, now.pitch
  for i = 1, 2 do local w = plates[i] if w and w:IsValid() then w:K2_SetWorldRotation({Pitch = max(0, -now.pitch - 30), Yaw = 180 + now.yaw, Roll = 0}, false, {}, true) end end
end

local since, shaken = 0, true
function C.step(dt)
  if not C.on or not B.ready then return end
  local p = UEHelpers.GetPlayer()
  if not p:IsValid() or not is_player(p) then return end
  local boom = p.CameraBoom
  if not boom:IsValid() then return end
  if B.frame % 30 == 0 or not taken then take_over() end
  if catcher ~= p:GetAddress() then             -- the invisible plate the mouse is aimed at: big enough for the furthest view
    catcher = p:GetAddress()
    if p.MouseCatcher and p.MouseCatcher:IsValid() then p.MouseCatcher:SetBoxExtent({X = 9000, Y = 9000, Z = 5}, false) end
  end
  if not I.grabbed() then
    walk(dt)
    local turn = (I.held("camera_left") and 1 or 0) - (I.held("camera_right") and 1 or 0)
    if turn ~= 0 then S.yaw = S.yaw + turn * 130 * opt.turn * dt require("zcore.save").soon() end
    local z = (I.held("camera_out") and 1 or 0) - (I.held("camera_in") and 1 or 0)
    if z ~= 0 then C.set{zoom = S.zoom * exp(z * dt * 1.1)} end
    if I.held("camera_drag") then
      C.set{yaw = S.yaw + I.axis("MouseX") * 2.2 * opt.turn, pitch = S.pitch + I.axis("MouseY") * 1.4 * opt.turn}
    end
  end
  local k = 1 - exp(-dt * 9)
  for _, n in ipairs({"zoom", "yaw", "pitch"}) do now[n] = abs(S[n] - now[n]) < 1e-4 and S[n] or now[n] + (S[n] - now[n]) * k end
  boom.TargetArmLength = BASE * now.zoom
  local r = boom.RelativeRotation               -- through the engine's own function: just writing the value shows nothing until the player moves
  if abs(r.Yaw - now.yaw) > .001 or abs(r.Pitch - now.pitch) > .001 then boom:K2_SetWorldRotation({Pitch = now.pitch, Yaw = now.yaw, Roll = 0}, false, {}, true) end
  local ox, oy, oz = 0, 0, 0
  for i = #shakes, 1, -1 do
    local s = shakes[i]
    s.t = s.t + dt
    local f = 1 - s.t / s.secs
    if f <= 0 then table.remove(shakes, i)
    else local a = 16 * s.k * f * f oy = oy + sin(s.t * 71) * a oz = oz + sin(s.t * 83 + 1) * a end
  end
  if ox ~= 0 or oy ~= 0 or oz ~= 0 or shaken then boom.SocketOffset = {X = ox, Y = oy, Z = oz} end
  shaken = ox ~= 0 or oy ~= 0 or oz ~= 0
  local l = p:K2_GetActorLocation()
  if pan then
    pan.left = pan.left - dt
    pan.w = pan.w + ((pan.left > 0 and 1 or 0) - pan.w) * (1 - exp(-dt * 5))
    boom.TargetOffset = {X = (pan.at.X - l.X) * pan.w, Y = (pan.at.Y - l.Y) * pan.w, Z = 0}
    if pan.left < 0 and pan.w < .003 then pan = nil boom.TargetOffset = {X = 0, Y = 0, Z = 0} end
  end
  turn_plates()
  if fly and flight(p, boom, l, dt) then return end
  since = since + dt
  local glass = require("zcore.seethrough")
  if since > .1 then since = 0 glass.on = opt.glass glass.check(l, now.yaw, now.pitch) end
  glass.step(dt)
end

function C.install()
  if C.installed then return end
  C.installed = true
  S = require("zcore.save").get("camera", {})
  if not S.v then                               -- first time (or a save from before the roomy view): start with the view that shows more
    if not S.zoom or (S.zoom == 1 and S.pitch == -30) then S.zoom, S.pitch, S.view = C.VIEWS.roomy.zoom, C.VIEWS.roomy.pitch, "roomy" end
    S.v, S.yaw, S.view = 2, S.yaw or 0, S.view or "roomy"
  end
  S.pitch = min(-20, S.pitch)
  now = {zoom = S.zoom, yaw = S.yaw, pitch = S.pitch}
  require("zcore.seethrough")
  I.action("camera_view", "V", "Next camera view", C.next)
  I.action("camera_left", "Q", "Turn camera left") I.action("camera_right", "R", "Turn camera right")
  I.action("camera_in", "PageUp", "Zoom in") I.action("camera_out", "PageDown", "Zoom out")
  I.action("camera_wheel", "LeftControl", "Hold: mouse wheel zooms") I.action("camera_drag", "MiddleMouseButton", "Hold: mouse turns camera")
  I.action("camera_stick", "Gamepad_RightThumbstick", "Camera: click for the next view, hold to turn")
  local set = require("zcore.settings")
  set.page("camera", {label = "Camera", order = 1})
  set.add("camera", {key = "view", label = "View", kind = "choice", choices = {{"roomy", "Roomy"}, {"wide", "Wide"}, {"high", "From above"}, {"close", "Close"}, {"classic", "Like the original"}},
    detail = "How far away the camera is.", read = function() local v = C.VIEWS[S.view] return v and abs(v.zoom - S.zoom) < .02 and abs(v.pitch - S.pitch) < 1 and S.view or "Your own" end, write = C.view})
  set.add("camera", {key = "zoom", label = "Distance", kind = "slider", min = C.MIN, max = C.MAX, step = .1, detail = "Also: hold {camera_wheel} and roll the mouse wheel.",
    format = function(v) return math.floor(v * 100 + .5) .. "%" end, read = function() return S.zoom end, write = function(v) C.set{zoom = v} end})
  set.add("camera", {key = "pitch", label = "Tilt", kind = "slider", min = 20, max = 80, step = 5, detail = "Low is dramatic. High sees everything.",
    format = function(v) return math.floor(v + .5) .. "°" end, read = function() return -S.pitch end, write = function(v) C.set{pitch = -v} end})
  set.add("camera", {key = "turn", label = "Turning speed", kind = "slider", min = .4, max = 2, step = .2, default = 1, detail = "For {camera_left} and {camera_right} and the mouse.",
    format = function(v) return math.floor(v * 100 + .5) .. "%" end, changed = function(v) opt.turn = v end})
  set.add("camera", {key = "glass", label = "See-through roofs", kind = "switch", default = true, detail = "Houses, trees and tents turn to glass when you are behind them.", changed = function(v) opt.glass = v end})
  set.add("camera", {key = "flight", label = "Opening flight", kind = "switch", default = true, detail = "See new maps from above. Any key skips it.", changed = function(v) opt.flight = v end})
  set.add("camera", {key = "shake", label = "Screen shake", kind = "slider", min = 0, max = 1.5, step = .25, default = 1, detail = "For explosions and big feet.",
    format = function(v) return v == 0 and "Off" or math.floor(v * 100 + .5) .. "%" end, changed = function(v) opt.shake = v end})
  B.on("frame", C.step, "camera")
  B.on("level", function() if fly then fly.keys.off() fly = nil end sub, taken, catcher, plates, shakes, pan = nil, nil, nil, nil, {}, nil end, "camera")
end
function C.clear() C.on = false end
return C
