-- Couch co-op with four: everyone joins (the fourth gets a character made for them), walks with their own gamepad, has their own
-- corner and wallet, deploys together, stays on the screen, and can get each other up.
--   python tools/ztest.py run tests/packs/couch_four.lua --mode hidden --start town --timeout 400
local K, pcs, ps
local GS = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local function who() local here pcs, ps, here = K.all() return here end
local function at(p) local l = p:K2_GetActorLocation() return {math.floor(l.X), math.floor(l.Y)} end
local function far(u, v) return math.floor(math.sqrt((u[1] - v[1]) ^ 2 + (u[2] - v[2]) ^ 2)) end
local function pad_to(i) who() GS:SetPlayerControllerID(pcs[i], 0) end           -- there is one pretend gamepad
local function stand(p, x, y) p:K2_SetActorLocation({X = x, Y = y, Z = 62}, false, {}, false) end
local function guns(p) local n = 0 for i = 1, #p.EquippedWeapons do if p.EquippedWeapons[i]:IsValid() then n = n + 1 end end return n end
local function on_screen(tag)
  local v = StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary"):GetViewportSize(ps[1])
  for i, p in ipairs(ps) do
    local s = {}
    pcs[1]:ProjectWorldLocationToScreen(p:K2_GetActorLocation(), s, false)
    check(s.X and s.X > 0 and s.X < v.X and s.Y > 0 and s.Y < v.Y, tag .. ": player " .. i .. " is on the screen", s.X and (math.floor(s.X) .. "," .. math.floor(s.Y)))
  end
end
local function no_errors(when)
  local n = 0 for k in pairs(zcore.bus.errors) do n = n + 1 note("error " .. when .. " " .. n, k) end
  check(n == 0, "no errors " .. when)
end
local function together()                       -- into the ring that starts a mission
  local c = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation()
  who()
  for i, p in ipairs(ps) do stand(p, c.X + (i < 3 and 60 or -60), c.Y + (i % 2 == 0 and 60 or -60)) end
end

local function hit(p) if p:IsValid() and not p.IsDead then p.CurrentHealth = 1 end return zcore.danger.hurt(p, 100) end   -- a knockdown
step(function() zc_load({"couch"}) K = zcore.packs.loaded.couch.api zc_guns(false) end) wait(1)
step(function() check(K.join(4), "four join") end)
wait_for(function() return K.on and who() and town_ready() end, 90, "all four in town")
wait(6)
step(function()
  who()
  local skins, seen = {}, {}
  for i, p in ipairs(ps) do
    equal(p.PlayerIndex, i - 1, "player " .. i .. " has their own character")
    check(p.MyController:IsValid() and pcs[i].FullScreenCanvas:IsValid(), "player " .. i .. " has controls and a HUD")
    check(guns(p) == 4, "player " .. i .. " has guns", guns(p))
    check(not seen[p.SkinEnum], "player " .. i .. " looks like nobody else", p.SkinEnum)
    seen[p.SkinEnum] = true
    skins[i] = p.SkinEnum
  end
  note("skins", skins)
  equal(UEHelpers.GetPlayer():GetAddress(), ps[1]:GetAddress(), "'the player' means player 1")
  no_errors("joining")
end)
shot("town")

for _, i in ipairs({4, 3, 2, 1}) do
  local from
  step(function() pad_to(i) from = {} for j, p in ipairs(ps) do from[j] = at(p) end end)
  pad_stick(0, -1, 0, 0, .9)                  -- down the screen, away from the stalls
  wait(.4)
  step(function()
    who()
    local moved = {}
    for j, p in ipairs(ps) do moved[j] = far(from[j], at(p)) end
    note("walk " .. i, moved)
    local others = 0 for j = 1, 4 do if j ~= i then others = math.max(others, moved[j]) end end
    check(moved[i] > 60 and others < 40, "gamepad " .. i .. " walks player " .. i .. " only", table.concat(moved, " "))
  end)
