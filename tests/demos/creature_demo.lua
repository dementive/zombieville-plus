-- Scene to film: original creatures and the game's own zombies chase a jogging player. Mission must be running.
C = require("zcore.creatures")
C.start()
local art = ZMOD .. "/art/creatures/"
local g, p = UEHelpers.GetGameModeBase(), player()
g.SpawningEnabled = false
for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 1 or z.ZombieState == 2 then z:ReturnToPool() end end
p.CameraBoom.TargetArmLength = 1700
run_about(true, 16, 0.45)
ExecuteInGameThreadWithDelay(700, function()
  local l = p:K2_GetActorLocation()
  local function add(pool, what, dx, dy, s)
    local z = free_zombie(pool) if not z then return end
    z:Spawn({X=l.X+dx, Y=l.Y+dy, Z=l.Z}, p, 1.0, 1, false)
    z:SetActorScale3D({X=s,Y=s,Z=s})
    if what then C.put(z, art .. what) end
  end
  add(g.BasicZombies, "spider", 380, 100, 1) add(g.BasicZombies, "slime", 330, 420, 1) add(g.BasicZombies, nil, 180, 330, 1)
  add(g.BasicZombies, "spider", 60, 520, 1) add(g.SlowZombies, nil, 480, 330, 1)
end)
return "scene started"
