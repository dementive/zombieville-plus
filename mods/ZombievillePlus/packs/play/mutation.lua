-- Mutation run: every so many kills the game stops and you pick 1 of 3 wild upgrades. They last until the mission ends.
-- Here: the list, when they are offered and the pick screen. What each one does is in mutants.lua.
local P = ...
local zcore, pack = P.zcore, P.pack
local UEHelpers = require("UEHelpers")
local bus, ui, missions = zcore.bus, zcore.ui, zcore.missions

local M = {first = 12, grow = 6, kills = 0, next = 12, done = 0, waiting = 0, got = {}}    -- kills for the first one, and how much longer each next one takes
P.mutations = M

-- text: what each level does, one line for each
M.list = {
  popcorn = {name = "Popcorn Zombies", text = {"1 dead zombie in 4 pops and hurts the ones beside it.", "2 dead zombies in 5 pop.", "More than half of them pop."}},
  pinball = {name = "Pinball Wizard", text = {"Each kill pings a steel ball into one more zombie.", "The ball bounces off two zombies.", "The ball bounces off three."}},
  flamingo = {name = "Guard Flamingo", text = {"A lawn flamingo circles you and bonks zombies.", "Two flamingos. A flock, legally.", "Three flamingos."}},
  gnome = {name = "Gnome Guard", text = {"Every 10 kills you drop a gnome. It blows up in the first face.", "A gnome every 8 kills.", "A gnome every 6 kills."}},
  hotfeet = {name = "Hot Feet", text = {"You leave fire where you run.", "The fire stays longer.", "The fire stays even longer."}},
  chill = {name = "Cold Shoulder", text = {"Zombies near you move in slow motion.", "Slower, from further off.", "Nearly stopped. Very rude."}},
  sneeze = {name = "Allergies", text = {"Now and then you sneeze, and everything near flies back.", "Bigger sneezes, more often.", "Call a doctor."}},
  vampire = {name = "Vampire Snacks", text = {"Every kill gives a little health back.", "More health for every kill.", "Every kill is a full snack."}},
  goblin = {name = "Ammo Goblin", text = {"Kills put bullets back in the gun in your hands.", "More bullets for every kill.", "The goblin works overtime."}},
  tips = {name = "Tip Jar", text = {"Every kill pays $3 more.", "Every kill pays $6 more.", "Every kill pays $9 more."}},
  tackle = {name = "Linebacker", text = {"Sprint into zombies and they go flying.", "Harder tackles, wider shoulders.", "Nobody gets past you."}},
  bubble = {name = "Bubble Wrap", text = {"Every 20 seconds, a bite bounces right off.", "Every 14 seconds.", "Every 9 seconds."}},
  lucky = {name = "Lucky Duck", text = {"Things drop twice as often.", "Three times as often.", "Four times as often."},
    when = function() return P.rules.powers or P.rules.flavors or P.rules.sodas == "found" end},
  fuse = {name = "Short Fuse", text = {"Your ultimate move charges in 30 kills.", "It charges in 22 kills.", "It charges in 16 kills."},
    when = function() return P.ultimate.list[P.rules.ultimate] ~= nil end},
}
M.order = {"popcorn", "pinball", "flamingo", "gnome", "hotfeet", "chill", "sneeze", "vampire", "goblin", "tips", "tackle", "bubble", "lucky", "fuse"}
local LUCK, FUSE = {2, 3, 4}, {30, 22, 16}

function M.active() return bus.in_mission and P.rules.mode == "mutation" and bus.host() end
function M.level(id) return M.got[id] or 0 end

local function left()                          -- what can still be offered
  local out = {}
  for _, id in ipairs(M.order) do
    local d = M.list[id]
    if M.level(id) < #d.text and (not d.when or d.when()) then out[#out+1] = id end
  end
  return out
end
function M.offer()
  local a, out = left(), {}
  while #out < 3 and #a > 0 do out[#out+1] = table.remove(a, math.random(#a)) end
  return out
end
function M.give(id)
  local d = M.list[id]
  if not d or M.level(id) >= #d.text then return false end
  M.got[id] = M.level(id) + 1
  if id == "lucky" then P.powers.luck = LUCK[M.got[id]] end
  if id == "fuse" then P.ultimate.need = FUSE[M.got[id]] end
  return true
end

local function split_screen() local c = zcore.packs.loaded.couch return c and c.api.on end
local function shout(id)
  ui.banner(M.list[id].name:upper() .. "!", M.list[id].text[M.level(id)], {seconds = 1.6, size = 62, color = ui.PURPLE})
  missions.sound("Applause/NewRecord_Meta")
end

function M.show()
  local ids = M.offer()
  if #ids == 0 then return false end
  if not (bus.alone() or split_screen()) then    -- online the time cannot stop for one player: chance picks
    M.give(ids[1]) shout(ids[1])
    return true
  end
  local picked, m = false, nil
  local function take(id)
    if picked then return end
    picked = true
    M.give(id)
    if m then m.close() end
    shout(id)
  end
  local items = {}
  for i, id in ipairs(ids) do
    local d, n = M.list[id], M.level(id) + 1
    items[i] = {label = d.name, detail = d.text[n], icon = pack.art("icon_mut_" .. id .. ".png"), note = n == 1 and "New" or n == #d.text and "Level " .. n .. " (max)" or "Level " .. n,
      action = "Take", pick = function() take(id) end}
  end
  m = ui.menu{title = "MUTATION!", text = split_screen() and "Pick one. You all get it until the mission ends." or "Pick one. It lasts until the mission ends.", items = items, rows = 3, w = 1100, money = false, pause = true,
    color = ui.PURPLE, exit = "Surprise me", settle = .8, back = function() return true end,      -- it pops up mid-fight: no stray shot or Esc
    close = function() if not picked then take(ids[math.random(#ids)]) end M.menu = nil end}
  M.menu = m
  M.drop = function() picked = true m.close() end      -- the mission is over: no pick at all
  if split_screen() and not m.paused then        -- everyone is on the same sofa: stop the time for them all
    m.paused = true
    UEHelpers.GetGameplayStatics():SetGamePaused(UEHelpers.GetPlayer(), true)
  end
  return true
end

local function leaving() local s = P.chopper.state() return s and (s.phase == "leaving" or s.phase == "gone") end
local hold = 0                                 -- a moment between the kill that earned it and the screen
bus.on("tick", function(dt)
  if dt <= 0 or M.waiting == 0 or not M.active() then return end
  if ui.open_menu or leaving() or #P.guns.players() == 0 then hold = .6 return end
  hold = hold - dt
  if hold > 0 then return end
  hold = .6
  M.waiting = M.waiting - 1
  if not M.show() then M.waiting = 0 end
end)
bus.on("kill", function()
  if not M.active() then return end
  M.kills = M.kills + 1
  while M.kills >= M.next do
    M.waiting, M.done = M.waiting + 1, M.done + 1
    M.next = M.next + M.first + M.grow * M.done
    hold = .6
  end
end)

local function reset()
  M.kills, M.next, M.done, M.waiting, M.got = 0, M.first, 0, 0, {}
  if P.powers then P.powers.luck = 1 end
  P.ultimate.need = P.ultimate.base
end
local function over()
  if M.menu then M.drop() end
  reset()
end
bus.on("mission", function()
  reset()
  if P.rules.mode == "mutation" then bus.after(3, function() if M.active() then ui.toast("Mutation run", "First mutation at " .. M.first .. " kills", {color = ui.PURPLE, seconds = 5}) end end) end
end)
bus.on("mission_end", over)
bus.on("stop", over)
bus.on("level", function() M.menu, M.drop = nil, nil end)
