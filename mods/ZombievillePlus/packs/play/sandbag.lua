-- Sandbag defense: hold the camp. The zombies come in bunches; between them the DEFENSE stand by the camp sells sandbag walls,
-- a tennis ball cannon, a bug zapper and jumbo mouse traps for the game's money. The game's own spawning is off for the night.
-- The camp is the most open spot near where the night starts (the arrow shows the way): walls go on its four sides (the corners stay open for you), cannons and zappers on three
-- corners (the stand has the fourth), traps outside the walls.
local P = ...
local zcore, pack, G, K, C = P.zcore, P.pack, P.guns, P.shops, P.combat
local UEHelpers = require("UEHelpers")
local bus, ui, fx, missions, money = zcore.bus, zcore.ui, zcore.fx, zcore.missions, zcore.money
local random, min, max, floor, sqrt, sin, cos, atan, rad, deg, pi = math.random, math.min, math.max, math.floor, math.sqrt, math.sin, math.cos, math.atan, math.rad, math.deg, math.pi

local D = {FIRST = 20, BREAK = 25, WALL_AT = 360, CORNER_AT = 260, TRAP_AT = 500}
P.sandbag = D
D.price = {wall = 150, cannon = 400, zapper = 300, trap = 100}
local SIDES, CORNERS, STAND_AT = {0, 90, 180, 270}, {45, 135, 225}, 315          -- the stand's corner is the one where you see its front
local SHOTS, ZAPS, SNAPS, WALL_HP = 80, 24, 3, 100

local S                                         -- this night's camp and waves
function D.state() return S end
function D.active() return bus.in_mission and P.rules.mode == "sandbag" and bus.host() end

local function at(camp, a, r) return {X = camp.X + cos(rad(a)) * r, Y = camp.Y + sin(rad(a)) * r, Z = camp.Z} end
local function ground(q) local z = missions.ground(q.X, q.Y, 40) return z and {X = q.X, Y = q.Y, Z = z} or nil end
local function gone(a) if a and a:IsValid() then a:K2_DestroyActor() end end
local function poof(q, n) fx.burst({X = q.X, Y = q.Y, Z = q.Z + 40}, {preset = "dust", count = n or 8, size = {40, 80}}) end
local function sound(name, q) missions.sound(name, q) end

-- a wall needs level, clear ground along its whole length, with no fence or post through it; a crowded side may take it a
-- little farther out
local function wall_at(camp, a)
  local dx, dy = -sin(rad(a)), cos(rad(a))
  for _, r in ipairs({D.WALL_AT, D.WALL_AT + 60, D.WALL_AT + 110}) do
    local mid = ground(at(camp, a, r))
    local fits = mid ~= nil
    for _, along in ipairs({-190, -95, 95, 190}) do
      if not fits then break end
      local q = ground({X = mid.X + dx * along, Y = mid.Y + dy * along, Z = mid.Z})
      fits = q ~= nil and math.abs(q.Z - mid.Z) < 40
    end
    local l = fits and {X = mid.X + dx * 210, Y = mid.Y + dy * 210}
    if fits and missions.clear_line(l, {X = mid.X - dx * 210, Y = mid.Y - dy * 210}) and missions.clear_line(camp, mid) then return mid, r end
  end
end
-- where a thing of this kind goes on this side (or corner) of the camp, or nil: the stand's menu and the building both ask here
local function place(camp, kind, a)
  if kind == "wall" then return (wall_at(camp, a)) end
  if kind == "tower" then return ground(at(camp, a, D.CORNER_AT)) end
  local _, r = wall_at(camp, a)                 -- a trap goes just beyond where its side's wall would stand
  return ground(at(camp, a, (r or D.WALL_AT) + 140))
end
local function sides(kind) return kind == "tower" and CORNERS or SIDES end
local function built(kind) return kind == "wall" and S.walls or kind == "tower" and S.towers or S.traps end
local function free(kind)
  if not S then return end
  for _, a in ipairs(sides(kind)) do
    if not built(kind)[a] then local q = place(S.camp, kind, a) if q then return a, q end end
  end
end
function D.room(kind)                           -- how many more fit, for the stand's menu
  if not S then return 0 end
  local n = 0
  for _, a in ipairs(sides(kind)) do if not built(kind)[a] and place(S.camp, kind, a) then n = n + 1 end end
  return n
end

