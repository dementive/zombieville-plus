-- Jobs: every goal type counts right and does not count wrongly; every job can be taken, finished and given up; progress survives a restart;
-- every challenge works and puts everything back. Run with --mode null --start mission --timeout 560   (pictures: jobs_show.lua, town: jobs_town.lua)
zc_load({"jobs"}) zc_guns(false)
local M, bus, save = zcore.missions, zcore.bus, zcore.save
local GS = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local gi = function() return FindFirstOf("BP_MyGameInstance_Steam_C") end
local mode = function() return UEHelpers.GetGameModeBase() end
local function go(p, up) player():K2_SetActorLocation({X = p.X, Y = p.Y, Z = (p.Z or 0) + (up or 62)}, false, {}, true) end
local function slay(z, style) zcore.zombies.kill({z = z}, style) end -- a bare zombie object does nothing in zombies.kill
local function words(t) local o = {} for k, v in pairs(t) do o[#o+1] = type(k) == 'number' and tostring(v) or k .. '=' .. tostring(v) end table.sort(o) return table.concat(o, '; ') end
local SAFE = .7
local function nurse() bus.on("tick", function() local p = player() if not p.IsDead and p.CurrentHealth < p.MaxHealth * SAFE then p.CurrentHealth = p.MaxHealth * SAFE end end) end -- nobody may die in here
nurse()
local done = {}
bus.on("job_done", function(id) done[id] = (done[id] or 0) + 1 end)
wait_for(function() return M.started end, 10, "the jobs module notices the mission")
step(function() zc_quiet(true) god(false) player().CurrentHealth = player().MaxHealth end)
local J
local function try(goal, extra) -- a throw-away job with this goal, taken right now
  for _, id in ipairs(M.active()) do M.give_up(id) end
  M.jobs.t_x = nil
  for i = #M.list, 1, -1 do if M.list[i] == "t_x" then table.remove(M.list, i) end end
  M.saved().done.t_x = nil
  local d = {name = "Test", text = "Test", goal = goal, reward = 0}
  for k, v in pairs(extra or {}) do d[k] = v end
  M.define("t_x", d)
  local ok, why = M.take("t_x")
  check(ok, "take " .. goal.kind, why)
  J = M.run.t_x
  return J
end
local function kill(o) -- a kill as the engine reports it
  o = o or {}
  local k = {type = "Basic", base = "Basic", style = "normal", class = {automatic = true}, boss = false, own = true, dist = 400, level = 5, pos = M.my_pos(), rec = {}, t = bus.now}
  for f, v in pairs(o) do k[f] = v end
  k.base = o.base or (({Basic = 1, Fast = 1, Slow = 1, Spitter = 1, Boomer = 1})[k.type] and k.type or "Basic")
  M.tell("kill", k)
end

---------------------------------------------------------------- real kills reach the jobs, with the right weapon class
step(function() M.horde(8, {min = 420, max = 620, type = "Basic"}) end)
wait_for(function() return #M.living() >= 6 end, 12, "zombies to practise on")
local seen = {}
step(function() M.kinds.kill.real = M.kinds.kill.kill M.kinds.kill.kill = function(job, g, k) seen[#seen+1] = k M.kinds.kill.real(job, g, k) end try({kind = "kill", n = 90}) end)
local function real(style, class, name)
  step(function()
    seen = {}
    local z = M.living()[1]
    if not z then check(false, "a zombie for " .. name) return end
    slay(z, style)
    if class then gi()[class] = gi()[class] + 1 end -- the game does this itself right after a kill with a weapon
  end)
  wait(.25)
end
real("burn", "TotalElementalKills", "fire")
step(function() equal(#seen, 1, "one kill counts once") local k = seen[1] or {class = {}} check(k.class.elemental and k.style == "burn" and k.own, "a fire kill is elemental and burns", words(k.class)) check(not k.class.melee and not k.class.pistol, "and nothing else") equal(J.have, 1, "the job counted it") end)
real("normal", "TotalMeleeKills", "bat")
step(function() local k = seen[1] or {class = {}} check(k.class.melee and not k.class.elemental, "a bat kill is melee", words(k.class)) equal(k.type, "Basic", "its type is known") end)
real("normal", nil, "nobody")
step(function() local k = seen[1] or {class = {}} check(not k.own and not next(k.class), "a kill without a weapon has no class", words(k.class)) equal(J.have, 3, "three kills so far") end)
step(function() -- two in the same frame with different weapons
  seen = {}
  local l = M.living()
  slay(l[1], "normal") gi().TotalPistolKills = gi().TotalPistolKills + 1
  slay(l[2], "explode") gi().TotalExplosiveKills = gi().TotalExplosiveKills + 1
end)
wait(.25)
step(function() check(#seen == 2 and seen[1].class.pistol and not seen[1].class.explosive and seen[2].class.explosive and not seen[2].class.pistol, "two kills in one frame keep their own weapons") end)
-- a real barrel
local barrel
step(function() seen = {} M.kinds.barrels.n = 0
  local l = M.living()
  local q, far = nil, 0
  for _, z in ipairs(l) do local p = z:K2_GetActorLocation() if z.ZombieState == 2 and M.dist(p, M.my_pos()) > far then q, far = p, M.dist(p, M.my_pos()) end end
  q = q or M.my_pos()
  try({kind = "kill", weapon = "barrel", n = 50})
  barrel = zcore.maps.place("ExplosiveBarrel", {X = q.X + 60, Y = q.Y, Z = 0}, 0) end)
wait(.15)
step(function() note("next to the barrel", #zcore.zombies.near(barrel:K2_GetActorLocation(), 240)) player():SR_KillProp(barrel) end)
wait(.6)
step(function() check(J.have >= 1, "zombies next to a barrel count as barrel kills", J.have) M.kinds.kill.kill = M.kinds.kill.real zc_quiet(true) end)
wait(.3)

---------------------------------------------------------------- the rules of every goal, one by one
step(function()
  try({kind = "kill", n = 3, type = "Slow"}) kill() equal(J.have, 0, "the wrong type does not count") kill{type = "Slow"} equal(J.have, 1, "the right type counts")
  kill{type = "my_brute", base = "Slow"} equal(J.have, 2, "a custom type counts for its base") kill{type = "Slow"} equal(done.t_x, 1, "the third one finishes the job") kill{type = "Slow"} equal(done.t_x, 1, "it finishes only once")
  try({kind = "kill", n = 9, weapon = "melee"}) kill() kill{class = {}} equal(J.have, 0, "other weapons do not count") kill{class = {melee = true}} equal(J.have, 1, "melee counts")
  try({kind = "kill", n = 9, style = "burn"}) kill{style = "freeze"} kill{style = "burn"} equal(J.have, 1, "only burning ones count")
  try({kind = "kill", n = 9, boss = true}) kill() kill{boss = true} equal(J.have, 1, "only bosses count")
  try({kind = "kill", n = 9, close = 250}) kill{dist = 260} kill{dist = 240} equal(J.have, 1, "only close ones count")
  try({kind = "kill", n = 9, far = 900}) kill{dist = 400} kill{dist = 950} equal(J.have, 1, "only far ones count")
  try({kind = "kill", n = 9, type = {"Fast", "Slow"}}) kill() kill{type = "Fast"} kill{type = "Slow"} equal(J.have, 2, "a list of types")
  local g = mode() local was = g.DifficultyLevel
  try({kind = "kill", n = 9, level = 7}) g.DifficultyLevel = 6 kill() g.DifficultyLevel = 7 kill() equal(J.have, 1, "counts from threat 7 on") g.DifficultyLevel = was
  try({kind = "kill", n = 9, unhurt = true}) kill() kill() equal(J.have, 2, "two without a scratch")
end)
step(function() player().CurrentHealth = player().CurrentHealth - 20 end)
wait(.3)
step(function() equal(J.have, 0, "getting hurt starts it over")
  try({kind = "kill", n = 9}) kill() end)
step(function() player().CurrentHealth = player().CurrentHealth - 20 end)
wait(.3)
step(function() equal(J.have, 1, "without that rule nothing happens") player().CurrentHealth = player().MaxHealth
  try({kind = "kill", n = 4, within = 2}) kill() kill() equal(J.have, 2, "two within two seconds") end)
wait(1.3)
step(function() kill() equal(J.have, 3, "three within two seconds") end)
wait(1.2)
step(function() equal(J.have, 1, "the old ones run out") try({kind = "kill", n = 9, streak = 1}) kill() end)
wait(.6)
step(function() kill() equal(J.have, 2, "a streak goes on") end)
wait(1.4)
step(function() equal(J.have, 0, "a pause ends it") end)
-- firing: real shots with real weapons
step(function() player():SR_SpawnWeaponBP(M.WEAPON.Pistol, 0, 0, 30, 30, 0) player():SR_SpawnWeaponBP(M.WEAPON.BaseballBat, 1, 0, 1, 1, 0) end)
wait(.6)
step(function() M.horde(2, {min = 300, max = 420}) end)
wait_for(function() return #M.living() >= 1 end, 12, "somebody to shoot at")
step(function() try({kind = "kill", n = 9, quiet = true}) kill{class = {}} equal(J.have, 1, "quiet: one so far") zc_shoot(0, M.living()[1]) end)
wait(.4)
step(function() equal(J.have, 0, "a real shot is heard") try({kind = "survive", n = 60, only = "melee"}) end)
wait(1)
step(function() check(J.have > .6, "time runs", J.have) M.jobs.t_x.before = J.have zc_shoot(1, M.living()[1] or player()) end)
wait(.4)
step(function() check(J.have > M.jobs.t_x.before, "a bat is allowed when only melee is allowed", J.have) zc_shoot(0, M.living()[1] or player()) end)
wait(.15)
step(function() check(J.have < .5, "a pistol shot starts it over", J.have) kill() equal(J.have < .5, true, "still starting over") zc_quiet(true)
  try({kind = "kill", n = 9, only = "melee"}) kill{class = {pistol = true}} kill{class = {melee = true}} equal(J.have, 1, "only melee kills count when only melee is allowed") end)

-- time
step(function() try({kind = "survive", n = 2}) end)
wait(1)
step(function() check(J.have > .7 and J.have < 1.4, "about one second survived", J.have) equal(done.t_x > 0, true) done.t_x = 0 end)
wait(1.5)
step(function() equal(done.t_x, 1, "two seconds survived: done") try({kind = "survive", n = 60, moving = .7}) end)
wait(1.6)
step(function() check(J.have < .9, "standing still starts it over", J.have) end)
local back = 1
for _ = 1, 8 do step(function() local l = M.my_pos() back = -back go({X = l.X + 60 * back, Y = l.Y, Z = l.Z}, 0) end) wait(.2) end
step(function() check(J.have > 1.2, "moving keeps it going", J.have) end)
-- numbers of the game
step(function() try({kind = "run", n = 100}) end)
step(function() local l = M.my_pos() go({X = l.X + 200, Y = l.Y, Z = l.Z}, 0) end) wait(.2)
step(function() near(J.have, 2, .3, "200 units are 2 meters") local l = M.my_pos() go({X = l.X - 900, Y = l.Y, Z = l.Z}, 0) end) wait(.2)
step(function() near(J.have, 2, .3, "being carried away is not running") local l = M.my_pos() go({X = l.X + 700, Y = l.Y, Z = l.Z}, 0) try({kind = "earn", n = 500}) gi().MoneyThisRun = gi().MoneyThisRun + 120 end) wait(.2)
step(function() near(J.have, 120, .1, "picked-up money counts") gi().SavedMoney = (gi().SavedMoney or 0) try({kind = "crates", n = 2}) gi().TotalBoxesOpened = gi().TotalBoxesOpened + 1 end) wait(.2)
step(function() equal(J.have, 1, "an opened crate counts") try({kind = "barrels", n = 3}) barrel = zcore.maps.place("ExplosiveBarrel", zc_ahead(900, 0), 0) end) wait(.3)
step(function() player():SR_KillProp(barrel) end) wait(.4)
step(function() equal(J.have, 1, "a barrel counts") M.tell("prop", "BP_Crate_C") equal(J.have, 1, "a wooden crate is no barrel")
  local g = mode() local was = g.DifficultyLevel
  g.DifficultyLevel = 5 try({kind = "level", n = 7}) M.tell("difficulty", 6) equal(J.have, 6, "threat 6 shows") equal(J.over or false, false, "not there yet") done.t_x = 0 M.tell("difficulty", 7) equal(done.t_x, 1, "threat 7: done")
  g.DifficultyLevel = 9 done.t_x = 0 try({kind = "level", n = 7}) equal(done.t_x, 0, "already being there does not count at once") M.tell("difficulty", 10) equal(done.t_x, 1, "one more level does") g.DifficultyLevel = was
  try({kind = "kill", n = 9}, {map = "nowhere"}) end)
step(function() check(not J, "a job for a map that does not exist cannot be running", J and J.id) M.jobs.t_x.map = nil end)

---------------------------------------------------------------- taking, giving up, three at a time, needs
step(function()
  T.checks[#T.checks-1].ok = true -- (the take() above has to fail: hidden)
  for _, id in ipairs(M.active()) do M.give_up(id) end
  local s = M.saved() s.done = {}
  equal(M.state("jobs_gus2"), "hidden", "the second note waits for the first") equal(M.state("jobs_gus1"), "open", "the first one is on the board") equal(M.state("jobs_bonkers2"), "hidden", "no carnival, no carnival job")
  check(M.take("jobs_gus1") and M.take("jobs_bob1") and M.take("jobs_kiki1"), "three jobs") local ok, why = M.take("jobs_mabel4") check(not ok and why == "full", "but not four", why) check(not M.take("jobs_gus1"), "nor the same one twice")
  check(M.give_up("jobs_bob1"), "give one up") check(not M.give_up("jobs_bob1"), "only once") equal(M.state("jobs_bob1"), "open", "it is back on the board") check(M.take("jobs_mabel4"), "now there is room")
  for _, id in ipairs(M.active()) do M.give_up(id) end
  s.done.jobs_gus1 = 1 equal(M.state("jobs_gus2"), "open", "the next note appears") equal(M.state("jobs_gus1"), "done", "a finished job is gone") equal(M.state("jobs_pest"), "hidden", "Pest Control needs two jobs") s.done.jobs_rex1 = 1 equal(M.state("jobs_pest"), "open", "now it shows")
end)

---------------------------------------------------------------- every single job: take it, give it up, take it again, finish it
local count = {n = 0}
local solve = {}
function solve.kill(j, g) for _ = 1, g.n - math.floor(j.have) do kill{type = type(g.type) == "table" and g.type[1] or g.type or "Basic", base = g.type and zcore.zombies.types[g.type] and "Basic" or nil, style = g.style or "normal", class = {[g.weapon or g.only or "automatic"] = true}, boss = g.boss, dist = g.close and g.close - 20 or g.far and g.far + 20 or 400} end end
function solve.survive(j, g) M.tell("walk", 10) j:add(g.n) end
function solve.run(j, g) M.tell("walk", g.n * 100) end
function solve.earn(j, g) M.tell("cash", g.n) end
function solve.crates(j, g) M.tell("crate", 1) M.tell("crate", g.n - 1) end
function solve.barrels(j, g) for _ = 1, g.n do M.tell("prop", "BP_ExplosiveBarrel_C") end end
function solve.level(j, g) local m = mode() m.DifficultyLevel = g.n M.tell("difficulty", g.n) m.DifficultyLevel = 5 end
function solve.reach(j) go(j.data.at) end
function solve.collect(j, g)
  if g.drop and #j.data.out == 0 then for _ = 1, 4 do kill() end end
  for _, t in ipairs(j.data.out) do if t.ok() then go(t.pos) return end end
end
function solve.carry(j)
  local d = j.data
  if not d.held then go(d.cart.pos) return end
  local l, q = M.my_pos(), d.goal
  local r = M.dist(l, q)
  local s = math.min(320, r)
  if r > 1 then go({X = l.X + (q.X - l.X) / r * s, Y = l.Y + (q.Y - l.Y) / r * s, Z = q.Z}) else go({X = q.X + 100, Y = q.Y, Z = q.Z}) end
end
function solve.protect(j, g) if not j.data.on then go({X = j.data.at.X + 300, Y = j.data.at.Y, Z = j.data.at.Z}) else j:add(g.n) end end
function solve.target(j, g) if not j.data.rec then j.data.wait = 0 elseif j.data.rec.z.ZombieState == 2 and not j.data.rec.dead then zcore.zombies.kill(j.data.rec, g.style or "normal") end end
function solve.jobs_gang(j)
  j.data.wait = 0
  for _, e in ipairs(j.data.all) do if e.rec and not e.dead and not e.rec.dead and e.rec.z.ZombieState == 2 then zcore.zombies.kill(e.rec, "normal") end end
end
function solve.photo(j) local r = j.data.rec if not r then j.data.wait = 0 elseif r.z.ZombieState == 2 then local q = r.pos() go({X = q.X - 260, Y = q.Y, Z = q.Z}, 0) player():K2_SetActorRotation({Pitch = 0, Yaw = 0, Roll = 0}, false) M.kinds.photo.action(j, j.goal) end end
function solve.hunt(j) go({X = j.data.at.X, Y = j.data.at.Y, Z = j.data.at.Z}) end
function solve.jobs(j, g) for i = 1, g.n do local id = M.list[i] if id ~= j.id then M.saved().done[id] = 1 end end M.saved().done.jobs_pest = 1 bus.emit("job_done", "jobs_pest") end
function solve.custom(j) player().CharacterMovement.Velocity = {X = -500, Y = 0, Z = 0} player():K2_SetActorRotation({Pitch = 0, Yaw = 180, Roll = 0}, false) local l = M.my_pos() j.data.next = 0 kill{style = "explode", dist = 500, pos = {X = l.X + 500, Y = l.Y, Z = l.Z}} end
local home
local function whole(id)
  step(function()
    home = home or M.my_pos()
    go(home, 0)
    zc_quiet(true)
    for _, a in ipairs(M.active()) do M.give_up(a) end
    local s = M.saved()
    s.done = {}
    for _, x in ipairs(M.list) do s.done[x] = x ~= id and x ~= "t_x" and 1 or nil end
    if M.jobs[id].goal and M.jobs[id].goal.kind == "jobs" then s.done = {} for i = 1, 5 do s.done[M.list[i]] = 1 end s.done.jobs_month = id ~= "jobs_month" and 1 or nil end
    if M.jobs[id].map then M.jobs[id].map, M.jobs[id].was = nil, M.jobs[id].map end -- those maps are other people's; the job itself is tested here
    equal(M.state(id), "open", id .. " is on the board") check(M.take(id), id .. ": take") check(M.run[id] and M.run[id].live, id .. ": runs") check(#M.goal_text(M.jobs[id].steps[1]) > 8, id .. ": says what to do")
  end)
  wait(.25)
  step(function()
    check(M.give_up(id), id .. ": give up") check(not M.run[id], id .. ": stopped") equal(M.state(id), "open", id .. ": back on the board")
    done[id] = 0
    check(M.take(id), id .. ": take again")
  end)
  local t0, next_at
  wait_for(function()
    t0 = t0 or os.clock()
    if done[id] > 0 then return true end
    if os.clock() - t0 > 24 then return true end
    if os.clock() < (next_at or 0) then return false end
    next_at = os.clock() + .12
    local j = M.run[id]
    if j and j.live then player().CurrentHealth = player().MaxHealth local ok, e = pcall(solve[j.goal.kind], j, j.goal) if not ok then check(false, id .. ": solver", e) return true end end
    return false
  end, 30, id)
  step(function()
    count.n = count.n + 1
    equal(done[id], 1, id .. ": finished") check(not M.run[id], id .. ": nothing left running") equal(M.done(id), 1, id .. ": written down") equal(M.state(id), M.jobs[id].repeatable and "open" or "done", id .. ": state afterwards")
    if M.jobs[id].was then M.jobs[id].map = M.jobs[id].was end
  end)
end
step(function() for i = #M.list, 1, -1 do if M.list[i] == "t_x" then table.remove(M.list, i) end end M.jobs.t_x = nil GS:SetGlobalTimeDilation(player(), 3) end)
for _, id in ipairs({table.unpack(M.list)}) do whole(id) end
step(function() note("jobs tested", count.n) check(count.n >= 40, "at least 40 jobs") GS:SetGlobalTimeDilation(player(), 1) note("errors after all jobs", bus.errors) end)

---------------------------------------------------------------- pay, once, steps, daily
step(function()
  for _, a in ipairs(M.active()) do M.give_up(a) end
  local cash = zcore.money.get()
  M.saved().done = {}
  M.take("jobs_gus1") for _ = 1, 10 do kill{style = "burn"} end
  equal(zcore.money.get() - cash, 900, "the reward is paid")
  local names, bad = {}, {}
  for i = 1, 90 do local day = os.date("%Y-%m-%d", 1700000000 + i * 86400) local d = M.daily_job(day) names[d.name] = true local t = M.goal_text(d.goal) if #t < 8 or d.reward() < 1000 then bad[#bad+1] = day end end
  local n = 0 for _ in pairs(names) do n = n + 1 end
  check(#bad == 0, "90 daily specials are fine", bad) check(n >= 12, "and different", n)
  local a = M.daily_job("2026-05-01") M.daily_job("2026-05-02") local text = a.name .. a.text .. M.goal_text(a.goal)
  M.daily_job("2026-05-01") local b = M.daily_job("2026-05-01") equal(b.name .. b.text .. M.goal_text(b.goal), text, "the same all day")
  local today = "2026-05-01"
  local real = M.today
  M.today = function(s) return s == -1 and "2026-04-30" or today end
  M.saved().daily = {day = "", streak = 0}
  equal(M.state("daily"), "open", "today's special is on the board") check(M.take("daily"), "take it") check(M.finish("daily"), "finish it") equal(M.state("daily"), "done", "only once a day") equal(M.saved().daily.streak, 1, "one day in a row")
  today = "2026-05-02" M.today = function(s) return s == -1 and "2026-05-01" or today end
  equal(M.state("daily"), "open", "tomorrow there is a new one") M.take("daily") M.finish("daily") equal(M.saved().daily.streak, 2, "two days in a row")
  M.today = real
end)

---------------------------------------------------------------- progress survives a restart of everything
local file
step(function()
  for _, a in ipairs(M.active()) do M.give_up(a) end
  M.saved().done = {jobs_bob1 = 1, jobs_race = 3}
  M.take("jobs_gus1") for _ = 1, 4 do kill{style = "burn"} end
  M.take("jobs_kiki1") M.tell("walk", 5000)
  M.take("jobs_frank1")
  M.switch("glass_jaw", true) M.switch("disco", true)
  M.saved().owed = 321
  save.now()
  file = save.file
  mode().SpawningEnabled = true -- else nobody can tell that this is a mission
  zcore.stop()
  for k in pairs(package.loaded) do if k == "zcore" or k:find("^zcore%.") then package.loaded[k] = nil end end
  zcore = require("zcore") zcore.root = ZMOD .. "/mods/ZombievillePlus" zcore.fx.art = ZMOD .. "/art/fx"
  zcore.save.open(file) zcore.start()
  zcore.packs.load(zcore.root .. "/packs", "jobs")
  M, bus, save = zcore.missions, zcore.bus, zcore.save
  zombies, fx = zcore.zombies, zcore.fx
end)
wait_for(function() return M.started end, 12, "the new library notices the mission")
step(function() nurse() zc_quiet(true) end)
step(function()
  local ids = M.active() table.sort(ids)
  equal(table.concat(ids, " "), "jobs_frank1 jobs_gus1 jobs_kiki1", "the same jobs are active")
  equal(M.run.jobs_gus1 and M.run.jobs_gus1.have, 4, "four burned zombies are remembered") equal(M.run.jobs_kiki1 and math.floor(M.run.jobs_kiki1.have), 0, "a run in one mission starts over")
  equal(M.done("jobs_race"), 3, "finished jobs are remembered") check(M.is_on("glass_jaw") and M.is_on("disco") and not M.is_on("tiny"), "challenges are remembered") near(M.saved().owed, 321, 1, "the owed bonus is remembered")
  check(M.is_running("glass_jaw"), "and they run") near(M.multiplier(), 1.7, .001, "cash x1.7")
  local o = M.saved().owed gi().MoneyThisRun = gi().MoneyThisRun + 1000 M.t_owed = o end)
wait(.3)
step(function() near(M.saved().owed - M.t_owed, 700, 1, "70 percent more of 1000 is 700") for id in pairs(M.saved().mods) do M.switch(id, false) end for _, a in ipairs(M.active()) do M.give_up(a) end end)

---------------------------------------------------------------- every challenge: works, and cleans up
local function n2(v) return math.floor(v * 100 + .5) / 100 end
local function look() -- everything a challenge may touch
  local g, p, w = mode(), player(), FindFirstOf("WorldSettings")
  local c, sun, sky = p.CharacterMovement, FindFirstOf("DirectionalLight").LightComponent, FindFirstOf("SkyLight").LightComponent
  local s = {gravity = n2(c:GetGravityZ()), time = n2(GS:GetGlobalTimeDilation(p)), friction = n2(c.GroundFriction), brake = n2(c.BrakingDecelerationWalking), push = n2(c.MaxAcceleration), speed = n2(c.MaxWalkSpeed),
    crates = tostring(g.CrateSpawningEnabled) .. g.CrateSpawnMax, climb = n2(g.TimeBetweenDifficultyIncreases), boss = g.BossRequirementRange.X .. "/" .. g.BossRequirementRange.Y .. "/" .. g.BossMinDifficulty, sun = n2(sun.Intensity), sky = n2(sky.Intensity),
    fog = n2(FindFirstOf("ExponentialHeightFog").Component.FogDensity * 100), max = n2(p.MaxHealth), every = zcore.bosses.every[1], lamps = #(FindAllOf("PointLight") or {})}
  local t = {} g.SpawningTable:ForEach(function(k, v) t[#t+1] = k:get() .. "=" .. v:get():GetFName():ToString() end) table.sort(t) s.table = table.concat(t, " ")
  local heads, small = 0, 0
  for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.Mesh.bHiddenInGame then heads = heads + 1 end if z:GetActorScale3D().X < .75 then small = small + 1 end end
  s.hidden, s.small, s.posed = heads, small, #(FindAllOf("PoseableMeshComponent") or {})
  return s
end
local before
local function sweep() StaticFindObject("/Script/Engine.Default__KismetSystemLibrary"):CollectGarbage() end -- what was destroyed must really be gone before anybody counts
local function again(list) -- start the mission again with these challenges
  bus.emit("mission_end") bus.in_mission = true
  for id in pairs(M.saved().mods) do M.saved().mods[id] = nil end
  for _, id in ipairs(list) do M.switch(id, true) end
  bus.emit("mission")
end
local function same(name)
  local now, diff = look(), {}
  for k, v in pairs(before) do if now[k] ~= v then diff[#diff+1] = k .. ": " .. tostring(v) .. " -> " .. tostring(now[k]) end end
  check(#diff == 0, name .. " puts everything back", words(diff))
end
local function on(id) for _, m in ipairs(M.on_now) do if m.id == id then return m end end return {data = {}} end
local works = {
  glass_jaw = function() return player().CurrentHealth <= player().MaxHealth * .25 + 1, player().CurrentHealth end,
  big_head = function() return #(FindAllOf("PoseableMeshComponent") or {}) > 0 end,
  fast_food = function() local n = 0 mode().SpawningTable:ForEach(function(k, v) if k:get() ~= 1 then n = n + v:get():GetFloatValue(5) end end) return n == 0, n end,
  low_gravity = function() return player().CharacterMovement:GetGravityZ() > -200, player().CharacterMovement:GetGravityZ() end,
  lights_out = function() return FindFirstOf("DirectionalLight").LightComponent.Intensity == 0 end,
  double_trouble = function() return #M.living() >= 7, #M.living() end,
  floor_lava = function() local n = 0 for _, m in ipairs(M.on_now) do n = n + #(m.data.pools or {}) end return n > 0, n end,
  roulette = function() for _, m in ipairs(M.on_now) do if m.id == "roulette" then return m.data.name ~= nil and #player().EquippedWeapons > 0, m.data.name end end end,
  slippery = function() return player().CharacterMovement.GroundFriction < 1 end, speed_freak = function() return n2(GS:GetGlobalTimeDilation(player())) == 1.3 end,
  boom_town = function() for _, m in ipairs(M.on_now) do if m.id == "boom_town" then return m.data.busy ~= nil, m.data.busy end end end,
  tiny = function() for _, z in ipairs(M.living()) do if z:GetActorScale3D().X < .75 then return true end end end, no_crates = function() return mode().CrateSpawnMax == 0 and not mode().CrateSpawningEnabled end,
  extra_spicy = function() return mode().TimeBetweenDifficultyIncreases < 40 and mode().DifficultyLevel >= before.level + 3, mode().DifficultyLevel end,
  boss_rush = function() return mode().BossRequirementRange.Y == 14 and zcore.bosses.every[1] == 90 end, vampire = function() return player().CurrentHealth < player().MaxHealth - 1, player().CurrentHealth end, disco = function() return #(FindAllOf("PointLight") or {}) >= before.lamps + 4 end}
step(function() bus.emit("mission_end") bus.in_mission = true zc_quiet(true) zcore.maps.light() player().CurrentHealth = player().MaxHealth sweep() end) -- the two from above end with their mission
wait(1)
step(function() SAFE = .24 before = look() before.level = mode().DifficultyLevel note("before", before) end)
for _, id in ipairs(M.mod_list) do
  step(function() zc_quiet(true) mode().DifficultyLevel = before.level player().CurrentHealth = player().MaxHealth again({id}) end)
  wait(1.2)
  step(function() check(M.is_running(id), id .. " runs") if id ~= "roulette" then M.horde(5, {min = 450, max = 700}) else on(id).data.t = 0 end if id == "vampire" then on(id).data.rest = 0 end if id == "floor_lava" then on(id).data.next = 0 end end)
  wait(id == "roulette" and 1 or 2.8)
  if id == "boom_town" then step(function() local z = M.living()[1] if z then slay(z, "normal") end end) wait(.3) end
  step(function() local ok, got = works[id]() check(ok, id .. " works", got) end)
  if id == "boom_town" then wait(1.2) end
  step(function() bus.emit("mission_end") bus.in_mission = true zc_quiet(true) mode().DifficultyLevel = before.level sweep() end)
  wait(.5)
  step(function() before.level, M.lv = nil, before.level same(id) before.level = M.lv equal(#M.on_now, 0, id .. " is over") end)
end
-- all of them together, with a fight
step(function() again(M.mod_list) end)
wait(1.2)
step(function() equal(#M.on_now, #M.mod_list, "all at once") check(M.multiplier() > 7, "that pays", M.multiplier()) god(true) M.horde(9) end)
wait(3)
for _ = 1, 5 do step(function() for i, z in ipairs(M.living()) do if i <= 2 then slay(z, "normal") end end M.horde(2) end) wait(.7) end
step(function() god(false) bus.emit("mission_end") bus.in_mission = true zc_quiet(true) mode().DifficultyLevel = before.level end)
wait(1)
step(sweep)
wait(.5)
step(function() before.level = nil same("everything together") for id in pairs(M.saved().mods) do M.switch(id, false) end end)
step(function() equal(words(bus.errors), "", "no errors in any handler") end)
