-- camera: keys zoom, turn and change view; walking and aiming (mouse and gamepad) follow the view. Run with --mode hidden --start mission
local cam, at
local home
local function from() if home then player():K2_SetActorLocation(home, false, {}, true) end local l = player():K2_GetActorLocation() home = home or {X = l.X, Y = l.Y, Z = l.Z} at = {l.X, l.Y} end -- each walk starts at the same free spot
local function moved(want, name) local l = player():K2_GetActorLocation() local x, y = l.X - at[1], l.Y - at[2]
  local a = math.deg(math.atan(y, x)) local d = math.sqrt(x * x + y * y)
  note(name, string.format("%.0f units towards %.0f", d, a)) check(d > 100, name .. ": walked", d)
  local off = (a - want + 180) % 360 - 180 check(math.abs(off) < 12, name .. ": right way", a) end
step(function() zc_load({}) cam = zcore.camera end)
wait_for(function() return bus.in_mission end, 5, "bus to notice the mission")
step(function() zc_quiet(true) zc_guns(false) near(cam.get().zoom, 1.35, .02, "starts with the roomy view") cam.view("classic") from() end) wait(.8) shot("classic") step(function() cam.view("roomy") from() end) wait(.8) shot("roomy")
wait(.5)
press("W", .7) step(function() moved(0, "W, camera straight") from() end)
press("D", .7) step(function() moved(90, "D, camera straight") cam.set{yaw = 90} end) wait(.8)
step(function() near(cam.get().yaw, 90, 1, "camera turned") from() end)
press("W", .7) step(function() moved(90, "W, camera turned 90") from() end)
press("A", .7) step(function() moved(0, "A, camera turned 90") cam.set{yaw = 0} end) wait(.6)
press("Q", .6) wait(.3) step(function() check(cam.get().yaw > 30, "Q turns", cam.get().yaw) end)
press("R", .6) wait(.4)
press({"LeftControl", "MouseScrollDown"}) press({"LeftControl", "MouseScrollDown"}) wait(.6)
step(function() check(cam.get().zoom > 1.2, "ctrl + wheel zooms", cam.get().zoom) near(player().CameraBoom.TargetArmLength, 2000 * cam.get().zoom, 5, "arm length") end)
local slot
step(function() slot = {} hooked_sel = RegisterHook("/Game/Blueprints/BP_NewPlayerController.BP_NewPlayerController_C:SelectWeaponInHUD", function(_, s) slot[#slot+1] = s:get() end) end)
press("MouseScrollDown") wait(.4) press("MouseScrollDown") wait(.6)
step(function() check(#slot >= 1, "plain wheel still changes weapon", #slot) end)
step(function() cam.view("roomy") end)
press("V") wait(1) step(function() near(cam.get().zoom, 1.7, .05, "V: wide view") end) shot("wide")
press("V") wait(1) shot("high")
press("V") wait(1) shot("close")
press("V") wait(1) step(function() near(cam.get().zoom, 1, .05, "V: classic") cam.set{zoom = 2.2, yaw = 135, pitch = -45} end) wait(1) shot("far")
-- aiming with the mouse: the character must look exactly at the spot under the mouse, however the camera is turned
local WL, seen = StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary"), {}
local function aim_error()
  local p = player() local m = pc().PlayerCameraManager local l, r, fov = m:GetCameraLocation(), m:GetCameraRotation(), m:GetFOVAngle()
  local v, k, z = WL:GetMousePositionOnViewport(p), WL:GetViewportScale(p), WL:GetViewportSize(p)
  local nx, ny, t = v.X * k / z.X * 2 - 1, 1 - v.Y * k / z.Y * 2, math.tan(math.rad(fov / 2)) local ty = t * z.Y / z.X
  local P, Y = math.rad(r.Pitch), math.rad(r.Yaw)
  local d = {math.cos(P) * math.cos(Y) - math.sin(Y) * nx * t - math.sin(P) * math.cos(Y) * ny * ty, math.cos(P) * math.sin(Y) + math.cos(Y) * nx * t - math.sin(P) * math.sin(Y) * ny * ty, math.sin(P) + math.cos(P) * ny * ty}
  local at = p:K2_GetActorLocation() local s = (p.MouseCatcher:K2_GetComponentLocation().Z + 5 - l.Z) / d[3]
  local want = math.deg(math.atan(l.Y + d[2] * s - at.Y, l.X + d[1] * s - at.X))
  return math.abs((p:K2_GetActorRotation().Yaw - want + 180) % 360 - 180)
end
mouse_to(900, 500) wait(.5)
for _, v in ipairs({{1, 0, -30}, {1.35, 77, -36}, {2.2, 200, -58}, {2.2, -30, -20}}) do
  step(function() cam.set{zoom = v[1], yaw = v[2], pitch = v[3]} end) wait(1.2)
  for _, q in ipairs({{400, 300}, {1500, 800}, {1700, 200}, {960, 80}}) do mouse_to(q[1], q[2]) wait(.4)
    step(function() local e = aim_error() check(e < 1.5, string.format("mouse aim, camera turned %d, tilt %d, mouse at %d %d", v[2], v[3], q[1], q[2]), e) end) end
end
-- gamepad: the sticks work as seen on the screen; a click on the right stick is the next view, holding it turns the camera
step(function() cam.view("roomy") cam.set{yaw = 90} end) wait(1)
step(function() from() end) pad_stick(0, 1, 0, 0, .8) step(function() moved(90, "left stick up, camera turned 90") end)
pad_stick(0, 0, 1, 0) local t1
wait_for(function() t1 = t1 or os.clock() local y = player():K2_GetActorRotation().Yaw return math.abs((y - 180 + 180) % 360 - 180) < 5 or os.clock() - t1 > 8 end, 10, "the right stick aims") step(function() note("stick aim after", {os.clock() - t1}) local y = player():K2_GetActorRotation().Yaw check(math.abs((y - 180 + 180) % 360 - 180) < 5, "right stick right, camera turned 90", y) end) pad_stick(0, 0, 0, 0)
pad("RS", .1) wait(.8) step(function() near(cam.get().zoom, 1.7, .05, "stick click: next view") yaw0 = cam.get().yaw PAD.set{buttons = {"RS"}, rx = 1} end) wait(.7)
step(function() PAD.set{buttons = {}, rx = 0} end) wait(.5) step(function() check(cam.get().yaw > yaw0 + 50, "holding the stick turns the camera", cam.get().yaw - yaw0) near(cam.get().zoom, 1.7, .05, "and does not change the view") end) pad_off()
step(function() cam.shake(2, .6) cam.look_at(zc_ahead(1500), 1) end) wait(.5)
step(function() check(math.abs(player().CameraBoom.TargetOffset.X) > 300, "glides to a place", player().CameraBoom.TargetOffset.X) end) wait(2)
step(function() near(player().CameraBoom.TargetOffset.X, 0, 1, "and back")
  local e = {} for k, v in pairs(bus.errors) do e[#e+1] = k .. " x" .. v end
  equal(#e, 0, "no errors inside the library: " .. table.concat(e, " | "))
end)
