-- play: the PLAY board in town (mode, map, rules, team, challenges) and everything its rules switch on.
--   board.lua    the menu; it takes over the old MAPS board
--   chopper.lua  the way out of a mission
--   powers.lua   glowing drops: power-ups, soda cans, ammo flavors
--   sodas.lua    what the sodas do          flavors.lua  what the flavors do        ultimate.lua  the big move
--   mutation.lua Mutation run: the pick screen   mutants.lua  what the upgrades do
--   madness.lua  One-type madness: a night of one creature
--   sandbag.lua  Sandbag defense: waves, the camp and what its stand sells
--   wonder.lua   wonder guns out of a golden crate
--   buddy.lua    the dog or the hired help        mastery.lua   gun mastery, map medals, pets that grow
--   bat.lua      start with just a bat      shops.lua    the gun truck and the soda machines        guns.lua  what players hold
-- Has to stand after `couch` in packs.txt: both say when a player's death does not count.
local zcore, pack = ...
pack.title, pack.about = "Play", "Pick your night. Then try to get out of it."
local P = {zcore = zcore, pack = pack}
pack.api = P                                   -- for tests: zcore.packs.loaded.play.api
local DEFAULT = {mode = "classic", way = "chopper", after = 4, powers = true, start = "own", sodas = "found", ultimate = "stomp", flavors = true, wonder = true, buddy = "none"}
P.save = zcore.save.get("play", {})
for k, v in pairs(DEFAULT) do if P.save[k] == nil then P.save[k] = v end end
P.rules = {}                                   -- what this mission is played with: fixed when it starts
P.run = {money0 = 0, spent = 0}
function P.earned() return zcore.money.get() - P.run.money0 + P.run.spent end       -- the cash picked up in this mission, less what was spent

zcore.bus.on("mission", function()
  local r = {}
  for k in pairs(DEFAULT) do r[k] = P.save[k] end
  P.rules = r
  P.run = {money0 = zcore.money.get(), spent = 0}
end)

for _, f in ipairs({"guns", "sodas", "flavors", "ultimate", "chopper", "powers", "mutation", "mutants", "madness", "bat", "shops", "sandbag", "wonder", "buddy", "mastery", "board"}) do assert(loadfile(pack.path .. "/" .. f .. ".lua"))(P) end
