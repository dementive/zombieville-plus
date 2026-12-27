-- Everything at once: the finished packs together, three missions in a row with jobs, challenges, weather and a crowd. Nothing may break, pile up or stay behind.
-- Run with --mode null --start town --timeout 420       (packs that are not finished stay out of the list)
local PACKS = {"carnival", "juice", "market", "jobs"}
local M, before, mem = nil, nil, {}
local function world() local c, p = player().CharacterMovement, player() return table.concat({c.MaxWalkSpeed, c.GroundFriction, c.MaxAcceleration, math.floor(c:GetGravityZ()), UEHelpers.GetGameModeBase().CrateSpawnMax,
  math.floor(StaticFindObject("/Script/Engine.Default__GameplayStatics"):GetGlobalTimeDilation(p) * 100)}, " ") end
local function actors() local n = 0 for _, a in ipairs(FindAllOf("Actor") or {}) do if a:IsValid() then n = n + 1 end end return n end
step(function() zc_load(PACKS) M = zcore.missions end)
wait_for(function() return bus.in_town end, 15, "town") wait(2)
step(function() before = world() note("town_before", before) M.take("jobs_gus1") M.take("jobs_mabel4") M.take("jobs_kiki1") for _, id in ipairs({"low_gravity", "speed_freak", "tiny"}) do M.switch(id, true) end end)
for round = 1, 3 do
  local kills = 0
  step(function() deploy() end)
  wait_for(function() return bus.in_mission and M.started end, 45, "mission " .. round) wait(2)
  step(function() god(true) for _, id in ipairs({"jobs_gus1", "jobs_mabel4", "jobs_kiki1"}) do note("run" .. round .. id, M.run[id] and M.run[id].live and "runs" or "no") end end)
  for wave = 1, 8 do
    step(function() M.horde(12, {min = 350, max = 800}) end) wait(2.5)
    step(function() for i, z in ipairs(M.living()) do if i % 5 > 0 then zombies.kill({z = z}, ({"normal", "burn", "explode", "axe", "freeze", "energy", "volley"})[(i + wave) % 7 + 1]) kills = kills + 1 end end end) wait(1)
  end
  step(function() note("kills" .. round, kills) check(kills > 40, "mission " .. round .. ": a real fight", kills) god(false) player().CurrentHealth = 0 player():SR_Die() end)
  wait_for(function() return bus.in_town end, 60, "home " .. round) wait(3)
  step(function() collectgarbage() collectgarbage() mem[round] = {math.floor(collectgarbage("count")), actors()} note("round" .. round .. "_KB_and_actors", mem[round][1] .. " / " .. mem[round][2])
    equal(world(), before, "town is normal again after mission " .. round) end)
end
step(function()
  check(mem[3][1] < mem[2][1] * 1.15, "memory does not grow", mem[2][1] .. " -> " .. mem[3][1] .. " KB")
  check(mem[3][2] < mem[2][2] * 1.05 + 20, "no things left behind", mem[2][2] .. " -> " .. mem[3][2])
  local n = 0 for k, v in pairs(bus.errors) do n = n + 1 note("error " .. n, v .. "x " .. tostring(k)) end equal(n, 0, "no errors")
end)
