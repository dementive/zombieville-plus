-- What you can buy out in a mission: the gun truck (Just a bat) and the soda machines. They stand near where the mission starts.
-- In split screen player 1 shops, and whatever they buy, everybody gets.
local P = ...
local zcore, pack, G, S = P.zcore, P.pack, P.guns, P.sodas
local UEHelpers = require("UEHelpers")
local bus, ui, maps, missions, money, stands = zcore.bus, zcore.ui, zcore.maps, zcore.missions, zcore.money, zcore.stands

local K = {}
P.shops = K
K.guns = {
  {enum = 1, name = "Pistol", price = 100, ammo = 120, text = "Better than the bat. Barely."},
  {enum = 5, name = "Katana", price = 200, ammo = 1, text = "Like the bat, but it means it."},
  {enum = 2, name = "Uzi", price = 300, ammo = 240, text = "Fast and hungry."},
  {enum = 3, name = "Shotgun", price = 400, ammo = 60, text = "For when they get close."},
  {enum = 14, name = "Assault Rifle", price = 900, ammo = 300, text = "The sensible choice."},
  {enum = 23, name = "Flamethrower", price = 1500, ammo = 200, text = "Warm welcome."},
  {enum = 18, name = "Rocket Launcher", price = 2000, ammo = 8, text = "Point away from face."},
  {enum = 15, name = "Minigun", price = 2500, ammo = 400, text = "Too much. Just right."},
}
local MEDKIT, REFILL = {price = 250, ammo = 5}, {price = 150}

local function cash() return math.max(0, P.earned()) end       -- in a Just a bat night only tonight's money counts
local function limited() return P.rules.start == "bat" end
local function spend(price) P.run.spent = P.run.spent + price end
local function priced(item, price)
  item.price = price
  if limited() and price > cash() then item.locked = "Make " .. money.text(price - cash()) .. " more tonight" end
  return item
end
local function picture(enum)
  local gi = FindFirstOf("BP_MyGameInstance_Steam_C")
  local ok, path = pcall(function() return gi.WeaponIcons:Find(enum):get():GetFullName():match(" (.+)$") end)
  return ok and path or nil
end

-- a new gun goes into an empty gun slot, else takes the place of the one in hand; the bat and the medkit slot stay
function K.hand_over(p, enum, ammo)
  if enum == G.MEDKIT then G.set(p, 2, enum, ammo, ammo) return end
  for i = 0, 3 do
    local w = G.at(p, i)
    if w and w.MyEnum == enum then G.set(p, i, enum, ammo, ammo, w.ActiveTrait, w.RarityLevel) return end        -- had one: full again
  end
  local slot
  for _, i in ipairs({1, 3}) do if G.enum(p, i) == G.EMPTY then slot = i break end end
  if not slot then local held = G.held(p) slot = (held == 1 or held == 3) and held or 1 end
  G.set(p, slot, enum, ammo, ammo)
end
local function refill(p)
  for i = 0, 3 do
    local w = G.at(p, i)
    if w and G.gun(w.MyEnum) then w.CurrentAmmo = w.MaxAmmo end
  end
end

function K.medkit_item()
  return priced({label = "Medkit", detail = "Patch yourself up. Five goes.", icon = picture(G.MEDKIT),
    buy = function() spend(MEDKIT.price) for _, p in ipairs(G.players()) do K.hand_over(p, G.MEDKIT, MEDKIT.ammo) end end}, MEDKIT.price)
end
function K.ammo_item()
  return priced({label = "Ammo", detail = "Every gun you carry, full.", icon = pack.art("icon_ammo.png"),
    buy = function() spend(REFILL.price) for _, p in ipairs(G.players()) do refill(p) end end}, REFILL.price)
