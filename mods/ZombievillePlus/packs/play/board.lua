-- The PLAY board: everything about the next mission in one place. It takes over the MAPS board (same stand, same spot); the mission still
-- starts in the READY circle, and the difficulty stays on the game's own kiosk.
local P = ...
local zcore = P.zcore
local bus, ui, maps, save = zcore.bus, zcore.ui, zcore.maps, zcore.save

local MINUTES = {2, 4, 6}
local START = {{"own", "Your guns"}, {"bat", "Just a bat"}}
local SODAS = {{"off", "Off"}, {"found", "Found"}, {"machines", "Machines"}}
local ULTIMATE = {{"off", "Off"}, {"stomp", "Stomp"}, {"horn", "Air horn"}, {"burp", "Turbo burp"}}
local MODES = {
  {id = "classic", name = "Classic", text = "The game as you know it. Survive as long as you can, or catch a chopper."},
  {id = "mutation", name = "Mutation run", text = "Every so many kills, the game stops and you pick 1 of 3 wild upgrades. They stack up until the mission ends."},
  {id = "sandbag", name = "Sandbag defense", text = "Hold a camp near where you land. In the breaks, buy sandbags, ball cannons, bug zappers and traps."},
  {id = "madness", name = "One-type madness", text = "A whole night of one creature. Left and right choose which."},
}

local function couch() return zcore.packs.loaded.couch and zcore.settings.get("couch", "players") or nil end
local function guest() if bus.guest then ui.toast("Nice try", "The host sets up the night", {color = ui.GOLD, seconds = 4}) return true end end
local function mode_name() for _, m in ipairs(MODES) do if m.id == P.save.mode then return m.name end end return "Classic" end
local function night() local c = P.save.mode == "madness" and P.madness.chosen() return c and c.name .. " night" or mode_name() end
local function map_name() return maps.chosen and maps.defs[maps.chosen] and maps.defs[maps.chosen].name or "Zombieville" end
function P.summary()
  local s = P.save
  local n = couch()
  local on = 0
  for _, id in ipairs(zcore.missions.mod_list) do if zcore.missions.is_on(id) then on = on + 1 end end
  return night() .. "     " .. map_name() .. (s.start == "bat" and "     Just a bat" or "") .. "     " .. (s.way == "chopper" and "Chopper after " .. s.after .. " min" or "Till you drop")
    .. (n and n > 1 and "     " .. n .. " players" or "") .. (on > 0 and "     " .. on .. (on == 1 and " challenge" or " challenges") or "")
end

