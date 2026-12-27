-- The whole way: take jobs and challenges in town, fly out, play, die, come home, get paid. Nothing of the mission may stay behind.
-- Run with --mode null --start town --timeout 200
local M
local function loadout() local t = {} player().EquippedWeapons:ForEach(function(_, w) w = w:get() t[#t+1] = w:IsValid() and w:GetClass():GetFName():ToString() or "-" end) return table.concat(t, " ") end
local function world() local c, p = player().CharacterMovement, player() return table.concat({c.MaxWalkSpeed, c.GroundFriction, c.MaxAcceleration, math.floor(c:GetGravityZ()), p.MaxHealth, UEHelpers.GetGameModeBase().CrateSpawnMax,
  math.floor(StaticFindObject("/Script/Engine.Default__GameplayStatics"):GetGlobalTimeDilation(p) * 100)}, " ") end
local guns, air, cash, owed
step(function() zc_load({"jobs"}) M = zcore.missions end)
wait_for(function() return bus.in_town end, 15, "town")
wait(1)
step(function()
  guns, air = loadout(), world() note("before", guns .. " | " .. air)
  check(M.take("jobs_gus1") and M.take("jobs_mabel4") and M.take("jobs_kiki1"), "three jobs in town")
  for _, id in ipairs({"roulette", "slippery", "low_gravity", "no_crates", "speed_freak", "tiny"}) do M.switch(id, true) end
  equal(#M.on_now, 0, "nothing happens in town") equal(world(), air, "the town stays normal")
  deploy()
end)
wait_for(function() return M.started end, 40, "the mission")
step(function() god(true) check(M.run.jobs_gus1 and M.run.jobs_gus1.live and M.run.jobs_kiki1.live, "the jobs run") equal(#M.on_now, 6, "six challenges run") check(world() ~= air, "and change things", world())
  check(M.lent.jobs_mabel4 or M.lent.Flamethrower or next(M.lent), "a borrowed weapon is waiting") for _, m in ipairs(M.on_now) do if m.id == "roulette" then m.data.t = 0 end end end)
wait(1.5)
step(function() check(loadout() ~= guns, "roulette changed a gun", loadout()) FindFirstOf("BP_MyGameInstance_Steam_C").MoneyThisRun = FindFirstOf("BP_MyGameInstance_Steam_C").MoneyThisRun + 1000 end)
wait(.5)
step(function() owed = M.saved().owed near(owed, 1000 * (M.multiplier() - 1), 60, "extra cash is noted") M.horde(5, {min = 400, max = 600}) end)
wait(3)
step(function() for _, z in ipairs(M.living()) do zombies.kill({z = z}, "burn") end end)
wait(.5)
step(function() check(M.run.jobs_gus1.have >= 1, "burned zombies count", M.run.jobs_gus1.have) note("burned", M.run.jobs_gus1.have) cash = zcore.money.get() owed = M.saved().owed god(false) player().CurrentHealth = 0 player():SR_Die() end)
wait_for(function() return bus.in_town end, 45, "home again")
wait(1.5)
step(function()
  equal(#M.on_now, 0, "all challenges are over") equal(world(), air, "everything is back to normal") equal(loadout(), guns, "the own weapons are back")
  equal(M.saved().owed, 0, "the bonus is paid") check(zcore.money.get() - cash >= math.floor(owed), "into the wallet", zcore.money.get() - cash .. " of " .. owed)
  equal(table.concat(M.active(), " "), "jobs_gus1 jobs_mabel4 jobs_kiki1", "the jobs are still taken") check(M.saved().active[1].have >= 1, "and remember what was done")
  equal(math.floor(M.saved().active[3].have or 0), 0, "a job for one mission starts over next time") local n = 0 for _ in pairs(M.run) do n = n + 1 end equal(n, 0, "nothing runs in town")
  n = 0 for k in pairs(bus.errors) do n = n + 1 note("error " .. n, k) end equal(n, 0, "no errors")
end)
