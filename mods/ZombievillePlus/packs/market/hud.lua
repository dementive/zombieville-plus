-- One little picture per gadget, left of your guns and made like them. Only during a mission, only when you carry something.
local zcore, pack, M = ...
local bus, ui, input, gear = zcore.bus, zcore.ui, zcore.input, zcore.gear
local floor, max, min, sin = math.floor, math.max, math.min, math.sin
local S = M.S
local RINGS = {[0] = {.105, .12, .145}, {.42, .20, .07}, {.52, .56, .60}, {.95, .58, .06}, {.55, .16, .90}}   -- retired: bronze, silver, gold, purple
function M.ring_color() return RINGS[S.rank == 0 and 0 or min(4, 1 + floor((S.rank - 1) / 2))] end
local icons = {}
local function clear() for _, i in pairs(icons) do if i.g.ok() then i.g.remove() end end icons = {} end
local function key_name(n)
  if input.device() == "gamepad" then return (input.name(input.keys("gadget" .. n .. "_pad")[1]):gsub("Pad ", ""):gsub("D Pad ", ""):gsub("DPad ", "")) end
  return input.name(input.keys("gadget" .. n)[1])
end
local function make(n, id)
  local d = M.gadgets[id]
  local x = n == 1 and -474 or -372                       -- the guns begin 382 from the right edge, but only half way up
  local g = ui.group({x = x, y = -34, w = 96, h = 118, anchor = "bottomright", z = 12})
  local i = {g = g, id = id, x = x, y = -34, ready = true}
  i.ring = ui.box(g, {x = 2, y = 2, w = 92, h = 92, radius = 46, color = {.012, .014, .018, .82}, edge = M.ring_color(), line = 5})
  i.pic = ui.image(g, M.icon(d.icon), {x = 8, y = 8, w = 80, h = 80})
  i.veil = ui.box(g, {x = 7, y = 7, w = 82, h = 82, radius = 41, color = {.01, .01, .014, .5}, edge = {.01, .01, .014, 0}, line = 0})
  i.num = ui.text(g, "", {x = 48, y = 26, size = 30, align = "center", outline = 4})
  local k = key_name(n)
  local w = max(30, 16 + 13 * #k)
  i.cap = ui.box(g, {x = 48 - w / 2, y = 84, w = w, h = 30, radius = 7, color = {.78, .79, .80}, edge = {.03, .03, .04}, line = 3})
  i.key = ui.text(g, k, {x = 48, y = 85, size = 19, color = {.05, .05, .06}, align = "center", outline = 0})
  i.name = k
  i.veil.show(false)
  return i
end
local t = 0
bus.on("frame", function(dt)
  t = t - dt
  if t > 0 then return end
  t = .1
  if not bus.in_mission or ui.open_menu then if next(icons) then clear() end return end
  local pos = S.slot1 == "" and {nil, 1} or {1, 2}         -- one gadget alone sits closest to the guns
  for n = 1, 2 do
    local id, i = S["slot" .. n], icons[n]
    if i and (i.id ~= id or not i.g.ok() or i.name ~= key_name(n)) then if i.g.ok() then i.g.remove() end icons[n] = nil i = nil end
    if id ~= "" and M.gadgets[id] then
      if not i then i = make(n, id) icons[n] = i end
      local left = M.left(id)
      if left > 0 then
        i.veil.show(true)
        i.num.set(left > 999 and "" or tostring(math.ceil(left)))
        if i.ready then i.pic.color({.5, .5, .52}) i.ready = false end
      elseif not i.ready then
        i.ready = true
        i.veil.show(false) i.num.set("") i.pic.color({1, 1, 1})
        i.g.scale(1.35) ui.tween(i.g, {scale = 1, ease = "back"}, .3)
        ui.sound("hover", .7)
      end
    end
  end
end)
function M.shake_icon(n) local i = icons[n] if i and i.g.ok() then i.g.move(i.x + 9) ui.tween(i.g, {x = i.x, ease = "back"}, .25) end end
function M.pop_icon(n) local i = icons[n] if i and i.g.ok() then i.g.scale(.75) ui.tween(i.g, {scale = 1, ease = "back"}, .3) end end
function M.hud_now() return icons end
bus.on("mission_end", clear)
bus.on("level", function() icons = {} end)
bus.on("stop", clear)
