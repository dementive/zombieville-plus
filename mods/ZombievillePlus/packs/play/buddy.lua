-- A buddy for the night, picked on the board's Team page. BISCUIT the dog runs off, digs things up and brings them to you: a sack of
-- cash, now and then a power-up, and any drop you left lying. Or one of the town's own people, hired for the night, who tags along
-- and shoots. Neither can be hurt: the zombies only have eyes for you.
local P = ...
local zcore, pack, G = P.zcore, P.pack, P.guns
local UEHelpers = require("UEHelpers")
local bus, ui, fx, gear, missions, money = zcore.bus, zcore.ui, zcore.fx, zcore.gear, zcore.missions, zcore.money
local random, min, max, floor, sqrt, sin, cos, rad, deg, atan = math.random, math.min, math.max, math.floor, math.sqrt, math.sin, math.cos, math.rad, math.deg, math.atan

local B = {fee = 750}
P.buddy = B
B.list = {
  {id = "none", name = "Nobody"},
  {id = "dog", name = "Biscuit the dog", say = "Free. Digs up cash and power-ups and brings them to you."},
  {id = "cop", name = "Officer Dumpling", skin = 2, say = "Off duty. Still shoots."},
  {id = "chef", name = "Chef Rigatoni", skin = 7, say = "Cooks badly. Aims well."},
  {id = "firefighter", name = "Big Marty", skin = 19, say = "Ran out of fires."},
  {id = "cowboy", name = "Cowboy Dale", skin = 21, say = "Has never seen a cow."},
  {id = "santa", name = "Santa, off season", skin = 18, say = "Checking his list. You are on it."},
}
function B.get(id) for _, b in ipairs(B.list) do if b.id == id then return b end end return B.list[1] end

local now                                       -- the one out tonight
function B.now() return now end
local function floor_at(x, y, z) return gear.ground(x, y, z + 40) or z end

---------------------------------------------------------------- walking about, for both
local function walk(b, tx, ty, near, top, dt)
  local dx, dy = tx - b.x, ty - b.y
  local d = sqrt(dx * dx + dy * dy)
  local want = d > near + (b.v > 20 and 0 or 40) and min(top, max(110, (d - near) * 3)) or 0
  b.v = b.v + max(-2600 * dt, min(1800 * dt, want - b.v))
  if d > 8 then
    local turn = (deg(atan(dy, dx)) - b.yaw + 540) % 360 - 180
    b.yaw = b.yaw + max(-540 * dt, min(540 * dt, turn))
    if math.abs(turn) > 70 then b.v = min(b.v, top * .3) end
  end
  if b.v > 1 then
    b.feel = (b.feel or 0) - dt
    if b.feel <= 0 then
      b.feel = .08
      b.free, b.nx, b.ny = gear.wall({X = b.x, Y = b.y, Z = b.gz + 42}, b.yaw, 130)
      b.gz = floor_at(b.x, b.y, b.gz)
    end
    local vx, vy = cos(rad(b.yaw)) * b.v, sin(rad(b.yaw)) * b.v
    b.free = (b.free or 130) - b.v * dt
    if b.nx and b.free < 48 then local q = vx * b.nx + vy * b.ny if q < 0 then vx, vy = vx - q * b.nx, vy - q * b.ny end end      -- slide along walls
    b.x, b.y = b.x + vx * dt, b.y + vy * dt
    if sqrt(vx * vx + vy * vy) < b.v * .35 then b.stuck = b.stuck + dt end
  end
  b.z = b.z + (b.gz - b.z) * min(1, dt * 14)
  return d
end
local function hop(b, at, yaw)                  -- lost: straight back to your side
  fx.burst({X = b.x, Y = b.y, Z = b.gz + 20}, {preset = "dust", count = 6})
  b.x, b.y, b.stuck, b.v = at.X - cos(rad(yaw)) * 120, at.Y - sin(rad(yaw)) * 120, 0, 0
  b.gz = floor_at(b.x, b.y, at.Z - 50)
  b.z = b.gz
  fx.burst({X = b.x, Y = b.y, Z = b.gz + 20}, {preset = "dust", count = 8})
