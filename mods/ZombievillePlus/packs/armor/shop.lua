-- GRANNY SMITHY, spot A in town: armor like Grandma used to weld. Five sets, one after the other, each replaces the one before.
-- While her window is open the camera moves over, and the player's character turns next to it and tries on whatever is selected.
local zcore, pack = ...
local armor, bus, ui, money, stands = require("zcore.armor"), zcore.bus, zcore.ui, zcore.money, zcore.stands
local UEHelpers = require("UEHelpers")
local rnd, max, min, sin, cos, rad, exp = math.random, math.max, math.min, math.sin, math.cos, math.rad, math.exp
local M = {PRICE = {2500, 8000, 20000, 45000, 100000}}
zcore.armor_shop = M
local AT, YAW, GRANNY = {6600, -8470}, 180, 16             -- 16 = the game's own Granny
local TEXT = {
  {"Two oven mitts and her good frying pan, eggs included. Teeth do not go through cast iron.", "Bring the pan back clean."},
  {"Shoulder pads and a foam finger from a team that lost every game.", "They will not get past you. They got past everybody else."},
  {"Police surplus. The shield says it in plain English.", "So far no zombie could read. It works anyway."},
  {"Two steel ducks, and a third one in charge.", "Every knight needs a noble beast. This one floats."},
  {"One reactor for the back, two small ones in case the big one feels lonely.", "Warm in winter. Also warm in summer. Do not ask why."}}
local HELLO = {"You look thin, dear.", "Wear a helmet, sweetie.", "Mind the pie. And the lava.", "I knit chain mail.", "Stand up straight!", "Cold hands, warm forge.", "In my day we bit back.", "Eat something first."}
local THANKS = {"Now you look like somebody.", "Your mother would be proud.", "Tuck it in, dear.", "It fits! Do not breathe in.", "Wipe the blood off after use."}

---------------------------------------------------------------- the stand: Granny in her own armor, and a dress form with the next set
local form, form_rank = {}, nil
local function place(x, y, z) local a = rad(YAW) y = -y return {X = AT[1] + (x * cos(a) - y * sin(a)) * 100, Y = AT[2] + (x * sin(a) + y * cos(a)) * 100, Z = stands.FLOOR + z * 100} end
local GX, GY = place(.62, -.02, 0).X, place(.62, -.02, 0).Y
local function body(skin)                                  -- the body of one of the game's characters
  local g, found = UEHelpers.GetPlayer().GameInstance, nil
  if g and g:IsValid() then g.SkinMeshes:ForEach(function(k, v) if k:get() == skin then found = v:get() end end) end
  return found and found:IsValid() and found or nil
end
local function undress() armor.undress(form) form, form_rank = {}, nil end
local function show_form(on) for _, e in ipairs(form) do if e.c:IsValid() then e.c:SetVisibility(on, false) end end end      -- while somebody tries things on, only one set is to be seen
local function dress_form()
  local d, n = stands.defs.armor, min((armor.rank or 0) + 1, 5)
  if form_rank == n or not (d and d.actor and d.actor:IsValid()) then return end
  undress()
  form, form_rank = armor.dress(d.actor, n, {at = place(.52, 1.12, .95), yaw = YAW + 180}), n
