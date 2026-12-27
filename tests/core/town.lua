-- Shared town pieces: money (kept in the game's save), clearing a spot, zombies that belong to one map.
local g0
step(function() zc_load({"carnival"}) end) wait(1.5)
step(function() local m = zcore.money g0 = m.get() check(m.add(1234), "pay out") equal(m.get(), g0 + 1234, "money after paying out")
  check(m.spend(1000), "spend") equal(m.get(), g0 + 234, "money after spending") check(not m.spend(1e9), "cannot overspend") equal(m.text(1234567), "$1,234,567", "text") end) wait(2) shot("money")
step(function() equal(FindFirstOf("BP_MyGameInstance_Steam_C").SGPlayerProfile ~= nil, true, "has a save") hud(false) look({X = 6600, Y = -8600, Z = 50}, {dist = 2600, yaw = 0, pitch = 60, fov = 50}) end) wait(.5) shot("before")
step(function() zcore.stands.define("t", {at = {6600, -8470}, clear = {{6400, -8450, 260}, {6480, -8850, 220}}, open = function() end}) note("hidden", #zcore.stands.defs.t.hidden) check(#zcore.stands.defs.t.hidden >= 2, "cars put away", #zcore.stands.defs.t.hidden) end) wait(.5) shot("after")
step(function() zcore.stands.remove("t") end) wait(.3) shot("back")
step(function()
  local z = zcore.zombies
  z.define("everywhere", {base = "Fast", chance = .9}) z.define("clown", {base = "Fast", chance = .9, maps = {"carnevil"}})
  local function count(where) local real = zcore.maps.here zcore.maps.here = function() return where end local n = {} for _ = 1, 4000 do local d = z.choose("Fast", 5) n[d and d.name or "normal"] = (n[d and d.name or "normal"] or 0) + 1 end zcore.maps.here = real return n end
  local a, b = count("old"), count("carnevil") note("old map", a) note("carnival", b)
  check(not a.clown, "no clowns on the old map") check((b.clown or 0) > 900 and (b.everywhere or 0) > 900, "both types at the carnival") near((b.normal or 0) / 4000, .4, .05, "40% stay normal")
  z.types.everywhere, z.types.clown = nil, nil
end)
