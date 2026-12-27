-- Run with --mode hidden --start mission --timeout 240
-- A boss on its own map: comes by itself, fights a player who dodges, falls. The map is chosen by these two lines (or by MAP = {...} put before them):
-- MAP = {pack, map id}: {"carnival", "carnevil"} {"frost", "frost"} {"graves", "graves"} {"beach", "beach"} {"area52", "area52"}
MAP = MAP or {"carnival", "carnevil"}
local bosses, D, M, bot, f
step(function()
  local r = zc_load({MAP[1], "bosses"}) check(next(r.failed) == nil, "packs load", next(r.failed) and select(2, next(r.failed)))
  bosses, D, M, bot = zcore.bosses, zcore.danger, zcore.maps, assert(loadfile(ZMOD .. "/tests/packs/bosses_bot.lua", "t", _ENV))()
  bosses.on = false god(true)
end)
wait_for(function() return bus.in_mission end, 9, "mission") -- before spawning is turned off: that is how the library knows
step(function() zc_quiet(true) zc_guns(false) M.build(MAP[2]) end)
wait_for(function() return M.live and M.live.ready end, 90, "the map is built")
step(function() M.enter(1) end)
wait(4)
step(function() equal(M.here(), MAP[2], "on the map") UEHelpers.GetGameModeBase().DifficultyLevel = 3 bosses.on = true bosses.next_at = bus.now + .5 end)
wait_for(function() f = bosses.current return f end, 8, "one comes by itself")
step(function() note("came", f.id) local ok = false for _, m in ipairs(f.def.maps) do ok = ok or m == MAP[2] end check(ok, "it belongs to this map", f.id) zc_quiet(true) end)
clip("arrive", 5)
wait_for(function() return f.state == "chase" end, 12, "ready to fight")
step(function() T0, LOW = bus.now, 0 bot.on(f, {dodge = true}) end)
clip("fight", 10)
wait_for(function() local p, g = f.pos(), nil g = D.ground(p) if not g or g < p.Z - 260 then LOW = LOW + 1 end return f.state == "dying" end, 120, "it falls")
step(function() bot.off() note("fight", ("%.0f s, lost %.0f of 250 in %d hits"):format(bus.now - T0, bot.lost, bot.hits)) note("lost_by", bot.by) equal(LOW, 0, "it never left the map") end)
clip("death", 6)
wait_for(function() return f.over end, 9, "over") wait(2.6)
step(function() equal(#D.live, 0, "nothing left on the ground") check(bosses.current == nil, "gone") local e = {} for k, v in pairs(bus.errors) do e[#e+1] = k .. " x" .. v end equal(#e, 0, "no errors: " .. table.concat(e, " | ")) end)
