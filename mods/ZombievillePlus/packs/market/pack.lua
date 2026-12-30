-- The Black Market: Rigor Morty sells things that fell off a truck. Some of them were pushed.
--   gadgets.lua   things you carry into missions and set off with a key        trinkets.lua   small passive items with a catch
--   pets.lua      a goose with a knife, a vacuum with a knife                    glory.lua      trophies, the Golden Ticket, retirement
--   jobs.lua      six notes on the JOBS board
--   shop.lua      the stand in town and its menu                                 hud.lua        the two little pictures next to your guns
-- Made with zcore.gear. Everything the player owns is in the save file under "market". For jobs and tests: zcore.market.
local zcore, pack = ...
local gear, bus, save, money, fx, ui = zcore.gear, zcore.bus, zcore.save, zcore.money, zcore.fx, zcore.ui
local UEHelpers = require("UEHelpers")
local min, max, floor, sqrt, sin, cos, rad, rnd = math.min, math.max, math.floor, math.sqrt, math.sin, math.cos, math.rad, math.random
local M = {pack = pack, gadgets = {}, order = {}, trinkets = {}, charms = {}, pets = {}, zoo = {}, runs = {}, ready_at = {}, mods = {}}
zcore.market = M
-- what is remembered: level of every gadget and pet, trinkets owned, what is carried, trophies, and the numbers behind the goals
M.S = save.get("market", {gadget = {}, trinket = {}, pet = {}, trophy = {}, slot1 = "", slot2 = "", worn1 = "", worn2 = "", walk = "", rank = 0, kills = 0, petkills = 0, uses = 0, spent = 0, nights = 0, ticket = 0, strikes = 0, since = 0})
local S = M.S
function M.icon(name) return pack.art("icons/market_" .. name .. ".png") end
function M.model(name) return pack.art("models/market_" .. name) end

---------------------------------------------------------------- numbers that trinkets and rank change
-- M.mods[name] = {power=, cool=, speed=, health=, hurt=, cash=, stamina=, ...}; everything is multiplied together
function M.factor(what)
  local k = 1
  for _, m in pairs(M.mods) do if m[what] then k = k * m[what] end end
  return k
end
function M.count_kill(n) S.kills, S.since = S.kills + (n or 1), S.since + (n or 1) save.soon() end

function M.threat() local g = UEHelpers.GetGameModeBase() return g:IsValid() and g.DifficultyLevel or 1 end

---------------------------------------------------------------- hitting zombies
-- hit(e, units, {style, from, up, speed, push, spin}): damage in "ordinary zombies". 1 = kills an ordinary one of this threat level.
-- Whoever survives is shoved away from `from`; whoever does not flies. -> true when it died
function M.hit(e, units, o)
  o = o or {}
  local d = units * gear.unit() * M.factor("power")
  local x, y = 0, 0
  if o.from then
    x, y = e.x - o.from.X, e.y - o.from.Y
    local l = max(sqrt(x * x + y * y), 1)
    x, y = x / l, y / l
  end
  local k = o.speed or 500
  local dead = gear.hurt(e, d, {style = o.style, push = {X = x * k, Y = y * k, Z = o.up or 250}})
  if dead then
    M.count_kill()
    if M.on_kill then M.on_kill(e, o) end
    bus.emit("gadget_kill", o.src or "gadget", e)
  elseif o.from and o.speed then gear.push(e, o.from, o.speed, {up = o.fly, spin = o.spin or (o.fly and (rnd() < .5 and -1 or 1) * 420), secs = o.secs}) end
  return dead
