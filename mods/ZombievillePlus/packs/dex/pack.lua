-- Uncle Dex: fifteen sci-fi guns that should not exist, sold out of a folding table in town.
--   core.lua    putting a gun in somebody's hand, catching its shots, running what they do (the manual is at the top of it)
--   shop.lua    the stall and its menu
--   guns/*.lua  one file for each gun
-- Everything the player owns is in the save file under "dex". For tests: zcore.dex.
local zcore, pack = ...
pack.title, pack.about = "Uncle Dex", "Fifteen guns that should not exist. No receipts."
local D = {pack = pack, guns = {}, order = {}, live = {}, runs = {}, queue = {}}
zcore.dex = D
pack.api = D
-- the shop shows them in this order; a gun whose file is not there yet is left out
D.IDS = {"chrono", "gravity", "catfish", "saturn", "satellite", "trapdoor", "shrink", "chicken", "penguin", "pinball", "pause", "compactor", "sun", "ufo", "hand"}

local function part(file) local f, e = loadfile(pack.path .. "/" .. file .. ".lua") if not f then error(e) end return f(zcore, pack, D) end
part("core")
for _, id in ipairs(D.IDS) do
  local path = pack.path .. "/guns/" .. id .. ".lua"
  local file = io.open(path, "rb")
  if file then
    file:close()
    local f, err = loadfile(path)
    local ok = false
    if f then ok, err = pcall(f, zcore, pack, D) end                    -- one broken gun must not take the others along
    if not ok then zcore.bus.log("dex gun " .. id .. " failed: " .. tostring(err)) D.failed = D.failed or {} D.failed[id] = tostring(err) end
  end
end
part("shop")
