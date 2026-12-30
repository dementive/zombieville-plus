-- zcore.stands: places in town to walk up to and press E, exactly like the game's own shops.
--   stands.define("maps", {at = {6580, -7400}, yaw = 170, model = "map_board",     model: made with modelkit's BUILDINGS
--     clear = {{6480, -8850, 220}, ...},   put away the game's own cars, barrels and crates inside these circles (x, y, radius)
--     radius = 230,                 how close the player must be
--     vendor = "Hazmat",            optional: somebody behind the counter {skin, forward, side, up}
--     open = function(stand) ... end})     usually opens a ui.menu
-- Free spots: the town square is X 6500..7700, Y -9100..-6900 (picture from above: reference/town_top.png). Keep 450 units away
-- from other stands, the difficulty kiosk (6884, -7086) and the helicopter circle (7092, -7362, radius 180). Nothing below X 6500: the
-- fence and cars stand between it and the camera. Face the camera (yaw 180) or a little to the side.
local S = {defs = {}, near = nil}
local UEHelpers = require("UEHelpers")
local B = require("zcore.bus")
S.FLOOR = 12
-- mission = true: a stall out in a mission instead of in town. Whoever makes it takes it away again (stands.remove).
-- lock() -> false: leave the trigger alone for now (there is something to shoot).
function S.define(id, d) d.id, d.owner = id, B.owner or "core" S.defs[id] = d if (B.in_town and not d.mission) or (B.in_mission and d.mission) then S.build(d) end return d end

