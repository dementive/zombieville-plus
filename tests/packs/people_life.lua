-- Pack "people" in the real course of the game: load in town while the player walks about, then missions in which only the game itself spawns zombies.
--   python tools/ztest.py run tests/packs/people_life.lua --mode hidden --start town --timeout 900
local M, frames, long, last = nil, 0, 0, nil
local function errors() local e = {} for k, c in pairs(bus.errors) do e[#e+1] = k .. " x" .. c end return table.concat(e, "\n") end
step(function() local r = zc_load({"example", "freaks", "people"}) check(next(r.failed) == nil, "packs load", next(r.failed) and select(2, next(r.failed))) M = r.loaded.people.people
  bus.on("tick", function() local t = os.clock() if last then frames = frames + 1 if t - last > .06 then long = long + 1 end end last = t end) run_about(true, 9, .7) end)
local t0
step(function() t0 = os.clock() end)
wait_for(function() return M.loaded() end, 240, "loaded in town")
step(function() local s = 0 for _, t in ipairs(M.bites) do s = s + t end table.sort(M.bites) local n = #M.bites
  note("town: seconds until everything is there", string.format("%.0f", os.clock() - t0)) note("town: pieces, work in seconds, slowest three ms", string.format("%d %.2f %.0f %.0f %.0f", n, s, M.bites[n] * 1000, M.bites[n - 1] * 1000, M.bites[n - 2] * 1000))
  note("town: frames, of them longer than 60 ms", frames .. " " .. long) run_about(false) end)
for round = 1, 3 do
  local bare, seen, most, same = 0, 0, 0, 0
  step(function() deploy() end) wait_for(function() return bus.in_mission end, 45, "mission " .. round)
  step(function() god(true) run_about(true, 12, .8) M.d0, M.n0 = M.dressed, M.count_beasts or 0 end)
  for _ = 1, 20 do wait(2.5) step(function()
    local n, keys = 0, {}
    for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 2 and not z.IsMiniBoss then n = n + 1 seen = seen + 1
      local r = zombies.record(z)
      if not M.wearers[z:GetAddress()] and not (r and r.creature and r.creature.people) and not (r and (r.boss or r.skin)) then bare = bare + 1 end end end
    for _, p in pairs(M.wearers) do if not p.dead then local k = p.kind .. p.skin.name for _, e in ipairs(p.things) do k = k .. e.name end if keys[k] then same = same + 1 end keys[k] = true end end
    most = math.max(most, n)
    if n > 14 then for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 2 and math.random() < .5 then zombies.kill(z, ({"normal", "explode", "axe"})[math.random(3)]) end end end
  end) end
  step(function() note("mission " .. round, string.format("dressed %d + %d creatures, most at once %d, looked at %d", M.dressed - M.d0, (M.count_beasts or 0) - M.n0, most, seen)) check(M.dressed - M.d0 > 8, "the game's own spawning: dressed", M.dressed - M.d0) equal(bare, 0, "nobody without clothes") equal(same, 0, "nobody twice")
    run_about(false) god(false) player().CurrentHealth = 0 player():SR_Die() end)
  wait_for(function() return bus.in_town end, 60, "home") wait(2)
  step(function() collectgarbage() collectgarbage() note("memory after mission " .. round .. ", KB", math.floor(collectgarbage("count"))) local n = 0 for _ in pairs(M.wearers) do n = n + 1 end equal(n, 0, "everything given back") end)
end
step(function() note("ms per spawn, slowest", string.format("%.2f %.2f of %d", M.spent / M.dressed * 1000, M.slowest * 1000, M.dressed)) note("names said", M.said) equal(errors(), "", "no errors") end)
