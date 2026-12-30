-- What to do when you own everything: trophies that stand in town, the Golden Ticket (nights without end), and retirement.
local zcore, pack, M = ...
local gear, bus, fx, ui, money, danger = zcore.gear, zcore.bus, zcore.fx, zcore.ui, zcore.money, zcore.danger
local UEHelpers = require("UEHelpers")
local min, max, floor, sin, cos, rad, rnd, pi = math.min, math.max, math.floor, math.sin, math.cos, math.rad, math.random, math.pi
local S = M.S

---------------------------------------------------------------- trophies
-- need = {what is counted, how many, "in words"}; at = where it stands in town
M.trophies = {
  {id = "gary", name = "Wavy Gary", icon = "gary", price = 15000, need = {"kills", 100, "Kill 100 zombies with gadgets"}, at = {7165, -8395}, yaw = 180,
    text = "An inflatable zombie, four meters tall. He waves at everybody. He has never been happier, or alive."},
  {id = "goose_statue", name = "Statue of Sir Honksalot", icon = "goose_statue", price = 30000, need = {"petkills", 150, "Let your pet kill 150 zombies"}, at = {6830, -8590}, yaw = 180,
    text = "Bronze. Life size. The knife is real. The plaque says PEACE WAS NEVER AN OPTION."},
  {id = "disco_pole", name = "Town Disco Ball", icon = "disco_pole", price = 40000, need = {"uses", 120, "Set off 120 gadgets"}, at = {6690, -8140}, yaw = 180,
    text = "It never stops turning. The neighbors complained. The neighbors were eaten."},
  {id = "brain_fountain", name = "Brain Fountain", icon = "brain_fountain", price = 50000, need = {"kills", 750, "Kill 750 zombies with gadgets"}, at = {7060, -8240}, yaw = 180,
    text = "Bubbling green goo and a big pink brain. It really brings the parking lot together. Please do not drink."},
  {id = "throne", name = "The Porcelain Throne", icon = "throne", price = 100000, need = {"nights", 5, "Survive 5 nights with one Golden Ticket"}, at = {7230, -7690}, yaw = 180,
    text = "Solid gold where it counts. You rule this town now. Sit down. Take your time."},
}
local built = {}
local function building(name, x, y, yaw)
  local z = gear.ground(x, y, 60) or 12
  local a = UEHelpers.GetWorld():SpawnActor(StaticFindObject("/Script/Engine.StaticMeshActor"), {X = x, Y = y, Z = z}, {Pitch = 0, Yaw = 0, Roll = 0})
  a.StaticMeshComponent:SetMobility(2)
  zcore.assets.building(a, pack.art("map/market_" .. name), {X = x, Y = y, Z = z}, yaw)
  return {actor = a, x = x, y = y, z = z, parts = {}}
