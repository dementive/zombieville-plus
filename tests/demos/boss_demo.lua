local g, p = UEHelpers.GetGameModeBase(), player()
p.CurrentHealth = p.MaxHealth
local l = p:K2_GetActorLocation()
local out = {}
local function spawn(pool, dx, dy, scale, boss, speed)
  local z = free_zombie(pool)
  if not z then out[#out+1] = "pool empty" return end
  z:Spawn({X=l.X+dx, Y=l.Y+dy, Z=l.Z+40*scale}, p, 1.0, g.DifficultyLevel, boss)
  z:SetActorScale3D({X=scale, Y=scale, Z=scale})
  if speed then z.CharacterMovement.MaxWalkSpeed = speed end
  out[#out+1] = {name=z:GetFName():ToString(), state=z.ZombieState, boss=z.IsMiniBoss, hp=z.ScalingMaxHealth, power=z.ScalingAttackPower, walk=z.CharacterMovement.MaxWalkSpeed}
end
spawn(g.SlowZombies, 700, 0, 3.0, true)
for i = 1, 6 do spawn(g.FastZombies, 350 + 40*i, -450 + 130*i, 0.45, false) end
return out
