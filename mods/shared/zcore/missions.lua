-- zcore.missions: jobs (quests) and challenges. Any pack can add some; they show up on the JOBS board in town by themselves.
--
--   missions.person("gus", {name = "Gus", icon = pack.art("faces/gus.png"), color = {.8, .3, .1}})     who hands out jobs
--   missions.define("jobs_barbecue", {
--     name = "Light the Grill", giver = "gus", text = "The note on the board. Funny, two to five short sentences.",
--     goal = {kind = "kill", style = "burn", n = 10},      one goal, OR  steps = {goal, goal, ...}  one after the other
--     thanks = "What the giver says afterwards.", reward = 800,
--     needs = "other_job",     hidden until that is done; also {"a", "b"}, {done = 10} (any ten jobs), function() return true end
--     map = "carnevil",        only counts on this map, and the job hides while no pack brings the map ("old" = the game's own)
--     mods = {"lights_out"},   challenges that are switched on by themselves while the job is active
--     lend = "Flamethrower",   a weapon lies next to the landing spot (names: Exodus_enums.hpp, EBaseWeapon)
--     repeatable = true, stars = 1..5 (how hard), wanted = true (goes to the WANTED page), icon = "...png",
--     on_start = function(job) end, on_tick = function(job, dt) end, on_stop = , on_done = , on_event = function(job, event, ...) end})
--
-- GOALS THAT NEED NO CODE. `n` = how many. Every goal may have track = "short text (29 letters)" and these limits:
--     once = true      all in one mission                    level = 7        counts only at threat level 7 or higher
--     unhurt = true    getting hurt starts it over           only = "melee"   using another kind of weapon starts it over
--     moving = 1.5     standing still longer starts it over  quiet = true     firing anything starts it over
--   {kind="kill", n=, type="Slow", weapon="melee", style="burn", boss=true, within=6, streak=3, close=250, far=900, test=function(k) end}
--         type: Basic Fast Slow Spitter Boomer or a name from zombies.define; weapon: melee pistol shotgun explosive automatic elemental
--         precision, or barrel; style: normal burn explode axe freeze energy volley; each may be a list. within = all inside so many
--         seconds, streak = never more than so many seconds between two. k = {type, base, class, style, boss, dist, pos, rec, level}
--   {kind="survive", n=180}  seconds          {kind="run", n=2000}  meters          {kind="level", n=10}  reach a threat level
--   {kind="earn", n=5000}  picked-up cash     {kind="crates", n=5}                  {kind="barrels", n=8}  barrels blown up
--   {kind="reach", n=6, time=20}              flags to run to, one after the other, so many seconds for each
--   {kind="collect", n=8, part="LawnGnome"}   things that stand around; walk into them. model = "file", show = 2 (at a time),
--         make = function(job, at) return thing end, near = {500, 1500}, drop = .4 (zombies drop them instead, with this chance), fx = "stars", say = "Smashed!", keep = 20 (seconds)
--   {kind="carry", what="the generator", model=, from={500,900}, to={1500,2600}, slow=.7, horde=2}    pull it there on a rope
--   {kind="protect", n=120, what="the truck", model=, hp=100, share=.6}    zombies go for it instead of you
--   {kind="target", zombie="jobs_pete", after=20, name="Stinky Pete", flees=true, friends=3, lost="..."}   a named one appears; kill it
--   {kind="photo", of="boss" or a type or function(z, rec), n=1}    press F near it
--   {kind="hunt", n=1, what="treasure"}       hidden; only "cold, warm, hot" helps. Stand on it to dig
--   {kind="jobs", n=20}                       finish so many jobs
--   {kind="custom", n=1, start=function(job, goal) end, tick=, stop=, kill=function(job, goal, k), hurt=, fire=, ...}    everything yourself
--   missions.kind("name", {start=, tick=, stop=, kill=, ...})    a new kind for everybody
-- job: job:add(n) job:set(n) job:reset("why") job:finish() job.data (yours, gone after the mission) job.have job.want job:own(thing)
--
-- CHALLENGES: missions.modifier("glass_jaw", {name=, text=, bonus=.6 (+60% cash), on=function(m) end, off=function(m) end, tick=, kill=, spawn=})
--   missions.multiplier()   missions.switch("glass_jaw", true)   missions.is_on("glass_jaw")   The extra cash is paid out back in town.
-- DAILY: missions.daily(function(day, roll) return {name=, goal=...} end)    one job a day, roll(n) = the same dice all day
--
-- FOR YOUR OWN CODE: goal_text(goal) the goal in words   take(id) give_up(id) state(id) active() available() finish(id)
--   missions.spot{from=, min=, max=}    a free place people can walk to      missions.ground(x, y)   height there, nil = something is in the way
--   missions.thing{model= or part=, at=, yaw=, scale=, spin=, bob=} -> t     t.move(pos, yaw) t.remove()
--   missions.point("id", pos or nil)    an arrow at the player's feet points there     missions.mark("id", pos or nil, radius)   ring on the ground
--   missions.lure(zombie, pos or function(z) or nil)     that zombie walks there instead of chasing the player
--   missions.horde(n, {type=, min=, max=, level=})       zombies climb out around the player
--   missions.living()   every zombie up and about       missions.sound("Applause/NewRecord_Meta")   missions.lend("Cryogun")
-- Events on the bus: job_taken(id) job_step(id) job_done(id) job_given_up(id) player_hurt(amount)
local M = {jobs = {}, list = {}, kinds = {}, people = {}, mods = {}, mod_list = {}, run = {}, on_now = {}, lent = {}, MAX = 3, SHOW = 6}
local B, S, H = require("zcore.bus"), require("zcore.save"), require("zcore.hooks")
local UEHelpers = require("UEHelpers")
local KMath = StaticFindObject("/Script/Engine.Default__KismetMathLibrary")
local KSL = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
local GS = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local rnd, floor, sqrt, min, max, cos, sin = math.random, math.floor, math.sqrt, math.min, math.max, math.cos, math.sin
local function lib(n) return require("zcore." .. n) end
local function me() return UEHelpers.GetPlayer() end
local function mode() return UEHelpers.GetGameModeBase() end
local function my_pos() local l = me():K2_GetActorLocation() return {X = l.X, Y = l.Y, Z = l.Z} end
local function dist(a, b) return sqrt((a.X - b.X) ^ 2 + (a.Y - b.Y) ^ 2) end
local function range(v, a, b) if type(v) == "table" then return v[1], v[2] end return a, b end
local function any(v, f) if type(v) ~= "table" then return f(v) end for _, x in ipairs(v) do if f(x) then return true end end return false end
M.dist, M.my_pos = dist, my_pos
local gi
local function game() if not (gi and gi:IsValid()) then gi = FindFirstOf("BP_MyGameInstance_Steam_C") end return gi and gi:IsValid() and gi or nil end

local book, book_of
local function saved()
  if book_of ~= S.data or not book then book = S.get("missions", {active = {}, done = {}, seen = {}, mods = {}, daily = {day = "", streak = 0}, owed = 0}) book_of = S.data end
  return book
end
M.saved = saved

---------------------------------------------------------------- jobs: defining, taking, giving up
function M.person(id, p) p.id = id M.people[id] = p return p end
function M.kind(name, k) k.name = name M.kinds[name] = k return k end
local function check(id, d)
  d.id, d.steps = id, d.steps or {d.goal}
  assert(#d.steps > 0, id .. ": a job needs a goal")
  assert(type(d.name) == "string" and type(d.text) == "string", id .. ": a job needs a name and a text")
  for i, g in ipairs(d.steps) do
    assert(M.kinds[g.kind], id .. ": there is no goal called " .. tostring(g.kind))
    if g.kind == "survive" or g.kind == "target" or g.kind == "protect" or g.kind == "level" or g.kind == "earn" or g.kind == "run" then if g.once == nil then g.once = true end end
    g.n, g.step = g.n or 1, i
  end
  d.reward = d.reward or 0
  return d
end
function M.define(id, d)
  check(id, d)
  if not M.jobs[id] then M.list[#M.list+1] = id end
  d.owner = B.owner or "core"
  M.jobs[id] = d
  return d
end
local function find(id) for i, a in ipairs(saved().active) do if a.id == id then return a, i end end end
function M.job(id) -- the definition; the daily special is made fresh from its date
  if id == "daily" then local a = find("daily") return M.daily_job(a and a.day) end
  return M.jobs[id]
end
function M.done(id) return saved().done[id] or 0 end
function M.done_count() local n = 0 for id in pairs(saved().done) do if M.jobs[id] then n = n + 1 end end return n end
local function met(need)
  if need == nil then return true end
  if type(need) == "function" then return need() and true or false end
  if type(need) == "string" then return M.done(need) > 0 end
  if need.done and M.done_count() < need.done then return false end
  for _, id in ipairs(need) do if M.done(id) == 0 then return false end end
  return true
end
-- state(id): "active", "done", "open" (on the board) or "hidden"
function M.state(id)
  local d = M.job(id)
  if not d then return "hidden" end
  if find(id) then return "active" end
  if id == "daily" then return saved().daily.day == M.today() and "done" or "open" end
  if M.done(id) > 0 and not d.repeatable then return "done" end
  if d.map and d.map ~= "old" and not lib("maps").defs[d.map] then return "hidden" end
  return met(d.needs) and "open" or "hidden"
end
function M.active() local l = {} for _, a in ipairs(saved().active) do if M.job(a.id) then l[#l+1] = a.id end end return l end
function M.available() local l = {} for _, id in ipairs(M.list) do if M.state(id) == "open" then l[#l+1] = id end end return l end

local begin, finish_all
function M.take(id)
  local st = M.state(id)
  if st ~= "open" then return false, st end
  if #M.active() >= M.MAX then return false, "full" end
  local a = {id = id, step = 1, have = 0}
  if id == "daily" then a.day = M.today() end
  table.insert(saved().active, a)
  S.soon()
  B.emit("job_taken", id)
  if M.started then begin(a) end
  return true
end
local function shut(job)
  if not job then return end
  if job.live then job.live = false if job.kind.stop then B.guard(job, "stop", job.kind.stop, job, job.goal) end if job.def.on_stop then B.guard(job, "on_stop", job.def.on_stop, job) end end
  for _, t in ipairs(job.owned) do if job.won and type(t) == "table" and t.stays then t.spin, t.bob = nil, nil elseif type(t) == "function" then B.guard(job, "clean up", t) elseif t.remove then B.guard(job, "clean up", t.remove) end end
  job.owned = {}
  M.point("job_" .. job.id) M.mark("job_" .. job.id)
end
local function take_off(id)
  local job = M.run[id]
  M.run[id] = nil
  if job then shut(job) lib("ui").untrack("job_" .. id, false) end
  local _, i = find(id)
  if i then table.remove(saved().active, i) end
  S.soon()
end
function M.give_up(id)
  if not find(id) then return false end
  take_off(id)
  B.emit("job_given_up", id)
  return true
end

---------------------------------------------------------------- one job while it is running
local J = {}
J.__index = J
function J:own(t) self.owned[#self.owned+1] = t return t end
function J:label()
  local g = self.goal
  if self.flash and self.flash.till > B.now then return self.flash.text end
  local t = self.text or g.track or (self.kind.label and self.kind.label(g)) or self.def.name
  return type(t) == "function" and t(self) or t
end
function J:show(stay)
  if not self.live and not self.over then return end
  local f = self.kind.shown
  if f then local v = f(self) lib("ui").track("job_" .. self.id, self:label(), v, v and 100) -- nil: just the words, no bar yet
  elseif self.want <= 1 then lib("ui").track("job_" .. self.id, self:label())
  else lib("ui").track("job_" .. self.id, self:label(), self.have, self.want) end
  self.hide_at = (stay or self.goal.stay or self.kind.stay) and math.huge or B.now + M.SHOW
  self.visible = true
end
function J:say(text, secs) self.flash = {text = text, till = B.now + (secs or 2)} self:show() end
function J:set(n)
  if self.over or not self.live then return end
  n = max(0, min(n, self.want))
  if n == self.have then return end
  local shown = floor(n) ~= floor(self.have)
  self.have = n
  if not self.goal.once then self.sv.have = n S.soon() end
  if n > (self.sv.best or 0) then self.sv.best = floor(n) end
  if shown then self:show() end
  if n >= self.want then self:finish() end
end
function J:add(n) self:set(self.have + (n or 1)) end
function J:reset(why)
  if self.over or not self.live or self.have <= 0 then return end
  local much = self.have >= self.want * .1
  self:set(0)
  if self.kind.reset then self.kind.reset(self, self.goal) end
  if why and much then self:say(why) end
end
-- again(why, seconds): this try failed; the goal starts over in the same mission
function J:again(why, secs)
  if self.over or not self.live then return end
  shut(self)
  self.have = 0 if not self.goal.once then self.sv.have = 0 end
  self.live, self.wait = false, secs or 5
  if why then lib("ui").toast(self.def.name, why, {color = lib("ui").RED, icon = M.icon(self.def), seconds = 3.5}) M.sound("Interface/Interface_Fail_Meta") end
  lib("ui").untrack("job_" .. self.id, false) self.visible = false
  B.after(self.wait, function() if M.run[self.id] == self and not self.over and B.in_mission then self:open() end end)
end
function J:finish()
  if self.over then return end
  self.have = self.want
  self:show()
  self.won = true
  shut(self)
  self.over = true
  lib("ui").untrack("job_" .. self.id, true)
  local sv, d = self.sv, self.def
  if self.goal.on_done then B.guard(self, "on_done", self.goal.on_done, self) end
  if sv.step < #d.steps then
    sv.step, sv.have, sv.best = sv.step + 1, 0, nil
    S.soon()
    B.emit("job_step", self.id)
    local nx = d.steps[sv.step]
    lib("ui").toast(self.goal.say_done or "Nice work!", nx.say or ("Next: " .. (nx.track or d.name)), {icon = M.icon(d), color = lib("ui").GOLD, seconds = 4})
    M.sound("Applause/newrecordtoast")
    M.run[self.id] = nil
    B.after(1.6, function() if M.started and find(self.id) == sv and not M.run[self.id] then begin(sv) end end)
    return
  end
  M.finish(self.id)
end
function M.icon(d) return d.icon or d.giver and M.people[d.giver] and M.people[d.giver].icon or nil end
local function brief(t, n) -- as many whole sentences as fit into a toast; all of it stands on the DONE page
  if #t <= n then return t end
  local cut
  for i in t:gmatch("[.!?]()") do if i - 1 <= n then cut = i - 1 end end
  return cut and t:sub(1, cut) or t:sub(1, n - 3) .. "..."
end
-- finish(id): done! Pays out and celebrates. Called by itself; use it only for jobs that end in some other way.
function M.finish(id)
  local d, a = M.job(id), find(id)
  if not (d and a) then return false end
  local s, ui, money = saved(), lib("ui"), lib("money")
  local first = M.done(id) == 0
  take_off(id)
  local pay = type(d.reward) == "function" and d.reward() or d.reward
  if id == "daily" then
    s.daily.streak = s.daily.last == M.today(-1) and s.daily.streak + 1 or 1
    s.daily.day, s.daily.last = M.today(), M.today()
    if a.day ~= M.today() then s.daily.day = a.day end
  else s.done[id] = M.done(id) + 1 end
  if pay > 0 then money.add(pay) end
  S.now()
  ui.toast(d.name .. ": DONE!", (pay > 0 and money.text(pay) .. "   " or "") .. brief(d.thanks or "Thanks!", pay > 0 and 44 or 54), {icon = M.icon(d), color = ui.GREEN, seconds = 6})
  M.sound("Applause/NewRecord_Meta") M.sound("Money/Money_Large_Meta")
  if B.in_mission then lib("fx").burst(my_pos(), {preset = "stars", count = 26, up = 2, lift = 40}) end
  if d.on_done then B.guard({owner = d.owner}, "on_done", d.on_done, first) end
  B.emit("job_done", id)
  return true
end

function J:open()
  local d = self.def
  if d.map and lib("maps").here() ~= d.map then self.text = nil return false end
  self.live = true
  self.data = {}
  if self.kind.start then B.guard(self, "start", self.kind.start, self, self.goal) end
  if self.live and d.on_start then B.guard(self, "on_start", d.on_start, self) end
  if self.live then self:show() end
  return true
end
begin = function(sv)
  local d = M.job(sv.id)
  if not d or M.run[sv.id] then return end
  local g = d.steps[sv.step] or d.steps[#d.steps]
  if g.once then sv.have = 0 end
  local job = setmetatable({id = sv.id, def = d, sv = sv, goal = g, kind = M.kinds[g.kind], have = sv.have or 0, want = g.n, owned = {}, data = {}, owner = d.owner}, J)
  M.run[sv.id] = job
  job:open()
  if d.lend and M.lent[sv.id] ~= B.mission_no then M.lent[sv.id] = B.mission_no M.lend(d.lend) end
end
finish_all = function()
  for id, job in pairs(M.run) do
    shut(job)
    if job.goal.once then job.sv.have = 0 end
    lib("ui").untrack("job_" .. id, false)
  end
  M.run = {}
  S.soon()
end
-- send an event to every running job whose goal cares about it
local function counts(job)
  local g = job.goal
  if not job.live or job.over then return false end
  if g.level and mode().DifficultyLevel < g.level then return false end
  if job.def.map and lib("maps").here() ~= job.def.map then return false end
  return true
end
local function tell(event, ...)
  local l = {}
  for _, job in pairs(M.run) do l[#l+1] = job end
  for _, job in ipairs(l) do
    if counts(job) then
      local g, f = job.goal, job.kind[event] or (job.goal.kind == "custom" and job.goal[event])
      if f then B.guard(job, event, f, job, g, ...) end
      if job.live and job.def.on_event then B.guard(job, event, job.def.on_event, job, event, ...) end
    end
  end
end
M.tell = tell

---------------------------------------------------------------- what the player does
-- The game counts kills per kind of weapon right after each kill, so a kill is judged one moment later (next kill or next frame).
local CLASS = {melee = "TotalMeleeKills", pistol = "TotalPistolKills", automatic = "TotalAutomaticKills", shotgun = "TotalShotgunKills",
  explosive = "TotalExplosiveKills", elemental = "TotalElementalKills", precision = "TotalPrecisionKills"}
local TAGS = {"melee", "pistol", "shotgun", "explosive", "automatic", "elemental", "precision"}
local now = {} -- the game's counters as last seen
local pending, last_prop, health, boxes, cash, still, last_at
local function judge()
  local g, k = game(), pending
  if not g then pending = nil return end
  local seen
  for c, field in pairs(CLASS) do
    local v = g[field]
    if now[c] and v > now[c] and k then k.class[c] = true seen = true end
    now[c] = v
  end
  if not k then return end
  pending = nil
  k.own = seen or false
  if not seen and k.style == "explode" and last_prop and B.now - last_prop.t < .4 and dist(last_prop, k.pos) < 480 then k.class.barrel = true end
  if B.in_mission and not me().IsDead then tell("kill", k) for _, m in ipairs(M.on_now) do if m.def.kill then B.guard(m, "kill", m.def.kill, m, k) end end end
end
local function on_kill(rec, style)
  judge()
  local z = rec.z
  if not (z and z:IsValid()) then return end
  local q = z:K2_GetActorLocation()
  local pos = {X = q.X, Y = q.Y, Z = q.Z}
  pending = {rec = rec, z = z, type = rec.type, base = rec.def and rec.def.base or rec.type, style = style or "normal", class = {}, boss = rec.boss or z.IsMiniBoss or false,
    pos = pos, dist = dist(pos, my_pos()), level = mode().DifficultyLevel, t = B.now}
end
local function tags_of(slot)
  local p = me()
  local w = p.EquippedWeapons[slot + 1]
  local t = {}
  if w and w:IsValid() then for i = 1, #w.WeaponTags do local n = w.WeaponTags[i] if TAGS[n] then t[TAGS[n]] = true end if n == 10 then t.support = true end end end
  return t
end
local function broken(job, why) if job.have > 0 then job:reset(why) end end
local function on_fire(slot, melee)
  if not B.in_mission then return end
  local t = tags_of(slot)
  if melee then t.melee = true end
  if t.support then return end
  for _, job in pairs(M.run) do
    local g = job.goal
    if counts(job) then
      if g.quiet then broken(job, "Too loud! Start over") end
      if g.only and not any(g.only, function(o) return t[o] end) then broken(job, "Only " .. (type(g.only) == "table" and g.only[1] or g.only) .. "! Start over") end
    end
  end
  tell("fire", t)
end
local function on_hurt(n)
  B.emit("player_hurt", n)
  for _, job in pairs(M.run) do if counts(job) and job.goal.unhurt then broken(job, "Ouch! Start over") end end
  tell("hurt", n)
end
function M.saw_health(h) health = h end -- challenges that change the health themselves say so here
local t_slow = 0
local function step(dt)
  judge()
  if not B.in_mission or dt <= 0 then return end
  local p, g = me(), game()
  if not (p:IsValid() and g) then return end
  local at = my_pos()
  local h = p.CurrentHealth
  if health and h < health - .5 and not p.IsDead then on_hurt(health - h) end
  health = p.CurrentHealth
  local moved = last_at and dist(at, last_at) or 0
  last_at = at
  if moved > 400 then moved = 0 end -- carried by the helicopter
  still = moved / dt > 60 and 0 or (still or 0) + dt
  if moved > 0 then tell("walk", moved) end
  if g.TotalBoxesOpened ~= boxes then if boxes and g.TotalBoxesOpened > boxes then tell("crate", g.TotalBoxesOpened - boxes) end boxes = g.TotalBoxesOpened end
  local c = g.MoneyThisRun
  if c ~= cash then
    if cash and c > cash then
      tell("cash", c - cash)
      local x = M.multiplier() - 1
      if x > 0 then local s = saved() s.owed = s.owed + (c - cash) * x S.soon() end
    end
    cash = c
  end
  if p.IsDead then return end
  local l = {}
  for _, job in pairs(M.run) do l[#l+1] = job end
  for _, job in ipairs(l) do
    if job.live then
      if job.goal.moving and still > job.goal.moving then broken(job, "Keep moving! Start over") end
      if counts(job) then
        local f = job.kind.tick or job.goal.tick
        if f then B.guard(job, "tick", f, job, job.goal, dt) end
      end
      if job.live and job.def.on_tick then B.guard(job, "on_tick", job.def.on_tick, job, dt) end
      if job.visible and B.now > job.hide_at then job.visible = false lib("ui").untrack("job_" .. job.id, false) end
      if job.visible and job.flash and job.flash.till < B.now then job.flash = nil job:show() end
      if job.dead then shut(job) end
    end
  end
  for _, m in ipairs(M.on_now) do if m.def.tick then B.guard(m, "challenge", m.def.tick, m, dt) end end
end

---------------------------------------------------------------- places
local C0 = {R = 0, G = 0, B = 0, A = 0}
local function hit(a, b)
  local out = {}
  if not KSL:LineTraceSingle(me(), a, b, 0, false, {}, 0, out, true, C0, C0, 0) then return nil end
  return out.ImpactPoint, out.Distance
end
function M.ground(x, y, clear)
  local top
  local r = clear or 0
  for i = 0, r > 0 and 6 or 0 do
    local a = i * math.pi / 3
    local dx, dy = i == 0 and 0 or cos(a) * r, i == 0 and 0 or sin(a) * r
    local q = hit({X = x + dx, Y = y + dy, Z = 900}, {X = x + dx, Y = y + dy, Z = -300})
    if not q or q.Z > 32 or q.Z < -40 then return nil end
    if i == 0 then top = q.Z end
  end
  return top
end
-- can you walk there in a straight line? (nothing at knee or chest height)
function M.clear_line(a, b)
  return not hit({X = a.X, Y = a.Y, Z = 45}, {X = b.X, Y = b.Y, Z = 45}) and not hit({X = a.X, Y = a.Y, Z = 95}, {X = b.X, Y = b.Y, Z = 95})
end
-- A map with invisible walls: is the place (in tiles) inside them, a step away from the wall? Nothing may be put where nobody can walk.
local function within(line, c, r, margin)
  local inside, n = false, #line
  for i = 1, n do
    local a, b = line[i], line[i % n + 1]
    local ax, ay, dx, dy = a[1], a[2], b[1] - a[1], b[2] - a[2]
    if (ay > r) ~= (b[2] > r) and c < ax + (r - ay) / dy * dx then inside = not inside end
    local len = dx * dx + dy * dy
    local t = len > 0 and max(0, min(1, ((c - ax) * dx + (r - ay) * dy) / len)) or 0
    if (c - ax - dx * t) ^ 2 + (r - ay - dy * t) ^ 2 < margin * margin then return false end
  end
  return inside
end
function M.inside(x, y, margin)                              -- the same for a place in the world; true on maps without such walls
  local maps = lib("maps")
  local def = maps.here() ~= "old" and maps.live and maps.live.def
  local line = def and def.barriers and def.barriers[1]
  if not line then return true end
  local a, ox, oy = -math.rad(def.turn), x - maps.origin.X, y - maps.origin.Y
  local u, v = ox * cos(a) - oy * sin(a), ox * sin(a) + oy * cos(a)
  return within(line, v / maps.TILE + (def.w + 1) / 2, (def.h + 1) / 2 - u / maps.TILE, margin or .3)
end
function M.spot(o)
  o = o or {}
  local from, lo, hi, clear = o.from or my_pos(), o.min or 500, o.max or 1400, o.clear or 70
  local maps = lib("maps")
  local live = maps.live
  local function good(x, y)
    if o.away then for _, q in ipairs(o.away) do if dist(q, {X = x, Y = y}) < (o.apart or 350) then return nil end end end
    local d = sqrt((x - from.X) ^ 2 + (y - from.Y) ^ 2)
    if d < lo or d > hi then return nil end
    local z = M.ground(x, y, clear)
    return z and {X = x, Y = y, Z = z} or nil
  end
  if maps.here() ~= "old" and live then
    local def = live.def
    local line = def.barriers and def.barriers[1]
    for _ = 1, 90 do
      local c, r = 1 + rnd() * (def.w - 1), 1 + rnd() * (def.h - 1)
      local k = maps.cell(def, floor(c + .5), floor(r + .5))
      -- inside the walls; a map with ground of its own (the beach) has no tiles, its walls are all there is to go by
      if line and within(line, c, r, .3) and (k == " " or ("#=PE._,"):find(k, 1, true)) or not line and ("#=PE._,"):find(k, 1, true) then
        local w = maps.at(c, r)
        if not def.spot_ok or def.spot_ok(w.X, w.Y) then local q = good(w.X, w.Y) if q then return q end end
      end
    end
  else
    if hi <= 1100 then for _ = 1, 24 do                                     -- near: anywhere with nothing in between
      local a, d = rnd() * 6.283, lo + rnd() * (hi - lo)
      local q = good(from.X + cos(a) * d, from.Y + sin(a) * d)
      if q and M.clear_line(from, q) then return q end
    end end
    -- far: in front of the places where weapon crates can stand; the game's makers made sure people can get there
    local all = {}
    local crates = mode().CrateArray
    for i = 1, #crates do local c = crates[i] if c:IsValid() then
      for n = 1, #c.SpawnPositions do
        local v, w = c.SpawnPositions[n], c.SpawnRotations[n]
        local a = math.rad(w.Yaw + 90)
        local x, y = v.X + cos(a) * 210, v.Y + sin(a) * 210
        local d = sqrt((x - from.X) ^ 2 + (y - from.Y) ^ 2)
        if d >= lo and d <= hi then all[#all+1] = {x, y} end
      end
    end end
    for _ = 1, min(#all, 40) do local e = table.remove(all, rnd(#all)) local q = good(e[1], e[2]) if q then return q end end
  end
  if not o.last then return M.spot{from = from, min = lo * .5, max = hi * 1.5 + 200, clear = 40, last = true} end
  for _ = 1, 40 do local a = rnd() * 6.283 local x, y = from.X + cos(a) * 320, from.Y + sin(a) * 320 local z = M.inside(x, y) and M.ground(x, y) if z then return {X = x, Y = y, Z = z} end end
  return {X = from.X, Y = from.Y, Z = 0}
end

---------------------------------------------------------------- things in the world
local things = {}
function M.thing(o)
  local t = {pos = {X = o.at.X, Y = o.at.Y, Z = o.at.Z}, yaw = o.yaw or 0, scale = o.scale or 1, spin = o.spin, bob = o.bob, t = rnd() * 6, base = {}}
  local W = UEHelpers.GetWorld()
  if o.part then
    t.actor = lib("maps").place(o.part, t.pos, t.yaw, t.scale)
    if o.ghost then t.actor:SetActorEnableCollision(false) end
  else
    t.actor = W:SpawnActor(StaticFindObject("/Script/Engine.StaticMeshActor"), t.pos, {Pitch = 0, Yaw = 0, Roll = 0})
    t.actor.StaticMeshComponent:SetMobility(2)
    local path = o.model:find("/", 1, true) and o.model or lib("maps").file(o.model)
    t.parts = lib("assets").building(t.actor, path, t.pos, t.yaw, t.scale)
    if o.no_shadow then for _, c in ipairs(t.parts) do c:SetCastShadow(false) end end
  end
  function t.ok() return not t.gone and t.actor:IsValid() end
  local q, s3 = {X = 0, Y = 0, Z = 0}, {X = 1, Y = 1, Z = 1}
  function t.draw(up, turn, pitch)
    q.X, q.Y, q.Z = t.pos.X, t.pos.Y, t.pos.Z + (up or 0)
    local r = {Pitch = pitch or 0, Yaw = t.yaw + (turn or 0), Roll = t.roll or 0}
    if t.parts then
      s3.X, s3.Y, s3.Z = t.scale, t.scale, t.scale
      for _, c in ipairs(t.parts) do if c:IsValid() then c:K2_SetWorldTransform({Rotation = KMath:Conv_RotatorToQuaternion(r), Translation = q, Scale3D = s3}, false, {}, true) end end
    else t.actor:K2_SetActorLocationAndRotation(q, r, false, {}, true) end
  end
  function t.move(pos, yaw) t.pos.X, t.pos.Y, t.pos.Z = pos.X, pos.Y, pos.Z or t.pos.Z t.yaw = yaw or t.yaw t.draw() end
  function t.remove() if t.gone then return end t.gone = true if t.actor:IsValid() then t.actor:K2_DestroyActor() end end
  things[#things+1] = t
  return t
end
local function step_things(dt)
  for i = #things, 1, -1 do
    local t = things[i]
    if not t.ok() then table.remove(things, i)
    elseif t.spin or t.bob then t.t = t.t + dt t.draw(t.bob and (1 + sin(t.t * 3)) * t.bob or 0, t.spin and t.t * t.spin or 0) end
  end
end

-- the arrow at the player's feet, and rings on the ground
local arrows, rings = {}, {}
function M.point(id, pos)
  local a = arrows[id]
  if not pos then if a then arrows[id] = nil if a.thing then a.thing.remove() end end return end
  if not a then a = {} arrows[id] = a end
  a.pos = pos
end
function M.mark(id, pos, radius)
  local r = rings[id]
  if r then rings[id] = nil r.ring.remove() r.arrow.remove() end
  if not pos then return end
  local z = (pos.Z or 0) + 2
  rings[id] = {ring = M.thing{model = "jobs_ring", at = {X = pos.X, Y = pos.Y, Z = z}, scale = (radius or 150) / 100, spin = 25, no_shadow = true},
               arrow = M.thing{model = "jobs_arrow", at = {X = pos.X, Y = pos.Y, Z = z + 190}, spin = 90, bob = 14, no_shadow = true}}
end
local function step_arrows()
  if not next(arrows) then return end
  local l, n = my_pos(), 0
  local feet = l.Z - 50
  for id, a in pairs(arrows) do
    local q = type(a.pos) == "function" and a.pos() or a.pos
    local d = q and dist(l, q) or 0
    if d < 260 then if a.thing then a.thing.remove() a.thing = nil end
    else
      if not a.thing or not a.thing.ok() then a.thing = M.thing{model = "jobs_pointer", at = l, no_shadow = true} end
      local yaw = math.deg(math.atan(q.Y - l.Y, q.X - l.X))
      local r = 105 + 9 * sin(B.now * 5) + n * 34
      a.thing.move({X = l.X + cos(math.rad(yaw)) * r, Y = l.Y + sin(math.rad(yaw)) * r, Z = feet + 5}, yaw)
      n = n + 1
    end
  end
end

---------------------------------------------------------------- zombies
local crowd, crowd_at = {}, -1
function M.living()
  if B.now - crowd_at < .2 and B.now >= crowd_at then return crowd end
  crowd, crowd_at = {}, B.now
  local g = mode()
  for _, k in ipairs({"BasicZombies", "FastZombies", "SlowZombies", "SpitterZombies", "BoomerZombies"}) do
    local pool = g[k]
    if pool:IsValid() then for i = 1, #pool.PoolArray do local z = pool.PoolArray[i] if z:IsValid() and z.ZombieState == 2 then crowd[#crowd+1] = z end end end
  end
  return crowd
end
local lured = {}
function M.lure(z, goal)
  if not (z and z:IsValid()) then return end
  local a = z:GetAddress()
  local e = lured[a]
  if not goal then if e then lured[a] = nil z.TurnSpeed = e.turn end return end
  if not e then e = {z = z, turn = z.TurnSpeed} lured[a] = e end
  e.goal = goal
end
function M.is_lured(z) return lured[z:GetAddress()] ~= nil end
local function step_lured()
  for a, e in pairs(lured) do
    local z = e.z
    if not z:IsValid() then lured[a] = nil
    elseif z.ZombieState ~= 2 then z.TurnSpeed = e.turn lured[a] = nil
    else
      local q = type(e.goal) == "function" and e.goal(z) or e.goal
      if q then
        local l = z:K2_GetActorLocation()
        z.TurnSpeed = 0
        z:K2_SetActorRotation({Pitch = 0, Yaw = math.deg(math.atan(q.Y - l.Y, q.X - l.X)), Roll = 0}, false)
      else z.TurnSpeed = e.turn lured[a] = nil end
    end
  end
end
function M.horde(n, o)
  o = o or {}
  local g, p, made = mode(), me(), 0
  local at = o.at or my_pos()
  for _ = 1, n * 4 do
    if made >= n then break end
    local a, d = rnd() * 6.283, (o.min or 550) + rnd() * ((o.max or 850) - (o.min or 550))
    local x, y = at.X + cos(a) * d, at.Y + sin(a) * d
    local z = M.ground(x, y, 40)
    if z then
      local kind = type(o.type) == "table" and o.type[rnd(#o.type)] or o.type or ({"Basic", "Basic", "Fast"})[rnd(3)]
      local pool = g[kind .. "Zombies"]
      for i = 1, #pool.PoolArray do
        local e = pool.PoolArray[i]
        if e:IsValid() and e.ZombieState == 0 then e:Spawn({X = x, Y = y, Z = z + 60}, p, 1, o.level or g.DifficultyLevel, false) made = made + 1 break end
      end
    end
  end
  return made
end

---------------------------------------------------------------- sound, borrowed weapons
function M.sound(name, where)
  if not name:find("/", 1, true) then return end
  local s = StaticFindObject("/Game/Sound/" .. name .. "." .. name:match("[^/]+$"))
  if not (s and s:IsValid()) then return false end
  pcall(function() if where then GS:PlaySoundAtLocation(me(), s, where, {Pitch = 0, Yaw = 0, Roll = 0}, 1, 1, 0, nil, nil, nil, nil) else GS:PlaySound2D(me(), s, 1, 1, 0, nil, nil, true) end end)
  return true
end
local WEAPON = {Pistol = 1, Uzi = 2, Shotgun = 3, BaseballBat = 4, Katana = 5, DualUzi = 6, Deagle = 7, SilencedPistol = 8, SawedOff = 9, AutoShotgun = 10, Sledgehammer = 11, FireAxe = 12, Knife = 13,
  AssaultRifle = 14, Minigun = 15, SniperRifle = 16, Revolver = 17, RPG = 18, GrenadeLauncher = 19, Cryogun = 20, Grenade = 21, PyroBomb = 22, Flamethrower = 23, Chainsaw = 24, FireKnife = 25, Railgun = 26,
  BurstPistol = 27, EnergyRifle = 28, EnergyPistol = 29, SlugShotgun = 30, SmartGun = 31, ArcRifle = 32, TwinPistols = 33, VolleyGun = 34, ApexLauncher = 35, ExplosiveAR = 36, Crossbow = 37, IceSword = 38, MedKit = 39}
M.WEAPON = WEAPON
-- lend("Flamethrower"): a weapon lies on the ground close by, picked up like any other
function M.lend(name, at)
  local n = WEAPON[name] or error("no weapon called " .. tostring(name))
  local crate = mode().CrateArray[1]
  if not crate:IsValid() then return end
  local old = {}
  for _, x in ipairs(FindAllOf("BP_WeaponPickup_C") or {}) do old[x:GetAddress()] = true end
  crate:SpawnWeaponPickup(false, 0, n, 2)
  at = at or M.spot{min = 220, max = 420, clear = 50}
  for _, x in ipairs(FindAllOf("BP_WeaponPickup_C") or {}) do
    if x:IsValid() and not old[x:GetAddress()] then
      local q = {X = at.X, Y = at.Y, Z = (at.Z or 0) + 58}
      x:K2_SetActorLocation(q, false, {}, true)
      x.TargetPosition = q
      x:ActivationEvent(.2)
      return x
    end
  end
end

---------------------------------------------------------------- what a goal wants, in words (for the board)
local WITH = {melee = "melee weapons", pistol = "pistols", shotgun = "shotguns", explosive = "explosives", automatic = "automatic guns", elemental = "fire, ice or shock weapons", precision = "rifles", barrel = "explosive barrels", support = "gadgets"}
local WHO = {Basic = "zombies", Fast = "fast zombies", Slow = "brutes", Spitter = "spitters", Boomer = "boomers"}
local function first(v) return type(v) == "table" and v[1] or v end
local function clock(n) if n >= 120 and n % 60 == 0 then return floor(n / 60) .. " minutes" end return floor(n) .. " seconds" end
local function big(n) local t = tostring(floor(n)) return #t > 3 and t:sub(1, -4) .. "," .. t:sub(-3) or t end
function M.goal_text(g)
  if g.text then return g.text end
  local k, n, t = g.kind, g.n or 1
  if k == "kill" then
    local s = first(g.style)
    t = (s == "burn" and "Burn " or s == "freeze" and "Freeze " or s == "explode" and "Blow up " or s == "energy" and "Zap " or s == "axe" and "Chop up " or "Kill ") .. n .. " " .. (g.what or g.boss and "bosses" or WHO[first(g.type)] or "zombies")
    if g.weapon then t = t .. " with " .. WITH[first(g.weapon)] end
    if g.close then t = t .. " from up close" elseif g.far then t = t .. " from far away" end
    if g.within then t = t .. " within " .. clock(g.within) elseif g.streak then t = t .. " in a row, with no pause longer than " .. (g.streak == floor(g.streak) and floor(g.streak) or g.streak) .. " seconds" end
  elseif k == "survive" then t = g.quiet and "Do not fire a single shot for " .. clock(n) or g.unhurt and "Do not get hurt for " .. clock(n) or g.moving and "Never stand still for " .. clock(n) or g.only and "Use nothing but " .. WITH[first(g.only)] .. " for " .. clock(n) or "Stay alive for " .. clock(n)
  elseif k == "run" then t = "Run " .. big(n) .. " meters" elseif k == "level" then t = "Reach threat level " .. n elseif k == "earn" then t = "Pick up $" .. big(n) .. " in one mission"
  elseif k == "crates" then t = "Open " .. n .. " weapon crates" elseif k == "barrels" then t = "Blow up " .. n .. " barrels" elseif k == "reach" then t = "Run to " .. n .. " flags" .. (g.time and ", " .. floor(g.time) .. " seconds for each" or "")
  elseif k == "collect" then t = "Find " .. n .. " " .. (g.what or "things") elseif k == "carry" then t = "Pull " .. (g.what or "it") .. " to the ring" elseif k == "protect" then t = "Defend " .. (g.what or "it") .. " for " .. clock(n)
  elseif k == "target" then t = "Find and finish " .. (g.name or "the target") elseif k == "photo" then t = "Take " .. (n == 1 and "a photo" or n .. " photos") .. (g.what and " of " .. g.what or "") elseif k == "hunt" then t = "Dig up " .. (g.what or "the treasure")
  elseif k == "jobs" then t = "Finish " .. n .. " jobs" else t = g.track or "See the note" end
  if g.only and k ~= "survive" then t = t .. ", using only " .. WITH[first(g.only)] end
  if g.unhurt and k ~= "survive" then t = t .. " without getting hurt" end
  if g.level then t = t .. " at threat level " .. g.level .. " or higher" end
  if g.once and (k == "kill" or k == "collect" or k == "crates" or k == "barrels" or k == "reach") and not g.within then t = t .. ", all in one mission" end
  return t
end

---------------------------------------------------------------- the ready-made goals
local function text_of(v) return type(v) == "table" and v[1] or v end
local NICE = {Basic = "zombies", Fast = "fast zombies", Slow = "brutes", Spitter = "spitters", Boomer = "boomers"}
local function fits(g, k)
  if g.type and not any(g.type, function(t) return t == k.type or t == k.base end) then return false end
  if g.weapon and not any(g.weapon, function(w) return k.class[w] end) then return false end
  if g.style and not any(g.style, function(s) return s == k.style end) then return false end
  if g.boss and not k.boss then return false end
  if g.close and k.dist > g.close or g.far and k.dist < g.far then return false end
  if g.test and not g.test(k) then return false end
  return true
end
M.kind("kill", {
  label = function(g) return (g.style == "burn" and "Burn " or g.style == "freeze" and "Freeze " or "Kill ") .. (g.boss and "bosses" or NICE[text_of(g.type)] or "zombies") end,
  kill = function(job, g, k)
    if g.only and k.own and not any(g.only, function(o) return k.class[o] end) then return end
    if not fits(g, k) then return end
    local d = job.data
    if g.within then
      d.times = d.times or {}
      table.insert(d.times, B.now)
      while d.times[1] and B.now - d.times[1] > g.within do table.remove(d.times, 1) end
      job:set(#d.times)
    elseif g.streak then
      if d.last and B.now - d.last > g.streak then job:set(0) end
      d.last = B.now
      job:add(1)
    else job:add(1) end
  end,
  tick = function(job, g)
    local d = job.data
    if g.within and d.times and #d.times > 0 and B.now - d.times[1] > g.within then
      while d.times[1] and B.now - d.times[1] > g.within do table.remove(d.times, 1) end
      job:set(#d.times)
    elseif g.streak and d.last and B.now - d.last > g.streak and job.have > 0 then job:set(0) end
  end,
  reset = function(job) job.data.times, job.data.last = nil, nil end,
})
M.kind("survive", {stay = true, label = function(g) return g.quiet and "Hold your fire" or g.unhurt and "Don't get hurt" or g.moving and "Never stop moving" or g.only and "Survive, " .. text_of(g.only) .. " only" or "Survive" end,
  tick = function(job, _, dt) job:add(dt) end})
M.kind("run", {label = function() return "Meters run" end, walk = function(job, _, d) job:add(d / 100) end})
M.kind("earn", {label = function() return "Cash this mission" end, cash = function(job, _, n) job:add(n) end})
M.kind("crates", {label = function() return "Open crates" end, crate = function(job, _, n) job:add(n) end})
M.kind("barrels", {label = function() return "Blow up barrels" end, prop = function(job, _, name) if name:find("Barrel") then job:add(1) end end})
M.kind("jobs", {label = function() return "Jobs done" end})
M.kind("level", {label = function(g) return "Reach threat level " .. g.n end,
  start = function(job) job.data.from = mode().DifficultyLevel end,
  difficulty = function(job, g, n) if n >= min(g.n, job.data.from + (g.rise or 1)) or n >= g.n then job.data.risen = true end if n < g.n or job.data.risen and n > job.data.from then job:set(n) end end})
M.kind("custom", {start = function(job, g) if g.start then g.start(job, g) end end, stop = function(job, g) if g.stop then g.stop(job, g) end end, tick = function(job, g, dt) if g.tick then g.tick(job, g, dt) end end})

-- flags to run to
local function next_flag(job, g)
  local lo, hi = range(g.near, 700, 1500)
  local q = M.spot{min = lo, max = hi, away = job.data.old}
  job.data.old = {job.data.at, my_pos()}
  job.data.at, job.data.left = q, g.time
  M.mark("job_" .. job.id, q, 170) M.point("job_" .. job.id, q)
end
M.kind("reach", {stay = true,
  start = function(job, g) job.text = function(j) return g.time and j.data.left and "Next flag: " .. math.ceil(j.data.left) .. " s" or g.track or "Run to the flags" end next_flag(job, g) end,
  tick = function(job, g, dt)
    local d = job.data
    if g.time and d.off then
      local s = math.ceil(d.left)
      d.left = d.left - dt
      if math.ceil(d.left) ~= s then job:show() if s <= 4 then M.sound("CountdownBeep/CountdownBeep_Meta") end end
      if d.left <= 0 then job:again("Too slow! From the start.", 5) return end
    end
    if dist(my_pos(), d.at) < 180 then
      lib("fx").burst({X = d.at.X, Y = d.at.Y, Z = d.at.Z + 20}, {preset = "stars", count = 12}) M.sound("CoinPickup/CoinPickup_Meta")
      d.off = true -- the clock starts at the first flag
      job:add(1)
      if job.live then next_flag(job, g) end
    end
  end})

-- things that stand around, or that zombies drop
local function put_one(job, g, at)
  local d = job.data
  local lo, hi = range(g.near, 500, 1500)
  local away = {} for _, t in ipairs(d.out) do away[#away+1] = t.pos end
  local q = at or M.spot{min = lo, max = hi, away = away, apart = 400}
  local t = job:own(g.make and g.make(job, q) or M.thing{part = g.part, model = g.model, at = {X = q.X, Y = q.Y, Z = q.Z + (g.up or 0)}, yaw = rnd() * 360, scale = g.scale, spin = g.spin, bob = g.bob, ghost = true})
  t.left = g.keep
  d.out[#d.out+1] = t
  if g.on_put then g.on_put(job, t) end
  return t
end
local function nearest(list, p) local b, r for _, t in ipairs(list) do if t.ok() then local q = dist(t.pos, p) if not r or q < r then b, r = t, q end end end return b, r end
M.kind("collect", {label = function(g) return "Collect " .. (g.what or "them") end,
  start = function(job, g)
    job.data.out = {}
    if not g.drop then for _ = 1, min(g.show or 1, job.want - job.have) do put_one(job, g) end end
    if not g.drop and not g.secret then M.point("job_" .. job.id, function() local t = nearest(job.data.out, my_pos()) return t and t.pos end) end
  end,
  kill = function(job, g, k) if g.drop and rnd() < g.drop and #job.data.out < 12 and fits(g, k) then put_one(job, g, {X = k.pos.X, Y = k.pos.Y, Z = M.ground(k.pos.X, k.pos.Y) or 2}) end end,
  tick = function(job, g, dt)
    local d, p = job.data, my_pos()
    for i = #d.out, 1, -1 do
      local t = d.out[i]
      if t.left then t.left = t.left - dt end
      if not t.ok() then table.remove(d.out, i)
      elseif dist(t.pos, p) < (g.pick or 115) then
        table.remove(d.out, i)
        lib("fx").burst({X = t.pos.X, Y = t.pos.Y, Z = t.pos.Z + 40}, {preset = g.fx or "stars", count = 14})
        M.sound(g.sound or "CoinPickup/CoinPickup_Meta")
        if g.say then lib("ui").pop({X = t.pos.X, Y = t.pos.Y, Z = t.pos.Z}, type(g.say) == "table" and g.say[rnd(#g.say)] or g.say, {}) end
        if not (g.on_pick and g.on_pick(job, t, job.have + 1)) then t.remove() end -- on_pick returns true when it keeps the thing
        job:add(1)
        if not job.live then return end
        if not g.drop and job.have + #d.out < job.want then put_one(job, g) end
      elseif t.left and t.left <= 0 then
        table.remove(d.out, i) t.remove()
        if g.on_lost then g.on_lost(job, t) end
        if not g.drop then put_one(job, g) end
      elseif not g.drop and dist(t.pos, p) > 6000 then table.remove(d.out, i) t.remove() put_one(job, g) end
    end
  end})

-- pull something somewhere on a rope
local function rope(d, me_at)
  if not d.rope or not d.rope.ok() then return end
  local a = d.cart.pos
  local dx, dy = me_at.X - a.X, me_at.Y - a.Y
  local l = sqrt(dx * dx + dy * dy)
  local ux, uy = dx / max(l, 1), dy / max(l, 1)
  local x1, y1, z1 = a.X + ux * d.hook, a.Y + uy * d.hook, a.Z + 34
  local x2, y2, z2 = me_at.X - ux * 24, me_at.Y - uy * 24, me_at.Z - 14
  local len = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2 + (z2 - z1) ^ 2)
  local r = {Pitch = math.deg(math.asin((z2 - z1) / max(len, 1))), Yaw = math.deg(math.atan(uy, ux)), Roll = 0}
  for _, c in ipairs(d.rope.parts) do if c:IsValid() then c:K2_SetWorldTransform({Rotation = KMath:Conv_RotatorToQuaternion(r), Translation = {X = x1, Y = y1, Z = z1}, Scale3D = {X = max(len, 1) / 100, Y = 1, Z = 1}}, false, {}, true) end end
end
local function let_go(job) local d = job.data d.held = false d.pause = 1 if d.rope then d.rope.remove() d.rope = nil end M.point("job_" .. job.id, d.cart.pos) M.mark("job_" .. job.id, d.cart.pos, 130) end
M.kind("carry", {stay = true,
  start = function(job, g)
    local d = job.data
    local lo, hi = range(g.from, 450, 900)
    local a = M.spot{min = lo, max = hi, clear = 90}
    lo, hi = range(g.to, 1500, 2600)
    d.goal = M.spot{from = a, min = lo, max = hi, clear = 90}
    d.far, d.hook, d.held, d.next = dist(a, d.goal), g.hook or 62, false, 2
    d.cart = job:own(M.thing{model = g.model, part = g.part, at = a, yaw = rnd() * 360, scale = g.scale, ghost = true})
    d.cart.stays = true
    if g.goal_model then d.spot = job:own(M.thing{model = g.goal_model, at = d.goal, yaw = g.goal_yaw or 180}) d.spot.stays = true end
    M.mark("job_" .. job.id, a, 130) M.point("job_" .. job.id, a)
    job.text = function(j) return j.data.held and "Pull it to the ring" or "Get " .. g.what end
  end,
  shown = function(job) local d = job.data return d.cart and d.touched and max(0, floor(100 * (1 - dist(d.cart.pos, d.goal) / d.far))) or nil end,
  tick = function(job, g, dt)
    local d, p = job.data, my_pos()
    local c = d.cart.pos
    d.pause = d.pause and d.pause > 0 and d.pause - dt or nil
    if not d.held then
      if not d.pause and dist(p, c) < 125 then
        d.held, d.touched = true, true
        d.rope = job:own(M.thing{model = "jobs_rope", at = c, no_shadow = true})
        M.mark("job_" .. job.id, d.goal, 190) M.point("job_" .. job.id, d.goal) M.sound("Interface/Interface_Confirm_Meta")
        if g.on_grab then g.on_grab(job) end
        job:show()
      end
      return
    end
    lib("danger").slow(me(), g.slow or .7, dt) -- a heavy load
    local dx, dy = c.X - p.X, c.Y - p.Y
    local l = sqrt(dx * dx + dy * dy)
    if l > 900 then let_go(job) return end -- the player was moved by something else
    if l > 150 then
      local nx, ny = p.X + dx / l * 150, p.Y + dy / l * 150
      local want = math.deg(math.atan(-dy, -dx))
      local turn = (want - d.cart.yaw + 180) % 360 - 180
      local z = M.ground(nx, ny)
      d.cart.move({X = nx, Y = ny, Z = c.Z + ((z or c.Z) - c.Z) * min(1, dt * 12)}, d.cart.yaw + turn * min(1, dt * 7))
      d.tick = (d.tick or 0) + dt
      if d.tick > .5 then d.tick = 0 job:show() lib("fx").burst({X = nx, Y = ny, Z = c.Z + 6}, {preset = "dust", count = 2, size = {16, 30}, alpha = .5}) end
    end
    rope(d, p)
    if g.horde then d.next = d.next - dt if d.next <= 0 then d.next = g.every or 5 M.horde(g.horde) end end
    if dist(c, d.goal) < 210 then
      d.held = false
      lib("fx").burst({X = d.goal.X, Y = d.goal.Y, Z = d.goal.Z + 40}, {preset = "stars", count = 20})
      job:finish()
    end
  end,
  hurt = function(job, g) if job.data.held and not g.firm then let_go(job) job:say("You let go! Grab it again") end end})

-- zombies want this thing more than they want you
M.kind("protect", {stay = true,
  start = function(job, g)
    local d = job.data
    local lo, hi = range(g.near, 450, 1000)
    d.at = g.at and g.at() or M.spot{min = lo, max = hi, clear = 170}
    d.hp, d.hungry, d.tick, d.next = g.hp or 100, {}, 0, 3
    d.thing = job:own(M.thing{model = g.model, part = g.part, at = d.at, yaw = g.yaw or 180, scale = g.scale})
    d.thing.stays = true
    M.mark("job_" .. job.id, d.at, 260) M.point("job_" .. job.id, d.at)
    job.text = function(j) return not j.data.on and "Go to " .. g.what or (g.track or "Defend " .. g.what) .. " " .. math.ceil(100 * j.data.hp / (g.hp or 100)) .. "%" end
  end,
  tick = function(job, g, dt)
    local d = job.data
    local far = dist(my_pos(), d.at)
    if not d.on then if far < 420 then d.on = true M.mark("job_" .. job.id) if g.on_begin then g.on_begin(job) end job:show() end return end
    if far > 1300 then d.lost = (d.lost or 0) + dt if d.lost > 6 then job:again("You left " .. g.what .. " alone!", 6) return end else d.lost = 0 end
    d.tick = d.tick + dt
    if d.tick > .3 then
      local bites = 0
      for _, z in ipairs(M.living()) do
        local a = z:GetAddress()
        if d.hungry[a] == nil then d.hungry[a] = rnd() < (g.share or .6) if d.hungry[a] then M.lure(z, d.at) job:own(function() M.lure(z) end) end end
        if d.hungry[a] then
          local q = z:K2_GetActorLocation()
          if not M.is_lured(z) then d.hungry[a] = nil
          elseif dist(q, d.at) < (g.reach or 250) then
            bites = bites + 1
            if rnd() < .22 then z:LungeEvent() M.sound("Zombie/ZombieBite_Meta", q) lib("fx").burst({X = (q.X + d.at.X) / 2, Y = (q.Y + d.at.Y) / 2, Z = d.at.Z + 70}, {preset = g.fx or "dust", count = 3}) end
          end
        end
      end
      if bites > 0 then d.hp = d.hp - bites * d.tick * (g.bite or 1) if d.hp <= 0 then
        lib("fx").burst({X = d.at.X, Y = d.at.Y, Z = d.at.Z + 80}, {preset = "sparks", count = 40}) pcall(lib("fx").play, "NS_Explosion", d.at, {})
        job:again(g.lost or ("They got " .. g.what .. "!"), 8) return
      end end
      d.tick = 0
    end
    if g.horde then d.next = d.next - dt if d.next <= 0 then d.next = g.every or 6 M.horde(g.horde, {at = d.at, min = 700, max = 1000}) end end
    if g.on_guard then g.on_guard(job, dt) end
    job:add(dt)
  end,
  stop = function(job) for _, z in ipairs(M.living()) do M.lure(z) end end})

-- a named one
local function name_tag(job, g)
  local d, ui = job.data, lib("ui")
  local z = d.rec.z
  local q = z:K2_GetActorLocation()
  local x, y = ui.screen({X = q.X, Y = q.Y, Z = q.Z + 95 * (d.rec.def.scale or 1) + 30})
  if not d.tag or not d.tag.ok() then d.tag = ui.text(nil, g.name, {x = x or 0, y = y or 0, size = 24, color = ui.RED, middle = true, z = 10}) job:own(function() if d.tag then d.tag.remove() end end) end
  d.tag.show(x ~= nil) if x then d.tag.move(x, y) end
end
M.kind("target", {
  start = function(job, g) job.data.wait = g.after or 15 job.data.friends = {} job.text = function(j) return j.data.rec and g.name or g.name .. " is coming" end end,
  tick = function(job, g, dt)
    local d = job.data
    if d.rec then
      if d.rec.gone or d.rec.dead then if not d.killed then if d.rec.dead then job:say(g.lost or "Oops! That does not count", 3) end d.rec = nil d.wait = 4 if d.tag then d.tag.remove() d.tag = nil end M.point("job_" .. job.id) end return end -- it got lost far away: it comes back
      if d.rec.z.ZombieState == 2 then name_tag(job, g) if g.on_fight then g.on_fight(job, d.rec, dt) end end
      return
    end
    d.wait = d.wait - dt
    if d.wait > 0 then return end
    local rec = lib("zombies").spawn(g.zombie, (function() local q = M.spot{min = 550, max = 850, clear = 80} return {X = q.X, Y = q.Y, Z = q.Z + 60} end)())
    if not rec then d.wait = 1 return end
    d.rec = rec
    rec.job = job.id
    if not d.seen then
      d.seen = true
      local ui = lib("ui")
      ui.banner(g.name, g.title or "WANTED", {color = ui.RED, seconds = 2.2}) M.sound("Weather/Thunder_Meta")
      lib("camera").look_at(rec.z, 1.6) lib("camera").shake(1, .5)
    end
    M.point("job_" .. job.id, function() return not rec.gone and rec.z:IsValid() and rec.pos() or nil end)
    if g.friends then M.horde(g.friends, {type = g.friend_type}) end
    if g.flees then M.lure(rec.z, function(z)
      local p, q = my_pos(), z:K2_GetActorLocation()
      local r = dist(p, q)
      local a = math.atan(q.Y - p.Y, q.X - p.X) + (r > 620 and 1.75 or r > 420 and 1.0 or .35) * (rec.data.side or 1)
      rec.data.side = rec.data.side or (rnd() < .5 and 1 or -1)
      local v = z:GetVelocity()
      rec.data.stuck = v.X * v.X + v.Y * v.Y < 2500 and (rec.data.stuck or 0) + 1 or 0
      if rec.data.stuck > 25 then rec.data.side, rec.data.stuck = -rec.data.side, -40 end
      return {X = q.X + cos(a) * 300, Y = q.Y + sin(a) * 300}
    end) end
    job:show()
  end,
  kill = function(job, g, k)
    local d = job.data
    if d.rec and k.rec == d.rec then
      d.killed = true
      if g.style and k.style ~= g.style then job:again(g.wrong or "Dead, but not the way it was asked for.", 12) return end
      job:add(1)
      if job.live then d.killed, d.rec, d.seen, d.wait = false, nil, nil, g.after or 15 end
    end
  end})

-- press F: a real photo of what is in front of the player
local function photo_key()                                   -- the button the player actually has: rebound, or on a gamepad
  local I = lib("input")
  local pad = I.device() == "gamepad"
  for _, k in ipairs(I.keys("job_action")) do if (k:find("^Gamepad_") ~= nil) == pad then return I.name(k) end end
  return "F"
end
M.kind("photo", {label = function() return "Press " .. photo_key() .. " to take a photo" end,
  start = function(job, g) if g.bring then job.data.wait = g.after or 20 end end,
  tick = function(job, g, dt)
    local d = job.data
    if d.wait and not d.rec then
      d.wait = d.wait - dt
      if d.wait <= 0 then
        local q = M.spot{min = 600, max = 850, clear = 80}
        d.rec = lib("zombies").spawn(g.bring, {X = q.X, Y = q.Y, Z = q.Z + 60})
        d.wait = 2
        if d.rec then lib("ui").toast(g.name or "There it is!", "Get close and press " .. photo_key() .. ". Smile!", {icon = M.icon(job.def), seconds = 5}) M.point("job_" .. job.id, function() return d.rec and not d.rec.gone and d.rec.z:IsValid() and d.rec.pos() or nil end) job:show() end
      end
    elseif d.rec and (d.rec.gone or d.rec.dead) then d.rec, d.wait = nil, g.after or 20 end
  end,
  action = function(job, g)
    local best, r, p = nil, g.dist or 650, me()
    local at, f = my_pos(), math.rad(p:K2_GetActorRotation().Yaw)
    for _, z in ipairs(M.living()) do
      local q = z:K2_GetActorLocation()
      local l = dist(at, q)
      local rec = lib("zombies").record(z)
      local ok = g.of == nil or type(g.of) == "function" and g.of(z, rec) or g.of == "boss" and (z.IsMiniBoss or rec and rec.boss) or type(g.of) == "string" and rec and rec.type == g.of
      if ok and l < r and (cos(f) * (q.X - at.X) + sin(f) * (q.Y - at.Y)) / max(l, 1) > -.2 then best, r = z, l end
    end
    M.photo(best, job, best and (g.caption or "Got it!") or "A lovely picture of nothing")
    if best then job:add(1) end
    return true
  end})
-- photo(zombie or nil, job, caption): flash, click, and a polaroid with a real picture slides in
function M.photo(z, job, caption)
  local KRL, ui, W = StaticFindObject("/Script/Engine.Default__KismetRenderingLibrary"), lib("ui"), UEHelpers.GetWorld()
  local p = me()
  local at = my_pos()
  local yaw = math.rad(p:K2_GetActorRotation().Yaw)
  local aim = z and z:K2_GetActorLocation() or {X = at.X + cos(yaw) * 300, Y = at.Y + sin(yaw) * 300, Z = at.Z}
  local size = z and z:GetActorScale3D().X or 1
  local l = max(dist(at, aim), 1)
  local back = z and 330 * size or 380
  local eye = {X = aim.X - (aim.X - at.X) / l * back, Y = aim.Y - (aim.Y - at.Y) / l * back, Z = aim.Z + 45}
  M.sound("Interface/Interface_Clicky_Meta") M.sound("DryFire/DryFire_Meta")
  local flash = ui.box(nil, {w = 6000, h = 4000, anchor = "center", color = {1, 1, .95, 1}, radius = 0, z = 90, alpha = .9})
  ui.tween(flash, {alpha = 0}, .35, flash.remove)
  if not (M.film and M.film:IsValid()) then M.film = KRL:CreateRenderTarget2D(p, 512, 512, 2, {R = 0, G = 0, B = 0, A = 1}, false, false) end
  if not (M.film and M.film:IsValid()) then return end -- no pictures without graphics
  local cam = W:SpawnActor(StaticFindObject("/Script/Engine.SceneCapture2D"), eye, KMath:FindLookAtRotation(eye, {X = aim.X, Y = aim.Y, Z = aim.Z + 8 * size}))
  local bulb = W:SpawnActor(StaticFindObject("/Script/Engine.PointLight"), {X = eye.X, Y = eye.Y, Z = eye.Z + 40}, {Pitch = 0, Yaw = 0, Roll = 0})
  local q = bulb.PointLightComponent
  q:SetMobility(2) q:SetIntensity(M.FLASH or 60000) q:SetAttenuationRadius(1600) q:SetLightColor({R = 1, G = .95, B = .85, A = 1}, true) q:SetCastShadows(false)
  local c = cam.CaptureComponent2D
  c.bCaptureEveryFrame, c.bCaptureOnMovement, c.TextureTarget, c.CaptureSource, c.FOVAngle = false, false, M.film, 2, 40
  c:HideActorComponents(p, true)
  B.after(.04, function()
    if cam:IsValid() then c:CaptureScene() end
    B.after(.05, function() if cam:IsValid() then cam:K2_DestroyActor() end if bulb:IsValid() then bulb:K2_DestroyActor() end end)
    if M.polaroid and M.polaroid.ok() then M.polaroid.remove() end
    local g = ui.group{x = -470, y = -40, w = 330, h = 380, anchor = "left", z = 35}
    M.polaroid = g
    ui.box(g, {w = 330, h = 380, color = {.72, .70, .62, 1}, radius = 6, edge = {.45, .43, .37}, line = 3})
    ui.image(g, M.film, {x = 20, y = 20, w = 290, h = 285})
    ui.text(g, caption, {x = 165, y = 322, size = 19, color = {.12, .10, .09}, outline = 0, align = "center", font = "regular"}).fit(caption, 300)
    ui.tween(g, {x = 40, ease = "back"}, .4)
    B.after(4.5, function() if g.ok() then ui.tween(g, {x = -470}, .35, g.remove) end end)
  end)
end

-- hidden: cold, warm, hot
M.kind("hunt", {stay = true,
  start = function(job, g) local lo, hi = range(g.near, 900, 2200) local d = job.data d.at, d.dig = M.spot{min = lo, max = hi, clear = 90}, 0 d.from = dist(d.at, my_pos())
    job.text = function(j) local q = j.data.r or 9e9 return j.data.dig > 0 and "Digging..." or q < 260 and "HOT! Right here!" or q < 520 and "Hot!" or q < 900 and "Warm" or q < 1500 and "Cool" or "Ice cold" end end,
  shown = function(job) return job.data.r and max(0, 100 - 100 * job.data.r / 3000) end,
  tick = function(job, g, dt)
    local d = job.data
    local r = dist(my_pos(), d.at)
    d.t = (d.t or 0) + dt
    if d.t > .3 or d.dig > 0 then d.t = 0 d.r = r job:show() end
    if r < 520 and rnd() < dt * (r < 260 and 5 or 1.5) then lib("fx").burst({X = d.at.X, Y = d.at.Y, Z = d.at.Z + 12}, {preset = "stars", count = 1, speed = {40, 90}, up = 3}) end
    if r < 120 and still > .15 then
      d.dig = d.dig + dt
      if rnd() < dt * 12 then lib("fx").burst({X = d.at.X, Y = d.at.Y, Z = d.at.Z + 5}, {preset = "dust", count = 4, up = 2, size = {14, 34}}) end
      if d.dig > (g.dig or 2.5) then
        if g.on_found then g.on_found(job, d.at) end
        M.sound("WeaponCrate/SpecialCrateOpen") lib("fx").burst({X = d.at.X, Y = d.at.Y, Z = d.at.Z + 30}, {preset = "stars", count = 30, up = 3})
        job:add(1)
        if job.live then job.kind.start(job, g) end
      end
    else d.dig = max(0, d.dig - dt * 2) end
  end})

---------------------------------------------------------------- challenges
function M.modifier(id, d)
  d.id, d.owner = id, B.owner or "core"
  if not M.mods[id] then M.mod_list[#M.mod_list+1] = id end
  M.mods[id] = d
  return d
end
function M.is_on(id) return saved().mods[id] == true end
function M.is_running(id) for _, m in ipairs(M.on_now) do if m.id == id then return true end end return false end -- right now, in this mission
function M.switch(id, on) if not M.mods[id] then return false end saved().mods[id] = on and true or nil S.soon() return true end
-- Is a job waiting for a kind of zombie that "only the fast ones come" would keep away?
function M.slow_wanted()
  for _, a in ipairs(saved().active) do
    local d = M.job(a.id)
    local g = d and d.steps[a.step]
    if g and g.kind == "kill" and g.type then
      for _, t in ipairs(type(g.type) == "table" and g.type or {g.type}) do
        local own = lib("zombies").types[t]
        if (own and own.base or t) ~= "Fast" then return true end
      end
    end
  end
  return false
end
local function wanted()
  local want = {}
  for id in pairs(saved().mods) do if M.mods[id] then want[id] = true end end
  for _, id in ipairs(M.active()) do
    local d = M.job(id)
    if not (B.in_mission and d.map and d.map ~= lib("maps").here()) then -- a job of one map brings its challenge only there
      for _, m in ipairs(d.mods or {}) do if M.mods[m] then want[m] = true end end
    end
  end
  if B.in_mission and want.fast_food and M.slow_wanted() then want.fast_food = nil end
  local l = {} for _, id in ipairs(M.mod_list) do if want[id] then l[#l+1] = id end end
  return l
end
M.wanted = wanted
function M.multiplier(list) -- during a mission: what is running now; in town: what is switched on
  local k = 1
  if list == nil and B.in_mission then for _, m in ipairs(M.on_now) do k = k + (m.def.bonus or 0) end return k end
  for _, id in ipairs(list or wanted()) do k = k + (M.mods[id].bonus or 0) end
  return k
end
local function mods_on()
  if saved().mods.fast_food and M.slow_wanted() then lib("ui").toast("No Fast Food today", "Your job needs the slow ones", {seconds = 4}) end
  M.on_now = {}
  local names = {}
  for _, id in ipairs(wanted()) do
    local m = {def = M.mods[id], id = id, owner = M.mods[id].owner, data = {}}
    M.on_now[#M.on_now+1] = m
    names[#names+1] = m.def.name
    if m.def.on then B.guard(m, "challenge on", m.def.on, m) end
  end
  if #names > 0 then lib("ui").toast(#names > 2 and #names .. " challenges!" or table.concat(names, " + "), string.format("All cash x%.1f, paid back in town", M.multiplier()), {color = lib("ui").PURPLE, seconds = 5}) end
end
local function mods_off()
  for _, m in ipairs(M.on_now) do if m.def.off then B.guard(m, "challenge off", m.def.off, m) end end
  M.on_now = {}
end

---------------------------------------------------------------- the daily special
local make_daily, daily_made = nil, {}
function M.today(shift) return os.date("%Y-%m-%d", os.time() + (shift or 0) * 86400) end
function M.daily(fn) make_daily = fn daily_made = {} end
function M.daily_job(day)
  if not make_daily then return nil end
  day = day or M.today()
  if not daily_made[day] then
    local seed = 7
    for i = 1, #day do seed = (seed * 131 + day:byte(i)) % 2147483647 end
    local function roll(n) seed = (seed * 48271) % 2147483647 return floor(seed / 2147483647 * n) + 1 end
    for _ = 1, 5 do roll(2) end
    local d = make_daily(day, roll)
    d.owner = "daily"
    daily_made[day] = check("daily", d)
  end
  return daily_made[day]
end

---------------------------------------------------------------- the course of a game
B.mission_no = B.mission_no or 0
B.on("kill", on_kill, "missions")
B.on("tick", function(dt) step(dt) step_things(dt) step_arrows() step_lured() end, "missions")
B.on("difficulty", function(n) if B.in_mission then tell("difficulty", n) end end, "missions")
B.on("job_done", function() for _, job in pairs(M.run) do if job.goal.kind == "jobs" then job:set(M.done_count()) end end end, "missions")
local function jobs_goal() -- "finish 20 jobs" moves on in town too
  for _, a in ipairs({table.unpack(saved().active)}) do
    local d = M.job(a.id)
    local g = d and d.steps[a.step]
    if g and g.kind == "jobs" then a.have = min(g.n, M.done_count()) if a.have >= g.n and B.in_town then M.finish(a.id) end end
  end
end
B.on("job_done", jobs_goal, "missions")
B.on("job_taken", function() if B.in_town then jobs_goal() end end, "missions")
B.on("mission", function()
  B.mission_no = B.mission_no + 1
  pending, last_prop, health, boxes, cash, still, last_at, now = nil, nil, nil, nil, nil, 0, nil, {}
  M.run = {}
  local n = B.mission_no
  B.after(.8, function() -- the maps module needs a moment to notice where we are
    if not B.in_mission or n ~= B.mission_no then return end
    mods_on()
    M.started = true
    for _, a in ipairs({table.unpack(saved().active)}) do begin(a) end
    B.emit("jobs_started")
  end)
end, "missions")
B.on("map_enter", function() if B.in_mission then for _, job in pairs(M.run) do if not job.live and not job.over and not job.wait then job:open() end end end end, "missions")
local function over() M.started = false finish_all() mods_off() for _, e in pairs(lured) do if e.z:IsValid() then e.z.TurnSpeed = e.turn end end lured = {} end
B.on("mission_end", over, "missions")
B.on("town", function()
  for _, t in ipairs(things) do t.remove() end
  local s, ui, money = saved(), lib("ui"), lib("money")
  if s.owed >= 1 then
    local n = floor(s.owed)
    s.owed = 0
    money.add(n)
    S.now()
    ui.toast("Challenge bonus!", money.text(n) .. " for doing it the hard way", {color = ui.PURPLE, seconds = 5}) M.sound("Money/Money_Large_Meta")
  end
  jobs_goal()
  local new = 0
  for _, id in ipairs(M.available()) do if not s.seen[id] then new = new + 1 end end
  if new > 0 and (s.told or 0) ~= new then s.told = new B.after(2, function() if B.in_town then ui.toast(new == 1 and "A new note on the board" or new .. " new notes on the board", "The JOBS board is next to the helicopter", {seconds = 5}) end end) end
end, "missions")
B.on("level", function() things, arrows, rings, lured, M.on_now, M.run, crowd, gi, M.film = {}, {}, {}, {}, {}, {}, {}, nil, nil end, "missions")
B.on("stop", function()
  over()
  for id in pairs(arrows) do M.point(id) end
  for id in pairs(rings) do M.mark(id) end
  for _, t in ipairs(things) do t.remove() end
  things = {}
end, "missions")
local P = "/Script/Exodus.PlayerCharacter:"
H.on(P .. "Multicast_KillProp", function(_, prop)
  local a = prop:get()
  if not (a and a:IsValid()) then return end
  local q, n = a:K2_GetActorLocation(), a:GetClass():GetFName():ToString()
  last_prop = {X = q.X, Y = q.Y, Z = q.Z, t = B.now, name = n}
  if B.in_mission then tell("prop", n, last_prop) end
end)
local function mine(p) p = p:get() return p:IsValid() and p:GetAddress() == me():GetAddress() end -- other players fire too
H.on(P .. "Multicast_FireWeapon", function(p, slot) if mine(p) then on_fire(slot:get(), false) end end)
H.on(P .. "Multicast_BeginMelee", function(p, slot) if mine(p) then on_fire(slot:get(), true) end end)
H.on("/Script/Exodus.ZombieCharacter:Spawn", nil, function(self)
  if B.in_mission then for _, m in ipairs(M.on_now) do if m.def.spawn then B.guard(m, "spawn", m.def.spawn, m, self:get()) end end end
end)
lib("input").action("job_action", {"F", "Gamepad_DPad_Up"}, "Job: take a photo and other tricks", function()
  if B.in_mission then for _, job in pairs(M.run) do if counts(job) then
    local f = job.kind.action or job.goal.action
    if f and B.guard(job, "action", f, job, job.goal) then return end
  end end end
end)
return M
