-- zcore.money: the player's cash, the same cash the game's own shops use. Always spend and earn through here.
--   money.get()                    how much the player has
--   money.add(250 [, "why"])       pay out: counts up on the screen like picked-up cash, kept in the game's save
--   if money.spend(5000) then ...  takes it and returns true, or returns false when there is not enough
-- Prices in the base game run from about $500 (first perk rank) to over $100,000 (late weapons); a good mission earns $5,000-20,000.
local M = {}
local UEHelpers = require("UEHelpers")
local B = require("zcore.bus")
local inst                                     -- lives as long as the game runs; a menu asks for the money many times while it draws
local function gi()
  if not (inst and inst:IsValid()) then inst = FindFirstOf("BP_MyGameInstance_Steam_C") end
  return inst and inst:IsValid() and inst or nil
end
-- The game only knows earning and writes "+ $-28" when money goes: turn that into "- $28". (It adds up what comes within a few seconds.)
local function minus()
  local pc = UEHelpers.GetPlayerController()                  -- asked fresh every time: a kept screen may be gone by now
  if not (pc:IsValid() and pc:GetClass():GetFName():ToString() == "BP_NewPlayerController_C") then return end
  local screen = pc.FullScreenCanvas
  local t = screen and screen:IsValid() and screen.MoneyTalley
  if not (t and t:IsValid()) then return end
  local n = t:GetText():ToString():match("%$%-(%d+)")
  if n then t:SetText(FText("- $" .. n)) end
end
local function show(n, change)
  local pc = UEHelpers.GetPlayerController()
  if pc:IsValid() and pc:GetClass():GetFName():ToString() == "BP_NewPlayerController_C" then pcall(function() pc:UpdateMoneyDisplay(n, false, change) end) end
  if change < 0 then pcall(minus) end
end
local dirty = false
local function change(n)
  local g = gi()
  if not g then return false end
  g.Money = math.max(0, g.Money + math.floor(n))
  show(g.Money, math.floor(n))
  if not dirty then
    dirty = true
    B.after(1, function() dirty = false local h = gi() if h then h:SaveProgress(h.ActiveSaveSlot, h.ActiveSaveFile) end end) -- what the shops do after a purchase
  end
  return true
end
B.on("level", function() dirty = false end, "money")
function M.get() local g = gi() return g and g.Money or 0 end
function M.add(n) assert(type(n) == "number" and n >= 0, "money.add(amount)") return change(n) end
function M.spend(n) assert(type(n) == "number" and n >= 0, "money.spend(amount)") if M.get() < n then return false end return change(-n) end
function M.text(n) local s = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "") return "$" .. s end
return M