end
local function gun_items()
  local l = {}
  local me = UEHelpers.GetPlayer()
  local function has(enum) for i = 0, 3 do if G.enum(me, i) == enum then return true end end return false end
  for _, g in ipairs(K.guns) do
    l[#l+1] = priced({label = g.name, detail = g.text .. (has(g.enum) and " Buying it again fills it up." or ""), icon = picture(g.enum), note = has(g.enum) and "Got it" or nil,
      buy = function() spend(g.price) for _, p in ipairs(G.players()) do K.hand_over(p, g.enum, g.ammo) end end}, g.price)
  end
  l[#l+1] = K.medkit_item()
  l[#l+1] = K.ammo_item()
  return l
end
local function soda_items()
  local l = {}
  local me = UEHelpers.GetPlayer()
  for _, id in ipairs(S.order) do
    local d = S.list[id]
    local item = {label = d.name, detail = d.text, icon = pack.art("icon_" .. id .. ".png"), owned = S.has(me, id)}
    if not item.owned then
      priced(item, d.price)
      item.buy = function() spend(d.price) for _, p in ipairs(G.players()) do S.give(p, id) end missions.sound("Medkit/MedKitHeal_Meta") end
    end
    l[#l+1] = item
  end
  return l
end

local function open(title, build)
  local function line() return limited() and "Tonight's cash: " .. money.text(cash()) .. ". Only that counts here." or "Lasts until the mission ends or you go down." end
  local m
  m = ui.shop{title = title, text = line(), pause = true, items = function() local l = build() if m then m.line_is(line()) end return l end}
  K.menu = m
  return m
end
K.priced, K.spend, K.stall = priced, spend, open            -- for sandbag.lua
function K.open_guns() return open("GUN TRUCK", gun_items) end
function K.open_sodas() return open("SODA MACHINE", soda_items) end

---------------------------------------------------------------- putting them out
local up, pointing = {}, 0
local quiet, looked = true, 0
-- A stall locks your gun, so that E does not shoot. Not with a zombie on its way.
local function calm()
  if bus.now - looked > .25 or bus.now < looked then
    looked, quiet = bus.now, true
    local at = UEHelpers.GetPlayer():K2_GetActorLocation()
    for _, z in ipairs(missions.living()) do
      if missions.dist(at, z:K2_GetActorLocation()) < 600 then quiet = false break end
    end
  end
  return quiet
end
local function take_away()
  for _, id in ipairs(up) do stands.remove(id) end
  up = {}
  missions.point("play_shop", nil)
end
local function put(id, model, open_it, from_, to, extra)
  local at = missions.spot{min = from_, max = to, clear = 200, away = K.taken, apart = 500}
  K.taken[#K.taken+1] = at
  local d = {mission = true, at = {at.X, at.Y, at.Z}, yaw = 180, model = pack.art(model), radius = 240, prompt_up = 320, open = open_it, lock = calm}
  for k, v in pairs(extra or {}) do d[k] = v end
  stands.define(id, d)
  up[#up+1] = id
  return at
end
function K.stand(id, d)                          -- a stall whose spot the caller has chosen
  d.mission, d.lock = true, calm
  stands.define(id, d)
  up[#up+1] = id
  K.taken[#K.taken+1] = {X = d.at[1], Y = d.at[2], Z = d.at[3]}
end
function K.place()
  take_away()
  K.taken = {}
  local first
  if P.rules.mode == "sandbag" then first = P.sandbag.build() end
  if limited() then local at = put("play_van", "play_van", K.open_guns, 350, 650, {vendor = {forward = 150, side = -230}}) first = first or at end
  if P.rules.sodas == "machines" then
    local at = put("play_soda1", "play_machine", K.open_sodas, 350, 800)
    put("play_soda2", "play_machine", K.open_sodas, 1100, 2000)
    first = first or at
  end
  if first then missions.point("play_shop", first) pointing = 12 end
end

local waiting
local function settle(tries)                   -- one of the mod's own maps moves everyone a moment after the start: wait for it
  waiting = nil
  if not bus.in_mission then return end
  if maps.chosen and maps.here() ~= maps.chosen and tries < 60 then waiting = bus.after(1, function() settle(tries + 1) end) return end
  K.place()
end
bus.on("mission", function()
  take_away()
  if (limited() or P.rules.sodas == "machines" or P.rules.mode == "sandbag") and bus.host() then waiting = bus.after(2.5, function() settle(0) end) end
end)
bus.on("tick", function(dt)
  if pointing > 0 then pointing = pointing - dt if pointing <= 0 then missions.point("play_shop", nil) end end
end)
local function closed() if waiting then waiting.off() waiting = nil end pointing = 0 take_away() end
bus.on("mission_end", closed)
bus.on("stop", closed)
bus.on("level", function() up, waiting, pointing = {}, nil, 0 end)
