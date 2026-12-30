-- zcore.packs: loads content packs. A pack is a folder with pack.lua:
--     local zcore, pack = ...          pack.name, pack.path (its folder), pack.art(file) = path inside its art folder
--     zcore.zombies.define("my_zombie", {...})
--     pack.title = "Night of the Garden Gnomes"   pack.about = "One funny line."      shown on the Packs page of the settings, where the
--                                                                                     player can switch the pack off
-- One pack failing never stops the others; see packs.failed.
local P = {loaded = {}, failed = {}}
local B = require("zcore.bus")
function P.load(folder, name)
  if P.loaded[name] then return true end
  local pack = {name = name, path = folder .. "/" .. name}
  function pack.art(f) return pack.path .. "/art/" .. f end
  local fn, err = loadfile(pack.path .. "/pack.lua")
  if not fn then P.failed[name] = tostring(err) B.log("pack " .. name .. " cannot be read: " .. tostring(err)) return false, err end
  local before, loading = B.owner, B.loading
  B.owner, B.loading = name, true
  local ok, e = xpcall(fn, function(x) return debug.traceback(tostring(x), 2) end, require("zcore"), pack)
  B.owner, B.loading = before, loading
  if not ok then P.failed[name] = tostring(e) B.log("pack " .. name .. " failed: " .. tostring(e)) return false, e end
  P.loaded[name] = pack
  B.log("pack " .. name .. " loaded")
  return true
end
-- load_list(folder): every pack named in <folder>/packs.txt, one per line, # for comments
function P.load_list(folder)
  local f = io.open(folder .. "/packs.txt", "r")
  if not f then B.log("no packs.txt in " .. folder) return end
  local off = require("zcore.save").get("packs_off", {})
  for line in f:lines() do local n = line:gsub("#.*", ""):match("%S+") if n and not off[n] then P.load(folder, n) end end
  f:close()
end
return P
