-- Photo studio for test labs (load tests/kit.lua, textures.lua and models.lua first; call in town).
local GS = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local KMath = StaticFindObject("/Script/Engine.Default__KismetMathLibrary")
studio = studio or {}
assert(ZMOD, "ZMOD is not set: open the game with tools/ztest.py")

-- look(target, {dist=, yaw=, pitch=, fov=, up=}): free camera orbiting a location or actor.
-- yaw 0 = straight at the cast's faces, 90 = from their left side, 180 = from behind. pitch 20 = slightly from above.
function look(target, o)
  o = o or {}
  local at = type(target) == "table" and target or target:K2_GetActorLocation()
  at = {X = at.X, Y = at.Y, Z = at.Z + (o.up or 0)}
  local yaw, pitch, d = math.rad(180 + (o.yaw or 0)), math.rad(o.pitch or 15), o.dist or 700
  local from = {X = at.X + d * math.cos(pitch) * math.cos(yaw), Y = at.Y + d * math.cos(pitch) * math.sin(yaw), Z = at.Z + d * math.sin(pitch)}
  local rot = KMath:FindLookAtRotation(from, at)
  if not (studio.cam and studio.cam:IsValid()) then
    StaticFindObject("/Script/Engine.Default__KismetSystemLibrary"):ExecuteConsoleCommand(player(), "r.DepthOfFieldQuality 0", nil)
    studio.cam = player():GetWorld():SpawnActor(StaticFindObject("/Script/Engine.CameraActor"), from, rot)
  end
  studio.cam:K2_SetActorLocationAndRotation(from, rot, false, {}, false)
  studio.cam.CameraComponent:SetFieldOfView(o.fov or 40)
  studio.cam.CameraComponent.bConstrainAspectRatio = false
  pc():SetViewTargetWithBlend(studio.cam, 0, 0, 0, false)
end
function look_normal() pc():SetViewTargetWithBlend(player(), 0, 0, 0, false) end

-- hud(false) hides every on-screen widget for a clean picture; hud(true) brings them back.
function hud(on)
  for _, w in ipairs(FindAllOf("UserWidget") or {}) do pcall(function() if w:IsInViewport() then w:SetRenderOpacity(on and 1 or 0) end end) end
end

-- stage_at(): build the lit stage in the sky (once) and return its centre.
local function light(at, power, color, radius)
  local a = player():GetWorld():SpawnActor(StaticFindObject("/Script/Engine.PointLight"), at, {Pitch=0,Yaw=0,Roll=0})
  local c = a.PointLightComponent
  c:SetMobility(2) c:SetIntensity(power) c:SetAttenuationRadius(radius or 3000) c:SetLightColor(color, true) c:SetCastShadows(true)
  return a
end
function stage_at()
  if studio.mid then return studio.mid end
  local c = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation()
  local m = {X = c.X, Y = c.Y, Z = 6000}
  local floor = player():GetWorld():SpawnActor(StaticFindObject("/Script/Engine.CameraActor"), m, {Pitch=0,Yaw=0,Roll=0})
  local fc = build_model(floor, load_model(ZMOD .. "/art/models", "stage"))
  fc:K2_SetWorldLocation(m, false, {}, false)
  studio.floor = floor
  studio.lights = {light({X=m.X-700,Y=m.Y-500,Z=m.Z+700}, studio.key or 60000, {R=1,G=.95,B=.88,A=1}),
                   light({X=m.X-600,Y=m.Y+800,Z=m.Z+350}, (studio.key or 60000)*.45, {R=.6,G=.75,B=1,A=1}),
                   light({X=m.X+600,Y=m.Y,Z=m.Z+600}, (studio.key or 60000)*.6, {R=1,G=.6,B=.4,A=1})}
  studio.mid = m
  return m
end

