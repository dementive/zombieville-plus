-- Zombieville Plus: starts the shared library and loads the content packs listed in packs/packs.txt.
local here = debug.getinfo(1, "S").source:sub(2):gsub("\\", "/"):match("^(.*)/Scripts/[^/]*$")
local zcore = require("zcore")
zcore.root = here
zcore.fx.art = here .. "/fx"
zcore.save.open(here .. "/progress.lua")
zcore.start()
zcore.packs.load_list(here .. "/packs")
return zcore
