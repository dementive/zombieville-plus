-- Two companions. They run beside you, pick a fight, win it, and come back proud. Zombies do not know what to do about them.
local zcore, pack, M = ...
local gear, bus, fx, ui = zcore.gear, zcore.bus, zcore.fx, zcore.ui
local min, max, sqrt, sin, cos, atan, rad, deg, rnd = math.min, math.max, math.sqrt, math.sin, math.cos, math.atan, math.rad, math.deg, math.random
local S = M.S
M.zoo_order = {"stabby", "goose"}
M.pets.stabby = {name = "Stabby", icon = "stabby", price = 45000, up = {35000, 60000}, speed = {620, 680, 740}, bite = {.55, .8, 1.15}, wait = {.75, .65, .55}, reach = 95, hit_at = .34, wide = 130, shove = 380,
  joke = "Do not say the word carpet.",
  detail = "A robot vacuum with a knife taped to it. Cleans ankles. It has never been this happy.",
  facts = function(l) local d = M.pets.stabby return {{"Damage", math.floor(d.bite[l] * 100) .. "% each hit"}, {"Hits", "Everybody close by"}, {"Stabs", ("%.1f a second"):format(1 / (d.wait[l] + .1))}} end}
M.pets.goose = {name = "Sir Honksalot", icon = "goose", price = 60000, up = {45000, 80000}, speed = {700, 760, 820}, bite = {1, 1.5, 2.2}, wait = {.7, .6, .5}, reach = 120, hit_at = .42, wide = 0, shove = 620,
  joke = "It is a lovely morning.",
  detail = "A goose with a knife. Goes for the biggest zombie. When it honks, everybody forgets what they were doing.",
  facts = function(l) local d = M.pets.goose return {{"Damage", math.floor(d.bite[l] * 100) .. "% each stab"}, {"Honk", ({"Stuns for 1.5 s", "Stuns for 2 s", "Stuns for 2.5 s"})[l]}, {"Manners", "None"}} end}

local pet
local function floor_at(x, y, z) return gear.ground(x, y, z + 40) or z end
local function arrive(d, l)
  local at, yaw = gear.me()
  local x, y = at.X - cos(rad(yaw)) * 130, at.Y - sin(rad(yaw)) * 130
  local z = floor_at(x, y, at.Z - 50)
  pet = {d = d, l = l, h = gear.puppet(pack.art("creatures/market_" .. d.icon), {at = {X = x, Y = y, Z = z}, yaw = yaw}), x = x, y = y, z = z, gz = z, yaw = yaw, v = 0, wait = .5, look = 0, stuck = 0, honk = bus.now + 6, side = 1}
  fx.burst({X = x, Y = y, Z = z + 20}, {preset = "dust", count = 8})
end
local function leave() if pet then pet.h.remove() pet = nil end end
function M.pet_now() return pet end                        -- for tests
M.pet_leave = leave
function M.pet_arrive() leave() local d = M.pets[S.walk] if d and gear.host() then arrive(d, max(1, S.pet[S.walk] or 1)) end return pet end

local function choose(p, at)                               -- Stabby takes the nearest, the goose the biggest
  local best, b
  for _, e in ipairs(gear.near(at, 900)) do
    local d = sqrt((e.x - p.x) ^ 2 + (e.y - p.y) ^ 2)
    local v = d + e.d * .5 - (p.d.icon == "goose" and min(500, (gear.hp(e) or 0) / gear.unit() * 60) or 0) + (e.hold and 200 or 0)
    if not b or v < b then best, b = e, v end
  end
  return best