-- pose(zombies [, spacing]): freeze zombies in a row on the stage, facing the camera. Spawn them near the player
-- and give them ~2s to climb out of the ground first. Returns the stage centre at chest height, for look().
function pose(list, gap)
  gap = gap or 210
  local m, p = stage_at(), player()
  p.CharacterMovement.GravityScale = 0       -- the (hidden) player comes along: far-away zombies get recycled
  p.CharacterMovement:StopMovementImmediately()
  p:SetActorHiddenInGame(true)
  p:K2_SetActorLocation({X = m.X, Y = m.Y, Z = m.Z - 500}, false, {}, true)
  for i, z in ipairs(list) do
    z.CustomTimeDilation = 0.001
    local half = z.CapsuleComponent:GetScaledCapsuleHalfHeight()
    z:K2_SetActorLocation({X = m.X, Y = m.Y + (i - (#list + 1) / 2) * gap, Z = m.Z + half}, false, {}, true)
    z:K2_SetActorRotation({Pitch = 0, Yaw = 180, Roll = 0}, false)
  end
  return {X = m.X, Y = m.Y, Z = m.Z + 90}
end
-- cast({{type="Slow", skin="lava", scale=1.2, wear={{"horns","Head",{up=45}}}}, ...}): spawn a line-up.
-- type: Basic Fast Slow Spitter Boomer. skin: art/skins name. wear: art/models name, bone, attach_model options.
-- Poll cast_ready() (about 2s: they climb out of the ground first), then call shoot().
function strike() -- undo everything cast() did; pooled zombies are reused, so leftovers would show up later
  for _, e in ipairs(studio.cast or {}) do
    for _, c in ipairs(e.worn) do if c:IsValid() then c:K2_DestroyComponent(c) end end
    if e.z:IsValid() then
      e.z.CustomTimeDilation = 1 e.z:SetActorScale3D({X=1,Y=1,Z=1})
      if e.old then set_skin(e.z, e.old) end
      if e.z.ZombieState ~= 0 then e.z:ReturnToPool() end
    end
  end
  studio.cast = {}
end
function cast(list)
  local busy = #(studio.cast or {}) > 0
  strike()
  studio.want = #list
  -- A zombie sent back to its pool is only free again a few frames later.
  if busy then ExecuteInGameThreadWithDelay(600, function() local ok, e = pcall(cast_now, list) if not ok then studio.error = e end end)
  else cast_now(list) end
  return #list
end
function cast_now(list)
  local g, p = UEHelpers.GetGameModeBase(), player()
  local c = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation()
  local l = {X = c.X, Y = c.Y - 1200, Z = 120} -- on the ground, outside the Ready circle
  p.CharacterMovement.GravityScale = 1
  p:K2_SetActorLocation({X = l.X - 1000, Y = l.Y, Z = l.Z}, false, {}, true)
  for i, e in ipairs(list) do
    local z = free_zombie(g[(e.type or "Basic") .. "Zombies"])
    if not z then error("no free " .. e.type .. " zombie") end
    z.CustomTimeDilation = 1
    z:Spawn({X = l.X, Y = l.Y + (i - (#list + 1) / 2) * 150, Z = l.Z}, p, 1.0, 1, e.boss or false)
    local s = e.scale or 1
    z:SetActorScale3D({X = s, Y = s, Z = s})
    local r = {z = z, worn = {}, old = nil}
    if e.skin then
      local t = load_png(ZMOD .. "/art/skins/" .. e.skin .. ".png")
      if not t then error("cannot load skin " .. e.skin) end
      r.old = skin_of(z) set_skin(z, t)
    end
    for _, w in ipairs(e.wear or {}) do r.worn[#r.worn+1] = attach_model(z, w[2], load_model(ZMOD .. "/art/models", w[1]), w[3]) end
    studio.cast[#studio.cast+1] = r
  end
  -- Freeze each one as soon as it stands up, before it can walk off (or a boomer can blow up the others).
  if studio.freezer then CancelDelayedAction(studio.freezer) end
  studio.freezer = LoopInGameThreadWithDelay(50, function()
    for _, e in ipairs(studio.cast) do
      if not e.up and e.z:IsValid() and e.z.ZombieState == 2 then
        e.n = (e.n or 0) + 1
        if e.n > 6 then e.up = true e.z.CustomTimeDilation = 0.001 end
      end
    end
  end)
  return #studio.cast
end
function cast_ready()
  if studio.error then local e = studio.error studio.error = nil error(e) end
  if #studio.cast < (studio.want or 0) then return false end
  for _, e in ipairs(studio.cast) do if not e.up then return false end end
  return true
end

-- shoot({yaw=, pitch=, dist=, fov=, gap=, up=}): put the cast on the stage and aim the camera. Defaults fit the line-up.
function shoot(o)
  o = o or {}
  local zs, big = {}, 1
  for _, e in ipairs(studio.cast) do zs[#zs+1] = e.z big = math.max(big, e.z:GetActorScale3D().X) end
  local gap = o.gap or 190 * big
  hud(false)
  local mid = pose(zs, gap)
  mid.Z = mid.Z + 90 * (big - 1)
  o.fov = o.fov or 40
  o.dist = o.dist or math.max(620 * big, (#zs * gap + 60) / (2 * math.tan(math.rad(o.fov / 2))) + 80)
  look(mid, o)
  return {dist = o.dist, zombies = #zs}
end
return "studio loaded"