end
local function beside(at, yaw, angle, r) local a = rad(yaw + angle) return at.X + cos(a) * r, at.Y + sin(a) * r end

---------------------------------------------------------------- Biscuit
local function carry(b, on)
  if on and not b.sack then b.sack = gear.prop(pack.art("play_sack"), {at = {X = b.x, Y = b.y, Z = b.z}, scale = .8})
  elseif not on and b.sack then b.sack.remove() b.sack = nil end
end
local function mouth(b, ahead) return {X = b.x + cos(rad(b.yaw)) * (ahead or 42), Y = b.y + sin(rad(b.yaw)) * (ahead or 42), Z = b.z + 34} end
local function deliver(b, p)
  carry(b, false)
  local stage = P.progress.stage("dog")
  if P.rules.powers and not P.powers.lying() and random() < .12 + .06 * stage then
    local l = p:K2_GetActorLocation()
    P.powers.spawn(P.powers.order[random(#P.powers.order)], {X = l.X, Y = l.Y, Z = l.Z - 90})
    ui.pop(p, "Good boy!", {size = 36, color = ui.GOLD, seconds = 1.2})
  else
    local cash = 10 * random(6 + 3 * stage, 16 + 6 * stage)
    money.add(cash)
    ui.pop(p, "Biscuit found " .. money.text(cash), {size = 32, color = ui.GREEN, seconds = 1.4})
    missions.sound("CoinPickup/CoinPickup_Meta")
  end
  P.progress.fetched()
end
local function dog(b, dt, at, yaw, p)
  local top = 620 + 60 * P.progress.stage("dog")
  b.wait = b.wait - dt
  local drop = P.powers.lying()
  if b.task == "follow" then
    local tx, ty = beside(at, yaw, 215, 140)
    walk(b, tx, ty, 30, top, dt)
    if drop and b.wait < 0 and (drop.at.X - at.X) ^ 2 + (drop.at.Y - at.Y) ^ 2 > 220 ^ 2 and not (P.sodas.list[drop.id] and P.sodas.has(p, drop.id)) then b.task, b.took = "collect", 0
    elseif b.wait <= 0 then
      local q = missions.spot{from = at, min = 350, max = 750, clear = 60}
      if q then b.task, b.to, b.took = "go", q, 0 else b.wait = 3 end
    end
  elseif b.task == "go" then
    b.took = b.took + dt
    if walk(b, b.to.X, b.to.Y, 25, top, dt) < 70 or b.took > 4 then b.task, b.took, b.v = "dig", 0, 0 end
  elseif b.task == "dig" then
    b.took, b.puff = b.took + dt, (b.puff or 0) - dt
    if b.puff <= 0 then b.puff = .35 fx.burst(mouth(b, 50), {preset = "dust", count = 5, size = {18, 34}}) end
    if b.took > 1.8 then b.task, b.took = "bring", 0 carry(b, true) b.h.play("bark") ui.pop(mouth(b), "Woof!", {size = 26, color = ui.WHITE, seconds = .8}) end
  elseif b.task == "bring" then
    b.took = b.took + dt
    local d = walk(b, at.X, at.Y, 70, top, dt)
    if d < 110 or b.took > 8 then deliver(b, p) b.task, b.wait = "follow", random(22, 34) - 3 * P.progress.stage("dog") end
  elseif b.task == "collect" then              -- a drop left lying: fetch it over (walking into it takes it, as ever)
    b.took = b.took + dt
    if not drop or b.took > 9 then b.task, b.wait = "follow", 6 b.got = nil
    elseif not b.got then
      if walk(b, drop.at.X, drop.at.Y, 20, top, dt) < 60 then b.got = drop b.h.play("bark") end
    elseif b.got ~= drop then b.got, b.task, b.wait = nil, "follow", 6
    else
      walk(b, at.X, at.Y, 40, top, dt)
      local m = mouth(b)
      drop.at = {X = m.X, Y = m.Y, Z = b.gz}
      drop.t = max(drop.t, 6)
      drop.thing.move({X = m.X, Y = m.Y, Z = b.z + 45})
      if drop.ring then drop.ring.move({X = m.X, Y = m.Y, Z = b.gz + 3}) end
    end
  end
  if b.sack then local m = mouth(b) b.sack.x, b.sack.y, b.sack.z, b.sack.yaw = m.X, m.Y, m.Z - 12, b.yaw end
  local h = b.h
  h.x, h.y, h.z, h.yaw, h.speed = b.x, b.y, b.z, b.yaw, b.v > 40 and b.v or nil
  h.loop = b.task == "dig" and "dig" or b.v > 40 and "walk" or "idle"
end

---------------------------------------------------------------- the hired help
local function anim(b, name, loop)
  if b.anim == name and loop then return end
  local a = StaticFindObject("/Game/Characters/" .. b.folder .. "/Animations/Pistol/" .. b.prefix .. "_Pistol_" .. name .. "." .. b.prefix .. "_Pistol_" .. name)
  if not (a and a:IsValid()) then return end
  b.body:PlayAnimation(a, loop)
  b.anim = name
end
local function helper(b, dt, at, yaw)
  if not b.body:IsValid() then now = nil return end
  b.wait, b.look = b.wait - dt, b.look - dt
  local tx, ty = beside(at, yaw, 145, 170)
  walk(b, tx, ty, 40, 520, dt)
  if b.look <= 0 then
    b.look = .25
    b.foe = nil
    local from = {X = b.x, Y = b.y, Z = b.z}
    for _, e in ipairs(gear.near(from, 700)) do if missions.clear_line(from, {X = e.x, Y = e.y}) then b.foe = e break end end
  end
  local foe = b.foe
  if foe and not gear.alive(foe) then b.foe, foe = nil, nil end
  local face = b.yaw
  if foe and b.v < 260 then
    face = deg(atan(foe.y - b.y, foe.x - b.x))
    b.yaw = face
    if b.wait <= 0 then
      b.wait = .75
      local gun = {X = b.x + cos(rad(face)) * 75, Y = b.y + sin(rad(face)) * 75, Z = b.z + 80}
      fx.burst(gun, {preset = "sparks", count = 6, size = {8, 16}, speed = {150, 300}})
      missions.sound("Pistol/PistolShot", gun)
      P.progress.quietly(gear.hurt, foe, .34 * gear.unit(), {push = {X = cos(rad(face)) * 200, Y = sin(rad(face)) * 200, Z = 120}})
    end
  end
  -- the game's own firing animation is one it lays over another; played alone the arms go slack, so he just holds his aim
  if b.v > 40 then anim(b, foe and "Run_Aim" or "Run", true) else anim(b, foe and "Idle_Aim" or "Idle", true) end
  b.actor:K2_SetActorLocationAndRotation({X = b.x, Y = b.y, Z = b.z}, {Pitch = 0, Yaw = face - 90, Roll = 0}, false, {}, true)      -- the body faces along Y
end

---------------------------------------------------------------- coming and going
local function leave()
  local b = now
  if not b then return end
  now = nil
  carry(b, false)
  if b.h then b.h.remove() end
  for _, a in ipairs({b.gun or false, b.actor or false}) do if a and a:IsValid() then a:K2_DestroyActor() end end
end
local function puppet_path() return pack.art("creatures/" .. ({[0] = "play_puppy", "play_dog", "play_herodog"})[P.progress.stage("dog")]) end
local function skeletal(mesh, at)
  local e = UEHelpers.GetWorld():SpawnActor(StaticFindObject("/Script/Engine.SkeletalMeshActor"), at, {Pitch = 0, Yaw = 0, Roll = 0})
  e.SkeletalMeshComponent:SetMobility(2)
  e.SkeletalMeshComponent:SetSkeletalMeshAsset(mesh)
  e:SetActorEnableCollision(false)
  return e
end
local function skin_mesh(skin)
  local gi, found = UEHelpers.GetPlayer().GameInstance, nil
  if gi and gi:IsValid() then gi.SkinMeshes:ForEach(function(k, v) if k:get() == skin then found = v:get() end end) end
  return found and found:IsValid() and found or nil
end
function B.arrive(id)
  leave()
  local who = B.get(id)
  if who.id == "none" then return end
  local at, yaw = gear.me()
  if not at then return end
  local x, y = beside(at, yaw, who.id == "dog" and 215 or 145, 150)
  local z = floor_at(x, y, at.Z - 50)
  local b = {id = who.id, x = x, y = y, z = z, gz = z, yaw = yaw, v = 0, wait = 8, look = 0, stuck = 0}
  if who.id == "dog" then
    b.task, b.h = "follow", gear.puppet(puppet_path(), {at = {X = x, Y = y, Z = z}, yaw = yaw})
    b.wait = random(8, 12)
  else
    local mesh = skin_mesh(who.skin)
    if not mesh then return end
    local girl = mesh.Skeleton:IsValid() and mesh.Skeleton:GetFName():ToString():find("Karate")
    b.folder, b.prefix = girl and "KarateGirl" or "Hick", girl and "Girl" or "Hick"
    b.actor = skeletal(mesh, {X = x, Y = y, Z = z})
    b.body = b.actor.SkeletalMeshComponent
    local pistol = StaticFindObject("/Game/Weapons/Pistol/pistol.pistol")
    if pistol and pistol:IsValid() then
      b.gun = skeletal(pistol, {X = x, Y = y, Z = z})
      b.gun.SkeletalMeshComponent:K2_AttachToComponent(b.body, FName("R_GripSocket"), 2, 2, 1, false)
    end
    b.wait = 1
    anim(b, "Idle", true)
  end
  fx.burst({X = x, Y = y, Z = z + 20}, {preset = "dust", count = 8})
  now = b
  return b
end

function B.grow()                                -- Biscuit, a size up, on the spot
  if not (now and now.h) then return end
  now.h.remove()
  now.h = gear.puppet(puppet_path(), {at = {X = now.x, Y = now.y, Z = now.z}, yaw = now.yaw})
  fx.burst({X = now.x, Y = now.y, Z = now.z + 30}, {preset = "stars", count = 20})
end

bus.on("mission", function()
  leave()
  if not bus.host() then return end
  local who = B.get(P.rules.buddy)
  if who.id == "none" then return end
  if who.skin then
    if money.get() < B.fee then bus.after(2, function() ui.toast(who.name, "Wants " .. money.text(B.fee) .. " up front. Not tonight.", {color = ui.ORANGE, seconds = 4}) end) return end
    money.spend(B.fee)
    P.run.spent = P.run.spent + B.fee
  end
  bus.after(1.5, function()
    if bus.in_mission and B.arrive(who.id) then ui.toast(who.name, who.say, {color = ui.GOLD, seconds = 4}) end
  end)
end)
bus.on("tick", function(dt)
  local b = now
  if not b or dt <= 0 then return end
  local at, yaw, p = gear.me()
  if not at then return end
  if b.h and not b.h.ok() then now = nil return end
  if #gear.near({X = b.x, Y = b.y}, 800) > 0 then gear.crowd() end
  if b.h then dog(b, dt, at, yaw, p) else helper(b, dt, at, yaw) end
  if not now then return end
  local far = sqrt((b.x - at.X) ^ 2 + (b.y - at.Y) ^ 2)
  if b.task == "follow" or not b.task then
    if far < 350 then b.stuck = max(0, b.stuck - dt * .5) else b.stuck = b.stuck + dt * .25 end
    if far > 1500 or (b.stuck > 1.6 and far > 350) then hop(b, at, yaw) end
  end
end)
bus.on("mission_end", leave)
bus.on("stop", leave)
bus.on("level", function() now = nil end)
