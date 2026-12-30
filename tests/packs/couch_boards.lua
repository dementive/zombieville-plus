-- Couch co-op: the mod's map and job boards answer whoever walks up, on their own gamepad. (Armor and market stalls are player 1's.)
--   python tools/ztest.py run tests/packs/couch_boards.lua --mode hidden --start town --timeout 400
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
local function id_of(i) who() return GS:GetPlayerControllerID(pcs[i]) end
local function go(i, id) step(function() who() pad_to(i) local d = zcore.stands.defs[id] stand(ps[i], d.at[1] + 130, d.at[2]) end) wait(1.2) end
step(function() zc_load({"couch", "beach", "jobs"}) K = zcore.packs.loaded.couch.api zc_guns(false) zc_quiet(true) zcore.maps.chosen = nil end) wait(1)
step(function() check(K.join(4), "four join") end)
wait_for(function() return K.on and who() and town_ready() end, 90, "all four in town")
wait(8)
go(3, "maps")
step(function() who() local d = zcore.stands.defs.maps check(d and d.prompt and d.prompt:IsVisible(), "the sign lights for player 3") check(zcore.stands.near == nil, "not because of player 1") end)
shot("board_sign")
press_pad("X")
step(function() who() check(zcore.ui.open_menu ~= nil, "X opens the map board for player 3") check(id_of(1) == 0, "and their gamepad runs it", id_of(1))
  for i, p in ipairs(ps) do check(p.allInputLocked, "player " .. i .. " stands still") end end)
shot("board")
step(function() who() for i, pc in ipairs(pcs) do check(pc.FullScreenCanvas.RenderOpacity == 0, "player " .. i .. "'s corner is out of the board's way") end end)
local before
step(function() before = zcore.ui.open_menu and zcore.ui.open_menu.at end)
press_pad("Down")
step(function() check(zcore.ui.open_menu and zcore.ui.open_menu.at ~= before, "the stick or pad moves in it", zcore.ui.open_menu and zcore.ui.open_menu.at) end)
press_pad("A") wait(1)
step(function() check(zcore.ui.open_menu == nil, "A picks, the board closes") check(zcore.maps.chosen == "beach", "the map is chosen", tostring(zcore.maps.chosen)) end)
step(function() who() check(id_of(3) == 0, "the gamepad is player 3's again", id_of(3)) for i, p in ipairs(ps) do check(not p.allInputLocked, "player " .. i .. " can move again") end end)
go(2, "jobs")
press_pad("X")
step(function() check(zcore.ui.open_menu ~= nil, "player 2 opens the job board") end)
shot("jobs")
press_pad("B") wait(1)
step(function() who() check(zcore.ui.open_menu == nil, "B closes it") check(id_of(2) == 0 and id_of(1) ~= 0, "the gamepad is player 2's again", id_of(2)) check(not ps[2].allInputLocked, "and they can move") end)
step(function() who() stand(ps[2], 7000, -8100) end) wait(1)
step(function() who() check(not ps[2].firingLocked, "away from the board they can fire again") local d = zcore.stands.defs.jobs check(not d.prompt:IsVisible(), "the sign goes out") end)
-- everyone leaves while a board is open
go(4, "jobs")
press_pad("X")
step(function() check(zcore.ui.open_menu ~= nil, "player 4 opens it") end)
step(function() K.leave() end)
wait_for(function() return not K.on and town_ready() end, 90, "alone again")
wait(5)
step(function() local pc = UEHelpers.GetPlayerController() check(GS:GetPlayerControllerID(pc) == 0, "player 1 has the first gamepad again", GS:GetPlayerControllerID(pc)) check(not player().allInputLocked, "and can move") no_errors("with the boards") end)
