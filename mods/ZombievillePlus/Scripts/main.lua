-- Zombieville Plus: starts the shared library and loads the content packs listed in packs/packs.txt.
local here = debug.getinfo(1, "S").source:sub(2):gsub("\\", "/"):match("^(.*)/Scripts/[^/]*$")
-- Lua on Windows cannot open files in a folder with letters like ü or я. The way from the game's program folder has none of them.
local function there(p) local f = io.open(p .. "/packs/packs.txt", "r") if f then f:close() return true end end
if not there(here) then
  for _, p in ipairs({"ue4ss/Mods/ZombievillePlus", "Mods/ZombievillePlus"}) do
    if there(p) then here = p package.path = p:gsub("[^/]+$", "shared/?.lua;") .. package.path break end
  end
end
local zcore = require("zcore")
zcore.root = here
zcore.fx.art = here .. "/fx"
zcore.save.open(here .. "/progress.lua")
zcore.start()
zcore.packs.load_list(here .. "/packs")
return zcore