end
pad_off()

step(function() god(true) together() end)
wait_for(function() return mission_ready() end, 60, "mission")
wait(4)
step(function() zc_quiet(true) who()
  for i = 2, 4 do check(far(at(ps[1]), at(ps[i])) < 900, "player " .. i .. " landed with the others", far(at(ps[1]), at(ps[i]))) end
  local l = ps[1]:K2_GetActorLocation()
  stand(ps[2], l.X, l.Y + 300) stand(ps[3], l.X + 300, l.Y) stand(ps[4], l.X + 300, l.Y + 300) end)
wait(2)
shot("mission")

-- three walk off in three directions while player 1 stays
step(function()
  who()
  local r = math.rad(zcore.camera.get().yaw)
  local ux, uy, rx, ry = math.cos(r), math.sin(r), -math.sin(r), math.cos(r)
  local ways = {[2] = {rx, ry}, [3] = {-rx, -ry}, [4] = {ux, uy}}
  local push = LoopInGameThreadWithDelay(30, function()
    local _, q = K.all()
    for i, w in pairs(ways) do
      local l = q[i]:K2_GetActorLocation()
      q[i]:K2_SetActorLocation({X = l.X + w[1] * 22, Y = l.Y + w[2] * 22, Z = l.Z}, true, {}, false)   -- stopped by walls, as walking is
    end
  end)
  ExecuteInGameThreadWithDelay(7000, function() CancelDelayedAction(push) end)
end)
wait(10)
step(function()
  who()
  local r = math.rad(zcore.camera.get().yaw)
  local lo_u, hi_u, lo_s, hi_s = 1e9, -1e9, 1e9, -1e9
  for _, p in ipairs(ps) do
    local l = p:K2_GetActorLocation()
    local u, s = l.X * math.cos(r) + l.Y * math.sin(r), l.Y * math.cos(r) - l.X * math.sin(r)
    lo_u, hi_u, lo_s, hi_s = math.min(lo_u, u), math.max(hi_u, u), math.min(lo_s, s), math.max(hi_s, s)
  end
  note("spread", {up = math.floor(hi_u - lo_u), across = math.floor(hi_s - lo_s)})
  check(hi_s - lo_s > 900, "they could spread out", math.floor(hi_s - lo_s))
  check(hi_s - lo_s < 2900 and hi_u - lo_u < 2200, "but not out of the picture", math.floor(hi_u - lo_u) .. " / " .. math.floor(hi_s - lo_s))
  on_screen("spread out")
  local v = StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary"):GetViewportSize(ps[1])
  for i, p in ipairs(ps) do
    local s = {}
    pcs[1]:ProjectWorldLocationToScreen(p:K2_GetActorLocation(), s, false)
    local x, y = (s.X or 0) / v.X, (s.Y or 0) / v.Y
    check(not ((x < .18 or x > .82) and (y < .3 or y > .7)), "player " .. i .. " is not behind a corner block", string.format("%.2f,%.2f", x, y))
  end
end)
shot("apart")

-- money: one pile, four wallets
local m1, was
step(function() who() m1 = K.instance().Money was = {K.wallet(2), K.wallet(3), K.wallet(4)} zcore.money.add(250) end)
wait(2)
step(function()
  equal(K.instance().Money - m1, 250, "player 1 is paid")
  for i = 2, 4 do equal(K.wallet(i) - was[i - 1], 250, "player " .. i .. " is paid too") end
end)

-- two go down, one is got up by player 1 and the other by player 3
step(function()
  who() local l = ps[1]:K2_GetActorLocation()
  stand(ps[2], l.X, l.Y + 110) stand(ps[3], l.X + 900, l.Y) stand(ps[4], l.X + 900, l.Y + 110)
  god(false) hit(ps[2]) hit(ps[4])
end)
wait(2.5)
step(function() who() check(K.downed(2) and K.downed(4), "players 2 and 4 are down")
  check(ps[1].PostProcess.bEnabled and not ps[2].PostProcess.bEnabled and not ps[4].PostProcess.bEnabled, "the screen stays lit") end)
