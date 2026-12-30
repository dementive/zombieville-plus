-- couch: two to four players on one computer, one screen, a gamepad each.
--   How the others get in: the game is told how many players it has, more local players are made and the level is loaded again. Loading
--   AFTER they exist matters: the game then sets each up like player 1 (own character, controls and HUD). Added to a running level without
--   that, a player crashes the game the moment a stick moves. (Without the player count the game destroys the spare characters, and no
--   mission starts.) A level holds three characters, so one more is made for player 4 while it loads (fourth, below).
--   This file: joining and leaving, the others' walking and aiming, and who is who. The rest is in camera, hud, money, shops and revive.
local zcore, pack = ...
local UEHelpers = require("UEHelpers")
local bus = zcore.bus
local K = {on = false, count = 1, MAX = 4}
pack.api = K                                   -- for tests: zcore.packs.loaded.couch.api
pack.title, pack.about = "Couch Co-op", "Up to four players, one screen."
K.zcore = zcore
K.save = zcore.save.get("couch", {players = 1})
if K.save.on then K.save.players, K.save.on = 2, false end                   -- it was a switch for two
K.colors = {{.18, .55, 1}, {1, .42, .04}, {.16, .68, .24}, {.62, .3, .95}}   -- blue, orange, green, purple

local GS = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local inst
function K.instance()
  if not (inst and inst:IsValid()) then inst = FindFirstOf("BP_MyGameInstance_Steam_C") end
  return inst and inst:IsValid() and inst or nil
end

-- "The player" all over the mod means player 1. The engine helper takes whichever controller it finds first, which could be another's.
UEHelpers.couch_first = UEHelpers.couch_first or UEHelpers.GetPlayerController
function UEHelpers.GetPlayerController()
  local g = K.on and K.instance()
  if g then local c = GS:GetPlayerController(g, 0) if c:IsValid() then return c end end
  return UEHelpers.couch_first()
end

---------------------------------------------------------------- who is here
local function body(pc)
  if not (pc and pc:IsValid()) then return nil end
  local p = pc.Pawn
  if p:IsValid() and p:GetClass():GetFName():ToString() == "BP_PlayerCharacter_C" then return p end
end
local found = {}                               -- controllers by player, looked up again only when one is gone (a look costs time)
local looked = -1
local function gather()
  local pcs, ps, here = {}, {}, K.on
  for i = 1, K.count do
    local p = body(found[i])
    if p then pcs[i], ps[i] = found[i], p else here = false end
  end
  return pcs, ps, here
end
-- controllers and characters, by player number, and whether everyone who should be here is
function K.all()
  local pcs, ps, here = gather()
  if not here and K.on and bus.frame ~= looked and (bus.frame % 30 == 0 or looked < 0) then
    looked = bus.frame
    found = {}
    for _, c in ipairs(FindAllOf("BP_NewPlayerController_C") or {}) do
      local p = body(c)
      if p and c.Player:IsValid() then found[p.PlayerIndex + 1] = c end
    end
    pcs, ps, here = gather()
  end
  return pcs, ps, here
end
local function forget() found, looked = {}, -1 end

---------------------------------------------------------------- joining and leaving
local function remove(c)                       -- a player goes: their HUD does not leave the screen by itself
  local screen = c.FullScreenCanvas
  if screen:IsValid() then screen:RemoveFromParent() end
  GS:RemovePlayer(c, true)
end
local function reload(pc)
  forget()
  GS:OpenLevel(pc, FName("NewWorld"), true, "")
end
local function tell_game(g, n)                -- how many the game is to expect when it loads a level
  g.IsSoloGame, g.ConnectedPlayers, g.PawnsHaveBeenCulled = n == 1, n, false
  g["Num Connected Players"] = n > 1 and n or 0
end
function K.join(n)
  n = math.max(2, math.min(K.MAX, n or 2))
  local g = K.instance()
  if K.on or not g or not bus.host() or bus.in_mission then return false end
  local pc = UEHelpers.couch_first()
  if not pc:IsValid() then return false end
  tell_game(g, n)
  local maps = UEHelpers.GetGameMapsSettings()
  maps.bUseSplitscreen, maps.bOffsetPlayerGamepadIds = false, false
  -- Player 1 on the first gamepad (the keyboard is theirs too: the engine cannot give the two to different players), the next ones free.
  GS:SetPlayerControllerID(pc, 0)
  for i = #g.LocalPlayers, n - 1 do GS:CreatePlayer(pc, i, false) end         -- no controllers yet: the level brings them
  if #g.LocalPlayers < n then
    tell_game(g, 1)
    g.PawnsHaveBeenCulled = true
    bus.log("couch: the game would not add " .. n .. " players")
    return false
  end
  K.on, K.count, K.fresh = true, n, true
  zcore.input.pads_live = true                   -- read player 1's gamepad even while the game has not noticed it (boards lend it, too)
  bus.log("couch: " .. n .. " players join")
  reload(pc)
  return true
