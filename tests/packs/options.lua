-- Films of the camera and the settings for the player to look at. Run with --mode hidden --start mission --quality real --timeout 200
local cam, homes = nil, {}
step(function() zc_load({"carnival"}) cam = zcore.camera zc_quiet(false) zc_guns(true) hud(true) cam.view("roomy") end) wait(4)
-- 1: turning once around while walking and shooting
step(function() cam.view("roomy") run_about(true, 9, .7) local t = 0 turner = bus.on("frame", function(dt) t = t + dt cam.set{yaw = t * 45} if t > 8 then turner.off() end end) end)
clip("camera_turning", 8.2)
step(function() run_about(false) cam.set{yaw = 0} cam.view("classic") end) wait(1)
-- 2: from the old view to the new ones
step(function() bus.after(1.2, function() cam.view("roomy") end) bus.after(3, function() cam.view("wide") end) bus.after(4.8, function() cam.view("high") end) bus.after(6.6, function() cam.view("roomy") end) run_about(true, 9, .7) end)
clip("camera_views", 8)
step(function() run_about(false) cam.set{yaw = 0} cam.view("roomy") zc_quiet(true) for _, a in ipairs(FindAllOf("BP_House1A_C") or {}) do if a:IsValid() then homes[#homes+1] = a end end end)
-- 3: behind the houses, with a turn on the way
step(function() local l = homes[1]:K2_GetActorLocation() player():K2_SetActorLocation({X = l.X + 420, Y = l.Y - 900, Z = 90}, false, {}, true) end) wait(1)
step(function() local t = 0 walker = bus.on("frame", function(dt) t = t + dt if t > 6 then walker.off() return end FindFirstOf("EnhancedInputLocalPlayerSubsystem"):InjectInputVectorForAction(pc().MoveAction, {X = 0, Y = .8, Z = 0}, {}, {}) end) end)
clip("behind_houses", 6.2)
-- 4: the settings, by mouse
mouse_to(300, 900) wait(.5) press("Escape") wait(1.2) mouse_to(957, 612) wait(.4) shot("pause_button")
press("LeftMouseButton", .15) wait(1) shot("settings_camera")
press("Tab") press("Tab") wait(.4) shot("settings_keys") press("Tab") wait(.4) shot("settings_packs") press("Escape") wait(.6)
step(function() check(not zcore.ui.open_menu, "closed again") local n = 0 for k in pairs(bus.errors) do n = n + 1 note("error" .. n, k) end equal(n, 0, "no errors") end)
