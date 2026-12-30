-- Pack play, One-type madness: picking a creature on the board, a night where nothing else comes up, the game's own spawn table
-- back afterwards, and every creature on offer living for a while on the old map without an error.
--   python tools/ztest.py run tests/packs/play_madness.lua --mode null --start town --timeout 500
local UEHelpers = require("UEHelpers")
local P, M
local function alive() local l = {} for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 2 then l[#l+1] = z end end return l end
local function table_now()
  local out = {}
  UEHelpers.GetGameModeBase().SpawningTable:ForEach(function(k, v) out[#out+1] = k:get() .. ":" .. string.format("%.0f", v:get():GetFloatValue(5)) end)
  table.sort(out)
  return table.concat(out, " ")
end
local function item(m, label) for i, e in ipairs(m.items) do if e.label == label then return e, i end end end

step(function()
  local r = zc_load({"carnival", "frost", "graves", "area52", "freaks", "play"})
  P = zcore.packs.loaded.play.api
  M = P.madness
  P.powers.chance, P.powers.soda_chance, P.powers.flavor_chance = 0, 0, 0
  P.save.mode, P.save.way, P.save.start = "classic", "stay", "own"
  zc_guns(false)
end)
wait_for(function() return town_ready() end, 60, "town")
wait(3)
local was
step(function()
  was = table_now()
  local m = P.open()
  local e = item(m, "One-type madness")
  check(e and not e.locked, "One-type madness can be picked")
  equal(#M.list(), 9, "nine creatures on offer")
  local first = M.chosen().name
  e.turn(e, m, 1)
  check(M.chosen().name ~= first, "left and right change the creature", M.chosen().name)
  e.turn(e, m, -1)
  P.save.creature = "gnome"
  e.pick()
  equal(P.save.mode, "madness", "and picked")
  check(P.summary():find("Gnomes night") ~= nil, "the line under PLAY says which night", P.summary())
  m.close()
  local c = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation()
  player():K2_SetActorLocation({X = c.X, Y = c.Y, Z = 90}, false, {}, true)
end)
wait_for(function() return mission_ready() end, 60, "mission")
step(function() god(true) note("table", table_now()) equal(table_now(), "0:100 1:0 2:0 3:0 4:0", "only the gnomes' own kind comes out of the ground") end)
wait(28)
step(function()
  local n, other = 0, {}
  for _, z in ipairs(alive()) do
    local r = zcore.zombies.record(z)
    local t = r and r.type or "plain " .. z.ZombieType
    if t:find("freaks_gnome") then n = n + 1 else other[#other+1] = t end
  end
  check(n >= 3, "gnomes have come by themselves", n)
  equal(table.concat(other, " "), "", "and nothing else")
  check(#bus.errors == 0, "no errors", bus.errors[1])
  god(false)
  player():SR_Die()
end)
wait_for(function() return town_ready() end, 60, "home")
wait(3)
step(function()
  equal(table_now(), was, "the game's own spawn table is back")
  check(M.tonight() == nil, "and no creature is forced")
  P.save.mode = "classic"
  local c = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation()
  player():K2_SetActorLocation({X = c.X, Y = c.Y, Z = 90}, false, {}, true)
end)
wait_for(function() return mission_ready() end, 60, "a classic night")
step(function() god(true) zc_quiet(true) zombies.natural = false equal(table_now(), was, "classic nights are left alone") end)
wait(3)
-- every creature, out of its own map, for a while
for i = 1, 9 do
  local c
  step(function()
    c = M.list()[i]
    local d = zombies.types[c.type]
    local l = player():K2_GetActorLocation()
    for k = 0, 2 do zombies.spawn(c.type, {X = l.X + math.cos(k * 2.1) * 450, Y = l.Y + math.sin(k * 2.1) * 450, Z = l.Z}, {level = 5}) end
  end)
  wait(9)
  step(function()
    local n = 0
    for _, z in ipairs(alive()) do local r = zcore.zombies.record(z) if r and r.type:find(c.type, 1, true) then n = n + 1 end end
    check(n > 0, c.name .. " live here", n)
    check(#bus.errors == 0, c.name .. " cause no errors", bus.errors[1])
    for _, z in ipairs(alive()) do zombies.kill(z, "explode") end
  end)
  wait(3)
end
