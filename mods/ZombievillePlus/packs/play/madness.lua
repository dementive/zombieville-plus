-- One-type madness: a whole night of one creature. The creatures come from the other packs; the board offers those that are loaded.
-- Two levers: the game's spawn table is turned so that only the creature's own kind of zombie comes out of the ground (so it
-- moves and bites as it should), and whatever does come out is dressed as that creature. Bosses stay bosses.
local P = ...
local zcore = P.zcore
local zombies, bus, ui, missions = zcore.zombies, zcore.bus, zcore.ui, zcore.missions
local UEHelpers = require("UEHelpers")

local M = {}
P.madness = M
local KIND = {[0] = "Basic", "Fast", "Slow", "Boomer", "Spitter"}
M.all = {
  {id = "gnome", type = "freaks_gnome", name = "Gnomes", say = "So many tiny hats."},
  {id = "penguin", type = "frost_penguin", name = "Penguins", say = "Formal dress. Bad manners."},
  {id = "baby", type = "freaks_baby", name = "Babies", say = "Nobody is changing them."},
  {id = "cow", type = "area52_cow", name = "Cows", say = "Moo means run."},
  {id = "hand", type = "graves_hand", name = "Hands", say = "All thumbs."},
  {id = "bones", type = "graves_bones", name = "Skeletons", say = "A lot of backbone."},
  {id = "ginger", type = "frost_ginger", name = "Gingerbread", say = "Run, run, as fast as you can."},
  {id = "mime", type = "carnival_mime", name = "Mimes", say = "..."},
  {id = "dog", type = "carnival_dog", name = "Balloon dogs", say = "Who keeps making these?"},
}

function M.list()                               -- the ones whose pack is loaded
  local out = {}
  for _, c in ipairs(M.all) do if zombies.types[c.type] then out[#out+1] = c end end
  return out
end
function M.chosen()
  local l = M.list()
  for _, c in ipairs(l) do if c.id == P.save.creature then return c end end
  return l[1]
end
function M.turn(dir)                            -- the next one on the board
  local l, now = M.list(), M.chosen()
  for i, c in ipairs(l) do if c == now then P.save.creature = l[(i - 1 + (dir or 1)) % #l + 1].id return end end
end

---------------------------------------------------------------- the night
local def, table_was, flat                      -- the creature of this night; the game's own curves while ours are in
M.tonight = function() return def end

local made = 0
local function curve(owner, v)
  made = made + 1
  local c = StaticConstructObject(StaticFindObject("/Script/Engine.CurveFloat"), owner, FName("play_spawns_" .. made))
  c.FloatCurve.DefaultValue = v
  return c
end
local function only(kind)
  local g = UEHelpers.GetGameModeBase()
  if not (g and g:IsValid()) or table_was then return end
  table_was = {}
  flat = flat or {yes = curve(g, 100), no = curve(g, 0)}
  g.SpawningTable:ForEach(function(key, value)
    local k = key:get()
    table_was[k] = value:get()
    value:set(KIND[k] == kind and flat.yes or flat.no)
  end)
end
local function give_back()
  def = nil
  if not table_was then return end
  local g, was = UEHelpers.GetGameModeBase(), table_was
  table_was = nil
  if not (g and g:IsValid()) then return end
  g.SpawningTable:ForEach(function(key, value) local c = was[key:get()] if c and c:IsValid() then value:set(c) end end)
end

-- zombies.lua asks choose() what each zombie that the game brings up should be
local choose = zombies.choose
zombies.choose = function(base, level)
  if def and zombies.natural then return def end
  return choose(base, level)
end

bus.on("mission", function()
  give_back()
  if P.rules.mode ~= "madness" or not bus.host() then return end
  local c = M.chosen()
  if not c then return end
  def = zombies.types[c.type]
  only(def.base)
  if def.creature then zcore.creatures.stock(def.creature, 4) end
  bus.after(3, function() if def then ui.banner(c.name:upper() .. " NIGHT", c.say, {seconds = 3, size = 70, color = ui.ORANGE}) end end)
end)
bus.on("mission_end", give_back)
bus.on("stop", function() give_back() zombies.choose = choose end)
bus.on("level", function() def, table_was, flat = nil, nil, nil end)