end
bus.on("tick", function(dt)
  local p = pet
  if not p or dt <= 0 then return end
  local at, yaw, me = gear.me()
  if not p.h.ok() then pet = nil return end
  if not at then return end
  p.wait, p.look = p.wait - dt, p.look - dt
  if bus.in_town then p.foe = nil
  elseif p.look <= 0 then p.look = .3 if not (p.foe and gear.alive(p.foe) and p.foe.d and p.foe.d < 1000) then p.foe = choose(p, at) end end
  if p.foe and not gear.alive(p.foe) then p.foe = nil end
  local tx, ty, near
  if p.foe then gear.crowd() tx, ty, near = p.foe.x, p.foe.y, p.d.reach * .8
  else                                                      -- walk at the player's side, a little behind
    local a = rad(yaw + 145 * p.side)
    tx, ty, near = at.X + cos(a) * 130, at.Y + sin(a) * 130, 25
  end
  local dx, dy = tx - p.x, ty - p.y
  local d = sqrt(dx * dx + dy * dy)
  local top = p.d.speed[p.l]
  local want = 0                                            -- (it must start walking before the foe is out of the knife's reach, or it sits and watches)
  if p.attack then want = 0
  elseif d > near + (p.v > 20 and 0 or p.foe and 8 or 45) then want = p.foe and top or min(top * 1.1, max(90, (d - near) * 3.2)) end
  p.v = p.v + max(-3600 * dt, min(2600 * dt, want - p.v))
  if d > 8 and not (p.attack and p.attack > .3) then
    local turn = (deg(atan(dy, dx)) - p.yaw + 540) % 360 - 180
    p.yaw = p.yaw + max(-560 * dt, min(560 * dt, turn))
    if math.abs(turn) > 70 then p.v = min(p.v, top * .35) end
  elseif not p.foe then local turn = (yaw - p.yaw + 540) % 360 - 180 p.yaw = p.yaw + max(-200 * dt, min(200 * dt, turn)) end
  if p.v > 1 then
    p.feel = (p.feel or 0) - dt
    if p.feel <= 0 then
      p.feel = .08
      p.free, p.nx, p.ny = gear.wall({X = p.x, Y = p.y, Z = p.gz + 42}, p.yaw, 130)
      p.gz = floor_at(p.x, p.y, p.gz)
    end
    local vx, vy = cos(rad(p.yaw)) * p.v, sin(rad(p.yaw)) * p.v
    p.free = (p.free or 130) - p.v * dt
    if p.nx and p.free < 48 then local q = vx * p.nx + vy * p.ny if q < 0 then vx, vy = vx - q * p.nx, vy - q * p.ny end end    -- slide along walls
    p.x, p.y = p.x + vx * dt, p.y + vy * dt
    if sqrt(vx * vx + vy * vy) < p.v * .35 then p.stuck = p.stuck + dt end
  end
  if p.foe or d < 300 then p.stuck = max(0, p.stuck - dt * .3) else p.stuck = p.stuck + dt * .25 end
  local far = sqrt((p.x - at.X) ^ 2 + (p.y - at.Y) ^ 2)
  if far > 1900 or (p.stuck > 1.6 and far > 350) then       -- lost: hop back to the player
    fx.burst({X = p.x, Y = p.y, Z = p.gz + 20}, {preset = "dust", count = 6})
    p.x, p.y, p.stuck, p.foe, p.v = at.X - cos(rad(yaw)) * 120, at.Y - sin(rad(yaw)) * 120, 0, nil, 0
    p.gz = floor_at(p.x, p.y, at.Z - 50)
    p.z = p.gz
    fx.burst({X = p.x, Y = p.y, Z = p.gz + 20}, {preset = "dust", count = 8})
  end
  p.z = p.z + (p.gz - p.z) * min(1, dt * 14)
  -- the knife
  if p.attack then
    p.attack = p.attack + dt
    local secs = p.h.d.anims.attack.secs
    if not p.struck and p.attack > secs * p.d.hit_at then
      p.struck = true
      local l = {}
      if p.d.wide > 0 then l = gear.near({X = p.x + cos(rad(p.yaw)) * 45, Y = p.y + sin(rad(p.yaw)) * 45}, p.d.wide)
      elseif p.foe and gear.alive(p.foe) then
        local q = p.foe
        if (q.x - p.x) ^ 2 + (q.y - p.y) ^ 2 < (p.d.reach + 70) ^ 2 then l = {q} end
      end
      for _, e in ipairs(l) do
        fx.burst({X = e.x, Y = e.y, Z = p.gz + (p.d.wide > 0 and 30 or 70)}, {preset = "gore", count = 7, rank = .8})
        gear.sound("Chainsaw/ChainsawHits_Meta", {X = e.x, Y = e.y, Z = p.gz}, .5, 1.5)
        if M.hit(e, p.d.bite[p.l], {from = {X = p.x - cos(rad(p.yaw)) * 60, Y = p.y - sin(rad(p.yaw)) * 60}, speed = p.d.shove, fly = p.d.wide == 0 and 240 or nil, up = 380, src = "pet"}) then
          S.petkills = S.petkills + 1
          bus.emit("market_pet_kill", S.walk)
        end
      end
    end
    if p.attack > secs then p.attack, p.wait = nil, p.d.wait[p.l] end
  elseif p.foe and d < p.d.reach + 12 and p.wait <= 0 and not p.h.busy() then
    p.attack, p.struck, p.v = 0, false, 0
    p.h.play("attack")
  elseif p.d.icon == "goose" and p.foe and bus.now > p.honk and #gear.near({X = p.x, Y = p.y}, 330) >= 3 then   -- HONK
    p.honk = bus.now + 11
    p.h.play("honk")
    local a = {X = p.x, Y = p.y, Z = p.gz}
    bus.after(.28, function()
      if pet ~= p then return end
      ui.pop({X = a.X, Y = a.Y, Z = a.Z + 60}, "HONK!", {color = ui.WHITE, size = 44, seconds = 1})
      fx.burst({X = a.X, Y = a.Y, Z = a.Z + 24}, {shape = "shock", ground = true, soft = true, alpha = .7, fade = true, color = {1, .95, .8}, count = 1, exact = true, size = 760, speed = 0, gravity = 0, life = .4, grow = .2, spin = 0})
      gear.sound("Zombie/ZombieLunge_meta", a, 1, 2)
      for _, e in ipairs(gear.near(a, 380)) do
        gear.push(e, a, 420, {secs = .3})
        if e.hold then
          local till = ({1.5, 2, 2.5})[p.l]
          gear.hold(e, till, function(q, h, t) h.vx, h.vy = h.vx * (1 - 6 * t), h.vy * (1 - 6 * t) h.yaw = (h.yaw or q.a % 360) + 300 * t h.roll = 12 * sin(bus.now * 10 + q.a % 7) end)
        end
      end
    end)
  elseif not p.foe and p.v < 5 and rnd() < dt / 9 and not p.h.busy() then p.h.play("honk") end
  local h = p.h
  h.x, h.y, h.z, h.yaw, h.speed = p.x, p.y, p.z, p.yaw, p.v
  h.loop = p.v > 25 and "walk" or "idle"
end)
bus.on("mission", function() bus.after(.6, function() if bus.in_mission then M.pet_arrive() end end) end)
bus.on("mission_end", leave)
bus.on("player_died", leave)
bus.on("town", function() bus.after(1, function() if bus.in_town then M.pet_arrive() end end) end)    -- it also strolls through town with you
bus.on("level", function() pet = nil end)
bus.on("stop", leave)
