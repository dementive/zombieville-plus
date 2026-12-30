-- Uncle Dex's table in town: the stall, what he says, and the menu.
local zcore, pack, D = ...
local bus, ui, money, save = zcore.bus, zcore.ui, zcore.money, zcore.save
local UEHelpers = require("UEHelpers")
local rnd = math.random
local S = D.S
local AT, YAW = {7230, -7980}, 195
local HELLO = {"Anything you need. Some things you don't.", "You need it? I probably made it.", "Don't touch that one. It remembers.", "No receipts. Receipts attract the moon.",
  "Come in, come in. Mind the singularity.", "I got guns that ain't been invented yet.", "Cash only. My bank is a different timeline.", "Every one tested. On what? Next question."}

local greeted
local greeting = bus.every(.3, function()
  if not bus.in_town then return end
  local p = UEHelpers.GetPlayer()
  if not p:IsValid() then return end
  local at = p:K2_GetActorLocation()
  local d = math.sqrt((at.X - AT[1]) ^ 2 + (at.Y - AT[2]) ^ 2)
  if d < 420 and not greeted and not ui.open_menu then
    greeted = true
    ui.pop({X = AT[1], Y = AT[2], Z = 210}, HELLO[rnd(#HELLO)], {color = ui.WHITE, size = 30, seconds = 2.8})
  elseif d > 750 then greeted = nil end
end)
greeting.stays = true

local function carried(id) for slot = 1, 4 do if S.carry[slot] == id then return slot end end end
-- carry(id, slot 1-4, or 0 = leave it at home)
function D.carry(id, slot)
  local p = UEHelpers.GetPlayer()
  for i = 1, 4 do
    if S.carry[i] == id and i ~= slot then
      S.carry[i] = ""
      if p:IsValid() and D.holding(p, i - 1) == id then D.restore(p, i - 1) end       -- the pocket it leaves gets your own gun back
    end
  end
  if slot > 0 then S.carry[slot] = id end
  save.soon()
  if slot > 0 and p:IsValid() then D.give(p, slot - 1, id) end            -- in hand right away, so it can be admired
end
local function carry_menu(id)
  local d = D.guns[id]
  ui.menu{title = d.name, text = "Which pocket does it ride in?", w = 860, rows = 5, items = function()
    local l = {}
    for slot = 1, 4 do
      local now = S.carry[slot]
      local other = now ~= "" and D.guns[now]
      l[slot] = {label = "Slot " .. slot, detail = now == id and "It is in here" or other and "Now: " .. other.name or "Your own gun stays there for now", icon = other and D.icon(other.icon) or nil,
        worn = now == id and "In here" or nil, pick = function(_, m) D.carry(id, slot) m.close() end}
    end
    if carried(id) then l[#l+1] = {label = "Leave it at home", detail = "Your own gun comes back.", pick = function(_, m) D.carry(id, 0) m.close() end} end
    return l
  end}
end
function D.buy(id)                                            -- the money is already paid
  local d = D.guns[id]
  S.own[id] = true
  for _, slot in ipairs({2, 1, 4}) do if S.carry[slot] == "" then D.carry(id, slot) break end end
  save.soon()
  ui.banner(d.name, d.pitch, {seconds = 5, color = d.color or {.55, .95, .85}})
  ui.sound("applause")
end
function D.items()
  local l = {}
  for _, id in ipairs(D.order) do
    local d, own = D.guns[id], S.own[id]
    local slot = carried(id)
    local facts = {}
    if d.facts then facts[1] = d.facts[1] end                        -- one of its own: the panel has no room for more
    facts[#facts+1] = {"Shots", tostring(d.ammo)}
    local full = d.title or d.name
    local long = #full > 32                                         -- cut off in the panel's heading: it goes above the pitch instead
    l[#l+1] = {label = long and d.name or full, icon = D.icon(d.icon), detail = (long and full .. "\n" or "") .. "\"" .. d.pitch .. "\"\n" .. d.does, facts = facts, price = not own and d.price or nil, owned = own or nil,
      worn = slot and ("Slot " .. slot) or nil, action = own and "Carry" or "Buy", buy = function() D.buy(id) end, pick = own and function() carry_menu(id) end or nil}
  end
  return l
end
function D.open()
  return ui.shop{title = "UNCLE DEX", text = HELLO[rnd(#HELLO)], money = true, items = D.items}
end
zcore.stands.define("dex", {at = AT, yaw = YAW, model = pack.art("map/dex_stall"), radius = 230, prompt_up = 260, vendor = {forward = -80},
  clear = {{AT[1], AT[2], 230}}, open = function() D.open() end})
