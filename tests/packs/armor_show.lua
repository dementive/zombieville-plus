-- Show pictures of the armor on the lit stage: all ranks on one character, and all 22 characters.  Run with --mode hidden --start town --timeout 500
-- Afterwards: sh tools/bl.sh art/model_src/armor.py poster <folder of this run>   -> reports/show/armor/
local A
local FRONT, BACK = {18, 7}, {200, 12}
step(function() local r = zc_load({"armor"}) equal(#r.failed, 0, "the pack loads") zc_quiet(true) A = require("zcore.armor") studio.key = 95000
  local p = player() local m = stage_at() p.allInputLocked = true p.rotationSpeed = 0 p.CharacterMovement.GravityScale = 0 p.CharacterMovement:StopMovementImmediately()
  p:K2_SetActorLocation({X = m.X, Y = m.Y, Z = m.Z + p.CapsuleComponent:GetScaledCapsuleHalfHeight()}, false, {}, true)
  bus.on("tick", function() local r = {Pitch = 0, Yaw = 180, Roll = 0} player().desiredFacing = r player():K2_SetActorRotation(r, false) end)
end) wait(.5)
-- no rain and no drifting smoke in front of the lens: the two halves of a sharp picture would not match
step(function() for _, class in ipairs({"NiagaraComponent", "ParticleSystemComponent"}) do for _, c in ipairs(FindAllOf(class) or {}) do if c:IsValid() then c:SetVisibility(false, true) end end end end)
step(function() player():SR_ReadyWeapon(2) end) wait(1)                -- the med kit: arms hang down, and without the kit both hands are free
local function take(name, v, sharp)                           -- sharp: two pictures (upper and lower half) through a lens twice as long; the poster joins them
  local fov, tan = 24, math.tan(math.rad(12))
  step(function() hud(false) player().EquippedWeapons[3]:SetActorHiddenInGame(true) if sharp then player().CustomTimeDilation = .001 end look(player(), {dist = 850, yaw = v[1], pitch = v[2], fov = fov, up = 10}) end)
  if not sharp then shot(name) return end
  local half = math.deg(math.atan(tan * 9 / 16 / 2))
  for i, s in ipairs({1, -1}) do
    step(function() studio.cam:K2_SetActorRotation({Pitch = -v[2] + s * half, Yaw = v[1], Roll = 0}, false) studio.cam.CameraComponent:SetFieldOfView(math.deg(2 * math.atan(tan / 2))) end) wait(.15) shot(name .. i)
  end
  step(function() player().CustomTimeDilation = 1 end)
end
local function dress(skin, rank) step(function() if player().SkinEnum ~= skin then player():SetSkinEnum(skin) end A.wear(rank, true) end) wait(.4) end
for r = 1, 5 do dress(1, r) take("one_" .. r .. "_a", FRONT, true) take("one_" .. r .. "_b", BACK, true) end
for s = 1, 22 do dress(s, (s - 1) % 5 + 1) take(string.format("mix_%02d_a", s), FRONT) take(string.format("mix_%02d_b", s), BACK) dress(s, 3) take(string.format("riot_%02d_a", s), FRONT) take(string.format("riot_%02d_b", s), BACK) end
step(function() for k, e in pairs(zcore.bus.errors) do note("error", k .. " x" .. e) end equal(next(zcore.bus.errors), nil, "no errors") A.wear(nil, true) look_normal() end)