-- The town's own scenery inside the circles is hidden (never destroyed) and comes back when the stand is removed.
local function clear(d)
  d.hidden = {}
  for _, a in ipairs(FindAllOf("Actor") or {}) do
    if a:IsValid() and not a.bHidden then
      local l = a:K2_GetActorLocation()
      for _, c in ipairs(d.clear) do
        if (l.X - c[1]) ^ 2 + (l.Y - c[2]) ^ 2 < c[3] ^ 2 then
          local n = a:GetClass():GetFName():ToString()
          local plain = false
          if n == "StaticMeshActor" and not a:ActorHasTag(FName("Ground")) then
            local m = a.StaticMeshComponent.StaticMesh
            m = m:IsValid() and m:GetFName():ToString() or "Fence" -- the fence keeps the player in: it always stays
            plain = not (m:find("Fence") or m:find("Road") or m:find("Line") or m:find("Lot") or m:find("Grass") or m:find("Sidewalk") or m:find("Tree") or m:find("Plane"))
          end
          if plain or n:find("^BP_Car") or n:find("^BP_Bin") or n:find("Barrel") or n:find("Trashcan") or n:find("Crate%d*_C$") and not n:find("Weapon") then
            a:SetActorHiddenInGame(true) a:SetActorEnableCollision(false) d.hidden[#d.hidden+1] = a
          end
          break
        end
      end
    end
  end
end
function S.build(d)
  if d.actor and d.actor:IsValid() then return end
  local at = {X = d.at[1], Y = d.at[2], Z = d.at[3] or S.FLOOR}
  if d.clear then clear(d) end
  local a = UEHelpers.GetWorld():SpawnActor(StaticFindObject("/Script/Engine.StaticMeshActor"), at, {Pitch = 0, Yaw = 0, Roll = 0})
  a.StaticMeshComponent:SetMobility(2)
  d.actor = a
  if d.model then require("zcore.assets").building(a, require("zcore.maps").file(d.model), at, d.yaw or 180) end
  if d.vendor then
    local v, r = d.vendor, math.rad(d.yaw or 180)
    local f, s = v.forward or 0, v.side or 0
    local e = UEHelpers.GetWorld():SpawnActor(StaticFindObject("/Script/Engine.SkeletalMeshActor"), {X = at.X + f * math.cos(r) - s * math.sin(r), Y = at.Y + f * math.sin(r) + s * math.cos(r), Z = at.Z + (v.up or 0)}, {Pitch = 0, Yaw = (d.yaw or 180) - 90, Roll = 0})
    local like = FindFirstOf("BP_PerkVendor_C").Hick
    e.SkeletalMeshComponent:SetMobility(2)
    e.SkeletalMeshComponent:SetSkeletalMeshAsset(v.mesh or like.SkeletalMesh)
    e.SkeletalMeshComponent:SetAnimClass(like.AnimClass)
    d.person = e
  end
  local sys = StaticFindObject("/Game/Vendors/VendorActors/NS_InteractPrompt.NS_InteractPrompt")
  d.prompt = StaticFindObject("/Script/Niagara.Default__NiagaraFunctionLibrary"):SpawnSystemAtLocation(a, sys, {X = at.X, Y = at.Y, Z = at.Z + (d.prompt_up or 215)}, {Pitch = 0, Yaw = 0, Roll = 0}, {X = 1, Y = 1, Z = 1}, false, true, 0, false)
  if not (d.prompt and d.prompt:IsValid()) then d.prompt = nil return end -- no effects without graphics (null test mode)
  d.prompt:SetVisibility(false, true)
end
-- E also fires the gun in this game, so the trigger is locked while standing at a stand.
local held = false
local function hold(on)
  local p = UEHelpers.GetPlayer()
  if not p:IsValid() or p:GetClass():GetFName():ToString() ~= "BP_PlayerCharacter_C" then return end
  if on and not p.firingLocked then p.firingLocked = true elseif held and not on then p.firingLocked = false end
  held = on
end
-- The right picture on the sign (E, or the button of the gamepad in use) is chosen by the game: a shop picks it for the sign it
-- points at, so it gets ours for a moment.
local function glyph(d)
  local v = FindFirstOf("BP_PerkVendor_C")
  if not (v and v:IsValid()) then return end
  local own = v.NS_InteractPrompt
  v.NS_InteractPrompt = d.prompt
  local ok, err = pcall(function() v:ChooseGlyph() end)
  v.NS_InteractPrompt = own
  if not ok then B.log("stand sign: " .. tostring(err)) end
end
function S.remove(id)
  local d = S.defs[id]
  if not d then return end
  if S.near == d then hold(false) S.near = nil end
  for _, a in ipairs({d.actor or false, d.person or false, d.prompt or false}) do if a and a:IsValid() then if a == d.prompt then a:K2_DestroyComponent(a) else a:K2_DestroyActor() end end end
  for _, a in ipairs(d.hidden or {}) do if a:IsValid() then a:SetActorHiddenInGame(false) a:SetActorEnableCollision(true) end end
  d.actor, d.person, d.prompt, S.defs[id] = nil, nil, nil, nil
end
function S.clear() for id in pairs(S.defs) do S.remove(id) end S.near = nil end

local function step()
  local best, busy = nil, require("zcore.ui").open_menu
  if B.in_town or B.in_mission then
    local p = UEHelpers.GetPlayer():K2_GetActorLocation()
    local r = 1e9
    for _, d in pairs(S.defs) do
      local q = math.sqrt((p.X - d.at[1]) ^ 2 + (p.Y - d.at[2]) ^ 2)
      if (d.mission or false) == B.in_mission and q < (d.radius or 230) and q < r then best, r = d, q end
    end
  end
  if best or not busy then hold(best ~= nil and (not best.lock or best.lock() ~= false)) end -- an open menu has its own lock
  if busy then best = nil end
  if best ~= S.near then
    for _, d in ipairs({S.near or false, best or false}) do if d and d.prompt and d.prompt:IsValid() then d.prompt:SetVisibility(d == best, true) if d == best then glyph(d) d.prompt:Activate(true) end end end
    S.near = best
  end
end
function S.install()
  B.on("town", function() for _, d in pairs(S.defs) do if not d.mission then B.guard(d, "stand " .. d.id, S.build, d) end end end, "stands")
  B.on("tick", step, "stands")
  require("zcore.input").action("use_stand", {"E", "Gamepad_FaceButton_Left"}, "Use a stand", function()
    local d = S.near
    if d and (B.in_town or d.mission) and not require("zcore.ui").open_menu then if d.prompt then d.prompt:SetVisibility(false, true) end S.near = nil B.guard(d, "stand " .. d.id, d.open, d) end
  end, true)
end
return S
