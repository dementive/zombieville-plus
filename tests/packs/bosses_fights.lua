-- Run with --mode null --start mission --timeout 900
-- Whole fights: every boss against a test player who dodges and shoots until it falls. Shows how long a fight takes and how fair it is.
-- WHO = {"mayor"} before the test (or edit here) for only some of them.
local bosses, D, bot, f
local names = WHO or {"clown", "snowman", "digger", "crab", "brain", "pumpkin", "mayor"}
local dodge = CARELESS == nil
local home, used
step(function() zc_load({"bosses"}) bosses, D, bot = zcore.bosses, zcore.danger, assert(loadfile(ZMOD .. "/tests/packs/bosses_bot.lua", "t", _ENV))() bosses.on = false end)
wait_for(function() return bus.in_mission end, 9, "mission")
step(function() zc_quiet(true) zc_guns(false) local l = player():K2_GetActorLocation() home = {X = l.X, Y = l.Y, Z = l.Z} end)
for _, n in ipairs(names) do
  local t0, what = 0, {}
  step(function()
    player():K2_SetActorLocation(home, false, {}, true)
    zc_quiet(true)
    f = bosses.summon("bosses_" .. n, nil, {level = 3}) check(f, n .. ": comes")
    t0, bot.lost, bot.hits, bot.by = bus.now, 0, 0, {}
    bot.on(f, {dodge = dodge})
  end)
  wait_for(function() local a = f.attack if a and a ~= used then used = a what[a.name] = (what[a.name] or 0) + 1 end return f.state == "dying" end, 150, n .. " falls")
  step(function()
    bot.off()
    local list, all = {}, 0
    for k, v in pairs(what) do list[#list+1] = k .. " " .. v all = all + 1 end
    table.sort(list)
    local by = {} for k, v in pairs(bot.by) do by[#by+1] = k .. " " .. v end table.sort(by)
    note(n, ("%.0f s, lost %.0f of 250 in %d hits (%s), attacks: %s"):format(bus.now - t0, bot.lost, bot.hits, table.concat(by, ", "), table.concat(list, ", ")))
    check(all >= 3, n .. ": at least three attacks were used", all)
    local secs = bus.now - t0 check(secs > 20 and secs < 130, n .. ": a fight of a good length", math.floor(secs))
    if dodge then check(bot.lost < 250, n .. ": who dodges survives without healing", math.floor(bot.lost)) end
  end)
  wait_for(function() return f.over end, 9, n .. " over")
  wait(2.6)
  step(function()
    check(bosses.current == nil, n .. ": gone") equal(#zombies.live, 0, n .. ": no helper left") equal(#D.live, 0, n .. ": nothing left on the ground")
  end)
end
step(function() local e = {} for k, v in pairs(bus.errors) do e[#e+1] = k .. " x" .. v end equal(#e, 0, "no errors: " .. table.concat(e, " | ")) end)
