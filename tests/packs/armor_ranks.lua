-- The picture that decides: no armor and all five ranks side by side, from the game's own camera at normal zoom.  Run with --mode hidden --start mission --timeout 500
-- Afterwards: sh tools/bl.sh art/model_src/armor.py line <folder of this run>   -> reports/show/armor/0_game_camera.png
local A, home, base, yaw, cam
local SKINS = {1, 10, 21}                                  -- Survivor, Princess, Cowboy: a cap, long hair with a veil, the widest hat
local STEP = 262                                           -- between two of them
local out = {}
local f = loadfile(ZMOD .. "/reports/armor_ranks.lua")     -- optional: return {skins = {..}, x = forward, y = right (from where the mission starts)}
local O = f and f() or {}
step(function() local r = zc_load({"armor"}) equal(#r.failed, 0, "the pack loads") A = require("zcore.armor") god(true) zc_quiet(true) hud(false) look_normal()
  bus.on("tick", function() if yaw then local p, r = player(), {Pitch = 0, Yaw = yaw, Roll = 0} p.allInputLocked = true p.desiredFacing = r p:K2_SetActorRotation(r, false) end end)
end) wait(1.2)
step(function()
  local m = pc().PlayerCameraManager local a, r, p = m:GetCameraLocation(), m:GetCameraRotation(), player():K2_GetActorLocation()
  base = {Pitch = r.Pitch, Yaw = r.Yaw, Roll = 0, fov = m:GetFOVAngle()}
  local c, s = math.cos(math.rad(r.Yaw)), math.sin(math.rad(r.Yaw))
  local x, y = O.x or 0, O.y or 0
  home = {X = p.X + c * x - s * y, Y = p.Y + s * x + c * y, Z = p.Z}
  cam = {X = a.X - p.X + home.X, Y = a.Y - p.Y + home.Y, Z = a.Z}
  note("camera", string.format("%.0f away, pitch %.0f, yaw %.0f, fov %.0f", ((a.X - p.X) ^ 2 + (a.Y - p.Y) ^ 2 + (a.Z - p.Z) ^ 2) ^ .5, r.Pitch, r.Yaw, base.fov))
end)
-- an open place: even ground for all six, and nothing between them and the camera
local best = nil
if not O.x then
  local KSL, NONE = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary"), {R = 0, G = 0, B = 0, A = 0}
  local function hit(a, b) local h = {} if KSL:LineTraceSingle(player(), a, b, 0, false, {}, 0, h, true, NONE, NONE, 0) and h.Location then return h end end
  for x = -1600, 1600, 200 do
    step(function()
      local a, from, c, s = pc().PlayerCameraManager:GetCameraLocation(), player():K2_GetActorLocation(), math.cos(math.rad(base.Yaw)), math.sin(math.rad(base.Yaw))
      local foot = from.Z - player().CapsuleComponent:GetScaledCapsuleHalfHeight()
      for y = -2400, 2400, 200 do
        local bad = (math.abs(x) + math.abs(y)) / 1e5
        for i = 0, 10 do
          local v = y + (i / 2 - 2.5) * STEP
          local q = {X = from.X + c * x - s * v, Y = from.Y + s * x + c * v, Z = from.Z}
          if math.abs(q.X - from.X) + math.abs(q.Y - from.Y) > 90 then
            local eye = {X = a.X + c * x - s * y, Y = a.Y + s * x + c * y, Z = a.Z}
            local g = hit({X = q.X, Y = q.Y, Z = q.Z + 320}, {X = q.X, Y = q.Y, Z = q.Z - 300})
            if not g or math.abs(g.Location.Z - foot) > 14 then bad = bad + 1 end
            for _, o in ipairs({{0, 0}, {-90, -35}, {90, -35}, {-90, 60}, {90, 60}}) do if hit(eye, {X = q.X - s * o[1], Y = q.Y + c * o[1], Z = q.Z + o[2]}) then bad = bad + 1 end end
          end
        end
        if not best or bad < best.bad then best = {bad = bad, x = x, y = y} end
      end
    end)
  end
  step(function() note("place", string.format("x %d y %d, in the way: %.2f", best.x, best.y, best.bad))
    local c, s = math.cos(math.rad(base.Yaw)), math.sin(math.rad(base.Yaw)) local dx, dy = c * best.x - s * best.y, s * best.x + c * best.y
    home.X, home.Y, cam.X, cam.Y = home.X + dx, home.Y + dy, cam.X + dx, cam.Y + dy end)
end
step(function() player():K2_SetActorLocation({X = home.X - 3500 * math.cos(math.rad(base.Yaw)), Y = home.Y - 3500 * math.sin(math.rad(base.Yaw)), Z = home.Z + 900}, false, {}, true) player():SR_SpawnWeaponBP(3, 0, 1, 50, 50, 0) end) wait(.4)      -- the old gun drops there, out of the picture
step(function() player():SR_ReadyWeapon(0) end) wait(.6)
local KMath = StaticFindObject("/Script/Engine.Default__KismetMathLibrary")
for _, skin in ipairs(O.skins or SKINS) do
  step(function() player():SetSkinEnum(skin) end) wait(.4)
  for side, turn in ipairs({-22, 158}) do
    for i = 0, 5 do
      step(function()
        local r, p = math.rad(base.Yaw + 90), player()
        local at = {X = home.X + math.cos(r) * (i - 2.5) * STEP, Y = home.Y + math.sin(r) * (i - 2.5) * STEP, Z = home.Z}
        p:K2_SetActorLocation(at, false, {}, true) yaw = base.Yaw + turn A.wear(i > 0 and i or nil, true)
      end) wait(.55)
      step(function()                                      -- same place of the camera, a lens twice as long for a sharp picture; the poster turns it back
        local p = player():K2_GetActorLocation() local r = KMath:FindLookAtRotation(cam, {X = p.X, Y = p.Y, Z = p.Z + 20})
        for _, class in ipairs(i == 0 and {"NiagaraComponent", "ParticleSystemComponent"} or {}) do for _, k in ipairs(FindAllOf(class) or {}) do if k:IsValid() then k:SetVisibility(false, true) end end end      -- rain and drifting smoke would not match from picture to picture
        look(player(), {}) studio.cam:K2_SetActorLocationAndRotation(cam, {Pitch = r.Pitch, Yaw = r.Yaw, Roll = 0}, false, {}, false) studio.cam.CameraComponent:SetFieldOfView(base.fov / 2)
        out[#out+1] = string.format('{"file":"g_%02d_%d_%d","pitch":%.4f,"yaw":%.4f}', skin, side, i, r.Pitch, r.Yaw)
      end) wait(.1)
      shot(string.format("g_%02d_%d_%d", skin, side, i))
    end
  end
end
step(function()
  local h = io.open(ZMOD .. "/reports/armor_ranks.json", "w") h:write(string.format('{"pitch":%.4f,"yaw":%.4f,"fov":%.4f,"shots":[%s]}', base.Pitch, base.Yaw, base.fov, table.concat(out, ","))) h:close()
  for k, e in pairs(zcore.bus.errors) do note("error", k .. " x" .. e) end equal(next(zcore.bus.errors), nil, "no errors") A.wear(nil, true) yaw = nil player().allInputLocked = false look_normal()
end)