end
function K.leave(stay)                          -- stay: the level is going away by itself
  local g = K.instance()
  if not K.on or not g then return false end
  local pc = UEHelpers.GetPlayerController()
  for _, c in ipairs(FindAllOf("BP_NewPlayerController_C") or {}) do
    if c:IsValid() and c.Player:IsValid() and c:GetAddress() ~= pc:GetAddress() then remove(c) end
  end
  GS:SetPlayerControllerID(pc, 0)                -- it may be on loan: a shop or a board was open
  tell_game(g, 1)                               -- as a normal game finds these when it loads
  K.on, K.count, zcore.input.pads_live = false, 1, nil
  forget()
  bus.log("couch: the others leave")
  if not stay then reload(pc) end
  return true
end

---------------------------------------------------------------- the fourth character
-- A level has characters for three. The fourth is made while the level is still loading, before the game lets anyone in, so it is handed
-- out and wired up like the rest. (Made later, the player's controls remember having no character, and their first step is a crash.)
local function fourth(mode)
  if not (K.on and K.count == 4) then return end
  local three = {}
  for _, p in ipairs(FindAllOf("BP_PlayerCharacter_C") or {}) do
    if p:IsValid() and p:GetFullName():find("PersistentLevel", 1, true) then
      if p.PlayerIndex == 3 then return end
      three[p.PlayerIndex + 1] = p
    end
  end
  local like = three[1]
  if not (like and three[2] and three[3]) then return end       -- not a level one plays in
  local a, b, c = like.RootComponent.RelativeLocation, three[2].RootComponent.RelativeLocation, three[3].RootComponent.RelativeLocation
  local at = {Rotation = {X = 0, Y = 0, Z = 0, W = 1}, Translation = {X = a.X + b.X - c.X, Y = a.Y + b.Y - c.Y, Z = a.Z + 5},    -- across from the third
    Scale3D = {X = 1, Y = 1, Z = 1}}
  local p = GS:BeginDeferredActorSpawnFromClass(mode, like:GetClass(), at, 1, nil, 1)
  p.PlayerIndex = 3
  GS:FinishSpawningActor(p, at, 1)
  bus.log("couch: a fourth character for this level")
end
UEHelpers.couch_fourth = function(mode)
  local ok, err = pcall(fourth, mode)
  if not ok then bus.log("couch: no fourth character: " .. tostring(err)) end
end
if not UEHelpers.couch_hooked then                -- this hook cannot be taken off again: put it on once
  UEHelpers.couch_hooked = true
  RegisterInitGameStatePostHook(function(context) UEHelpers.couch_fourth(context:get()) end)
end

-- Each place a mission can start has three spots to land on. Player 4 gets one more, across from the third.
local function landing()
  for _, z in ipairs(FindAllOf("BP_DeployZone_C") or {}) do
    if z:IsValid() and #z.StartPositions == 3 and #z.StartRotations == 3 then
      local a, b, c = z.StartPositions[1], z.StartPositions[2], z.StartPositions[3]
      local r = z.StartRotations[1]
      z.StartPositions[4] = {X = a.X + b.X - c.X, Y = a.Y + b.Y - c.Y, Z = a.Z}
      z.StartRotations[4] = {Pitch = r.Pitch, Yaw = r.Yaw, Roll = r.Roll}
    end
  end
end

---------------------------------------------------------------- the others' walking and aiming
-- zcore.camera takes the walking and aiming keys out of the game's controls and feeds them back turned with the view, for player 1.
-- The others share those controls, so the same is done here from each one's gamepad.
local names = {}
local function key(n) local k = names[n] if not k then k = {KeyName = FName(n)} names[n] = k end return k end
local function stick(x, y)
  local l = math.sqrt(x * x + y * y)
  if l < .2 then return 0, 0 end
  local k = math.min(1, (l - .2) / .75) / l
  return x * k, y * k
end
-- Asked of the engine, not found by looking: after player 4 has left and joined again the old one is still about, and feeding that
-- one crashes the game.
local ask = StaticFindObject("/Script/Engine.Default__SubsystemBlueprintLibrary")
local class
function K.subsystem(pc)                       -- the input system of one player
  class = class or StaticFindObject("/Script/EnhancedInput.EnhancedInputLocalPlayerSubsystem")
  local s = ask:GetLocalPlayerSubSystemFromPlayerController(pc, class)
  return s:IsValid() and s or nil
end
local function walk(pc)
  if not zcore.camera.on then return end       -- then the game's own controls are whole
  local s = K.subsystem(pc)
  if not s then return end
  local a = math.rad(zcore.camera.get().yaw)
  local c, d = math.cos(a), math.sin(a)
  local function axis(n) return pc:GetInputAnalogKeyState(key(n)) end
  local x, y = stick(axis("Gamepad_LeftX"), axis("Gamepad_LeftY"))
  if x ~= 0 or y ~= 0 then s:InjectInputVectorForAction(pc.MoveAction, {X = x * c + y * d, Y = y * c - x * d, Z = 0}, {}, {}) end
  local ax, ay = stick(axis("Gamepad_RightX"), -axis("Gamepad_RightY"))     -- the engine reports this one upside down
  if ax ~= 0 or ay ~= 0 then s:InjectInputVectorForAction(pc.AimAction, {X = ax * c + ay * d, Y = ay * c - ax * d, Z = 0}, {}, {}) end
end

---------------------------------------------------------------- a player who goes down
-- The game fades a downed player's screen to black, with an effect on their character. Online that is their own screen. Here it would
-- black out the others, so while anyone is still up, the effect of those who are down is switched off.
local function fades(ps)
  local up = false
  for _, p in pairs(ps) do if not p.IsDead then up = true end end
  for _, p in pairs(ps) do
    local fx = p.PostProcess
    if fx:IsValid() then
      local want = not (up and p.IsDead)
      if fx.bEnabled ~= want then fx.bEnabled = want end
    end
  end
end

---------------------------------------------------------------- telling them apart
local SKINS = {14, 2, 9, 11, 7, 5}             -- looks for players 2 and on who have not picked one
local function dress()                          -- everyone starts with the same character: the others get their own
  local g = K.instance()
  local _, ps, here = K.all()
  if not (g and here) then return false end
  local mine = g.CurrentSkin
  local taken = {[ps[1].SkinEnum] = true}
  for i = 2, K.count do
    local p = ps[i]
    local want = K.save.skins and K.save.skins["p" .. i] or (i == 2 and K.save.skin)
    if not want or taken[want] then
      for _, s in ipairs(SKINS) do if not taken[s] then want = s break end end
    end
    taken[want] = true
    K.shop_outfit(i, p)
    if p.SkinEnum ~= want then p:SetSkinEnum(want) end
  end
  g.CurrentSkin = mine                          -- the saved choice stays player 1's
  return true
end

---------------------------------------------------------------- the parts
for _, part in ipairs({"camera", "hud", "money", "shops", "stands", "revive"}) do
  local fn, err = loadfile(pack.path .. "/" .. part .. ".lua")
  assert(fn, err)
  fn(K)
end

bus.on("frame", function(dt)
  if not K.on then return end
  local pcs, ps, here = K.all()
  if not here then return end
  local paused = GS:IsGamePaused(ps[1])
  fades(ps)
  K.shop_frame(ps)
  K.stand_frame(pcs, ps)
  K.revive_frame(ps, math.min(dt, .1), paused)
  if not paused then
    if not K.shopping then for i = 2, K.count do walk(pcs[i]) end end
    K.camera(ps, math.min(dt, .05))
  end
  K.hud_frame(ps, paused)
  if not K.shopping then K.money_frame() end
end)

local function second()                        -- once a second
  if not K.on then return end
  local menu = FindFirstOf("WBP_LaunchMenu_Container_C")
  if menu and menu:IsValid() and menu:IsInViewport() then K.leave(true) return false end   -- back on the title screen
  if K.fresh and dress() then K.fresh = false end
  if K.count == 4 then landing() end
  K.hud_arrange()
end
bus.every(1, function() second() end)
bus.on("level", function()
  forget()
  if K.on then K.fresh = true end
  bus.every(1, second)                          -- timers end with a level: start this one again
end)
bus.on("town", function()
  K.shop_recover()
  if K.on then bus.after(3, function() K.fresh = true end) end   -- home from a mission, the game gives everyone player 1's guns
  if K.save.players > 1 and not K.on then bus.after(1.5, function() K.join(K.save.players) end) end
end)

---------------------------------------------------------------- the settings screen
local settings = zcore.settings
-- The town reloads when the number changes, so it waits until the settings are closed: nobody is interrupted while still choosing.
local waiting = false
local function apply()
  if zcore.ui.open_menu then bus.after(.5, apply) return end
  waiting = false
  local n = K.save.players
  if n == K.count or not bus.in_town then return end
  if K.on then K.leave(n > 1) end               -- to another number: everyone out, then in again
  if n > 1 then K.join(n) end
end
settings.page("couch", {label = "Couch Co-op", order = 5})
settings.add("couch", {key = "players", label = "Players", kind = "choice", default = 1,
  choices = {{1, "Just me"}, {2, "2"}, {3, "3"}, {4, "4"}},
  detail = "A gamepad each, one screen. The town reloads when you close the settings.",
  read = function() return K.save.players end,
  write = function(v)
    K.save.players = v zcore.save.soon()
    if v == K.count then return end
    if not bus.in_town then zcore.ui.toast("Couch co-op", "It changes when you are back in town.") return end
    if not waiting then waiting = true bus.after(.8, apply) end
  end})
settings.add("couch", {key = "revive", label = "Reviving", kind = "switch", default = true,
  detail = "A downed player can be got up: stand over them and hold A.",
  read = function() return K.save.revive ~= false end,
  write = function(v) K.save.revive = v zcore.save.soon() end})
