-- money = 2 must mean twice what a normal zombie pays on average, money = 8 eight times. --mode null --start mission --timeout 400
local function bills() local l = {} for _, c in ipairs(FindAllOf("BP_MoneyPickup_C") or {}) do if c:IsValid() and c.IsLive then l[#l+1] = c end end return l end
-- The game has a fixed pool of money piles; those nobody picks up block new ones. So every round starts with all of them back in the pool.
local function sweep() for _, b in ipairs(bills()) do b:DespawnEvent() b.IsLive = false end end
local KINDS, got, LEVELS = {{"pay_1", 1}, {"pay_2", 2}, {"pay_8", 8}, {"pay_03", .3}}, {}, {3, 9}
step(function() zc_load({}) for _, k in ipairs(KINDS) do zombies.define(k[1], {base = "Basic", chance = 0, money = k[2]}) for _, l in ipairs(LEVELS) do got[k[1] .. l] = {n = 0, sum = 0, bills = 0} end end end)
wait_for(function() return bus.in_mission end, 8, "mission")
step(function() zc_quiet(true) zc_guns(false) god(true) zombies.natural = false end) wait(2)
step(function() local p = FindFirstOf("BP_MoneyPool_C") if p and p:IsValid() then note("pool", string.format("%d piles, doubled %.2f, tripled %.2f", #p.PoolArray, p.DoubleMoney, p.TripleMoney)) end end)
for r = 1, 6 do for _, level in ipairs(LEVELS) do for _, k in ipairs(KINDS) do
  local list = {}
  step(function() sweep() for i = 1, 8 do local z = zombies.spawn(k[1], zc_ahead(700 + 90 * (i % 4), -500 + 120 * i), {level = level}) if z then list[#list+1] = z end end end) wait(1.3)
  step(function() sweep() for _, z in ipairs(list) do zombies.kill(z, "normal") end end) wait(1.6)
  step(function() local g = got[k[1] .. level] g.n = g.n + #list for _, b in ipairs(bills()) do g.bills, g.sum = g.bills + 1, g.sum + b.MoneyValue end zc_quiet(true) end) wait(5.2)
end end end
step(function() for _, l in ipairs(LEVELS) do
  local function avg(k) return got[k .. l].sum / math.max(1, got[k .. l].n) end
  for _, k in ipairs(KINDS) do local g = got[k[1] .. l] note(k[1] .. " level " .. l, string.format("%d killed, %.0f%% dropped something, $%.1f each on average", g.n, g.bills / math.max(1, g.n) * 100, avg(k[1]))) end
  near(avg("pay_2") / avg("pay_1"), 2, .7, "level " .. l .. ": money = 2 pays double") near(avg("pay_8") / avg("pay_1"), 8, 2.4, "level " .. l .. ": money = 8 pays eight times") near(avg("pay_03") / avg("pay_1"), .3, .2, "level " .. l .. ": money = .3 pays a third")
end end)