---------------------------------------------------------------- the four things
-- A wall is the game's own invisible wall with a heap of sandbags drawn on it: zombies and players stop, bullets go over.
local function wall()
  local a, mid = free("wall")
  if not a then return false end
  local dx, dy = -sin(rad(a)), cos(rad(a))
  for _, p in ipairs(G.players()) do            -- never build one through somebody
    local q = p:K2_GetActorLocation()
    local along, across = (q.X - mid.X) * dx + (q.Y - mid.Y) * dy, (q.X - mid.X) * cos(rad(a)) + (q.Y - mid.Y) * sin(rad(a))
    if math.abs(along) < 250 and math.abs(across) < 90 then ui.toast("Scoot over", "You are standing where the sandbags go", {color = ui.GOLD, seconds = 3}) return false end
  end
  local block = UEHelpers.GetWorld():SpawnActor(StaticFindObject("/Game/Environment/Props/BP_Blocker.BP_Blocker_C"), mid, {Pitch = 0, Yaw = a, Roll = 0})
  block:SetActorScale3D({X = .4, Y = 3.8, Z = 1.6})
  block.Tags[#block.Tags + 1] = FName("Fence")           -- and nobody bites through them
  local bags = missions.thing{model = pack.art("play_sandbags"), at = mid, yaw = a}
  S.walls[a] = {block = block, bags = bags, mid = mid, a = a, hp = WALL_HP, dx = dx, dy = dy, puff = 0}
  poof(mid, 14)
  return true
end
local function drop_wall(w, why)
  gone(w.block) w.bags.remove()
  S.walls[w.a] = nil
  poof(w.mid, 18)
  if why then sound("Shatter_Meta", w.mid) ui.toast("Sandbags gone", why, {color = ui.ORANGE, seconds = 3}) end
end

local function tower(kind)
  local a, q = free("tower")
  if not a then return false end
  local t = {kind = kind, at = q, a = a, t = 0, yaw = a}
  if kind == "cannon" then
    t.base = missions.thing{model = pack.art("play_cannon_base"), at = q, yaw = a}
    t.head = missions.thing{model = pack.art("play_cannon_head"), at = q, yaw = a}
    t.left = SHOTS
  else
    t.base = missions.thing{model = pack.art("play_zapper"), at = q, yaw = a}
    t.left = ZAPS
  end
  S.towers[a] = t
  poof(q, 10)
  return true
end
local function drop_tower(t)
  t.base.remove()
  if t.head then t.head.remove() end
  S.towers[t.a] = nil
  poof(t.at, 10)
end

local function trap()
  local a, q = free("trap")
  if not a then return false end
  S.traps[a] = {at = q, a = a, left = SNAPS, rest = 0, thing = missions.thing{model = pack.art("play_trap"), at = q, yaw = a}}
  poof(q, 8)
  return true
end
local function set_trap(t, shut)
  t.thing.remove()
  t.thing = missions.thing{model = pack.art(shut and "play_trap_shut" or "play_trap"), at = t.at, yaw = t.a}
end

function D.buy(kind)
  if not S then return false end
  local ok
  if kind == "wall" then ok = wall() elseif kind == "trap" then ok = trap() else ok = tower(kind) end
  if ok then sound("Interface/Interface_Confirm_Meta", S.camp) end
  return ok
end

---------------------------------------------------------------- what they do
local function balls(dt)
  for i = #S.balls, 1, -1 do
    local b = S.balls[i]
    b.life = b.life - dt
    local z, done = b.z, b.life <= 0
    if not (z:IsValid() and z.ZombieState == 2) then done = true
    else
      local q = z:K2_GetActorLocation()
      local dx, dy, dz = q.X - b.pos.X, q.Y - b.pos.Y, q.Z + 20 - b.pos.Z
      local d, step = sqrt(dx * dx + dy * dy + dz * dz), 1500 * dt
      if d <= max(55, step) then
        done = true
        fx.burst({X = q.X, Y = q.Y, Z = q.Z + 30}, {preset = "stars", count = 3, size = {12, 20}})
        sound("BaseballBat/BaseballBat_Hit_Meta", q)
        C.hurt(z, .34, "normal", C.away(b.pos, q, 220, 160))
      else
        b.pos.X, b.pos.Y, b.pos.Z = b.pos.X + dx / d * step, b.pos.Y + dy / d * step, b.pos.Z + dz / d * step
        b.thing.move(b.pos)
      end
    end
    if done then b.thing.remove() table.remove(S.balls, i) end
  end
end
local function cannon(t, dt)
  t.t = t.t - dt
  local best
  for _, e in ipairs(C.near(t.at, 800)) do if not best or e.d < best.d then best = e end end
  if not best then return end
  local yaw = deg(atan(best.at.Y - t.at.Y, best.at.X - t.at.X))
  t.head.move(t.at, yaw)
  if t.t > 0 then return end
  t.t, t.left = .4, t.left - 1
  local mouth = {X = t.at.X + cos(rad(yaw)) * 55, Y = t.at.Y + sin(rad(yaw)) * 55, Z = t.at.Z + 86}
  S.balls[#S.balls+1] = {z = best.z, pos = mouth, life = 2, thing = missions.thing{model = pack.art("play_ball"), at = mouth, spin = 800, no_shadow = true}}
  sound("Grenade/GrenadeBounceMeta", mouth)
  if t.left <= 0 then drop_tower(t) ui.toast("Cannon's empty", "It gave everything it had", {color = ui.ORANGE, seconds = 3}) end
end
local function zapper(t, dt)
  t.t = t.t - dt
  if t.t > 0 then return end
  local found = C.near(t.at, 300)
  if #found == 0 then t.t = .2 return end
  t.t, t.left = 2.5, t.left - 1
  local lamp = {X = t.at.X, Y = t.at.Y, Z = t.at.Z + 125}
  fx.burst(lamp, {preset = "sparks", colors = {{.45, .65, 1}, {.85, .92, 1}}, count = 30, size = {14, 30}})
  sound("Shatter_Meta", lamp)
  for i = 1, min(6, #found) do
    local e = found[i]
    fx.burst({X = e.at.X, Y = e.at.Y, Z = e.at.Z + 30}, {preset = "sparks", colors = {{.45, .65, 1}, {.85, .92, 1}}, count = 14, size = {10, 24}})
    C.hurt(e.z, .5, "energy")
  end
  if t.left <= 0 then drop_tower(t) ui.toast("Bug zapper's fried", "Too many big bugs", {color = ui.ORANGE, seconds = 3}) end
end
local function traps(dt)
  for _, t in pairs(S.traps) do
    if t.rest > 0 then
      t.rest = t.rest - dt
      if t.rest <= 0 then
        if t.left <= 0 then t.thing.remove() S.traps[t.a] = nil poof(t.at, 8) else set_trap(t, false) end
      end
    else
      local snap
      for _, e in ipairs(C.near(t.at, 90)) do if not C.big(e.z) then snap = true break end end
      if snap then
        t.left, t.rest = t.left - 1, 2.5
        set_trap(t, true)
        ui.pop(t.at, "SNAP!", {size = 44, color = ui.WHITE, seconds = .9})
        sound("BaseballBat/BaseballBat_Hit_Meta", t.at)
        zcore.camera.shake(.35, .2)
        for _, e in ipairs(C.near(t.at, 120)) do C.hurt(e.z, 3, "normal", C.away(t.at, e.at, 250, 500)) end
      end
    end
  end
end
-- zombies pushing on a wall wear it down
local function chew(dt)
  if not next(S.walls) then return end
  for _, z in ipairs(missions.living()) do
    local q = z:K2_GetActorLocation()
    for _, w in pairs(S.walls) do
      local along, across = (q.X - w.mid.X) * w.dx + (q.Y - w.mid.Y) * w.dy, (q.X - w.mid.X) * cos(rad(w.a)) + (q.Y - w.mid.Y) * sin(rad(w.a))
      if math.abs(along) < 215 and math.abs(across) < 95 then
        w.bite = (w.bite or 0) + (z.ZombieType == 2 and 3 or 1)
        w.shaken = .2
        break
      end
    end
  end
  for _, w in pairs(S.walls) do
    w.hp, w.bite = w.hp - dt * min(w.bite or 0, 4) * 1.5, nil      -- only so many get their teeth on it: 17 seconds at the very least
    if w.shaken then
      w.shaken, w.puff = w.shaken - dt, w.puff - dt
      if w.puff <= 0 then w.puff = .7 poof(w.mid, 3) end
      w.bags.draw(math.abs(sin(bus.now * 22)) * 4)
      if w.shaken <= 0 then w.shaken = nil w.bags.draw() end
      if w.hp <= 0 then drop_wall(w, "They chewed right through") end
    end
  end
end

---------------------------------------------------------------- the waves
local function mix(n)
  local r = random()
  if n >= 4 and r < .07 then return "Boomer" end
  if n >= 3 and r < .17 then return "Slow" end
  if n >= 2 and r < .42 then return "Fast" end
  return "Basic"
end
local function bring(kind)                      -- one zombie out of the ground, a walk away from the camp
  local g = UEHelpers.GetGameModeBase()
  local players = G.players()
  if #players == 0 then return false end
  for try = 1, 30 do
    local a, r = random() * 2 * pi, 800 + random() * 500
    local x, y = S.camp.X + cos(a) * r, S.camp.Y + sin(a) * r
    local z = missions.ground(x, y, 40)
    -- come up where the way to the camp is clear; only when nothing like that turns up, anywhere will do
    if z and (try > 24 or missions.clear_line({X = x, Y = y}, S.camp)) then
      local pool = g[kind .. "Zombies"]
      for i = 1, #pool.PoolArray do
        local e = pool.PoolArray[i]
        if e:IsValid() and e.ZombieState == 0 then
          e:Spawn({X = x, Y = y, Z = z + 60}, players[random(#players)], .12 + random() * .18 + min(.2, S.n * .02), g.DifficultyLevel, false)
          return true
        end
      end
      return false                              -- that kind is all out already
    end
  end
  return false
end
local function start_wave()
  S.n = S.n + 1
  S.phase, S.todo, S.every, S.over_for = "wave", min(8 + 4 * S.n, 48), 0, 0
  ui.banner("HERE THEY COME!", "Hold the camp", {seconds = 2, size = 62, color = ui.ORANGE})
  missions.sound("Applause/NewRecord_Meta")
end
local function end_wave()
  local pay = 100 + 50 * S.n
  money.add(pay)
  S.phase, S.left, S.warned = "break", D.BREAK, false
  ui.banner("BREATHER", money.text(pay) .. " for holding on. The defense stand is open.", {seconds = 2.5, size = 62, color = ui.GREEN})
end
function D.skip() if S and S.phase == "break" then S.left = 0 end end

local function waves(dt)
  local s = P.chopper.state()
  if s and (s.phase == "called" or s.phase == "boarding" or s.phase == "leaving" or s.phase == "gone") then S.phase = "over" return end
  if S.phase == "break" then
    S.left = S.left - dt
    if not S.warned and S.left <= 5 then S.warned = true ui.toast("Break's over soon", "Five seconds", {color = ui.ORANGE, seconds = 3}) end
    if S.left <= 0 then start_wave() end
  elseif S.phase == "wave" then
    if S.todo > 0 then
      S.every = S.every - dt
      if S.every <= 0 then
        S.every = 1.2
        for _ = 1, min(3, S.todo, 18 - #missions.living()) do if bring(mix(S.n)) then S.todo = S.todo - 1 end end
      end
    else
      S.over_for, S.look = S.over_for + dt, (S.look or 0) - dt
      local alive = missions.living()
      if S.look <= 0 then
        S.look = 1
        -- the last few get lost behind houses: after a while the far ones are sent home
        if S.over_for > 20 then
          for _, z in ipairs(alive) do
            if not C.big(z) then
              local q, near = z:K2_GetActorLocation(), false
              for _, p in ipairs(G.players()) do if missions.dist(q, p:K2_GetActorLocation()) < 1100 then near = true end end
              if not near then z:ReturnToPool() end
            end
          end
        end
      end
      if S.over_for > 1 and (#alive == 0 or S.over_for > 60) then end_wave() end
    end
  end
end

---------------------------------------------------------------- the night
local function clear()
  if not S then return end
  for _, w in pairs(S.walls) do gone(w.block) w.bags.remove() end
  for _, t in pairs(S.towers) do t.base.remove() if t.head then t.head.remove() end end
  for _, t in pairs(S.traps) do t.thing.remove() end
  for _, b in ipairs(S.balls) do b.thing.remove() end
  S = nil
end
local silenced
local function spawning(on)
  local g = UEHelpers.GetGameModeBase()
  if not (g and g:IsValid()) then return end
  if not on then g.SpawningEnabled = false silenced = true
  elseif silenced then silenced = false g.SpawningEnabled = true end
end

local function items()
  local l = {}
  local function sell(label, detail, icon, kind, group, price)
    local room = D.room(group)
    local item = {label = label, detail = detail, icon = pack.art(icon), note = room > 0 and room .. " more fit" or nil}
    if room == 0 then item.price, item.locked = price, "No room left"
    else
      K.priced(item, price)
      item.buy = function() K.spend(price) if not D.buy(kind) then money.add(price) K.spend(-price) end end
    end
    l[#l+1] = item
  end
  sell("Sandbags", "A wall on one side of the camp. Shoot over it. They will chew through in the end.", "icon_sandbags.png", "wall", "wall", D.price.wall)
  sell("Ball Cannon", "Pelts the nearest zombie with tennis balls. " .. SHOTS .. " balls.", "icon_cannon.png", "cannon", "tower", D.price.cannon)
  sell("Bug Zapper", "Zaps everything that gets close. Good for " .. ZAPS .. " zaps.", "icon_zapper.png", "zapper", "tower", D.price.zapper)
  sell("Jumbo Mouse Trap", "Goes outside the walls. Snaps " .. SNAPS .. " times.", "icon_trap.png", "trap", "trap", D.price.trap)
  l[#l+1] = K.medkit_item()
  l[#l+1] = K.ammo_item()
  local waiting = S and S.phase == "break"
  l[#l+1] = {label = "Bring them on", detail = "No more waiting. Send in the next bunch.", locked = not waiting and "They are already here" or nil,
    pick = function() D.skip() if K.menu then K.menu.close() end end}
  return l
end
function D.open() return K.stall("DEFENSE", items) end

-- The most open spot around where the night starts. Zombies must be able to walk in, or the camp holds itself: straight ways
-- in count most (a fenced yard has none), then room for the stand, the walls, the cannons and the traps.
local function open_ways(q)
  local n = 0
  for a = 0, 315, 45 do
    if missions.clear_line(q, at(q, a, 850)) then n = n + (a % 90 == 0 and 10 or 3) end
  end
  return n
end
local function find_camp(from)
  local best, most
  for _, ring in ipairs({0, 350, 700, 1050, 1400}) do
    for a = 0, ring == 0 and 0 or 315, 45 do
      local q = ground(at(from, a, ring))
      if q then
        local n = open_ways(q) + (ground(at(q, STAND_AT, D.CORNER_AT + 60)) and 8 or 0)
        for kind, worth in pairs({wall = 4, tower = 2, trap = 1}) do
          for _, side in ipairs(sides(kind)) do if place(q, kind, side) then n = n + worth end end
        end
        if not most or n > most then best, most = q, n end
      end
    end
    if most and most >= 74 then break end       -- open on all four sides with room for nearly everything: stop looking
  end
  return best
end

-- shops.lua calls this once the night has started and the map is ready
function D.build()
  clear()
  local p = UEHelpers.GetPlayer()
  local l = p:K2_GetActorLocation()
  local from = {X = l.X, Y = l.Y, Z = l.Z - p.CapsuleComponent.CapsuleHalfHeight}
  local camp = find_camp(from) or from
  S = {camp = camp, phase = "break", left = D.FIRST, n = 0, todo = 0, walls = {}, towers = {}, traps = {}, balls = {}}
  local q = ground(at(camp, STAND_AT, D.CORNER_AT + 60)) or ground(missions.spot{from = camp, min = 200, max = 500, clear = 150})
  K.stand("play_hardware", {at = {q.X, q.Y, q.Z}, yaw = STAND_AT - 180, model = pack.art("play_hardware"), radius = 210, prompt_up = 330, open = D.open,
    vendor = {forward = 20, side = -130}})
  spawning(false)
  ui.banner("SANDBAG DEFENSE", "Shop at the stand. They are on their way.", {seconds = 3, size = 58, color = ui.ORANGE})
  return q
end

bus.on("tick", function(dt)
  if not S or dt <= 0 or not D.active() then return end
  spawning(false)
  if #G.players() == 0 then return end
  waves(dt)
  chew(dt)
  for _, t in pairs(S.towers) do if t.kind == "cannon" then cannon(t, dt) else zapper(t, dt) end end
  if #S.balls > 0 then balls(dt) end
  traps(dt)
end)
local function over() clear() spawning(true) end
bus.on("mission", clear)
bus.on("mission_end", over)
bus.on("stop", over)
bus.on("level", function() S, silenced = nil, false end)
