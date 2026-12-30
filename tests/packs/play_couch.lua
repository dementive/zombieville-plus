-- Pack play with two players: the chopper waits for both, a downed one still comes home, and nobody is counted as dead.
--   python tools/ztest.py run tests/packs/play_couch.lua --mode null --start town --timeout 400
local K, P, C, a, b
local died, escaped = 0, 0
local function who() local _, ps, here = K.all() a, b = ps[1], ps[2] return here end
local function stand(p, at) p:K2_SetActorLocation({X = at.X, Y = at.Y, Z = (at.Z or 0) + 90}, false, {}, true) end
-- guns are off here, so the horde shoves people about: clear it and hold them in the ring, as players who shoot would
local function boarding(who_stands) return function()
  if C.state() and C.state().phase == "boarding" then
    for _, z in ipairs(zcore.missions.living()) do zcore.zombies.kill(z, "normal") end
    who_stands()
  end
  return C.state() and C.state().phase == "leaving"
end end
local function hit(p) if p:IsValid() and not p.IsDead then p.CurrentHealth = 1 end return zcore.danger.hurt(p, 100) end
local function ready()
  local c = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation()
  who() stand(a, {X = c.X, Y = c.Y + 50}) stand(b, {X = c.X, Y = c.Y - 50})
end
local function at_home(p, name)
  check(not p.IsDead and not p.IsAGhost, name .. " is alive")
  check(p:GetDistanceTo(FindFirstOf("BP_MissionStartCircle_C")) < 4000, name .. " is in town")
  check(not p.bHidden, name .. " can be seen")
  check(not p.allInputLocked, name .. " can move")
  local l, v = p:K2_GetActorLocation(), p:GetVelocity()
  note(name .. " stands", string.format("mode %d at %.0f %.0f %.0f speed %.0f", p.CharacterMovement.MovementMode, l.X, l.Y, l.Z, math.sqrt(v.X ^ 2 + v.Y ^ 2 + v.Z ^ 2)))
  equal(p.CharacterMovement.MovementMode, 1, name .. " is walking")
end

step(function()
  zc_load({"couch", "play"})
  K, P = zcore.packs.loaded.couch.api, zcore.packs.loaded.play.api
  C = P.chopper C.minutes, C.hold = .05, 9
  P.powers.chance, P.powers.soda_chance, P.powers.flavor_chance = 0, 0, 0
  zc_guns(false)
  -- god() only keeps player 1 alive, and with no guns the horde would put player 2 down
  HEAL = true
  bus.every(.1, function() if HEAL and who() and not b.IsDead then b.CurrentHealth = b.MaxHealth end end)
  bus.on("player_died", function() died = died + 1 end)
  bus.on("play_escaped", function() escaped = escaped + 1 end)
  K.join()
end)
wait_for(function() return K.on and who() ~= nil and town_ready() end, 60, "both in town")
wait(4)
step(ready)
wait_for(function() return mission_ready() end, 50, "mission")
step(function() god(true) zc_quiet(true) zombies.natural = false end)

-- both on their feet: one in the ring is not enough to leave
wait_for(function() return C.state() and C.state().phase == "ready" end, 30, "the ring")
step(function() who() stand(a, C.state().at) stand(b, {X = C.state().at.X + 600, Y = C.state().at.Y, Z = C.state().at.Z}) end)
wait_for(function() return C.state() and C.state().phase == "boarding" end, 30, "the chopper")
wait(2.5)
step(function() check(C.state().phase == "boarding", "it waits for the second player") who() stand(b, {X = C.state().at.X, Y = C.state().at.Y + 60, Z = C.state().at.Z}) end)
wait_for(boarding(function() who() stand(a, C.state().at) stand(b, {X = C.state().at.X, Y = C.state().at.Y + 60, Z = C.state().at.Z}) end), 8, "boarding")
wait_for(function() return C.state() == nil end, 30, "home")
wait(3)
step(function()
  who() equal(UEHelpers.GetGameModeBase().CurrentGamePhase, 0, "the mission is over")
  at_home(a, "player 1") at_home(b, "player 2")
  equal(died, 0, "no death was counted") equal(escaped, 1, "one escape")
end)

-- again, with player 2 lying down when player 1 leaves
step(function() C.minutes = .05 ready() end)
wait_for(function() return mission_ready() end, 50, "the next mission")
wait_for(function() return C.state() and C.state().phase == "ready" end, 30, "the ring again")
step(function() who() stand(a, C.state().at) end)
wait_for(function() return C.state() and C.state().phase == "boarding" end, 30, "the chopper again")
step(function() who() stand(b, {X = C.state().at.X + 700, Y = C.state().at.Y, Z = C.state().at.Z}) zcore.danger.grace(0) HEAL = false god(false) hit(b) god(true) end)
wait(2)
step(function() who() check(K.downed(2), "player 2 is down") stand(a, C.state().at) end)
wait_for(boarding(function() who() stand(a, C.state().at) end), 8, "player 1 leaves")
wait_for(function() return C.state() == nil end, 30, "home again")
wait(12)
step(function()
  who() equal(UEHelpers.GetGameModeBase().CurrentGamePhase, 0, "the mission is over again")
  at_home(a, "player 1") at_home(b, "the downed player 2")
  check(not K.downed(2), "nobody is still marked as down")
  equal(died, 0, "still no death") equal(escaped, 2, "two escapes")
  check(#bus.errors == 0, "no errors", bus.errors[1])
end)
