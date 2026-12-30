-- The JOBS notice board next to the helicopter: read the notes, take up to three jobs, see the wanted posters, switch on challenges.
local zcore, pack = ...
local M, ui, money = zcore.missions, zcore.ui, zcore.money
local B = {}
pack.board = B
local HARD = {"Easy", "Fair", "Tricky", "Hard", "Crazy"}
local SHADE = {{.45, .85, .25}, {.75, .85, .25}, {1, .72, .12}, {1, .42, .08}, {1, .16, .08}}
local PLACE = {old = "Town", carnevil = "Carnival", frost = "Snow", graves = "Graveyard", beach = "Beach", area52 = "Area 52"}
local function entry(id) for _, a in ipairs(M.saved().active) do if a.id == id then return a end end end
local function progress(id, a)
  local d = M.job(id)
  local g = d.steps[a.step] or d.steps[#d.steps]
  local k = g.kind
  local s = #d.steps > 1 and "Part " .. a.step .. " of " .. #d.steps or ""
  if k == "carry" or k == "hunt" and g.n == 1 or k == "target" or k == "protect" then return s ~= "" and s or "In progress" end
  local best = a.best and g.once and a.best > (a.have or 0) and "Best " .. math.floor(a.best) .. " / " or math.floor(a.have or 0) .. " / "
  return (s ~= "" and s .. ":  " or "") .. best .. math.floor(g.n)
end
local function pay(d) return type(d.reward) == "function" and d.reward() or d.reward end
local function soon(m, text, color) zcore.bus.after(.01, function() if m.open then m.say(text, color) end end) end -- the menu draws itself again after every click
-- one job as a row of the menu, with everything about it in the panel
function B.row(id)
  local d, st, a = M.job(id), M.state(id), entry(id)
  local who = M.people[d.giver or ""]
  local g = d.steps[a and a.step or 1] or d.steps[1]
  local e = {id = id, label = d.name, icon = M.icon(d), detail = d.text, facts = {}}
  local function fact(k, v, c) e.facts[#e.facts+1] = {k, v, c} end
  if who then e.detail = d.text .. "\n" .. who.name end
  local want = M.goal_text(g)
  if #d.steps > 1 and not a then want = want .. ", and more" end
  e.detail = want .. ".\n\n" .. e.detail
  fact("How hard", HARD[d.stars or 1], SHADE[d.stars or 1])
  if d.map then fact("Where", PLACE[d.map] or d.map) end
  if d.mods then local n = {} for _, m in ipairs(d.mods) do if M.mods[m] then n[#n+1] = M.mods[m].name end end fact("Comes with", table.concat(n, ", "), ui.PURPLE) end
  if d.lend then fact("You can borrow", (d.lend:gsub("(%l)(%u)", "%1 %2"):gsub("(%u)(%u%l)", "%1 %2"))) end
  if st == "active" then
    fact("Reward", money.text(pay(d)), ui.GREEN)
    fact("Progress", progress(id, a), ui.GOLD)
    e.worn, e.action = "Taken", "Give up"
    e.pick = function(_, m)
      if B.sure == id then
        B.sure = nil M.give_up(id) m.refresh() soon(m, "Back on the board it goes", ui.GREY)
      else B.sure = id soon(m, "Sure? Once more to give up", ui.RED) zcore.bus.after(3, function() if B.sure == id then B.sure = nil end end) end
    end
  elseif st == "done" then
    e.owned = "Done"
    if id == "daily" then e.why = "Come back tomorrow" e.off = true end
  else
    e.note, e.note_color = money.text(pay(d)), {.45, .75, .15}
    if not M.saved().seen[id] and id ~= "daily" then fact("This note is", "New", ui.GOLD) end
    if M.done(id) > 0 then fact("Done before", M.done(id) .. " x") end
    e.action = "Take the job"
    e.pick = function(_, m)
      local ok, why = M.take(id)
      if ok then ui.sound("confirm") m.refresh() soon(m, d.name .. " is yours. Fly out and get started!", ui.GREEN)
      else ui.sound("fail") soon(m, why == "full" and "Three jobs are enough. Finish one first" or "Not now", ui.RED) end
    end
  end
  return e
end
local function by_people(list) -- grouped by who wrote the note; easy ones first
  local out, order = {}, {}
  for i, id in ipairs(M.list) do order[id] = i end
  table.sort(list, function(x, y) local a, b = M.jobs[x], M.jobs[y] if (a.stars or 1) ~= (b.stars or 1) then return (a.stars or 1) < (b.stars or 1) end return order[x] < order[y] end)
  for _, id in ipairs(list) do out[#out+1] = B.row(id) end
  return out
end
local function empty(text) return {{label = text, off = true, detail = "", icon = nil}} end
function B.open_jobs()
  local l, daily = {}, M.job("daily")
  for _, id in ipairs(M.available()) do if not M.jobs[id].wanted then l[#l+1] = id end end
  local rows = by_people(l)
  if daily and M.state("daily") ~= "active" then
    local e = B.row("daily")
    local s = M.saved().daily
    e.color = ui.GOLD
    local n = s.last == M.today(-1) and s.streak or s.last == M.today() and s.streak or 0
    if n > 0 then table.insert(e.facts, 2, {"Days in a row", n, ui.GOLD}) end
    table.insert(rows, 1, e)
  end
  return rows
end
function B.my_jobs()
  local rows = {}
  for _, id in ipairs(M.active()) do rows[#rows+1] = B.row(id) end
  return #rows > 0 and rows or empty("No jobs yet. Take one from the board!")
end
function B.wanted()
  local rows, more = {}, 0
  for _, id in ipairs(M.list) do
    local d = M.jobs[id]
    if d.wanted then
      local st = M.state(id)
      if st == "hidden" then
        more = more + 1
        local need = type(d.needs) == "string" and M.jobs[d.needs]
        rows[#rows+1] = {label = "???", icon = M.icon(d), detail = "Nobody has seen this one yet.", locked = need and "First: " .. need.name:gsub("WANTED: ", "") or "First: finish everybody else"}
      elseif st ~= "active" then rows[#rows+1] = B.row(id) end
    end
  end
  return #rows > 0 and rows or empty("The town is safe. For now.")
end
function B.challenges()
  local rows = {}
  local forced = {}
  for _, id in ipairs(M.active()) do for _, m in ipairs(M.job(id).mods or {}) do forced[m] = M.job(id).name end end
  for _, id in ipairs(M.mod_list) do
    local d = M.mods[id]
    local on = M.is_on(id)
    local flip = function(_, m)
      if forced[id] then m.say("Stays on for " .. forced[id], ui.PURPLE) return end      -- a job needs it: the switch would only change what happens after
      M.switch(id, not on) m.refresh(nil, B.line())
    end
    rows[#rows+1] = {label = d.name, icon = d.icon, detail = d.text, on = on or forced[id] ~= nil, pick = flip, turn = flip, action = on and "Switch off" or "Switch on",
      facts = {{"Extra cash", string.format("+%d%%", math.floor(d.bonus * 100 + .5)), ui.GREEN}, {"Next flight pays", string.format("x%.1f", M.multiplier(M.wanted())), ui.GOLD}, forced[id] and {"Needed for", forced[id], ui.PURPLE} or nil}}
  end
  return rows
end
function B.finished()
  local l = {}
  for _, id in ipairs(M.list) do if M.state(id) == "done" then l[#l+1] = id end end
  local rows = by_people(l)
  for _, e in ipairs(rows) do local d = M.jobs[e.id] e.detail = "\"" .. (d.thanks or "Thanks!") .. "\"\n" .. (M.people[d.giver or ""] or {name = ""}).name end
  return #rows > 0 and rows or empty("Nothing finished yet. The board believes in you.")
end
function B.line()
  local on, k = 0, M.multiplier(M.wanted())
  for id in pairs(M.saved().mods) do if M.mods[id] then on = on + 1 end end
  local n = 0 for _ in ipairs(M.list) do n = n + 1 end
  return string.format("Jobs taken: %d of %d     Finished: %d of %d%s", #M.active(), M.MAX, M.done_count(), n, k > 1 and string.format("     Challenges on: all cash x%.1f", k) or "")
end
function B.open(tab)
  local tabs = {{label = "Notes", items = B.open_jobs}, {label = "My jobs", items = B.my_jobs}, {label = "Wanted", items = B.wanted}, {label = "Challenges", items = B.challenges}, {label = "Done", items = B.finished}}
  local m
  m = ui.menu{title = "JOBS", text = B.line(), tabs = tabs, tab = tab or 1, panel = true, close = function()
    B.menu = nil
    for _, id in ipairs(M.available()) do M.saved().seen[id] = true end
    M.saved().told = 0
    zcore.save.soon()
  end}
  B.menu = m
  return m
end
zcore.bus.on("job_taken", function() if B.menu and B.menu.open then B.menu.refresh(nil, B.line()) end end, "jobs")
zcore.bus.on("job_given_up", function() if B.menu and B.menu.open then B.menu.refresh(nil, B.line()) end end, "jobs")
zcore.stands.define("jobs", {at = {6650, -7330}, yaw = 184, model = pack.art("map/jobs_board"), radius = 230, prompt_up = 335, open = function() B.open() end})