end
bus.on("town", function()
  if not stands.defs.armor then
    stands.define("armor", {at = AT, yaw = YAW, model = pack.art("map/armor_smithy"), clear = {{6400, -8450, 260}}, radius = 230, prompt_up = 300, vendor = {mesh = body(GRANNY), forward = 62, side = -2}, open = function() M.open() end})
  end
  local d = stands.defs.armor
  if not (d.actor and d.actor:IsValid()) then return end
  undress()                                                   -- every time home: off with last time's, or the sets pile up in each other
  dress_form()
  armor.undress(M.granny or {})
  if d.person and d.person:IsValid() then M.granny = armor.dress(d.person, 1, {mesh = d.person.SkeletalMeshComponent, skin = GRANNY}) end
end)
local greeted
local function say(text, secs) ui.pop({X = GX, Y = GY, Z = stands.FLOOR + 165}, text, {color = ui.WHITE, size = 30, seconds = secs or 2.6}) end
bus.every(.3, function()
  if not bus.in_town then return end
  local p = UEHelpers.GetPlayer()
  if not (p and p:IsValid()) then return end
  local l = p:K2_GetActorLocation()
  local d = math.sqrt((l.X - AT[1]) ^ 2 + (l.Y - AT[2]) ^ 2)
  if d < 240 and not greeted and not ui.open_menu then greeted = true say(HELLO[rnd(#HELLO)]) elseif d > 750 then greeted = nil end
end)

---------------------------------------------------------------- the mirror: the camera glides so that the character stands left of the window, turning
local mirror
local NEAR, SIDE, TILT, VIEW = 1180, 292, -20, -86         -- the camera comes from the side, along the fence, so nothing stands in between
local SPOT = {X = 6446, Y = -8325}                         -- where to stand for it
local function look(dt)
  local m = mirror
  if not m then return end
  local p = UEHelpers.GetPlayer()
  local boom = p and p:IsValid() and p.CameraBoom
  if not (boom and boom:IsValid()) then mirror = nil return end
  m.w = m.w + ((m.open and 1 or 0) - m.w) * (1 - exp(-dt * 6))
  if not m.open and m.w < .004 then boom.TargetOffset = {X = 0, Y = 0, Z = 0} mirror = nil return end
  local now = zcore.camera.get()
  local yaw = now.yaw + ((VIEW - now.yaw + 180) % 360 - 180) * m.w
  local a = rad(yaw)
  boom.TargetArmLength = 2000 * now.zoom + (NEAR - 2000 * now.zoom) * m.w
  boom.TargetOffset = {X = -sin(a) * SIDE * m.w, Y = cos(a) * SIDE * m.w, Z = 0}
  boom:K2_SetWorldRotation({Pitch = now.pitch + (TILT - now.pitch) * m.w, Yaw = yaw, Roll = 0}, false, {}, true)
  if m.open then
    m.turn = m.turn + dt * 50
    p:K2_SetActorRotation({Pitch = 0, Yaw = m.turn, Roll = 0}, false)
    local l = p:K2_GetActorLocation()
    local dx, dy, k = SPOT.X - l.X, SPOT.Y - l.Y, 1 - exp(-dt * 8)
    if dx * dx + dy * dy > 4 then p:K2_SetActorLocation({X = l.X + dx * k, Y = l.Y + dy * k, Z = l.Z}, false, {}, true) end
  end
end
bus.on("frame", look)
bus.on("level", function() mirror, form, form_rank, M.granny, greeted = nil, {}, nil, nil, nil end)

---------------------------------------------------------------- the window
local function icon(n) return pack.art("icons/armor_" .. n .. ".png") end
function M.items()
  local l, own = {}, armor.rank or 0
  for n = 1, 5 do
    local t = TEXT[n]
    local f = {{"Stops", math.floor(armor.BLOCK[n] * 100 + .5) .. "% of damage", ui.GREEN}}
    if n > own then f[2] = {"You have now", own == 0 and "a shirt" or math.floor(armor.BLOCK[own] * 100 + .5) .. "%"} end
    if n > own + 1 then f[3] = {"Price", money.text(M.PRICE[n])} end
    l[n] = {label = armor.title(n), icon = icon(n), detail = t[1] .. "\n\n" .. t[2], facts = f, price = n == own + 1 and M.PRICE[n] or nil, owned = n < own and "OUTGROWN" or n == own and "OWNED" or nil, worn = n == own and "YOURS" or nil,
      locked = n > own + 1 and "First: " .. armor.title(n - 1) or nil, rank = n, action = "Buy", buy = function(_, m) M.bought(n, m) end}
  end
  l[6] = {label = armor.hidden and "Hidden" or "On show", icon = icon(armor.hidden and "hidden" or "shown"), detail = armor.hidden and "Your armor is under your clothes. All of it. It protects you just the same." or "Everybody sees what you are wearing.\n\nToo much? Hide it. It protects you just the same.",
    facts = {{"Armor", armor.hidden and "not shown" or "shown"}, {"Protection", own == 0 and "none yet" or "always on"}}, worn = not armor.hidden and own > 0 and "SHOWN" or nil, owned = armor.hidden and own > 0 and "HIDDEN" or nil,
    locked = own == 0 and "There is nothing to hide yet" or nil, action = armor.hidden and "Show it" or "Hide it", pick = function(_, m) armor.hide(not armor.hidden) m.refresh() end}
  return l
end
function M.bought(n, m)
  armor.wear(n)
  dress_form() show_form(not (m and m.open))
  if m and m.say then m.say(THANKS[rnd(#THANKS)], ui.GREEN) end
end
function M.open()
  local p = UEHelpers.GetPlayer()
  mirror = {open = true, w = mirror and mirror.w or 0, turn = 90}
  show_form(false)
  local shown
  local m
  m = ui.shop{title = "GRANNY SMITHY", text = "Armor like Grandma used to weld", money = true, columns = 3, rows = 2, items = M.items, at = min((armor.rank or 0) + 1, 5),
    step = function(w)                                      -- the character wears what is selected
      local e = w.item()
      local n = e and e.rank or false
      if n ~= shown then shown = n armor.try_on(n or nil) end
    end,
    close = function() armor.try_on(nil) show_form(true) if mirror then mirror.open = false end end}
  if m and m.dark then m.dark.show(false) end              -- here the player wants to see something behind the window
  return m
end
bus.on("stop", function() undress() if mirror then local p = UEHelpers.GetPlayer() mirror = nil if p and p:IsValid() and p.CameraBoom:IsValid() then p.CameraBoom.TargetOffset = {X = 0, Y = 0, Z = 0} end end end)
return M