end
-- light(color, alpha): a soft beam that starts at the prop and points along its X, 100 long; patch(color, alpha): a spot of light on the floor
local function flat(name, list)                            -- list of {four corners}; the picture's top edge is at the first two
  local m = {name = name, v = {}, n = {}, uv = {}, t = {}}
  for q, c in ipairs(list) do
    local b = (q - 1) * 4
    for i = 1, 4 do m.v[b+i] = {X = c[i][1], Y = c[i][2], Z = c[i][3]} m.n[b+i] = {X = 0, Y = 0, Z = 1} m.uv[b+i] = {X = (i == 1 or i == 4) and 0 or 1, Y = i < 3 and 0 or 1} end
    for _, k in ipairs({0, 1, 2, 0, 2, 3, 0, 2, 1, 0, 3, 2}) do m.t[#m.t+1] = b + k end
  end
  return m
end
local cone, floor_spot = flat("market_cone", {{{0, -50, 0}, {0, 50, 0}, {100, 50, 0}, {100, -50, 0}}, {{0, 0, -50}, {0, 0, 50}, {100, 0, 50}, {100, 0, -50}}}), flat("market_spot", {{{-50, -50, 0}, {-50, 50, 0}, {50, 50, 0}, {50, -50, 0}}})
function M.light(at, c, a) return gear.prop(cone, {at = at, picture = zcore.fx.art .. "/cone.png", tint = {c[1], c[2], c[3], a or .4}, shadow = false}) end
function M.patch(at, c, a) return gear.prop(floor_spot, {at = at, picture = zcore.fx.art .. "/glow.png", tint = {c[1], c[2], c[3], a or .6}, shadow = false}) end
-- blast(at, radius, units, options): everything inside, less at the edge -> how many it hit, how many died
function M.blast(at, radius, units, o)
  o = o or {}
  o.from = o.from or at
  local n, dead = 0, 0
  for _, e in ipairs(gear.near(at, radius)) do
    n = n + 1
    if M.hit(e, units * (1 - .4 * e.d / radius), o) then dead = dead + 1 end
  end
  return n, dead
end
-- thickest(from, reach, radius, skip): the spot with the most zombies around it -> position, how many
function M.thickest(from, reach, radius, skip)
  local l, best, n = gear.near(from, reach), nil, 0
  for i, e in ipairs(l) do
    if i > 24 then break end
    local c = 0
    for _, q in ipairs(l) do if (q.x - e.x) ^ 2 + (q.y - e.y) ^ 2 < radius * radius then c = c + 1 end end
    for _, s in ipairs(skip or {}) do if (s.X - e.x) ^ 2 + (s.Y - e.y) ^ 2 < radius * radius then c = c - 2.5 end end
    if c > n then best, n = {X = e.x, Y = e.y, Z = e.h}, c end
  end
  return best, n
end
-- spot(distance [, side]): a place on the ground in front of the player, never inside a wall
function M.spot(d, clear)
  local at, yaw = gear.me()
  local free = gear.wall(at, yaw, d + (clear or 45))
  d = max(20, min(d, free - (clear or 45)))
  local x, y = at.X + cos(rad(yaw)) * d, at.Y + sin(rad(yaw)) * d
  return {X = x, Y = y, Z = gear.ground(x, y, at.Z) or at.Z - 50}, yaw, at
end

---------------------------------------------------------------- gadgets at work
-- A gadget: M.gadget("id", {name=, icon=, price=, up={price of level 2, level 3}, cool={s,s,s}, detail=, joke=, facts=function(level),
--   use=function(run, level) ... return false when it cannot be used here end})
-- run = one use of it. run.prop(model, options) and run.keep(thing with remove or stop) are tidied up by themselves.
-- run.tick(dt) is called every frame until run.over() or the mission ends; run.t = seconds since the start.
function M.gadget(id, d) d.id = id M.gadgets[id] = d M.order[#M.order+1] = id return d end
local function new_run(d, level)
  local r = {id = d.id, def = d, level = level, t = 0, kept = {}, owner = "market"}
  function r.keep(x) r.kept[#r.kept+1] = x return x end
  function r.prop(name, o) return r.keep(gear.prop(M.model(name), o)) end
  function r.over()
    if r.done then return end
    r.done = true
    if r.ending then bus.guard(r, "market " .. d.id, r.ending) end
    for _, x in ipairs(r.kept) do if x.stop then x.stop() elseif x.remove then x.remove() end end
  end
  function r.hit(e, units, o) o = o or {} o.src = d.id return M.hit(e, units, o) end
  function r.blast(at, radius, units, o) o = o or {} o.src = d.id return M.blast(at, radius, units, o) end
  -- safe(): call it every frame while nothing may hurt the player. danger.grace stops nearly every bite; a few get past it, they are given back.
  function r.safe()
    local _, _, p = gear.me()
    if not p or p.IsDead then return end
    zcore.danger.grace(.15)
    if r.health and p.CurrentHealth < r.health then p.CurrentHealth = r.health else r.health = p.CurrentHealth end
  end
  return r
end
function M.level(id) return S.gadget[id] or 0 end
function M.cooldown(id) local d = M.gadgets[id] return d.cool[max(1, M.level(id))] * (d.fixed and 1 or M.factor("cool")) end
function M.left(id) return max(0, (M.ready_at[id] or 0) - bus.now) end           -- seconds until it can be used again
-- use(id [, level]): set it off now. Tests and jobs may call this too.
function M.use(id, level)
  local d = M.gadgets[id]
  local r = new_run(d, level or max(1, M.level(id)))
  M.runs[#M.runs+1] = r
  local answer = bus.guard(r, "market " .. id, d.use, r, r.level)
  if r.bad or answer == false then r.over() return false end
  S.uses = S.uses + 1
  bus.emit("gadget_used", id, r.level)
  return true, r
end
function M.fire(n)                                                               -- the key was pressed
  local id = S["slot" .. n]
  if not bus.in_mission or id == "" or not M.gadgets[id] or zcore.input.grabbed() then return end
  local _, _, p = gear.me()
  if not p or p.IsDead then return end
  if not gear.host() then ui.toast("No signal", "In co-op only the host's gadgets work", {seconds = 3}) return end
  if M.left(id) > 0 then ui.sound("fail") if M.shake_icon then M.shake_icon(n) end return end
  if M.use(id) then M.ready_at[id] = bus.now + M.cooldown(id) if M.pop_icon then M.pop_icon(n) end
  else ui.sound("fail") if M.shake_icon then M.shake_icon(n) end end
end
function M.stop_all() for _, r in ipairs(M.runs) do r.over() end M.runs = {} end

bus.on("tick", function(dt)
  if dt <= 0 then return end
  for i = #M.runs, 1, -1 do
    local r = M.runs[i]
    r.t = r.t + dt
    if not r.done and r.tick then bus.guard(r, "market " .. r.id, r.tick, dt) end
    if r.done or not r.tick or (r.bad or 0) > 5 then r.over() table.remove(M.runs, i) end
  end
end)
bus.on("mission", function() M.ready_at = {} end)
bus.on("mission_end", M.stop_all)
bus.on("player_died", function() bus.after(.1, M.stop_all) end)
bus.on("stop", M.stop_all)
bus.on("level", function() M.runs, M.ready_at = {}, {} end)
for n = 1, 2 do                                                                  -- keyboard and gamepad apart, so changing the key keeps the button
  zcore.input.action("gadget" .. n, {({"G", "C"})[n]}, "Gadget " .. n, function() M.fire(n) end)
  zcore.input.action("gadget" .. n .. "_pad", {({"Gamepad_DPad_Left", "Gamepad_DPad_Right"})[n]}, "Gadget " .. n .. " (gamepad)", function() M.fire(n) end)
end

---------------------------------------------------------------- the rest
local function part(file) local f, e = loadfile(pack.path .. "/" .. file .. ".lua") if not f then error(e) end return f(zcore, pack, M) end
pack.api = M                                              -- for other packs (play changes the pets' shape) and tests
for _, file in ipairs({"gadgets", "trinkets", "pets", "glory", "hud", "shop", "jobs"}) do part(file) end
