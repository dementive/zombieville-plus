-- Run with --mode hidden --start mission
-- Pictures only: all bosses in a row with the player and a brute for scale.
local row, brute, mid = {}, nil, nil
local NAMES = {"clown", "snowman", "digger", "crab", "brain", "pumpkin", "mayor"}
step(function() zc_load({"bosses"}) zcore.bosses.on = false end)
wait_for(function() return bus.in_mission end, 9)
step(function() zc_quiet(true) zc_guns(false) god(true) for i, n in ipairs(NAMES) do row[i] = zombies.spawn("bosses_" .. n, zc_ahead(500, -900 + i * 220), {level = 2}) end
  brute = free_zombie(UEHelpers.GetGameModeBase().SlowZombies) brute:Spawn(zc_ahead(500, 900), player(), 1, 1, false) end)
wait_for(function() for _, r in ipairs(row) do if r.z.ZombieState ~= 2 then return false end end return brute.ZombieState == 2 end, 9, "all up")
wait(2.6)
step(function()
  check(#row == 7, "seven bosses") mid = stage_at()
  local p = player()
  p.CharacterMovement.GravityScale = 0 p.CharacterMovement:StopMovementImmediately()
  -- two rows: the wide ones behind. {to the right, to the back}
  local x = {{-860, -330}, {-720, 330}, {-390, -330}, {-230, 420}, {270, 420}, {720, 330}, {860, -330}}
  local disc = studio.floor:K2_GetComponentsByClass(StaticFindObject("/Script/ProceduralMeshComponent.ProceduralMeshComponent"))
  disc[1]:get():SetWorldScale3D({X = 1.5, Y = 1.5, Z = 1})
  for _, l in ipairs({{-1500, -900, 1100}, {-1500, 900, 900}, {-1700, 0, 1300}}) do
    local a = p:GetWorld():SpawnActor(StaticFindObject("/Script/Engine.PointLight"), {X = mid.X + l[1], Y = mid.Y + l[2], Z = mid.Z + l[3]}, {Pitch = 0, Yaw = 0, Roll = 0})
    a.PointLightComponent:SetMobility(2) a.PointLightComponent:SetIntensity(130000) a.PointLightComponent:SetAttenuationRadius(4500)
  end
  local function put(z, y, far) local half = z.CapsuleComponent:GetScaledCapsuleHalfHeight() z.CharacterMovement:SetMovementMode(0, 0) z:K2_SetActorLocation({X = mid.X + (far or 0), Y = mid.Y + y, Z = mid.Z + half}, false, {}, true) z:K2_SetActorRotation({Pitch = 0, Yaw = 180 - y * .012, Roll = 0}, false) end
  local function all() for i, r in ipairs(row) do put(r.z, x[i][1], x[i][2]) end put(brute, 330, -620) put(p, 60, -640) end
  for _, r in ipairs(row) do r.z.AttackRange = 0 end
  all()
  HOLD = LoopInGameThreadAfterFrames(1, function() pcall(all) end)
  hud(false)
end)
wait(.6)
step(function() look({X = mid.X, Y = mid.Y, Z = mid.Z + 190}, {dist = 2750, yaw = 0, pitch = 12, fov = 45}) end) wait(.4) shot("row")
step(function() look({X = mid.X, Y = mid.Y - 700, Z = mid.Z + 215}, {dist = 2000, yaw = 0, pitch = 11, fov = 40}) end) wait(.4) shot("row_left")
step(function() look({X = mid.X, Y = mid.Y + 600, Z = mid.Z + 215}, {dist = 2000, yaw = 0, pitch = 11, fov = 40}) end) wait(.4) shot("row_right")
step(function() CancelDelayedAction(HOLD) look_normal() local n = 0 for k, v in pairs(bus.errors) do n = n + 1 note(k, v) end equal(n, 0, "no errors") end)
