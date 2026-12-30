-- The town's shops for players 2 and on. The game builds a shop for player 1: their gamepad, their purchases, their money.
-- So when another player opens one, they get a save of their own for as long as it is open (the game's own kind of save, in a second
-- file beside player 1's: <save>_couch2, _couch3, _couch4), the shop is built again from it, and their gamepad is lent to the shop.
-- Closing it puts everything back. Player 1's save is written first and nothing is saved over it until it is loaded again.
local K = ...
local zcore = K.zcore
local GS = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local VENDORS = {{"BP_WeaponVendor_C", "WeaponStoreWidget"}, {"BP_PerkVendor_C", "PerkStoreWidget"}, {"BP_CharacterVendor_C", "CharacterSelect"}}

local open                                      -- the visit while it lasts
local was_in = false

local function visit(ps)                        -- the shop screen that is up, if one of the others opened it
  for _, d in ipairs(VENDORS) do
    local v = FindFirstOf(d[1])
    if v and v:IsValid() then
      local w, talker = v[d[2]], v.PlayerWhoTalkedToMe
      if w:IsValid() and w:IsInViewport() and talker:IsValid() then
        for i = 2, K.count do if talker:GetAddress() == ps[i]:GetAddress() then return i, v, d[2] end end
      end
    end
  end
end

local function lock(ps, on) for _, p in pairs(ps) do if p:IsValid() then p.allInputLocked = on end end end
local function file_of(slot, mine, i) return mine .. "_couch" .. i, slot .. "/" .. mine .. "_couch" .. i end

local function begin(i, ps, vendor, field)
  local g = K.instance()
  local pcs = K.all()
  local slot, mine = g.ActiveSaveSlot, g.ActiveSaveFile:ToString()
  local theirs, key = file_of(slot, mine, i)
  g:SaveProgress(slot, mine)
  K.save.files = K.save.files or {}
  if not K.save.files[key] then g:SaveProgress(slot, theirs) K.save.files[key] = true end   -- the first time: a copy of player 1's
  K.save.shopping = {slot = slot, mine = mine}
  zcore.save.soon()
  g:LoadProgress(slot, theirs)
  g.ActiveSaveFile = theirs                     -- what the shop buys is saved here
  g.Money = K.wallet(i)
  open = {i = i, slot = slot, mine = mine, theirs = theirs, ps = ps, pad1 = GS:GetPlayerControllerID(pcs[1])}
  K.shopping = true
  vendor[field]:RemoveFromParent()
  vendor:SpawnVendorUI()                        -- built again, now from their save
  GS:SetPlayerControllerID(pcs[1], GS:GetPlayerControllerID(pcs[i]))        -- swaps the two gamepads
  lock(ps, true)                                -- or the stick that moves through the shop also walks
  zcore.bus.log("couch: player " .. i .. " shops")
end

local function finish()
  local g = K.instance()
  local pcs = K.all()
  local o = open
  open, K.shopping = nil, false
  if not g then return end
  K.set_wallet(o.i, g.Money)
  g:SaveProgress(o.slot, o.theirs)
  g:LoadProgress(o.slot, o.mine)
  g.ActiveSaveFile = o.mine
  K.save.shopping = nil
  local who = o.ps[o.i]
  if who:IsValid() then K.save.skins = K.save.skins or {} K.save.skins["p" .. o.i] = who.SkinEnum end
  zcore.save.soon()
  local pc1 = pcs[1]
  if pc1 and pc1:IsValid() then
    GS:SetPlayerControllerID(pc1, o.pad1)
    local screen = pc1.FullScreenCanvas
    if screen:IsValid() then screen.TargetMoneyDisplay = g.Money end       -- the shop showed the other's money there
  end
  lock(o.ps, false)
  K.money_reset()
  zcore.bus.log("couch: player " .. o.i .. " is done shopping")
end

function K.shop_frame(ps)
  local g = K.instance()
  if not g then return end
  local here = g.InAShop
  if open then
    if not here then finish() end
  elseif here and not was_in then
    local i, v, field = visit(ps)
    if i then begin(i, ps, v, field) end
  end
  was_in = g.InAShop
end

-- A character takes its guns and perks from the loaded save. A new level gives everyone player 1's, so hand theirs over once.
function K.shop_outfit(i, p)
  local g = K.instance()
  if open or not g then return end
  local slot, mine = g.ActiveSaveSlot, g.ActiveSaveFile:ToString()
  local theirs, key = file_of(slot, mine, i)
  if not (K.save.files and K.save.files[key]) then return end   -- never shopped: the same as player 1's
  g:SaveProgress(slot, mine)
  g:LoadProgress(slot, theirs)
  p:Client_PullInitialGameInstanceData()
  g:LoadProgress(slot, mine)
  g.ActiveSaveFile = mine
  K.money_reset()
end

-- left open when the game stopped: player 1's save was written just before, so loading it puts everything right
function K.shop_recover()
  local left, g = K.save.shopping, K.instance()
  if open or not left or not g then return end
  local now = g.ActiveSaveFile:ToString()
  if now:sub(1, #left.mine) == left.mine and now:sub(#left.mine + 1):match("^_couch%d$") then
    g:LoadProgress(left.slot, left.mine)
    g.ActiveSaveFile = left.mine
  end
  K.save.shopping = nil
  zcore.save.soon()
end
zcore.bus.on("level", function()
  if open then finish() end
  was_in = false
end)
