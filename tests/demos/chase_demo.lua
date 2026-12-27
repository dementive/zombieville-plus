-- A quick scene to film: a crowned giant and its court chase the player. Mission must be running.
local g, p = UEHelpers.GetGameModeBase(), player()
local l = p:K2_GetActorLocation()
local function add(pool, kind, skin, gear, dx, dy, s, boss)
  local z = free_zombie(pool) if not z then return end
  z:Spawn({X=l.X+dx, Y=l.Y+dy, Z=l.Z}, p, 1.0, 1, boss or false)
  z:SetActorScale3D({X=s,Y=s,Z=s})
  if skin then set_skin(z, load_png(ZMOD.."/art/skins/"..skin..".png")) end
  if gear then attach_model(z, "Head", load_model(ZMOD.."/art/models", gear.."_"..kind)) end
end
add(g.SlowZombies, "Slow", "lava", "horns", 900, 0, 2.2, true)
for i = -2, 2 do add(g.BasicZombies, "Basic", "candy", "crown", 700 + math.abs(i)*60, i*170, 1) end
for i = -1, 1, 2 do add(g.FastZombies, "Fast", "galaxy", "horns", 900, i*420, 1) end
p.CameraBoom.TargetArmLength = 2600
return "scene started"
