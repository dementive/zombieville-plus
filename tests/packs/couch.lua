-- Couch co-op: player 2 joins, both walk with their own gamepad, a mission starts with both, they cannot walk out of the picture,
-- and money found by either is paid to both.
--   python tools/ztest.py run tests/packs/couch.lua --mode hidden --start town --timeout 240
-- There is only one pretend gamepad, so the test moves it from player to player by swapping the players' gamepad numbers.
local K, pc1, pc2, a, b, keep
local function at(p) local l = p:K2_GetActorLocation() return {math.floor(l.X), math.floor(l.Y)} end
local function far(u, v) return math.floor(math.sqrt((u[1] - v[1]) ^ 2 + (u[2] - v[2]) ^ 2)) end
local function who() local pcs, ps, here = K.all() pc1, pc2, a, b = pcs[1], pcs[2], ps[1], ps[2] return here end
local GS = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local function piece(pc, name)                 -- a part of one player's HUD, by its name
  local c = pc.FullScreenCanvas.Canvas
  for i = 0, c:GetChildrenCount() - 1 do local w = c:GetChildAt(i) if w:GetFName():ToString() == name then return w end end
end
local function pad_to(n) GS:SetPlayerControllerID(n == 2 and pc2 or pc1, 0) end
local function no_errors(when)
  local n = 0 for k in pairs(zcore.bus.errors) do n = n + 1 note("error " .. when .. " " .. n, k) end
  check(n == 0, "no errors " .. when)
end

local function hit(p) if p:IsValid() and not p.IsDead then p.CurrentHealth = 1 end return zcore.danger.hurt(p, 100) end   -- a knockdown
step(function() zc_load({"couch"}) K = zcore.packs.loaded.couch.api zc_guns(false) end) wait(1)
step(function() check(K.join(), "player 2 joins") end)
wait_for(function() return K.on and who() ~= nil and town_ready() end, 60, "both in town")
wait(5)
step(function()
  who()
  equal(b.PlayerIndex, 1, "player 2 has the second character")
  equal(UEHelpers.GetPlayer():GetAddress(), a:GetAddress(), "'the player' means player 1")
  check(pc2.FullScreenCanvas:IsValid(), "player 2 has a HUD")
  check(b.MyController:IsValid(), "player 2 is linked to the controller")
  check(a.SkinEnum ~= b.SkinEnum, "the two look different", a.SkinEnum .. " / " .. b.SkinEnum)
  note("wallet2", K.wallet())
end)
shot("town")

-- player 2's gamepad moves player 2 only
local s1, s2
step(function() who() pad_to(2) s1, s2 = at(a), at(b) end)
pad_stick(1, 0, 0, 0, 1.2)
wait(.5)
step(function() note("pad2", {p1 = far(s1, at(a)), p2 = far(s2, at(b))}) check(far(s2, at(b)) > 150 and far(s1, at(a)) < 40, "gamepad 2 walks player 2 only") end)
-- and player 1's gamepad moves player 1 only
step(function() pad_to(1) s1, s2 = at(a), at(b) note("standing", {p1 = s1, p2 = s2}) end)
pad_stick(0, 1, 0, 0, 1.2)                    -- up: player 2 may now be standing right beside player 1, and they block each other
wait(.5)
step(function() note("pad1", {p1 = far(s1, at(a)), p2 = far(s2, at(b))}) check(far(s1, at(a)) > 150 and far(s2, at(b)) < 40, "gamepad 1 walks player 1 only") end)
pad_off()

-- the mission
step(function()
  who() god(true)
  keep = LoopInGameThreadWithDelay(50, function() pcall(function() local _, ps = K.all() for _, p in ipairs(ps) do p.CurrentHealth = p.MaxHealth end end) end)
  local c = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation()
  a:K2_SetActorLocation({X = c.X + 900, Y = c.Y + 60, Z = 62}, false, {}, false) b:K2_SetActorLocation({X = c.X + 900, Y = c.Y - 60, Z = 62}, false, {}, false)
end)
wait(1)
step(function()
  local c = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation()
  a:K2_SetActorLocation({X = c.X, Y = c.Y + 50, Z = 62}, false, {}, false) b:K2_SetActorLocation({X = c.X, Y = c.Y - 50, Z = 62}, false, {}, false)
end)
wait_for(function() return mission_ready() end, 50, "mission")
wait(3)
step(function() who() check(far(at(a), at(b)) < 600, "both landed together", far(at(a), at(b))) zc_quiet(true) end)
wait(1.5)
shot("mission")

