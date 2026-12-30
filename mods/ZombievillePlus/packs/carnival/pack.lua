-- The Carnevil: a fairground at night. layout.lua = where everything stands, rides.lua = what it does, natives.lua = who lives there.
-- The buildings come from art/map_src/carnival.py, the floors from carnival_paving.py, the creatures from creature_src/carnival.py.
local zcore, pack = ...
local function part(file, ...) local f, e = loadfile(pack.path .. "/" .. file) if not f then error(e) end return f(...) end
local L = part("layout.lua", zcore)

zcore.maps.define("carnevil", {
  name = "The Carnevil", blurb = "Shoot the bullseyes, stand on the stars, mind the train.",
  icon = pack.art("map/icon.png"), folder = pack.art("map"), turn = 0, margin = 4,
  -- nothing is buried or put down on the floor that turns: it would carry you off while you dig
  spot_ok = function(x, y) local c = zcore.maps.at(L.center[1], L.center[2]) return (x - c.X) ^ 2 + (y - c.Y) ^ 2 > (L.disc * 500 + 130) ^ 2 end,
  grid = L.grid, arrive = L.arrive, crates = L.crates, props = L.props, surfaces = L.surfaces, barriers = L.barriers,
  flight = {tiles = 15.6, hold = 2, secs = 3.2},
  look = {rain = false,
          sun = {color = {.62, .58, 1}, strength = 1.5, pitch = -52, yaw = 30}, sky = {color = {.62, .55, 1}, strength = 11}, fog = {density = .025, color = {.05, .025, .08}}},
})
local R = part("rides.lua", zcore, pack, L)
zcore.carnival, R.layout = R, L                                    -- for tests, and for a boss who wants to use the rides
if loadfile(pack.path .. "/natives.lua") then part("natives.lua", zcore, pack, L, R) end
