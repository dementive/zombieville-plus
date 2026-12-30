-- couch: a player who goes down can be got up by the other, and a death that nobody stops is still a death.
local K, R, pc1, pc2, a, b
local GS = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local function who() local pcs, ps, here = K.all() pc1, pc2, a, b = pcs[1], pcs[2], ps[1], ps[2] return here end
local function pad_to(n) who() GS:SetPlayerControllerID(n == 1 and pc1 or pc2, 0) end      -- there is one pretend gamepad
local function holdA(on) PAD.set{buttons = on and {"A"} or {}} end
local function hit(p) if p:IsValid() and not p.IsDead then p.CurrentHealth = 1 end return zcore.danger.hurt(p, 100) end   -- a knockdown
local function stand(p, x, y) p:K2_SetActorLocation({X = x, Y = y, Z = 62}, false, {}, false) end
local function beside(p, q, d) local l = q:K2_GetActorLocation() stand(p, l.X, l.Y - d) end
local function guns(p) local n = 0 for i = 1, #p.EquippedWeapons do if p.EquippedWeapons[i]:IsValid() then n = n + 1 end end return n end
local function down(p) god(false) hit(p) end

local died, mesh = 0, nil
step(function() zc_load({"couch"}) K = zcore.packs.loaded.couch.api R = K.revive zc_guns(false)
  zcore.bus.on("player_died", function() died = died + 1 end, "test") K.join() end)
wait_for(function() return K.on and who() ~= nil and town_ready() end, 60, "both in town")
wait(4)
step(function() local c = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation() who() god(true)
  stand(a, c.X, c.Y + 50) stand(b, c.X, c.Y - 50) end)
wait_for(function() return mission_ready() end, 50, "mission")
wait(4)

-- player 2 goes down and player 1 gets them up
local set
step(function() who() a:SR_ReadyWeapon(0) end)
wait(1)
step(function() zc_quiet(true) who() set = a.CurrentAnimSet beside(b, a, 500) pad_to(1) mesh = b.CustomMesh.SkeletalMeshAsset:GetFName():ToString() down(b) end)
wait(2.5)
step(function() who() check(b.IsDead and K.downed(2), "player 2 is down")
  equal(b.Timeline_0:GetPlayRate(), 0, "their death is held")
  check(not b.ValidZombieTarget, "zombies leave them be") end)
shot("down_far")
step(function() holdA(true) end)
wait(1)
step(function() who() check(not a.firingLocked, "too far away to revive: nothing happens") holdA(false) beside(b, a, 110) end)
wait(.5)
shot("down_near")
step(function() holdA(true) end)
wait(1.5)
step(function() who() check(b.IsDead, "still down halfway") check(a.firingLocked, "the helper cannot shoot meanwhile") end)
shot("reviving")
step(function() holdA(false) end)
wait(.4)
step(function() who() check(not a.firingLocked, "letting go gives the gun back") holdA(true) end)
wait(2)
step(function() who() check(b.IsDead, "letting go starts it over") end)
wait(1.8)
step(function() holdA(false) who()
  check(not b.IsDead and not K.downed(2), "player 2 is up")
  equal(math.floor(b.CurrentHealth), math.floor(b.MaxHealth * R.health), "with half their health")
  equal(b.CustomMesh.SkeletalMeshAsset:GetFName():ToString(), mesh, "looking as before")
  equal(guns(b), 4, "with their guns")
  check(b.ValidZombieTarget and not b.allInputLocked and not b.firingLocked and not a.firingLocked, "and in the game again")
  equal(died, 0, "nothing was told that anyone died")
  equal(a.CurrentAnimSet, set, "the helper has the same gun in hand as before") end)
wait(12)
step(function() who() check(not b.IsAGhost and not b.IsDead and guns(b) == 4, "no ghost comes later") end)
shot("up")

-- player 2 can walk and shoot again
local from
step(function() pad_to(2) who() local l = b:K2_GetActorLocation() from = {l.X, l.Y} b.EquippedWeapons[1].CurrentAmmo = 50 end)
pad_stick(-1, 0, 0, 0, 1.2)
step(function() PAD.set{buttons = {"RT"}} end) wait(1.2) step(function() PAD.set{buttons = {}} who()
  local l = b:K2_GetActorLocation()
  local far = math.sqrt((l.X - from[1]) ^ 2 + (l.Y - from[2]) ^ 2)
  check(far > 30, "player 2 walks", far)
  check(b.EquippedWeapons[1].CurrentAmmo < 50, "and shoots", b.EquippedWeapons[1].CurrentAmmo) end)

-- player 1 goes down (their game screen, their pets and packs) and player 2 gets them up
step(function() who() beside(b, a, 110) pad_to(2) R.hold = 1 down(a) end)
wait(2.5)
step(function() who() check(K.downed(1), "player 1 is down") equal(died, 0, "packs are not told yet") holdA(true) end)
shot("p1_down")
wait(2.5)
step(function() holdA(false) who() check(not a.IsDead, "player 2 got player 1 up") equal(died, 0, "still no death")
  local c = pc1.FullScreenCanvas.Canvas
  for i = 0, c:GetChildrenCount() - 1 do
    local w = c:GetChildAt(i)
    local n = w:GetFName():ToString()
    if n == "Healthbar_Frame" or n == "MoneyIcon" or n == "Money_HorizontalBox" or n == "WeaponIcon_1" then
      check(w.RenderOpacity > .9 and math.abs(w.RenderTransform.Translation.X) < 1, "player 1's HUD is where it was: " .. n)
    end
    if n == "Money_HorizontalBox" then check(math.abs(w:GetChildAt(0).RenderTransform.Translation.X) < 1, "and the amount of money with it") end
  end end)
wait(1)
shot("p1_up")

-- nobody comes: the death is the game's own
step(function() who() beside(b, a, 600) R.bleed = 3 down(b) end)
wait_for(function() who() return b.IsAGhost end, 30, "left too long, player 2 becomes a ghost")
step(function() who() equal(guns(b), 0, "without guns, as the game has it") check(not a.IsDead, "player 1 fights on") end)

-- player 1 goes down with nobody left standing: the game takes both home, and the packs hear of it once
step(function() down(a) end)
wait_for(function() who() return in_town() and not a.IsDead and not b.IsDead end, 45, "both home")
step(function() equal(died, 1, "one death was told") end)

-- and both at once, in the next mission
wait(8)
step(function() local c = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation() who() god(true) R.bleed = 30
  stand(a, c.X, c.Y + 50) stand(b, c.X, c.Y - 50) end)
wait_for(function() return mission_ready() end, 60, "second mission")
wait(4)
step(function() zc_quiet(true) who() down(b) end)
wait(2)
step(function() who() check(K.downed(2), "player 2 is down again") down(a) end)
wait(1)
step(function() who() check(not K.downed(2) and b.Timeline_0:GetPlayRate() == 1, "with both down nobody waits") end)
wait_for(function() who() return in_town() and not a.IsDead and not b.IsDead end, 45, "home again")

-- switched off, it is the game as before
wait(8)
step(function() K.save.revive = false local c = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation() who() god(true)
  stand(a, c.X, c.Y + 50) stand(b, c.X, c.Y - 50) end)
wait_for(function() return mission_ready() end, 60, "third mission")
wait(4)
step(function() zc_quiet(true) who() down(b) end)
wait(3)
step(function() who() check(b.IsDead and not K.downed(2) and b.Timeline_0:GetPlayRate() == 1, "no revive when switched off")
  K.save.revive = true end)