-- walking apart ends at the edge of the picture
-- (moved in small steps and not with the stick: a mission starts in a random place, and a parked car would stop the walk)
step(function()
  who()
  local r = math.rad(zcore.camera.get().yaw)
  local push = LoopInGameThreadWithDelay(30, function()
    local _, ps = K.all()
    local q = ps[2]
    local l = q:K2_GetActorLocation()
    q:K2_SetActorLocation({X = l.X - math.sin(r) * 25, Y = l.Y + math.cos(r) * 25, Z = l.Z}, false, {}, false)
  end)
  ExecuteInGameThreadWithDelay(6000, function() CancelDelayedAction(push) end)
end)
wait(8)
step(function()
  who()
  local d = far(at(a), at(b))
  note("apart", d)
  check(d > 900, "player 2 could walk away", d)
  check(d < 2900, "but not out of the picture, however long they push", d)
  local v = StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary"):GetViewportSize(a)
  for i, p in ipairs({a, b}) do
    local s = {}
    pc1:ProjectWorldLocationToScreen(p:K2_GetActorLocation(), s, false)
    check(s.X and s.X > 0 and s.X < v.X and s.Y > 0 and s.Y < v.Y, "player " .. i .. " is on the screen", s.X and (math.floor(s.X) .. "," .. math.floor(s.Y)))
  end
end)
shot("apart")
pad_off()

-- money: either player picks it up, both are paid, each into their own wallet
local m1, w2, took
local function cash() return K.instance().Money end
step(function()
  who()
  b:K2_SetActorLocation({X = a:K2_GetActorLocation().X, Y = a:K2_GetActorLocation().Y + 300, Z = b:K2_GetActorLocation().Z}, false, {}, false)
  zc_quiet(false)
end)
for _, n in ipairs({2, 1}) do
  local pile
  wait_for(function()
    if not who() then return false end
    for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z:IsValid() and z.ZombieState == 2 then a:SR_KillZombie(z, 0, {X = 0, Y = 0, Z = 0}) end end
    for _, m in ipairs(FindAllOf("BP_MoneyPickup_C") or {}) do
      if m:IsValid() and m.IsLive then
        local l = m:K2_GetActorLocation()
        local u = {l.X, l.Y}
        if far(u, at(a)) > 500 and far(u, at(b)) > 500 then pile = {m = m, x = l.X, y = l.Y} return true end
      end
    end
  end, 60, "a pile of money")
  step(function()
    zc_quiet(true) who()
    m1, w2 = cash(), K.wallet()
    local p = n == 2 and b or a
    p:K2_SetActorLocation({X = pile.x, Y = pile.y, Z = p:K2_GetActorLocation().Z}, false, {}, false)
    took = pile
  end)
  wait(1.5)
  step(function()
    local d1, d2 = cash() - m1, K.wallet() - w2
    note("pile by player " .. n, {player1 = d1, player2 = d2})
    for i, pc in ipairs({pc1, pc2}) do local w = pc.FullScreenCanvas.MoneyTalley note("tally " .. i .. " after player " .. n, {text = w:GetText():ToString(), shown = w.RenderOpacity, money = pc.FullScreenCanvas.TargetMoneyDisplay}) end
    check(d1 > 0 and d2 == d1, "player " .. n .. " picks up: both are paid the same", d1 .. " / " .. d2)
    check(not (took.m:IsValid() and took.m.IsLive), "and the pile is gone")
    local t1, t2 = pc1.FullScreenCanvas.MoneyTalley:GetText():ToString(), pc2.FullScreenCanvas.MoneyTalley:GetText():ToString()
    check(t1 == t2 and t1:find("%d"), "both see the same + $ beside their money", t1 .. " / " .. t2)
    zc_quiet(false)
  end)
