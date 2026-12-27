-- Pack "jobs": everybody in town needs something. The notice board, its people, more than sixty jobs, the wanted, and the challenges.
-- The engine is zcore/missions.lua; other packs add their own jobs with zcore.missions.define(...) and they appear on the board.
local zcore, pack = ...
local function part(name) return assert(loadfile(pack.path .. "/" .. name .. ".lua"))(zcore, pack) end
part("people")
part("challenges")
pack.cats = part("cats")
part("wanted")
part("jobs")
part("daily")
part("board")