shot("two_down")
step(function() pad_to(1) PAD.set{buttons = {"A"}} end)
wait(4)
step(function() PAD.set{buttons = {}} who() check(not ps[2].IsDead and ps[4].IsDead, "player 1 got player 2 up, not the one far away") pad_to(3) end)
wait(.5)
step(function() PAD.set{buttons = {"A"}} end)
wait(4)
step(function() PAD.set{buttons = {}} who() check(not ps[4].IsDead and guns(ps[4]) == 4, "player 3 got player 4 up") no_errors("reviving") end)
wait(1)
shot("up")

-- everyone down: the game takes all four home
step(function() who() K.revive.bleed = 30 for i = 1, 4 do hit(ps[i]) wait(0) end end)
wait(1)
step(function() who() for i = 1, 4 do if not ps[i].IsDead then hit(ps[i]) end end end)
wait_for(function() return in_town() and who() and not ps[1].IsDead and not ps[2].IsDead and not ps[3].IsDead and not ps[4].IsDead end, 60, "all four home")
wait(6)
step(function() who() for i, p in ipairs(ps) do check(guns(p) == 4 and not p.allInputLocked, "player " .. i .. " is back with guns", guns(p)) end no_errors("back home") end)
shot("home")

-- player 4 at the weapons stall: their own money, their own save
local cash1, file
step(function()
  who()
  K.set_wallet(4, 90000) K.save.files = {}
  cash1, file = K.instance().Money, K.instance().ActiveSaveFile:ToString()
  local v = FindFirstOf("BP_WeaponVendor_C")
  local l, f = v:K2_GetActorLocation(), v:GetActorForwardVector()
  stand(ps[4], l.X + f.X * 180, l.Y + f.Y * 180)
  pad_to(4)
end)
wait(3)
local function press_pad(b) step(function() PAD.set{buttons = {b}} end) wait(.2) step(function() PAD.set{buttons = {}} end) wait(.6) end
press_pad("A")
wait(2)
step(function() check(K.shopping and K.instance().Money == 90000, "player 4 has the shop, with their own money", K.instance().Money) end)
press_pad("Right") press_pad("A") press_pad("A") press_pad("X") press_pad("Y")
step(function() who() for i, pc in ipairs(pcs) do check(pc.FullScreenCanvas.RenderOpacity == 0, "player " .. i .. "'s corner is out of the shop's way") end end)
shot("shop")
press_pad("B") press_pad("B")
wait(2)
step(function()
  who()
  check(not K.shopping and K.wallet(4) < 90000, "player 4 paid and left", K.wallet(4))
  for i, pc in ipairs(pcs) do check(pc.FullScreenCanvas.RenderOpacity == 1, "player " .. i .. "'s corner is back") end
  check(K.instance().Money == cash1 and K.instance().ActiveSaveFile:ToString() == file, "player 1's money and save are as before", K.instance().Money)
  no_errors("after shopping")
end)

step(function() check(K.leave(), "the others leave") end)
wait_for(function() return not K.on and town_ready() end, 60, "back to one player")
wait(5)
step(function()
  local n = 0 for _, c in ipairs(FindAllOf("BP_NewPlayerController_C") or {}) do if c:IsValid() and c.Pawn:IsValid() then n = n + 1 end end
  equal(n, 1, "one player")
  no_errors("after leaving")
end)
step(function() check(K.join(3), "three join") end)
wait_for(function() return K.on and who() and town_ready() end, 90, "three in town")
wait(5)
step(function() who() equal(#ps, 3, "three players") for i, p in ipairs(ps) do check(guns(p) == 4, "player " .. i .. " of three", guns(p)) end no_errors("with three") end)
shot("three")
