-- Armor: five ranks of body armor worn on the player's own character, and Granny Smithy, who sells them in town (shop.lua).
-- zcore/armor.lua does the wearing and the protecting; the art is in art/ (made by art/model_src/armor.py and art/map_src/armor.py).
local zcore, pack = ...
require("zcore.armor")
local f, e = loadfile(pack.path .. "/shop.lua")
if not f then error(e) end
f(zcore, pack)