end
local COLORS = {{1, .15, .45}, {.15, .75, 1}, {.45, 1, .2}, {1, .7, .1}}
local function put(t)
  if built[t.id] then return built[t.id] end
  local b
  if t.id == "gary" then
    b = {x = t.at[1], y = t.at[2], z = gear.ground(t.at[1], t.at[2], 60) or 12, parts = {}}
    b.gary = gear.puppet(pack.art("creatures/market_gary"), {at = {X = b.x, Y = b.y, Z = b.z}, yaw = t.yaw})
    b.parts[1] = b.gary
  else
    b = building(t.id, t.at[1], t.at[2], t.yaw)
    if t.id == "disco_pole" then
      b.ball = gear.prop(M.model("disco"), {at = {X = b.x - 62, Y = b.y, Z = b.z + 268}, scale = .62})
      b.parts[1] = b.ball
      b.beams = {}
      for i = 1, 8 do                                      -- four soft beams, and spots of light that wander over the asphalt
        local c = COLORS[(i - 1) % 4 + 1]
        b.beams[i] = {spot = M.patch({X = b.x, Y = b.y, Z = b.z + 3 + i * .3}, c, .75), ray = i < 5 and M.light({X = b.x - 62, Y = b.y, Z = b.z + 262}, c, .34) or nil}
        b.parts[#b.parts+1] = b.beams[i].spot b.parts[#b.parts+1] = b.beams[i].ray
      end
    elseif t.id == "throne" then
      zcore.stands.define("market_throne", {at = {t.at[1] - 60, t.at[2]}, radius = 170, prompt_up = 320, open = function() M.flush() end})
    elseif t.id == "moon_leash" then b.moon = gear.prop(M.model("moon"), {at = {X = b.x, Y = b.y, Z = b.z + 340}, scale = 1.15, yaw = t.yaw}) b.parts[1] = b.moon end
  end
  b.id = t.id
  built[t.id] = b
  return b
end
local moon = {id = "moon_leash", at = {7350, -7935}, yaw = 180}
local stars = {}
function M.star_spot(i) return {X = 6840 - floor((i - 1) / 5) * 112, Y = -8330 + ((i - 1) % 5) * 112, Z = 12} end
function M.build_trophies()                                -- everything the player has earned, standing in town
  if not gear.host() then return end
  for _, t in ipairs(M.trophies) do if S.trophy[t.id] then put(t) end end
  if M.level("moon") > 0 then put(moon) end
  for i = #stars + 1, min(S.rank, 10) do
    local at = M.star_spot(i)
    at.Z = (gear.ground(at.X, at.Y, 60) or 12) - 4
    stars[i] = gear.prop(M.model("star"), {at = at, yaw = 180})
  end
  return built
end
function M.clear_trophies()
  for _, b in pairs(built) do
    for _, p in ipairs(b.parts) do p.remove() end
    if b.actor and b.actor:IsValid() then b.actor:K2_DestroyActor() end
  end
  if built.throne then zcore.stands.remove("market_throne") end
  for _, p in ipairs(stars) do p.remove() end
  built, stars = {}, {}
end
function M.trophy_now(id) return built[id] end
bus.on("town", M.build_trophies)
bus.on("stop", M.clear_trophies)
bus.on("level", function() built, stars = {}, {} end)
local LINES = {"You rule this town now", "Your people await your wisdom", "All hail the seat", "A moment of silence, please", "Somebody forgot to refill the paper"}
function M.flush()
  local b = built.throne
  if not b then return end
  gear.sound("ZombieSpit/ZombieGurgle_LowFrequency_Meta", {X = b.x, Y = b.y, Z = b.z + 60}, 1, .7)
  bus.after(.5, function() gear.sound("Applause/Applause_Meta") end)
  ui.toast("Long live the king of the lot", LINES[rnd(#LINES)], {icon = M.icon("throne"), seconds = 3})
  fx.burst({X = b.x - 60, Y = b.y, Z = b.z + 150}, {shape = {"confetti", "star5"}, colors = {{.9, .2, .3}, {.95, .75, .15}, {.35, .75, .9}}, count = 30, clump = 3, speed = {300, 620}, up = 2, gravity = 420, life = {1, 1.8}, size = {18, 32}, sway = 50})
end
local bubble, t = 0, 0
bus.on("tick", function(dt)
  if not bus.in_town or dt <= 0 then return end
  t = t + dt
  local b = built.disco_pole
  if b and b.ball.ok() then
    b.ball.yaw = t * 55
    for i, p in ipairs(b.beams) do
      local a, far = t * (i < 5 and 34 or -21) + i * 90 + (i > 4 and 40 or 0), (i < 5 and 230 or 330) + 80 * sin(t * .9 + i * 1.6)
      local s, r = p.spot, p.ray
      s.x, s.y, s.yaw, s.sx, s.sy = b.x - 62 + far * math.cos(rad(a)), b.y + far * sin(rad(a)), a, 1.7, 1.2
      if r then r.yaw, r.pitch, r.sx, r.sy, r.sz = a, -math.deg(math.atan(258, far)), math.sqrt(far * far + 258 * 258) / 100 * 1.08, 1.1, 1.1 end
    end
  end
  b = built.moon_leash
  if b and b.moon.ok() then b.moon.x, b.moon.y, b.moon.z = b.x + 14 * sin(t * .8), b.y + 16 * sin(t * .63), b.z + 345 + 9 * sin(t * 1.3) b.moon.roll, b.moon.yaw = 6 * sin(t * .7), 180 + 14 * sin(t * .4) end
  b = built.gary
  if b and b.gary.ok() and not b.gary.busy() and rnd() < dt / 14 then b.gary.play("honk") end
  b = built.brain_fountain
  bubble = bubble - dt
  if b and bubble <= 0 then
    bubble = .35
    fx.burst({X = b.x + rnd(-70, 70), Y = b.y + rnd(-70, 70), Z = b.z + 62}, {preset = "bubbles", count = 1, size = {12, 26}, rank = .5})
  end
end)
function M.trophy_have(tr) return min(S[tr.need[1]] or 0, tr.need[2]) end
function M.buy_trophy(id)                                  -- after paying: it is put up while you watch
  S.trophy[id] = true
  zcore.save.soon()
  local b = M.build_trophies()[id]
  if b then
    zcore.camera.look_at({X = b.x, Y = b.y, Z = b.z}, 3)
    bus.after(.4, function()
      fx.burst({X = b.x, Y = b.y, Z = b.z + 60}, {shape = {"confetti", "star5"}, colors = {{.9, .2, .3}, {.95, .75, .15}, {.35, .75, .9}}, count = 45, clump = 3, speed = {300, 800}, up = 2, gravity = 420, life = {1, 1.9}, size = {18, 34}, sway = 50})
      fx.burst({X = b.x, Y = b.y, Z = b.z + 15}, {preset = "dust", count = 16})
      gear.sound("Applause/NewRecord_Meta")
    end)
  end
end

---------------------------------------------------------------- retirement
-- It takes nothing away. It costs a party and a number of gadget kills since the last one, and gives a star in the pavement, a coloured ring
-- around your gadgets, and 3% more cash and gadget power, for good, up to ten times.
M.RANKS = 10
function M.retire_price() return min(250000, 75000 + 50000 * S.rank) end
function M.retire_need() return 250 + 150 * S.rank end
local function rank_mods() M.mods.rank = S.rank > 0 and {cash = 1 + .03 * S.rank, power = 1 + .03 * S.rank} or nil end
rank_mods()
local BYE = {"You retired. It lasted six seconds.", "The beach was closed. Welcome back.", "You got a gold watch. You sold it. Welcome back.", "You tried gardening. The garden tried back.", "Golf is not for you. Welcome back.",
  "You wrote a book. It bit you.", "The cruise ship was full of them. Welcome back.", "You missed the smell. Welcome back.", "Nobody at the home could aim. Welcome back.", "Last time. Really. Probably."}
function M.retire()                                        -- after paying
  S.rank, S.since = S.rank + 1, 0
  rank_mods()
  zcore.save.now()
  M.build_trophies()
  local at = M.star_spot(min(S.rank, 10))
  zcore.camera.look_at(at, 3.5)
  ui.banner("HAPPY RETIREMENT!", BYE[min(S.rank, #BYE)], {seconds = 3.6})
  gear.sound("Applause/Applause_Meta")
  for i = 0, 2 do bus.after(.3 + i * .6, function() fx.burst({X = at.X, Y = at.Y, Z = at.Z + 20}, {shape = {"confetti", "star5", "heart"}, colors = {{.9, .2, .3}, {.95, .75, .15}, {.35, .75, .9}, {.6, .35, .85}}, count = 40, clump = 3, speed = {300, 850}, up = 2.2, gravity = 420, life = {1, 1.9}, size = {18, 34}, sway = 50}) end) end
end

---------------------------------------------------------------- the Golden Ticket
-- One night = 60 seconds. Every night is worth more and is meaner. After each one: take the money, or stay. Dying costs three quarters of the pot.
M.TICKET, M.NIGHT = 7500, 60
function M.night_pay(n) return 2500 * n end
local MENU = {
  {"Appetizers", "They are just getting started", {"Basic", "Basic", "Fast"}},
  {"Fast Food", "Eat and run. They do both.", {"Fast"}},
  {"Big Boned", "Large portions tonight", {"Slow", "Basic", "Basic"}, boss = true},
  {"Spit Take", "Bring an umbrella", {"Spitter", "Spitter", "Basic"}},
  {"Dinner and a Show", "The show explodes", {"Boomer", "Fast"}},
  {"All You Can Eat", "Yes, you are the buffet", {"Basic", "Fast", "Slow", "Spitter", "Boomer"}, boss = true},
}
local run
function M.ticket_run() return run end
-- go(): the ticket is paid for. Off to the helicopter with you.
function M.go()
  S.ticket = 1
  zcore.save.soon()
  local c, p = FindFirstOf("BP_MissionStartCircle_C"), UEHelpers.GetPlayer()
  ui.banner("GOLDEN TICKET", "Get to the chopper. Bring snacks.", {seconds = 2.4})
  gear.sound("Applause/NewRecord_Meta")
  if not (c and c:IsValid() and p:IsValid()) then return end
  local a = c:K2_GetActorLocation()
  bus.after(1.2, function()
    if not (bus.in_town and p:IsValid() and c:IsValid()) then return end
    fx.burst(p, {preset = "stars", count = 14})
    local z = p:K2_GetActorLocation().Z
    p:K2_SetActorLocation({X = a.X - 260, Y = a.Y - 60, Z = z}, false, {}, true)
    bus.after(.35, function() if bus.in_town and p:IsValid() then p:K2_SetActorLocation({X = a.X, Y = a.Y, Z = z}, false, {}, true) end end)
  end)
end
local function mode() local g = UEHelpers.GetGameModeBase() return g:IsValid() and g or nil end
local function begin_night()
  local r = run
  r.n = r.n + 1
  r.t, r.next, r.beep = 0, 4, 5
  r.menu = r.n <= #MENU and MENU[r.n] or MENU[rnd(2, #MENU)]
  local g = mode()
  if g then g.DifficultyLevel = max(g.DifficultyLevel, r.base + 3 * (r.n - 1)) g.SpawningEnabled = true end
  ui.banner("NIGHT " .. r.n .. ": " .. r.menu[1], r.menu[2], {seconds = 2.6, size = 70})
  if r.menu.boss then bus.after(12, function() if run == r and bus.in_mission then
    local b = zcore.gear.me()
    local at = b and zcore.missions.spot{min = 600, max = 1100}
    local arr = g and at and g[(r.n % 6 == 0) and "SlowZombies" or "BasicZombies"].PoolArray
    for i = 1, arr and #arr or 0 do local z = arr[i] if z:IsValid() and z.ZombieState == 0 then z:Spawn({X = at.X, Y = at.Y, Z = at.Z + 60}, UEHelpers.GetPlayer(), 1, g.DifficultyLevel, true) break end end
  end end) end
end
local function sunrise()                                   -- the end of a night: whoever is still up burns
  local at = gear.me()
  local n = 0
  ui.banner("SUNRISE", "Night " .. run.n .. " is over. They hate this part.", {seconds = 2, color = {1, .66, .25}})
  bus.emit("market_night", run.n)                            -- a night counts when it has been survived
  if at then
    fx.flash({X = at.X, Y = at.Y, Z = at.Z + 400}, {color = {1, .7, .35}, power = 7, reach = 3500, seconds = 1.2})
    for i, e in ipairs(gear.near(at, 6000)) do bus.after(.1 + (i % 12) * .06, function() if gear.alive(e) then zcore.zombies.kill({z = e.z}, "burn", {X = 0, Y = 0, Z = 150}) end end) n = n + 1 end
  end
  local g = mode()
  if g then g.SpawningEnabled = false end
  local r = run                                           -- those who were still climbing out of the ground: once more, before the question
  bus.after(1.6, function()
    local me = run == r and bus.in_mission and gear.me()
    if me then for _, e in ipairs(gear.near(me, 6000)) do zcore.zombies.kill({z = e.z}, "burn", {X = 0, Y = 0, Z = 150}) end end
  end)
end
local function cash_out()
  local r = run
  run = nil
  S.ticket = 0
  money.add(r.pot)
  S.nights = max(S.nights, r.n)
  zcore.save.now()
  ui.banner("+" .. money.text(r.pot), "You left while it was good. Nobody does that.", {seconds = 2.8, color = ui.GREEN})
  ui.sound("bigmoney")
  local g = mode()
  if g then g.SpawningEnabled = true end
end
M.cash_out = function() if run then cash_out() end end
M.next_night = function() if run and run.wait then run.wait = nil begin_night() end end
local function ask()                                       -- the game stands still while you think about your life choices
  local r = run
  local more = M.night_pay(r.n + 1)
  local m
  local function choose(f) return function() r.answered = true m.close() f() end end
  m = ui.menu{title = "NIGHT " .. r.n .. " SURVIVED", text = "The pot: " .. money.text(r.pot), pause = true, exit = "Take the money", w = 900, rows = 2,
    settle = .9, back = function() return true end,            -- it pops up mid-fight: a shot or a stray Esc must not end the run
    items = {
    {label = "Take the money", detail = "Put " .. money.text(r.pot) .. " in your pocket. The mission goes on like any other.", icon = "/Game/Widgets/MainHUD/Mat/M_CashIcon.M_CashIcon", pick = choose(cash_out)},
    {label = "One more night", detail = "Night " .. r.n + 1 .. " adds " .. money.text(more) .. ". Die, and you keep a quarter of the pot.", icon = M.icon("ticket"), pick = choose(M.next_night)}},
    close = function() if not r.answered and run == r then r.answered = true cash_out() end end}
  M.ask_menu = m
end
bus.on("mission", function()
  if S.ticket ~= 1 or not gear.host() then return end
  local g = mode()
  run = {n = 0, pot = 0, base = max(8, g and g.DifficultyLevel or 8), t = 0}
  bus.after(2.5, function() if run and bus.in_mission then begin_night() end end)
end)
bus.on("tick", function(dt)
  local r = run
  if not r or r.n == 0 or r.wait or dt <= 0 or not bus.in_mission then return end
  r.t = r.t + dt
  r.next = r.next - dt
  local left = M.NIGHT - r.t
  if r.next <= 0 and left > 8 then
    r.next = max(6, 11 - r.n * .5)
    zcore.missions.horde(min(12, 3 + r.n), {type = r.menu[3]})
  end
  if left <= r.beep and left > 0 then
    ui.pop(UEHelpers.GetPlayer(), tostring(r.beep), {size = 44, color = ui.GOLD, seconds = .8})
    ui.sound("CountdownBeep/CountdownBeep_Meta", .7)
    r.beep = r.beep - 1
  end
  if left <= 0 then
    r.wait = true
    r.answered = nil
    r.pot = r.pot + M.night_pay(r.n)
    S.nights = max(S.nights, r.n)
    zcore.save.soon()
    sunrise()
    local p = UEHelpers.GetPlayer()
    if p:IsValid() and not p.IsDead then p.CurrentHealth = min(p.MaxHealth, p.CurrentHealth + p.MaxHealth * .35) p:UpdateHealthBar(false) end
    danger.grace(4)
    bus.after(2.4, function() if run == r and r.wait and bus.in_mission and not UEHelpers.GetPlayer().IsDead then ask() end end)
  end
end)
local function lost()
  local r = run
  if not r then return end
  run = nil
  S.ticket = 0
  local n = floor(r.pot / 4)
  if n > 0 then
    money.add(n)
    bus.after(1.5, function() ui.toast("The pot is gone", "They let you keep " .. money.text(n) .. " for the bus", {icon = M.icon("ticket"), seconds = 5}) end)
  end
  zcore.save.soon()
end
bus.on("player_died", lost)
bus.on("mission_end", lost)
bus.on("level", function() run = nil end)