end
step(function() zc_quiet(true) end)
wait(1)
shot("money")
step(function() CancelDelayedAction(keep) end)

-- one goes down: the other keeps playing with a lit screen
wait(1)
step(function() who() god(true) K.revive.bleed = 4 check(hit(b), "player 2 goes down") end)
wait(3)
step(function() who() check(K.downed(2) and piece(pc2, "Healthbar_Frame").RenderOpacity == 1, "while they can be got up, their health stays on screen") end)
wait(15)                                        -- nobody comes (couch_revive.lua has the reviving): a ghost
step(function()
  who()
  check(b.IsDead and not a.IsDead, "only player 2 is down")
  check(b.PostProcess.bEnabled == false and a.PostProcess.bEnabled == true, "their fade to black is off the shared screen")
  check(piece(pc2, "Healthbar_Frame").RenderOpacity == 0 and piece(pc2, "MoneyIcon").RenderOpacity == 0, "their health and money are away, not slid across the picture")
end)
shot("ghost")
-- both down: the game takes both home
step(function() who() god(false) hit(a) end)
wait_for(function() return town_ready() and who() ~= nil and not a.IsDead and not b.IsDead end, 45, "both back in town")
wait(4)
step(function()
  who()
  local h = piece(pc2, "Healthbar_Frame")
  check(h.RenderOpacity == 1 and math.abs(h.RenderTransform.Translation.X) < 1, "player 2's health is back", h.RenderOpacity .. " " .. h.RenderTransform.Translation.X)
  no_errors("playing with two")
end)
shot("home")

-- player 2 at the weapons stall: their own money and guns, their own gamepad, player 1's save untouched
local function guns(p) local t = {} local e = p.EquippedWeaponEnums for i = 1, #e do t[i] = e[i] end return table.concat(t, " ") end
local function press(k) step(function() PAD.set{buttons = {k}} end) wait(.2) step(function() PAD.set{buttons = {}} end) wait(.6) end
local was1, was2, cash1, file
step(function()
  who()
  K.set_wallet(2, 90000) K.save.files = {}
  was1, was2, cash1, file = guns(a), guns(b), cash(), K.instance().ActiveSaveFile:ToString()
  local v = FindFirstOf("BP_WeaponVendor_C")
  local l, f = v:K2_GetActorLocation(), v:GetActorForwardVector()
  b:K2_SetActorLocation({X = l.X + f.X * 180, Y = l.Y + f.Y * 180, Z = 62}, false, {}, false)
  pad_to(2)
end)
wait(3)
press("A")
wait(2)
-- the game sometimes spends a first A on noticing the gamepad (our menus work round the same thing): a player presses again
step(function() if not K.shopping then note("first A was not heard") PAD.set{buttons = {"A"}} end end) wait(.2) step(function() PAD.set{buttons = {}} end) wait(2)
step(function() check(K.shopping and cash() == 90000, "player 2 has the shop, with their own money", cash()) end)
press("Right") press("A") press("A") press("X") press("Y")
wait(1)
shot("shop")
press("B") press("B")
wait(2)
step(function()
  who()
  check(not K.shopping and not K.instance().InAShop, "player 2's gamepad closes it")
  check(K.wallet() < 90000, "player 2 paid", K.wallet())
  check(guns(b) ~= was2, "and has a new gun", was2 .. " -> " .. guns(b))
  check(cash() == cash1 and guns(a) == was1 and K.instance().ActiveSaveFile:ToString() == file, "player 1's money, guns and save are as before", cash() .. " / " .. guns(a))
  check(not a.allInputLocked and not b.allInputLocked, "both can move again")
  note("guns2", guns(b))
  no_errors("after shopping")
end)

-- switching it off again
step(function() check(K.leave(), "player 2 leaves") end)
wait_for(function() return not K.on and town_ready() end, 60, "back to one player")
wait(5)
step(function()
  local n = 0 for _, c in ipairs(FindAllOf("BP_NewPlayerController_C") or {}) do if c:IsValid() and c.Pawn:IsValid() then n = n + 1 end end
  equal(n, 1, "one player")
  check(K.instance().IsSoloGame, "a solo game again")
  no_errors("after leaving")
end)
shot("alone")
