-- Couch co-op, four players, away from the usual street: a mod map, a boss fight with someone to revive in it, and leaving while
-- another player is inside a shop (player 1's save, money and gamepad must be as they were).
--   python tools/ztest.py run tests/packs/couch_places.lua --mode hidden --start town --timeout 500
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
local function press_pad(b) step(function() PAD.set{buttons = {b}} end) wait(.2) step(function() PAD.set{buttons = {}} end) wait(.6) end
step(function() zc_load({"couch", "beach", "bosses", "juice"}) K = zcore.packs.loaded.couch.api zc_guns(false) zc_quiet(true) end) wait(1)
step(function() check(K.join(4), "four join") end)
wait_for(function() return K.on and who() and town_ready() end, 90, "all four in town")
wait(6)
-- another map
step(function() zcore.maps.choose("beach") end)
wait_for(function() return zcore.maps.live and zcore.maps.live.ready end, 60, "beach built")
step(together)
wait_for(function() return zcore.bus.in_mission and who() end, 60, "mission on the beach")
wait(16)
step(function()
  who()
  check(zcore.maps.here() == "beach", "landed on the beach", zcore.maps.here())
  for i, p in ipairs(ps) do
    local l = p:K2_GetActorLocation()
    check(far(at(p), at(ps[1])) < 900, "player " .. i .. " landed with the others on the beach", far(at(p), at(ps[1])))
    check(l.Z > zcore.maps.origin.Z - 100, "player " .. i .. " stands on the ground", math.floor(l.Z - zcore.maps.origin.Z))
  end
  on_screen("beach")
  no_errors("on the beach")
end)
shot("beach")
-- a boss with four
local f
step(function() zc_quiet(true) god(true) f = zcore.bosses.summon("bosses_crab", nil, {level = 3}) check(f ~= nil, "the crab is summoned") end)
wait_for(function() return f and f.state == "chase" end, 20, "the crab fights")
wait(6)
shot("boss")
step(function() who() local l = ps[1]:K2_GetActorLocation() f.next_at = 1e9 stand(ps[3], l.X + 900, l.Y - 500) end) wait(2.5)
step(function() who() on_screen("boss, spread out") check(ps[1].CameraBoom.TargetArmLength > 2500, "the view backs away in a boss fight too", math.floor(ps[1].CameraBoom.TargetArmLength)) no_errors("with the crab") end)
step(function() who() hit(ps[3]) end) wait(2)
step(function() who() check(ps[3].IsDead and K.downed(3), "player 3 goes down in the boss fight") K.revive.bleed = 60 f.next_at = 1e9   -- no new attack while the helper holds
  local l = ps[3]:K2_GetActorLocation() ps[1]:K2_SetActorLocation({X = l.X + 90, Y = l.Y, Z = l.Z + 5}, false, {}, false) god(true) pad_to(1) end)
step(function() PAD.set{buttons = {"A"}} end) wait(4.2) step(function() PAD.set{buttons = {}} end) wait(.5)
step(function() who() check(not ps[3].IsDead, "and is got up while it fights") no_errors("after reviving in a boss fight") zcore.bosses.stop() end)
wait(2)
-- the beach again with the camera: walk apart and come back
step(function() who() on_screen("after the boss") end)
-- the others leave in the middle of it
step(function() who() for _, p in ipairs(ps) do god(false) end for i, p in ipairs(ps) do hit(p) end end)
wait_for(function() return not zcore.bus.in_mission and town_ready() and who() and not ps[1].IsDead end, 90, "everyone home from the beach")
wait(8)
step(function() who() no_errors("home") for i, p in ipairs(ps) do check(not p.IsDead, "player " .. i .. " is alive in town") end end)
-- leaving (the switch) while another player is inside a shop
local money, file, slot_file
step(function()
  local g = K.instance() file = g.ActiveSaveFile:ToString() money = g.Money
  who() pad_to(2) K.set_wallet(2, 90000)
  local v = FindFirstOf("BP_WeaponVendor_C")
  local l = v:K2_GetActorLocation()
  stand(ps[2], l.X + 120, l.Y)
end) wait(1)
step(function() who() local v = FindFirstOf("BP_WeaponVendor_C") v.PlayerWhoTalkedToMe = ps[2] v:SpawnVendorUI() ps[2]:EnterShop() end) wait(2)
step(function() note("in shop", {K.shopping, K.instance().InAShop, K.instance().ActiveSaveFile:ToString()}) check(K.shopping, "player 2 is in the weapon shop") end)
shot("midshop")
step(function() K.leave() end)
wait_for(function() return not K.on and town_ready() end, 90, "alone again")
wait(5)
step(function()
  local g = K.instance()
  check(g.ActiveSaveFile:ToString() == file, "player 1's save file is in use", g.ActiveSaveFile:ToString())
  check(math.abs(g.Money - money) < 1, "player 1's money is as it was", g.Money .. " vs " .. money)
  check(not K.shopping and not g.InAShop, "no shop is left open")
  check(GS:GetPlayerControllerID(UEHelpers.GetPlayerController()) == 0, "player 1 has the first gamepad again")
  check(player().allInputLocked == false, "player 1 can move")
  no_errors("leaving mid-shop")
end)
