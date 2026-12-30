-- The stand in town: half a van, a zombie who went straight, and the menu.
local zcore, pack, M = ...
local gear, bus, fx, ui, money, input, save = zcore.gear, zcore.bus, zcore.fx, zcore.ui, zcore.money, zcore.input, zcore.save
local floor, min, max, rnd = math.floor, math.min, math.max, math.random
local S = M.S
local AT, YAW = {6560, -8820}, 150                          -- turned a little towards the middle of town, away from the fence
local DX, DY = AT[1] + 56 * math.cos(math.rad(YAW)), AT[2] + 56 * math.sin(math.rad(YAW))   -- where Rigor Morty stands

---------------------------------------------------------------- Rigor Morty
local dealer, greeted
local function deal(anim) if dealer and dealer.ok() then dealer.play(anim) end end
local HELLO = {"Psst.", "You a cop?", "Fell off a truck.", "Nice brain.", "No refunds.", "I quit biting. Mostly.", "Everything must go. Fast.", "Hey. Hey you. Alive guy.", "It is not stolen. It is pre-owned."}
bus.on("town", function()
  if not dealer or not dealer.ok() then dealer = gear.puppet(pack.art("creatures/market_dealer"), {at = {X = DX, Y = DY, Z = zcore.stands.FLOOR}, yaw = YAW}) end
end)
bus.on("level", function() dealer = nil end)
bus.on("stop", function() if dealer then dealer.remove() dealer = nil end end)
function M.dealer_now() return dealer end
bus.every(.3, function()
  if not bus.in_town or not dealer then return end
  local at = gear.me()
  if not at then return end
  local d = math.sqrt((at.X - AT[1]) ^ 2 + (at.Y - AT[2]) ^ 2)
  if d < 420 and not greeted and not ui.open_menu then
    greeted = true
    deal("show")
    ui.pop({X = DX, Y = DY, Z = 150}, HELLO[rnd(#HELLO)], {color = ui.WHITE, size = 30, seconds = 2.6})
  elseif d > 750 then greeted = nil end
end)

---------------------------------------------------------------- keys
local KEYS = {"G", "C", "H", "B", "N", "J", "K", "V", "LeftAlt", "CapsLock", "Five", "Six", "Seven", "ThumbMouseButton", "ThumbMouseButton2"}
local NAMES = {ThumbMouseButton = "Mouse side button", ThumbMouseButton2 = "Mouse side button 2", Five = "5", Six = "6", Seven = "7"}
local function key_name(k) return NAMES[k] or input.name(k) end
function M.slot_key(n) return key_name(input.keys("gadget" .. n)[1]) end
local function change_key(n)
  local first = 1
  for i, k in ipairs(KEYS) do if input.keys("gadget" .. n)[1] == k then first = i end end
  ui.menu{title = "GADGET " .. n, at = first, text = "Which key sets it off?   (Gamepad: " .. (n == 1 and "left" or "right") .. " on the D-pad)", w = 760, items = function()
    local l = {}
    for _, k in ipairs(KEYS) do
      local used
      for id, a in pairs(input.actions) do if id ~= "gadget" .. n then for _, q in ipairs(input.keys(id)) do if q == k then used = a.label end end end end
      local now = input.keys("gadget" .. n)[1] == k
      l[#l+1] = {label = key_name(k), worn = now, note = used and "Taken" or nil, off = used and not now or nil, why = used and "Used for: " .. used, pick = function(_, m) input.rebind("gadget" .. n, k) m.close() end}
    end
    return l
  end}
end

---------------------------------------------------------------- carrying things
function M.carry(id, slot)                                 -- slot 1, 2 or 0 = leave it at home
  local other = slot == 1 and "slot2" or "slot1"
  if slot == 0 then if S.slot1 == id then S.slot1 = "" end if S.slot2 == id then S.slot2 = "" end
  else
    if S[other] == id then S[other] = S["slot" .. slot] end
    S["slot" .. slot] = id
  end
  save.soon()
end
local function carried(id) return S.slot1 == id and 1 or S.slot2 == id and 2 or nil end
local function carry_menu(id)
  local d = M.gadgets[id]
  ui.menu{title = d.name, text = "Two gadgets fit in your pockets", w = 860, rows = 5, items = function()
    local l = {}
    for n = 1, 2 do
      local now = S["slot" .. n]
      l[n] = {label = "Pocket " .. n .. "  (" .. M.slot_key(n) .. ")", detail = now == id and "It is in here" or now ~= "" and "Now: " .. M.gadgets[now].name or "Empty", icon = now ~= "" and M.icon(M.gadgets[now].icon) or nil, worn = now == id and "In here" or nil,
        pick = function(_, m) M.carry(id, n) m.close() end}
    end
    if carried(id) then l[#l+1] = {label = "Leave it at home", detail = "It will not mind. It is an object.", pick = function(_, m) M.carry(id, 0) m.close() end} end
    for n = 1, 2 do l[#l+1] = {label = "Change the key of pocket " .. n, detail = "Now: " .. M.slot_key(n), pick = function() change_key(n) end} end
    return l
  end}
end
local function paid(price) S.spent = S.spent + price save.soon() deal("nod") end
-- in somebody else's game these do nothing: better not to take the money
local function host_only(l) if not gear.host() then for _, e in ipairs(l) do e.locked = "Only the host can use this" end end return l end
function M.buy_gadget(id)                                  -- also upgrades; the money is already paid
  local d, l = M.gadgets[id], M.level(id)
  paid(l == 0 and d.price or d.up[l] or 0)
  S.gadget[id] = l + 1
  if l == 0 then if S.slot1 == "" then M.carry(id, 1) elseif S.slot2 == "" then M.carry(id, 2) end end
  if d.final and l == 0 then
    M.build_trophies()
    ui.banner("YOU BOUGHT THE MOON", "The tides are your problem now", {seconds = 4, color = {.85, .88, .95}})
    ui.sound("applause")
    zcore.camera.look_at({X = 7350, Y = -7935, Z = 12}, 3)
  end
end
local function gadget_items()
  local l = {}
  for _, id in ipairs(M.order) do
    local d, lv = M.gadgets[id], M.level(id)
    local next_price = lv == 0 and d.price or d.up[lv]
    local show = min(lv + 1, #d.cool)
    local f = {}
    for _, x in ipairs(d.facts(show)) do f[#f+1] = x end
    if not d.final then f[#f+1] = {"Ready again after", floor(d.cool[show] * M.factor("cool") + .5) .. " s"} end
    local pocket = carried(id)
    f[#f+1] = {lv == 0 and "Level 1 of " .. #d.cool or next_price and "Shown: level " .. show or "Fully upgraded", pocket and "in pocket " .. pocket or lv > 0 and next_price and "you have " .. lv or "", pocket and ui.GREEN or ui.GREY}
    l[#l+1] = {label = d.name, icon = M.icon(d.icon), detail = d.detail .. "\n" .. d.joke, facts = f, level = lv, levels = #d.cool, price = next_price, worn = pocket and "" or nil, action = lv == 0 and "Buy" or next_price and "Upgrade" or "Carry", buy = function() M.buy_gadget(id) end,
      pick = lv > 0 and not next_price and function() carry_menu(id) end or nil, note = nil,
      alt = lv > 0 and next_price and function() carry_menu(id) end or nil, alt_action = "Carry"}
  end
  return host_only(l)
end
local function trinket_items()
  local l = {}
  for _, id in ipairs(M.charms) do
    local d = M.trinkets[id]
    local own, worn = S.trinket[id], M.worn(id)
    l[#l+1] = {label = d.name, icon = M.icon(d.icon), detail = "Good:  " .. d.good .. "\nBad:  " .. d.bad .. "\n\n" .. d.joke, price = not own and d.price or nil, owned = own or nil, worn = worn or nil, action = worn and "Take off" or own and "Put on" or "Buy",
      buy = function() paid(d.price) S.trinket[id] = true if S.worn1 == "" then M.wear(id, 1) elseif S.worn2 == "" then M.wear(id, 2) end end,
      pick = own and function()
        if worn then M.wear("", S.worn1 == id and 1 or 2)
        elseif S.worn1 == "" then M.wear(id, 1) elseif S.worn2 == "" then M.wear(id, 2)
        else ui.menu{title = "TWO AT A TIME", text = "Which one stays at home?", w = 860, rows = 2, items = {
          {label = M.trinkets[S.worn1].name, detail = M.trinkets[S.worn1].good .. ". " .. M.trinkets[S.worn1].bad .. ".", icon = M.icon("t_" .. S.worn1), pick = function(_, m) M.wear(id, 1) m.close() end},
          {label = M.trinkets[S.worn2].name, detail = M.trinkets[S.worn2].good .. ". " .. M.trinkets[S.worn2].bad .. ".", icon = M.icon("t_" .. S.worn2), pick = function(_, m) M.wear(id, 2) m.close() end}}}
        end
      end or nil}
  end
  return l
end
local function pet_items()
  local l = {}
  for _, id in ipairs(M.zoo_order) do
    local d, lv = M.pets[id], S.pet[id] or 0
    local price = lv == 0 and d.price or d.up[lv]
    local out = S.walk == id
    local function walk() S.walk = out and "" or id save.soon() M.pet_arrive() end
    local f = d.facts(min(lv + 1, 3))
    f[#f+1] = {lv == 0 and "Level 1 of 3" or price and "Shown: level " .. lv + 1 or "Fully trained", out and "comes along" or lv > 0 and "stays home" or "", out and ui.GREEN or ui.GREY}
    l[#l+1] = {label = d.name, icon = M.icon(d.icon), detail = d.detail .. "\n" .. d.joke, facts = f, level = lv, levels = 3, price = price, worn = out and "" or nil, action = lv == 0 and "Adopt" or price and "Train" or out and "Leave home" or "Take along",
      buy = function() paid(price) S.pet[id] = lv + 1 if lv == 0 then S.walk = id end M.pet_arrive() end, pick = not price and walk or nil, alt = lv > 0 and price and walk or nil, alt_action = out and "Leave home" or "Take along"}
  end
  return l
end
local function glory_items()
  local l = {}
  l[1] = {label = "Golden Ticket", icon = M.icon("ticket"), detail = "One minute is one night. Every night is meaner and pays more. After each one you choose: take the pot, or one more. Die, and three quarters of it are gone.\n\nThe helicopter leaves right away.",
    facts = {{"Night 1, 2, 3", "$2.5k, $5k, $7.5k"}, {"Your best", S.nights == 1 and "1 night" or S.nights .. " nights"}}, price = S.ticket ~= 1 and M.TICKET or nil, owned = S.ticket == 1 and "READY" or nil, action = S.ticket == 1 and "Go" or "Go now",
    buy = function(_, m) paid(M.TICKET) m.close() M.go() end, pick = S.ticket == 1 and function(_, m) m.close() M.go() end or nil}
  local need, have = M.retire_need(), S.since
  l[2] = {label = "Retire" .. (S.rank > 0 and " again" or ""), icon = M.icon("medal"), detail = "A party, a gold watch, a star in the pavement. Then you come straight back, because what else would you do? You keep everything you own.",
    facts = {{"For good", "+3% cash and gadget power"}, {"Retired so far", S.rank .. " of " .. M.RANKS}, {"Gadget kills since then", min(have, need) .. " / " .. need, have >= need and ui.GREEN or ui.WHITE}},
    price = S.rank < M.RANKS and have >= need and M.retire_price() or nil, owned = S.rank >= M.RANKS and "LEGEND" or nil, locked = S.rank < M.RANKS and have < need and (need - have) .. " more gadget kills, then the party costs " .. money.text(M.retire_price()) or nil, action = "Retire",
    buy = function(_, m) paid(M.retire_price()) m.close() M.retire() end}
  for _, t in ipairs(M.trophies) do
    local own, n = S.trophy[t.id], M.trophy_have(t)
    l[#l+1] = {label = t.name, icon = M.icon(t.icon), detail = t.text, facts = {{"Trophy", "Stands in town"}, {"Progress", n .. " / " .. t.need[2], n >= t.need[2] and ui.GREEN or ui.WHITE}}, price = not own and n >= t.need[2] and t.price or nil, owned = own and "IN TOWN" or nil,
      locked = not own and n < t.need[2] and t.need[3] .. ". Then it costs " .. money.text(t.price) or nil, action = "Put it up", buy = function(_, m) paid(t.price) m.close() M.buy_trophy(t.id) end}
  end
  return host_only(l)
end
M.items = {gadgets = gadget_items, trinkets = trinket_items, pets = pet_items, glory = glory_items}
local WORDS = {"No refunds. No questions. No receipts.", "If anybody asks, you were never here.", "Everything works. Do not ask how.", "Cash only. Brains also accepted."}
function M.open(tab)
  deal("show")
  return ui.shop{title = "BLACK MARKET", text = WORDS[rnd(#WORDS)], money = true, tab = tab, tabs = {{label = "Gadgets", items = gadget_items}, {label = "Trinkets", items = trinket_items}, {label = "Pets", items = pet_items}, {label = "Glory", items = glory_items}}}
end
zcore.stands.define("market", {at = AT, yaw = YAW, model = pack.art("map/market_van"), clear = {{6480, -8850, 220}}, radius = 235, prompt_up = 335, open = function() M.open() end})
