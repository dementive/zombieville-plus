-- Drops: now and then a dead zombie leaves a glowing thing. Walk into it. Power-ups, soda cans and bottles of ammo flavor.
local P = ...
local zcore = P.zcore
local UEHelpers = require("UEHelpers")
local bus, ui, missions, money = zcore.bus, zcore.ui, zcore.missions, zcore.money

local W = {chance = .03, soda_chance = .012, flavor_chance = .012, rest = 20, lies = 20, reach = 110}    -- per kill; seconds without a new one; on the ground
P.powers = W
local drop, again = nil, 0                     -- what lies on the ground; when the next one may come
local running = {}                             -- the timed ones: by id {left, beep}

local function living_players()
  local out = {}
  for _, p in ipairs(zcore.danger.players()) do if not p.IsDead then out[#out+1] = p end end
  return out
end
local function big(z) local r = zcore.zombies.record(z) return (r and r.boss) or z.IsMiniBoss end    -- bosses shrug all of it off

W.kinds = {
  button = {name = "BIG RED BUTTON", say = "Somebody pressed it.", color = ui.RED, now = function()
    local n = 0
    for _, z in ipairs(missions.living()) do
      if not big(z) then
        n = n + 1
        bus.after(.05 * (n % 14), function() if bus.in_mission and z:IsValid() and z.ZombieState == 2 then zcore.zombies.kill(z, "explode", {X = 0, Y = 0, Z = 300}) end end)
      end
    end
  end},
  coffee = {name = "ANGRY COFFEE", say = "One hit does it.", color = ui.ORANGE, secs = 25, tick = function(run, dt)
    run.next = (run.next or 0) - dt
    if run.next > 0 then return end
    run.next = .2
    for _, z in ipairs(missions.living()) do if not big(z) and z.ZcoreHealth > 1 then z.ZcoreHealth = 1 end end
  end},
  ammo = {name = "FULL POCKETS", say = "Every gun, full.", color = ui.BLUE, now = function()
    for _, p in ipairs(living_players()) do
      local pc = p.Controller
      local screen = pc:IsValid() and pc.FullScreenCanvas
      local slot = 0
      p.EquippedWeapons:ForEach(function(_, e)
        local w = e:get()
        if w:IsValid() then
          w.CurrentAmmo = w.MaxAmmo
          if screen and screen:IsValid() then screen:UpdateAmmoCounter(w.MaxAmmo, w.CurrentAmmo, slot) end
        end
        slot = slot + 1
      end)
    end
  end},
  coupon = {name = "DOUBLE COUPON", say = "All cash counts twice.", color = ui.GREEN, secs = 30,
    start = function(run) run.last = money.get() end,
    tick = function(run)
      local have = money.get()
      if have > run.last then money.add(have - run.last) end
      run.last = money.get()
    end},
}
W.order = {"button", "coffee", "ammo", "coupon"}
local S, F = P.sodas, P.flavors
for _, id in ipairs(S.order) do
  local d = S.list[id]
  W.kinds[id] = {name = d.name:upper(), say = d.say, color = d.color, soda = true, now = function(p) S.give(p, id) end}
end
for _, id in ipairs(F.order) do
  local d = F.list[id]
  W.kinds[id] = {name = d.name, say = d.say, color = d.color, now = function(p) F.give(p, id) end}
end

-- what a kill leaves, if anything
local function pick()
  local r = math.random() / (W.luck or 1)      -- Lucky Duck makes everything that much likelier
  if P.rules.powers then
    if r < W.chance then return W.order[math.random(#W.order)] end
    r = r - W.chance
  end
  if P.rules.sodas == "found" then
    if r < W.soda_chance then
      local wanted = {}                        -- only one that somebody does not have yet
      for _, id in ipairs(S.order) do for _, p in ipairs(living_players()) do if not S.has(p, id) then wanted[#wanted+1] = id break end end end
      return wanted[1] and wanted[math.random(#wanted)]
    end
    r = r - W.soda_chance
  end
  if P.rules.flavors and r < W.flavor_chance then return F.order[math.random(#F.order)] end
end
W.pick = pick

local function gone()
  if not drop then return end
  drop.thing.remove() drop.ring.remove()
  drop = nil
end
function W.spawn(id, at)                       -- also for tests
  gone()
  local z = missions.ground(at.X, at.Y, 40) or at.Z
  drop = {id = id, t = W.lies, at = {X = at.X, Y = at.Y, Z = z},
    thing = missions.thing{model = P.pack.art("play_" .. id), at = {X = at.X, Y = at.Y, Z = z + 45}, spin = 80, bob = 14},
    ring = missions.thing{model = "jobs_ring", at = {X = at.X, Y = at.Y, Z = z + 3}, scale = .65, spin = 40, no_shadow = true}}
  missions.sound("Interface/Interface_Confirm_Meta")
end
function W.lying() return drop end
function W.active(id) return running[id] ~= nil end
function W.take(id, p)
  local k = W.kinds[id]
  p = p or living_players()[1]
  ui.banner(k.name, k.say, {seconds = 1.6, size = 70, color = k.color})
  missions.sound("Applause/NewRecord_Meta")
  if k.now and p then k.now(p) end
  if k.secs then
    local run = running[id]
    if run then run.left, run.beep = k.secs, 3                -- the same one again: the clock starts over
    else run = {left = k.secs, beep = 3} running[id] = run if k.start then k.start(run) end end
  end
end
local function stop_all() running = {} gone() end

bus.on("kill", function(k)
  if not (bus.in_mission and bus.host()) or drop or bus.now < again then return end
  local z = k.z
  if not (z and z:IsValid()) then return end
  local id = pick()
  if not id then return end
  local l = z:K2_GetActorLocation()
  again = bus.now + W.rest / (W.luck or 1)
  W.spawn(id, {X = l.X, Y = l.Y, Z = l.Z - 90})
end)

bus.on("tick", function(dt)
  if dt <= 0 then return end
  if drop then
    drop.t = drop.t - dt
    if drop.t <= 0 or not drop.thing.ok() then gone()
    else
      if drop.t < 5 then                       -- it blinks before it goes
        local up = math.floor(drop.t * 6) % 2 == 0
        drop.thing.pos.Z = up and drop.at.Z + 45 or drop.at.Z - 500
      end
      for _, p in ipairs(living_players()) do
        local l = p:K2_GetActorLocation()
        if (l.X - drop.at.X) ^ 2 + (l.Y - drop.at.Y) ^ 2 < W.reach ^ 2 and not (W.kinds[drop.id].soda and S.has(p, drop.id)) then
          local id = drop.id
          gone()
          W.take(id, p)
          break
        end
      end
    end
  end
  for id, run in pairs(running) do
    local k = W.kinds[id]
    run.left = run.left - dt
    if k.tick then k.tick(run, dt) end
    if run.left <= run.beep and run.left > 0 then
      local p = living_players()[1]
      if p then ui.pop(p, k.name:match("%a+$") .. " " .. run.beep, {size = 30, color = k.color, seconds = .8}) end
      run.beep = run.beep - 1
    end
    if run.left <= 0 then running[id] = nil end
  end
end)
bus.on("mission", stop_all)
bus.on("mission_end", stop_all)
bus.on("player_died", stop_all)
bus.on("map_gone", gone)
bus.on("level", function() drop, running, again = nil, {}, 0 end)     -- forget, do not touch: the level is gone
bus.on("stop", stop_all)
