-- Kill streaks. Kills that follow each other quickly count together; at 5, 10, 25, 50 and 100 the street celebrates, and it gets sillier
-- every time. Beyond 100 there is something every 50. Only a show: no money, no power, nothing that stays on the screen.
local J = ...
local zcore, bus, fx = J.zcore, J.zcore.bus, J.zcore.fx
local rnd, sin, cos, max, min, floor, pi = math.random, math.sin, math.cos, math.max, math.min, math.floor, math.pi
local S = {count = 0, best = 0, GAP = 4.5}
J.streaks = S
local B = fx.burst
local function art(n) return J.pack.art("juice_" .. n) end
local PARTY = {{.95, .22, .25}, {.98, .72, .12}, {.22, .72, .35}, {.18, .55, .95}, {.85, .30, .85}, {1, .95, .85}}
local running = {}                                        -- shows that last: {t, secs, fn, every, next}
local function run(secs, every, fn) running[#running+1] = {t = 0, secs = secs, every = every, next = 0, fn = fn} end
local function here(up) local x, y, z = J.me() if x then return {X = x, Y = y, Z = z + (up or 0)} end end
local function around(r0, r1, up)
  local p = here(up)
  if not p then return end
  local a, r = rnd() * 2 * pi, r0 + rnd() * (r1 - r0)
  p.X, p.Y = p.X + cos(a) * r, p.Y + sin(a) * r
  return p
end
local function say(n, text, color)
  local p = here(210)
  if not p then return end
  if zcore.ui.pop then zcore.ui.pop(p, n .. " IN A ROW", {color = color, size = n >= 25 and 54 or 40, seconds = 1.6, key = "streak"}) end
  if text then zcore.ui.toast(text, nil, {seconds = 3, color = color}) end
end
local function ring(color, size, life, grow)
  local p = here(6)
  if p then B(p, {shape = "shock", soft = true, ground = true, color = color, glow = 3, count = 1, size = size, speed = 0, gravity = 0, spin = 0, life = life, grow = grow, fade = true, exact = true}) end
end
local function confetti(p, n)
  if p then B(p, {shape = "confetti", colors = PARTY, count = n, clump = 6, wide = 1.2, size = {17, 28}, speed = {320, 640}, up = 3, gravity = 330, drag = 1.7, sway = 60, life = {1.5, 2.6}, spin = {-300, 300}, rank = .85}) end
end

---------------------------------------------------------------- the shows
S.SHOWS = {}
local W = S.SHOWS
function W.stars()                                        -- 5: a crown of stars flies off your head
  local p = here(90)
  if not p then return end
  ring({1, .82, .35}, 150, .45, 2.4)
  for i = 1, 8 do local a = i / 8 * 2 * pi B(p, {shape = "star5", color = i % 2 == 0 and {1, .80, .18} or {1, .97, .75}, glow = 1.8, count = 1, size = 34, dir = {X = cos(a), Y = sin(a), Z = .55}, spread = 0, speed = 430, gravity = 560, drag = 1, life = .95, spin = i % 2 == 0 and 260 or -260, exact = true}) end
end
function W.confetti()                                     -- 10: two party cannons
  ring({.95, .35, .75}, 170, .5, 2.8)
  confetti(here(70), 36)
  bus.after(.25, function() confetti(here(120), 30) end)
  J.shake(.35, .2)
end
local function rocket(p, c, c2, shape)
  if not p then return end
  B(p, {shape = "spark", soft = true, color = {1, .9, .7}, glow = 5, count = 3, size = {16, 22}, dir = {X = 0, Y = 0, Z = 1}, spread = .03, speed = {700, 760}, gravity = 500, drag = .2, life = .55, exact = true})
  bus.after(.55, function()
    local q = {X = p.X, Y = p.Y, Z = p.Z + 310}
    J.flash(q, {color = c, power = 3, reach = 1700, seconds = .55, up = 0})
    B(q, {shape = "glow", soft = true, color = c, glow = 5, count = 1, size = 330, speed = 0, gravity = 0, spin = 0, life = .16, exact = true})
    for i = 1, 14 do                                       -- a round ball of sparks, not a random cloud
      local a, h = i * 2.39996, 1 - (i - .5) / 7
      local r = math.sqrt(max(0, 1 - h * h))
      B(q, {shape = shape or "star5", soft = true, color = i % 2 == 0 and c or c2, glow = 3, count = 1, size = 26, dir = {X = cos(a) * r, Y = sin(a) * r, Z = h}, spread = .05, speed = 520, gravity = 150, drag = 2, life = {.9, 1.3}, spin = 200, exact = true, rank = .9})
    end
    B(q, {shape = "ember", soft = true, colors = {c, c2}, glow = 5, count = 24, clump = 6, size = {9, 15}, speed = {200, 560}, up = 1, gravity = 220, drag = 1.6, life = {.9, 1.5}, rank = .85})
  end)
end
S.rocket = rocket
function W.fireworks()                                    -- 25
  for i = 0, 6 do bus.after(i * .32, function() rocket(around(180, 620, 20), PARTY[1 + (i * 2) % 5], PARTY[1 + (i * 2 + 3) % 5], i == 3 and "heart" or i == 5 and "skull" or nil) end) end
  J.shake(.6, .3)
end
local LIGHTS = {{1, .15, .45}, {.15, .55, 1}, {.25, 1, .35}, {1, .80, .10}, {.75, .20, 1}}
function W.disco()                                        -- 50: the street is a dance floor
  local k = 0
  run(7, .42, function(_, left)
    k = k + 1
    local c = LIGHTS[1 + k % 5]
    local p = around(120, 380, 30)
    J.flash(p, {color = c, power = 3.2, reach = 1100, seconds = .8, up = 160})
    J.flash(around(300, 700, 30), {color = LIGHTS[1 + (k + 2) % 5], power = 2.6, reach = 1000, seconds = .8, up = 160})
    B(around(60, 460, 6), {shape = "shock", soft = true, ground = true, color = c, glow = 2.2, count = 1, size = 110, speed = 0, gravity = 0, spin = 0, life = .5, grow = 2, fade = true, exact = true})
    B(around(40, 500, 60), {shape = "note", colors = LIGHTS, glow = 1.6, count = 3, size = {34, 52}, speed = {60, 130}, up = 4, gravity = -110, drag = .4, sway = 120, life = {1.2, 1.9}, spin = {-60, 60}, radius = 90, rank = .8})
    J.picture.kick{light = {1 + c[1] * .22, 1 + c[2] * .22, 1 + c[3] * .22, 1}, sat = 1.35, seconds = .5}
    if left < .6 then confetti(here(120), 24) end
  end)
  local p = here(330)                                     -- and there is the ball
  if p then
    B(p, {shape = "bubble", soft = true, color = {.85, .92, 1}, glow = 1.6, count = 1, size = 120, speed = 0, gravity = 0, spin = 120, life = 6.8, exact = true})
    B(p, {shape = "rays", soft = true, color = {.75, .80, 1}, glow = 1.2, alpha = .10, count = 1, size = 560, speed = 0, gravity = 0, spin = 40, life = 6.8, fade = true, exact = true})
  end
end
local function rain(what, size, secs, n)
  run(secs, .16, function()
    local p = around(60, 900, 0)
    if not p then return end
    local o = {count = n or 1, size = size, dir = {X = 0, Y = 0, Z = -1}, spread = .15, speed = {260, 420}, lift = 900, gravity = 700, drag = .1, life = 5, spin = {-260, 260}, floor = p.Z + 16, bounce = .5, stay = 2.2, rank = .75, exact = true, shadow = true}
    for k, v in pairs(what) do o[k] = v end
    B(p, o)
    if rnd() < .3 then B({X = p.X, Y = p.Y, Z = p.Z + 8}, {shape = "dustring", soft = true, ground = true, color = {.36, .32, .28}, alpha = .5, count = 1, size = 70, speed = 0, gravity = 0, spin = 0, life = .5, grow = 1.4, fade = true, rank = .6}) end
  end)
end
function W.flamingos() confetti(here(100), 36) J.shake(1, .4) rain({mesh = {"Flamingo", "Flamingo", "LawnGnome"}}, {1.4, 1.9}, 6) end -- 100
function W.ducks() ring({1, .85, .2}, 200, .6, 3) rain({solid = {art("duck")}}, {1.6, 2.6}, 6) end
function W.ghosts()                                       -- everybody you just sent home says goodbye
  run(5, .16, function() B(around(80, 800, 10), {shape = "ghost", soft = true, colors = {{.70, .92, 1}, {.85, .80, 1}, {.75, 1, .85}}, glow = 1.1, alpha = .62, count = 1, size = {60, 92}, speed = {60, 110}, up = 6, gravity = -60, drag = .2, sway = 90, spin = 0, life = {1.8, 2.6}, fade = true, rank = .8, exact = true}) end)
end
function W.cash() ring({.4, .9, .4}, 200, .6, 3) rain({solid = {art("bill"), art("coin"), art("bill")}, gravity = 160, sway = 80, bounce = .2}, {1, 1.4}, 5) end
function W.balls() rain({mesh = {"SoccerBall", "TrafficCone"}, bounce = .78}, 1.2, 6) end

local STEPS = {[5] = {"stars", nil, {1, .82, .30}}, [10] = {"confetti", "The neighbors are watching.", {.98, .50, .80}}, [25] = {"fireworks", "Somebody call the mayor.", {1, .62, .25}},
  [50] = {"disco", "They came to eat. They stayed to dance.", {.65, .60, 1}}, [100] = {"flamingos", "Cloudy, with some lawn ornaments.", {1, .55, .70}}}
local MORE = {{"ducks", "Quack."}, {"ghosts", "They all say thank you."}, {"cash", "Do not pick it up. It is not real."}, {"balls", "Practice is over."}, {"flamingos", "More flamingos were not requested."}, {"disco", "This is the extended version."}}
local last_more
function S.show(n)                                        -- the show for n kills (also for tests)
  local s = STEPS[n]
  if not s and n > 100 and n % 50 == 0 then repeat s = MORE[rnd(#MORE)] until s ~= last_more last_more = s end
  if not s then return end
  S.last = s[1]
  W[s[1]]()
  say(n, s[2], s[3] or {1, .85, .45})
  if n >= 25 then zcore.ui.sound("applause", .7) end
  bus.emit("juice_streak", n, s[1])
end

local last = -99
bus.on("kill", function()
  if bus.now - last > S.GAP then S.count = 0 end
  last = bus.now
  S.count = S.count + 1
  S.best = max(S.best, S.count)
  if J.set.streaks then S.show(S.count) end
end)
bus.on("tick", function(dt)
  if dt <= 0 then return end
  for i = #running, 1, -1 do
    local r = running[i]
    r.t, r.next = r.t + dt, r.next - dt
    if r.t >= r.secs or not J.set.streaks then table.remove(running, i)
    elseif r.next <= 0 then r.next = r.every r.fn(r.t, r.secs - r.t) end
  end
end)
local function over() S.count, running = 0, {} end
bus.on("town", over) bus.on("level", over) bus.on("mission", over)
