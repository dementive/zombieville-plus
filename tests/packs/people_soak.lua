-- Copy of tests/core/soak_all.lua with the pack people in it, and all five bodies of the game in the crowd. Everything at once: the finished packs together, one mission on every map in a row with jobs, challenges, weather and a crowd. Nothing may break, pile up or stay behind.
-- Run with --mode null --start town --timeout 900       (packs that are not finished stay out of the list)
local PACKS = {"example", "carnival", "frost", "graves", "beach", "area52", "freaks", "bosses", "juice", "market", "jobs", "people"}
local MAPS = {"carnevil", "frost", "graves", "beach", "area52", "old"}
local M, before, mem, textures = nil, nil, {}, {}
local function world() local c, p = player().CharacterMovement, player() return table.concat({c.MaxWalkSpeed, c.GroundFriction, c.MaxAcceleration, math.floor(c:GetGravityZ()), UEHelpers.GetGameModeBase().CrateSpawnMax,
  math.floor(StaticFindObject("/Script/Engine.Default__GameplayStatics"):GetGlobalTimeDilation(p) * 100)}, " ") end
local function actors() local n = 0 for _, a in ipairs(FindAllOf("Actor") or {}) do if a:IsValid() then n = n + 1 end end return n end
step(function() local l = zc_load(PACKS) for p, e in pairs(l.failed) do note("FAILED " .. p, e) end check(next(l.failed) == nil, "all packs load") M = zcore.missions end)
wait_for(function() return bus.in_town end, 15, "town") wait(2)
step(function() before = world() note("town_before", before) M.take("jobs_gus1") M.take("jobs_mabel4") M.take("jobs_kiki1") for _, id in ipairs({"low_gravity", "speed_freak", "tiny"}) do M.switch(id, true) end end)
for round = 1, #MAPS do
  local kills = 0
  step(function() zcore.maps.choose(MAPS[round] ~= "old" and MAPS[round] or nil) end) wait_for(function() return MAPS[round] == "old" or zcore.maps.live and zcore.maps.live.ready and zcore.maps.live.def.id == MAPS[round] end, 60, "map " .. MAPS[round]) wait(1)
  step(function() deploy() end)
  wait_for(function() return bus.in_mission and M.started end, 45, "mission " .. round) wait(2)
  step(function() equal(zcore.maps.here(), MAPS[round], "we are on the map") god(true) for _, id in ipairs({"jobs_gus1", "jobs_mabel4", "jobs_kiki1"}) do note("run" .. round .. id, M.run[id] and M.run[id].live and "runs" or "no") end end)
  for wave = 1, 8 do
    step(function() M.horde(12, {min = 350, max = 800}) end) wait(2.5)
    step(function() for i, z in ipairs(M.living()) do if i % 5 > 0 then zombies.kill({z = z}, ({"normal", "burn", "explode", "axe", "freeze", "energy", "volley"})[(i + wave) % 7 + 1]) kills = kills + 1 end end end) wait(1)
  end
  step(function() note("kills" .. round, kills) check(kills > 40, MAPS[round] .. ": a real fight", kills) god(false) player().CurrentHealth = 0 player():SR_Die() end)
  wait_for(function() return bus.in_town end, 60, "home " .. round) wait(3)
  step(function() collectgarbage() collectgarbage() mem[round] = {math.floor(collectgarbage("count")), actors()} note("round" .. round .. "_KB_and_actors", mem[round][1] .. " / " .. mem[round][2])
    local P, n, things, pics = zcore.packs.loaded.people.people, 0, 0, 0
    for _ in pairs(P.wearers) do n = n + 1 end for _ in pairs(P.dressed_beasts) do n = n + 1 end for _, G in pairs(P.groups) do things = things + #G.things end
    for _, t in ipairs(FindAllOf("Texture2D") or {}) do if t:IsValid() then pics = pics + 1 end end textures[round] = pics
    note("round" .. round .. "_people", string.format("dressed %d + %d creatures, %.2f / %.2f ms each, slowest %.1f / %.1f; still dressed %d; creature things kept %d; pictures in memory %d; queue done %s", P.dressed, P.count_beasts or 0, P.spent / math.max(1, P.dressed) * 1000, (P.spent_beasts or 0) / math.max(1, P.count_beasts or 0) * 1000, P.slowest * 1000, (P.slowest_beast or 0) * 1000, n, things, pics, tostring(P.loaded())))
    equal(world(), before, "town is normal again after mission " .. round) end)
end
step(function()
  check(mem[#mem][1] < mem[2][1] * 1.3, "memory does not grow", mem[2][1] .. " -> " .. mem[#mem][1] .. " KB")
  check(mem[#mem][2] < mem[2][2] * 1.05 + 60, "no things left behind", mem[2][2] .. " -> " .. mem[#mem][2])
  check(textures[#textures] < textures[2] + 60, "pictures do not pile up", textures[2] .. " -> " .. textures[#textures])
  local n = 0 for k, v in pairs(bus.errors) do n = n + 1 note("error " .. n, v .. "x " .. tostring(k)) end equal(n, 0, "no errors")
end)
