-- Armor in a fight: small and big guns, running, aiming, shooting, seen from the normal camera and close up.  Run with --mode hidden --start mission --timeout 500
-- What to do: a file reports/armor_fight.lua that returns {skin=, rank=, guns={numbers}, clip=true}; else the list below.
local f = loadfile(ZMOD .. "/reports/armor_fight.lua")
local O = f and f() or {{skin = 1, rank = 5, guns = {1, 15, 14}, near = 3.5, clip = 2.6}, {skin = 14, rank = 3, guns = {3, 18}}, {skin = 10, rank = 4, guns = {6, 15}}, {skin = 18, rank = 2, guns = {14}}, {skin = 16, rank = 1, guns = {15}}}
local A, zs, gun, fire, cam, eye, face, home, clock, sway = nil, {}, 0, false, nil, nil, nil, nil, 0, 40
local function me() return player():K2_GetActorLocation() end
local function clear() for _, z in ipairs(zs) do if z:IsValid() and z.ZombieState ~= 0 then z:ReturnToPool() end end zs = {} end
local function crowd(n, near)                             -- n zombies ahead of the player
  local p, yaw = me(), player():K2_GetActorRotation().Yaw
  for i = 1, n do
    local a, d = math.rad(yaw + ((i * 37 + clock * 50) % 80 - 40)), (near or 520) + 420 * i / n
    local z = free_zombie(UEHelpers.GetGameModeBase()[i % 7 == 0 and "SlowZombies" or i % 3 == 0 and "FastZombies" or "BasicZombies"])
    if z then z:Spawn({X = p.X + math.cos(a) * d, Y = p.Y + math.sin(a) * d, Z = p.Z + 10}, player(), 1, 1, false) zs[#zs+1] = z end
  end
end
local function lens(times)                                -- the normal camera, magnified
  step(function() eye = nil look_normal() end) wait(.3)
  step(function() local m, l = pc().PlayerCameraManager, me() local a, r, f = m:GetCameraLocation(), m:GetCameraRotation(), m:GetFOVAngle()
    look(player(), {}) eye = {x = a.X - l.X, y = a.Y - l.Y, z = a.Z - l.Z, rot = {Pitch = r.Pitch, Yaw = r.Yaw, Roll = 0}, fov = math.deg(2 * math.atan(math.tan(math.rad(f / 2)) / times))} note("camera", string.format("%.0f away, pitch %.0f, fov %.0f", (eye.x ^ 2 + eye.y ^ 2 + eye.z ^ 2) ^ .5, r.Pitch, f)) end) wait(.2)
end
local function scene(times)                               -- back to the open street, turned half to the camera, only fresh zombies, and those from the front
  step(function() clear() run_about(false) player():K2_SetActorLocation(home, false, {}, true) end) wait(.6)
  lens(times)
  step(function() hud(false) face = 125 run_about(true, 2.6, .8) end) wait(.3) step(function() crowd(5) end) wait(1.1)
end
step(function() local r = zc_load({"armor"}) equal(#r.failed, 0, "the pack loads") A = require("zcore.armor") god(true) zc_quiet(true) home = me()
  local t, more = 0, 0
  bus.on("tick", function(dt)
    if eye then                                            -- the place of the game's own camera, only with a longer lens and the player in the middle
      local l = me() local c = studio.cam
      c:K2_SetActorLocationAndRotation({X = l.X + eye.x, Y = l.Y + eye.y, Z = l.Z + eye.z}, eye.rot, false, {}, false) c.CameraComponent:SetFieldOfView(eye.fov)
    elseif cam then look(player(), {dist = 430, yaw = cam, pitch = 22, fov = 32}) end
    clock = clock + dt
    if face and eye then                                   -- the mouse would decide where the player looks: locked, and turned by hand
      local r = {Pitch = 0, Yaw = eye.rot.Yaw + face + sway * math.sin(clock * 1.6), Roll = 0} local p = player() p.allInputLocked = true p.desiredFacing = r p:K2_SetActorRotation(r, false)
      more = more + dt if more > .8 then more = 0 local n = 0 for _, z in ipairs(zs) do if z:IsValid() and z.ZombieState ~= 0 then n = n + 1 end end if n < 5 then crowd(2, 480) end end
    end
    if not fire then return end
    t = t + dt
    if t < .13 then return end
    t = 0
    pcall(function() local p = player() p.EquippedWeapons[gun + 1].CurrentAmmo = 50 p:SR_FireWeapon(gun, p:K2_GetActorRotation()) end)
  end)
end) wait(1)
for i, o in ipairs(O) do
  step(function() player():SetSkinEnum(o.skin) A.wear(o.rank, true) player():K2_SetActorLocation({X = home.X - 3500, Y = home.Y, Z = home.Z + 900}, false, {}, true)      -- the old guns drop out of sight
    for k, w in ipairs(o.guns) do player():SR_SpawnWeaponBP(w, k - 1, 3, 90, 90, 0) end end) wait(.4) step(function() player():K2_SetActorLocation(home, false, {}, true) end) wait(.5)
  for k, w in ipairs(o.guns) do
    step(function() gun = k - 1 player():SR_ReadyWeapon(gun) crowd(14) end) wait(2.2)
    step(function() note("gun " .. w, player().EquippedWeapons[k].DisplayName:ToString()) fire = true run_about(true, 7, .9) look_normal() end) wait(.7)
    for s = 1, 2 do shot(string.format("f%d_%02d_%d_n%d", i, o.skin, w, s)) wait(.25) end
    for s, y in ipairs(o.around or {180, 235, 300, 90}) do step(function() cam = y end) wait(.25) shot(string.format("f%d_%02d_%d_c%d", i, o.skin, w, s)) end
    step(function() cam = nil look_normal() end) wait(.3)
    if o.near then scene(o.near) for s = 1, 8 do shot(string.format("f%d_%02d_%d_z%d", i, o.skin, w, s)) wait(.3) end end
    if o.clip then scene(o.clip) clip("run_and_shoot_" .. i .. "_" .. w, 7) end
    if o.normal and k == 1 then                            -- the game's own camera at its own zoom; turning about, so front and back are seen
      scene(1) step(function() face, sway = 70, 100 end) wait(.4) for s = 1, 6 do shot(string.format("n%d_%02d_%d", o.rank, o.skin, s)) wait(.4) end
      clip("fight_rank_" .. o.rank, 8) step(function() sway = 40 end)
    end
    step(function() eye, face = nil, nil player().allInputLocked = false look_normal() fire = false run_about(false) clear() end) wait(.5)
  end
end
step(function() for k, n in pairs(zcore.bus.errors) do note("error", k .. " x" .. n) end equal(next(zcore.bus.errors), nil, "no errors") A.wear(nil, true) god(false) end)
