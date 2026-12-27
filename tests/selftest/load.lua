-- Used to find how many games fit on this machine: a real mission with 40 zombies, measuring frame rate.
local K = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
local f0, t0
step(function()
  local g, p, n = UEHelpers.GetGameModeBase(), player(), 0
  local l = p:K2_GetActorLocation()
  for _, pool in ipairs({g.BasicZombies, g.SlowZombies, g.FastZombies}) do
    for i = 1, 14 do local z = free_zombie(pool) if z then n = n + 1 z:Spawn({X=l.X+1200+40*n, Y=l.Y-900+130*(n%14), Z=l.Z}, p, 1.0, 1, false) end end
  end
  note("spawned", n) f0, t0 = K:GetFrameCount(), os.clock()
end)
wait(15)
step(function()
  local fps = (K:GetFrameCount() - f0) / (os.clock() - t0)
  note("fps", fps) check(fps > 15, "at least 15 fps with 40 zombies", fps)
  check(state().god and not state().dead, "player still alive")
end)