local function modes()
  local l = {}
  for _, m in ipairs(MODES) do
    local function choose() if guest() then return end P.save.mode = m.id save.soon() end
    local e = {label = m.name, detail = m.text, note = not m.soon and m.name == mode_name() and "Picked" or nil, locked = m.soon and "Not built yet. It comes later." or nil, pick = choose}
    if m.id == "madness" then
      local c = P.madness.chosen()
      if not c then e.locked = "No creatures: the creature packs are switched off"
      else
        e.note = c.name .. (P.save.mode == "madness" and ", picked" or "")
        e.turn = function(_, _, dir) if guest() then return end P.madness.turn(dir) save.soon() end
        e.action = "Pick"
      end
    end
    l[#l+1] = e
  end
  return l
end
local function places()
  local l = {{label = "Zombieville", detail = "The old neighborhood. You know every lawn by now."}}
  local ids = {} for id in pairs(maps.defs) do ids[#ids+1] = id end table.sort(ids, function(a, b) return maps.defs[a].name < maps.defs[b].name end)
  for _, id in ipairs(ids) do local d = maps.defs[id] if not d.hidden then l[#l+1] = {label = d.name, detail = d.blurb, icon = d.icon, id = id} end end
  for _, e in ipairs(l) do
    local key = e.id or "old"
    local best, got = P.progress.best(key), P.progress.medals(key)
    e.note = maps.chosen == e.id and "Next stop" or best and best.name or nil
    e.facts = {}
    for i, m in ipairs(P.progress.MEDALS) do e.facts[i] = {m.name .. ": " .. m.goal, got[tostring(i)] and "Got it" or zcore.money.text(m.pay), got[tostring(i)] and m.color or ui.GREEN} end
    e.pick = function()
      if guest() then return end
      maps.choose(e.id)
      save.get("maps", {chosen = "", played = {}}).chosen = e.id or ""
      save.soon()
      if e.id and not bus.alone() then ui.toast(e.label, "Everybody needs this mod, or they fall through the floor", {color = ui.GOLD, seconds = 6}) end
    end
  end
  return l
end
local function rules()
  local s = P.save
  local stay = s.way ~= "chopper"
  local function way() if guest() then return end s.way = stay and "chopper" or "stay" save.soon() end
  local function after(_, _, dir)
    if guest() then return end
    local at = 2 for i, m in ipairs(MINUTES) do if m == s.after then at = i end end
    s.after = MINUTES[(at - 1 + (dir or 1)) % #MINUTES + 1]
    save.soon()
  end
  local function powers() if guest() then return end s.powers = not s.powers save.soon() end
  local function choice(label, key, list, detail)
    local at = 1
    for i, c in ipairs(list) do if c[1] == s[key] then at = i end end
    local function turn(_, _, dir) if guest() then return end s[key] = list[(at - 1 + (dir or 1)) % #list + 1][1] save.soon() end
    return {label = label, note = list[at][2], turn = turn, action = "Change", detail = detail}
  end
  local function flavors() if guest() then return end s.flavors = not s.flavors save.soon() end
  local function wonder() if guest() then return end s.wonder = not s.wonder save.soon() end
  return {
    {label = "Way out", note = stay and "Till you drop" or "Chopper", turn = way, action = "Change",
     detail = "Chopper: after a while a ring shows up. Call it, hold out, climb on, and take a cash bonus home. Till you drop: the game as it was."},
    {label = "Chopper comes after", note = s.after .. " min", turn = after, off = stay, action = "Change",
     detail = "How long you fight before the ring shows up."},
    {label = "Power-ups", on = s.powers, turn = powers, pick = powers, action = s.powers and "Switch off" or "Switch on",
     detail = "Now and then a zombie drops one: Big Red Button, Angry Coffee, Full Pockets or Double Coupon."},
    choice("Start with", "start", START, "Just a bat: no free weapon crates. A gun truck near the start sells guns for the cash you pick up that night."),
    choice("Sodas", "sodas", SODAS, "Little powers until the mission ends or you go down. Found: zombies drop cans. Machines: buy them near the start."),
    choice("Ultimate move", "ultimate", ULTIMATE, "40 kills charge it. Then press B, or click the left stick."),
    {label = "Ammo flavors", on = s.flavors, turn = flavors, pick = flavors, action = s.flavors and "Switch off" or "Switch on",
     detail = "Zombies now and then drop a bottle: your gun burns, freezes, shocks or throws a party."},
    {label = "Wonder guns", on = s.wonder, turn = wonder, pick = wonder, action = s.wonder and "Switch off" or "Switch on",
     detail = "Once in a long while, a golden crate: a ray gun, a bubble blaster or a fish."},
  }
end
local function buddy_row()
  local s, at = P.save, 1
  for i, b in ipairs(P.buddy.list) do if b.id == s.buddy then at = i end end
  local who = P.buddy.list[at]
  local function turn(_, _, dir) if guest() then return end s.buddy = P.buddy.list[(at - 1 + (dir or 1)) % #P.buddy.list + 1].id save.soon() end
  return {label = "Buddy", note = who.name, turn = turn, action = "Change",
    detail = who.say and who.say .. (who.skin and " " .. zcore.money.text(P.buddy.fee) .. " a night." or "") or "Somebody to tag along: a dog that fetches, or hired help that shoots."}
end
local function team()
  local n = couch()
  if not n then return {buddy_row(), {label = "Just you", detail = "Two to four players on one screen come with the Couch Co-op pack.", pick = function() end}} end
  local function players(_, _, dir)
    zcore.settings.set("couch", "players", (n - 1 + (dir or 1)) % 4 + 1)
  end
  local revive = zcore.settings.get("couch", "revive")
  local function flip() zcore.settings.set("couch", "revive", not revive) end
  return {
    {label = "Players", note = n == 1 and "Just me" or tostring(n), turn = players, action = "Change",
     detail = "One gamepad each, one screen. The town reloads when you close this board."},
    {label = "Reviving", on = revive, turn = flip, pick = flip, action = revive and "Switch off" or "Switch on",
     detail = "A downed player can be got up: stand over them and hold A."},
    buddy_row(),
  }
end
local function challenges()
  local M, l = zcore.missions, {}
  for _, id in ipairs(M.mod_list) do
    local d, on = M.mods[id], M.is_on(id)
    local function flip() if guest() then return end M.switch(id, not on) end
    l[#l+1] = {label = d.name, detail = d.text, icon = d.icon, on = on, turn = flip, pick = flip, action = on and "Switch off" or "Switch on",
      facts = {{"Extra cash", "+" .. math.floor((d.bonus or 0) * 100 + .5) .. "%", ui.GREEN}}}
  end
  if #l == 0 then l[1] = {label = "Nothing here yet", detail = "Challenges come with the jobs pack.", pick = function() end} end
  return l
end

local function progress()
  local R, l = P.progress, {}
  for _, id in ipairs({"dog", "stabby", "goose"}) do
    local d, n, s = R.PETS[id], R.count(id), R.stage(id)
    if id == "dog" or n > 0 then
      local next_at = d.at[s + 1]
      l[#l+1] = {label = d.name, note = d.forms[s + 1], pick = function() end,
        detail = next_at and ("Grows at " .. next_at .. " " .. d.unit .. ". So far: " .. n .. ".") or "Fully grown. " .. n .. " " .. d.unit .. "."}
    end
  end
  for _, e in ipairs(R.used()) do
    local lv, next_at = R.level(e), R.LEVELS[R.level(e) + 1]
    l[#l+1] = {label = R.gun_name(e), note = lv > 0 and "Level " .. lv or nil, pick = function() end,
      detail = "Its bonus: " .. R.kind(e).line .. ".", facts = {{"Kills", next_at and R.kills(e) .. " of " .. next_at or tostring(R.kills(e)), ui.GOLD}}}
  end
  l[#l+1] = {label = "Gun mastery", pick = function() end, detail = "Every gun you kill with levels up at " .. table.concat(R.LEVELS, ", ") .. " kills and gets its own small bonus."}
  return l
end

function P.open()
  local m
  local function live(build) return function() local l = build() if m then m.line_is(P.summary()) end return l end end
  local tabs = {{label = "Mode", items = live(modes)}, {label = "Map", items = live(places)}, {label = "Rules", items = live(rules)},
    {label = "Team", items = live(team)}, {label = "Progress", items = live(progress)}, {label = "Challenges", items = live(challenges)}}
  m = ui.menu{title = "PLAY", text = P.summary(), tabs = tabs, panel = true, rows = 5}
  P.menu = m
  return m
end

local function take_over() local d = zcore.stands.defs.maps if d then d.open = P.open end end
take_over()
bus.on("town", take_over)
