-- Test helpers. Load once per game launch:  lab.py run <lab> tests/kit.lua
-- They stay available to later commands in that lab.

-- god(true): keep the test player alive, so an idle player cannot end the round.
function god(on)
  if god_loop then CancelDelayedAction(god_loop) god_loop = nil end
  if on then god_loop = LoopInGameThreadWithDelay(50, function()
    pcall(function() local p = player() if p:IsValid() then p.CurrentHealth = p.MaxHealth end end)
  end) end
  return on
end

-- press_start(): main menu -> town. Poll in_town() afterwards.
function press_start()
  local w = FindFirstOf("WBP_LaunchMenu_Container_C")
  w["BndEvt__WBP_LaunchMenu_Container_Button_StartGame_K2Node_ComponentBoundEvent_4_OnButtonClickedEvent__DelegateSignature"](w)
end
function in_town() local p = player() return p:IsValid() and p:GetClass():GetFName():ToString() == "BP_PlayerCharacter_C" end

-- town_ready(): in town AND the zombie pools are filled (they fill a moment after the player appears).
function town_ready()
  if not in_town() then return false end
  local g, n = UEHelpers.GetGameModeBase(), 0
  for _, k in ipairs({"BasicZombies", "FastZombies", "SlowZombies", "SpitterZombies", "BoomerZombies"}) do
    local ok, z = pcall(function() return free_zombie(g[k]) end)
    if not (ok and z and z.Mesh:IsValid() and z.myDMI:IsValid()) then return false end
  end
  return true
end

-- deploy(): town -> mission, by standing in the Ready circle. Takes about 12 seconds.
function deploy()
  local c, p = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation(), player()
  local z = p:K2_GetActorLocation().Z
  p:K2_SetActorLocation({X = c.X + 900, Y = c.Y, Z = z}, false, {}, false) -- leave first, so entering always registers
  ExecuteInGameThreadWithDelay(300, function() player():K2_SetActorLocation({X = c.X, Y = c.Y, Z = z}, false, {}, false) end)
end

-- state(): one-line summary to poll.
function state()
  local g, p, n = UEHelpers.GetGameModeBase(), player(), 0
  for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 1 or z.ZombieState == 2 then n = n + 1 end end
  return {phase = g.CurrentGamePhase, spawning = g.SpawningEnabled, difficulty = g.DifficultyLevel, zombies = n,
          hp = p.CurrentHealth, dead = p.IsDead, god = god_loop ~= nil}
end

-- mission_ready(): really playing. The phase flips to 1 while the screen is still fading, so this also waits for
-- spawning to be on and gives the fade-in time to finish.
function mission_ready()
  local g = UEHelpers.GetGameModeBase()
  if g.CurrentGamePhase ~= 1 or not g.SpawningEnabled then mission_t = nil return false end
  mission_t = mission_t or os.clock()
  return os.clock() - mission_t > 2.5
end

-- free_zombie(pool): an unused zombie from one of the game mode's pools, or nil.
function free_zombie(pool)
  local found
  pool.PoolArray:ForEach(function(_, e) local z = e:get() if z:IsValid() and z.ZombieState == 0 then found = z return true end end)
  return found
end

-- run_about(true [, seconds_per_lap, speed 0..1]): the test player jogs in a big circle, so enemies have to chase. false stops.
function run_about(on, lap, speed)
  if run_loop then CancelDelayedAction(run_loop) run_loop = nil end
  if not on then return end
  local t0, stuck, turn = os.clock(), 0, 0
  run_loop = LoopInGameThreadAfterFrames(1, function()
    pcall(function()
      local a = (os.clock() - t0) / (lap or 9) * 2 * math.pi + turn
      local v = player():GetVelocity()
      stuck = v.X * v.X + v.Y * v.Y < 2500 and stuck + 1 or 0
      if stuck > 20 then turn, stuck = turn + 2, -20 end -- ran into something: turn away
      player():AddMovementInput({X = math.cos(a), Y = math.sin(a), Z = 0}, speed or 0.5, true)
    end)
  end)
end
return "kit loaded"
