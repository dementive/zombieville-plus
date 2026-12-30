-- Wonder guns. Once in a long while a zombie leaves a GOLDEN CRATE; walk into it for one of three silly guns. Each borrows one of
-- the game's weapons (its hold, ammo counter and swing) with the damage switched off; ours is drawn on the hand and ours does the
-- work. When it runs dry you get your own gun back.
local P = ...
local zcore, pack, G = P.zcore, P.pack, P.guns
local UEHelpers = require("UEHelpers")
local bus, ui, fx, gear, missions, hooks = zcore.bus, zcore.ui, zcore.fx, zcore.gear, zcore.missions, zcore.hooks
local assets = require("zcore.assets")
local random, min, max, floor, sqrt, sin, cos, rad, atan, deg = math.random, math.min, math.max, math.floor, math.sqrt, math.sin, math.cos, math.rad, math.atan, math.deg

local W = {chance = 1 / 250, reach = 120}
P.wonder = W
W.guns = {
  ray = {name = "Grandpa's Ray Gun", say = "Splashes. Do not stand close, he never did.", base = 29, ammo = 20, rate = 2, model = "play_raygun", color = ui.GREEN},
  bubble = {name = "Bubble Blaster", say = "They float. They pop. It is lovely.", base = 28, ammo = 18, rate = 2.5, model = "play_bubblegun", color = ui.BLUE},
  fish = {name = "Fish Slapper", say = "One whole tuna. Very wet, very strong.", base = 4, ammo = 25, model = "play_fish", color = ui.BLUE, melee = true},
}
W.order = {"ray", "bubble", "fish"}

local live, shots, props = {}, {}, {}           -- by "player:slot": what hangs on a hand · what is in the air · things to tick
local queue = {}
local function key(p, slot) return p:GetAddress() .. ":" .. slot end

---------------------------------------------------------------- in the hand (the same way Uncle Dex's guns hang there)
local SOCKET = "R_GripSocket"
local function mine(c) return c.c:IsValid() and c.c:GetFName():ToString() == c.id end
local function take_off(rec)
  for _, c in ipairs(rec.parts) do if mine(c) then c.c:K2_DestroyComponent(c.c) end end
  rec.parts = {}
end
local function hide_theirs(w, on)
  for _, n in ipairs({"RHandMesh", "LHandMesh", "BackMesh"}) do
    local m = w[n]
    if m and m:IsValid() and m.bHiddenInGame ~= on then m:SetHiddenInGame(on, false) end
  end
end
local function hang(rec)
  local p, mesh = rec.p, rec.p.CustomMesh
  local at = p:K2_GetActorLocation()
  rec.parts, rec.shown = {}, true
  for _, c in ipairs(assets.building(p, pack.art(rec.def.model), {X = at.X, Y = at.Y, Z = at.Z}, 0, 1)) do
    c:K2_AttachToComponent(mesh, FName(SOCKET), 2, 2, 1, false)
    -- our models point along X. The socket points a gun along its Y, but a bat runs out of the fist along its Z.
    c:K2_SetRelativeRotation(rec.def.melee and {Pitch = 90, Yaw = 0, Roll = 0} or {Pitch = 0, Yaw = 90, Roll = 0}, false, {}, false)
    c:SetCastShadow(false)
    rec.parts[#rec.parts+1] = {c = c, id = c:GetFName():ToString()}
  end
end
-- the game lays the gun it replaces on the ground; a free copy of your own gun is not part of the deal
local function pickups()
  local l = {}
  for _, x in ipairs(FindAllOf("BP_WeaponPickup_C") or {}) do if x:IsValid() then l[x:GetAddress()] = x end end
  return l
end
local function put_slot(p, slot, enum, rarity, ammo, most, trait)
  local before = pickups()
  local had = G.held(p)
  p:SR_SpawnWeaponBP(enum, slot, rarity, ammo, most, trait)
  if had == slot then p:SR_ReadyWeapon(slot) end
  for a, x in pairs(pickups()) do
    if not before[a] and x:IsValid() then
      x:SetActorHiddenInGame(true)
      x:SetActorEnableCollision(false)
      local l = x:K2_GetActorLocation()
      x:K2_SetActorLocation({X = l.X, Y = l.Y, Z = -20000}, false, {}, true)
    end
  end
end
local function adopt(rec)
  local w = G.at(rec.p, rec.slot)
  if not w then return false end
  w.Damage, w.Knockback, w.KillKnockbackBonus, w.SelfKnockback, w.ChainCount = 0, 0, 0, 0, 0
  w.DisplayName = rec.def.name
  if rec.def.rate then w.RateOfFire = rec.def.rate end
  rec.weapon = w:GetFName():ToString()
  take_off(rec)
  hide_theirs(w, true)
  hang(rec)
  return true
end
function W.holding(p, slot) local r = live[key(p, slot)] return r and r.id end
function W.give(p, id)
  local d = W.guns[id]
  if not (d and p and p:IsValid()) then return false end
  local slot                                   -- an empty pocket if there is one, else what is in your hands, else the second slot
  for i = 0, 3 do if W.holding(p, i) == id then slot = i end end
  if not slot then for _, i in ipairs({1, 3}) do if G.enum(p, i) == G.EMPTY and not slot then slot = i end end end
  if not slot then local held = G.held(p) slot = G.enum(p, held) ~= G.MEDKIT and held or 1 end
  local old = live[key(p, slot)]
  local own
  if old then take_off(old) own = old.own
  else local w = G.at(p, slot) own = w and {w.MyEnum, w.RarityLevel, w.CurrentAmmo, w.MaxAmmo, w.ActiveTrait} or {G.EMPTY, 0, 0, 0, 0} end
  put_slot(p, slot, d.base, 0, d.ammo, d.ammo, 0)
  local rec = {p = p, slot = slot, id = id, def = d, own = own, left = d.ammo, parts = {}}
  if not adopt(rec) then return false end
  live[key(p, slot)] = rec
  p:SR_ReadyWeapon(slot)
  return true
end
local function give_back(k, rec)
  take_off(rec)
  live[k] = nil
  if not (rec.p:IsValid() and G.at(rec.p, rec.slot)) then return end
  local o = rec.own
  put_slot(rec.p, rec.slot, o[1], o[2], o[3], o[4], o[5])
end
local function drop_all() for _, r in pairs(live) do take_off(r) end live = {} end        -- the game hands guns back by itself

---------------------------------------------------------------- what they do
local function unit() return max(1, gear.unit()) end
local function sound(name, at) missions.sound(name, at) end
local function kill_near(at, radius, units, speed)
  for _, e in ipairs(gear.near(at, radius)) do
    gear.hurt(e, units * unit(), {push = {X = (e.x - at.X) / max(1, e.d) * speed, Y = (e.y - at.Y) / max(1, e.d) * speed, Z = speed * .6}})
  end
end
local function muzzle(p, yaw, ahead)
  local l = p:K2_GetActorLocation()
  return {X = l.X + cos(rad(yaw)) * (ahead or 90), Y = l.Y + sin(rad(yaw)) * (ahead or 90), Z = l.Z + 5}
end

local function splash(at)                       -- the ray gun's green bang; close is too close, for you as well
  fx.burst(at, {preset = "stars", colors = {{.3, 1, .25}, {.75, 1, .55}}, count = 18, size = {24, 48}})
  fx.burst(at, {preset = "shock", color = {.35, 1, .3}, size = 70})
  sound("Explosion/Explosion_Meta", at)
  kill_near(at, 230, 1.3, 450)
  for _, p in ipairs(G.players()) do
    local q = p:K2_GetActorLocation()
    if (q.X - at.X) ^ 2 + (q.Y - at.Y) ^ 2 < 190 ^ 2 then zcore.danger.hurt(p, 10, {from = at, push = 250}) end
  end
end
local function fire_ray(p, yaw)
  local at = muzzle(p, yaw)
  local b = gear.prop(pack.art("play_rayball"), {at = at, yaw = yaw, glow = {.3, 1, .25}, power = 2.2, shadow = false})
  sound("Grenade/GrenadeBounceMeta", at)
  shots[#shots+1] = {prop = b, yaw = yaw, t = 0, life = 1.1, run = function(s, dt)
    local step = 1500 * dt
    local free = gear.wall({X = b.x, Y = b.y, Z = b.z}, s.yaw, step + 30)
    b.x, b.y, b.roll = b.x + cos(rad(s.yaw)) * step, b.y + sin(rad(s.yaw)) * step, b.roll + 900 * dt
    b.s = 1 + .2 * sin(s.t * 40)
    if free < step or #gear.near({X = b.x, Y = b.y}, 70) > 0 or s.t > s.life then splash({X = b.x, Y = b.y, Z = b.z}) return true end
  end, over = function() b.remove() end}
end

local function fire_bubble(p, yaw)
  local at = muzzle(p, yaw)
  local b = gear.prop(pack.art("play_bubble"), {at = at, picture = pack.art("bubble.png"), shadow = false})
  local glint = gear.prop(pack.art("play_glint"), {at = at, glow = {.8, .95, 1}, power = 1.4, shadow = false})
  b.s = .35
  sound("Medkit/MedKitHeal_Meta", at)
  local function place(x, y, z, s)
    b.x, b.y, b.z, b.s = x, y, z, s
    glint.x, glint.y, glint.z, glint.s = x - s * 55, y - s * 45, z + s * 60, s
  end
  shots[#shots+1] = {t = 0, yaw = yaw, run = function(s, dt)
    if s.got then                               -- somebody is inside: up they go
      s.up = s.up + dt
      local e = s.got
      if not e.z:IsValid() or e.z.ZombieState ~= 2 then return true end
      place(e.x, e.y, s.z0 + 90 + min(260, s.up * 130), max(.85, e.h / 150) * (1 + .03 * sin(s.up * 9)))
      if s.up > 2.2 then
        fx.burst({X = e.x, Y = e.y, Z = b.z}, {preset = "bubbles", colors = {{.6, .85, 1}, {.9, .97, 1}}, count = 16})
        ui.pop({X = e.x, Y = e.y, Z = b.z}, "POP!", {size = 40, color = ui.WHITE, seconds = .8})
        sound("Shatter_Meta", e)
        gear.free(e)
        gear.hurt(e, 1000 * unit(), {push = {X = 0, Y = 0, Z = 300}})
        return true
      end
      return
    end
    local step = 850 * dt
    local free = gear.wall({X = b.x, Y = b.y, Z = b.z}, s.yaw, step + 40)
    place(b.x + cos(rad(s.yaw)) * step, b.y + sin(rad(s.yaw)) * step, b.z, min(.6, b.s + dt))
    local e = gear.near({X = b.x, Y = b.y}, 85)[1]
    if e then
      local held = not e.boss and gear.hold(e, 3, function(_, h, _) h.vx, h.vy = 0, 0 h.lift = min(260, (s.up or 0) * 130) h.roll = 12 * sin((s.up or 0) * 3) end)
      if held then s.got, s.up, s.z0 = e, 0, at.Z - 60 return end
      gear.hurt(e, .6 * unit())                 -- too big to float: it just pops in their face
    end
    if e or free < step or s.t > 1.2 then
      fx.burst({X = b.x, Y = b.y, Z = b.z}, {preset = "bubbles", colors = {{.6, .85, 1}, {.9, .97, 1}}, count = 6})
      return true
    end
  end, over = function() b.remove() glint.remove() end}
end

local function swing(rec, yaw)                  -- the tuna comes round
  local p = rec.p
  local l = p:K2_GetActorLocation()
  local c, s = cos(rad(yaw)), sin(rad(yaw))
  local hit = 0
  for _, e in ipairs(gear.near(l, 260)) do
    local dx, dy = e.x - l.X, e.y - l.Y
    local d = max(1, sqrt(dx * dx + dy * dy))
    if (dx * c + dy * s) / d > .25 or d < 100 then
      hit = hit + 1
      fx.burst({X = e.x, Y = e.y, Z = l.Z + 20}, {preset = "bubbles", colors = {{.45, .7, 1}, {.85, .95, 1}}, count = 7})
      gear.hurt(e, 2 * unit(), {push = {X = dx / d * 1100, Y = dy / d * 1100, Z = 450}})
      gear.push(e, l, 900, {up = 300, spin = random() < .5 and 500 or -500})
    end
  end
  local front = {X = l.X + c * 140, Y = l.Y + s * 140, Z = l.Z}
  fx.burst(front, {preset = "bubbles", colors = {{.45, .7, 1}, {.85, .95, 1}}, count = 8})
  if hit > 0 then
    ui.pop(front, "SPLOOSH!", {size = 46, color = ui.BLUE, seconds = .8})
    sound("BaseballBat/BaseballBat_Hit_Meta", front)
    zcore.camera.shake(.3, .2)
  end
  rec.left = rec.left - 1
  if rec.left <= 0 then rec.spent = 1 end
end

function W.fire(p, slot, yaw)                   -- also for tests
  local rec = live[key(p, slot)]
  if not rec or rec.spent then return false end
  if rec.id == "ray" then fire_ray(p, yaw) elseif rec.id == "bubble" then fire_bubble(p, yaw) else swing(rec, yaw) end
  return true
end

---------------------------------------------------------------- the golden crate
local crate, dropped                            -- the one lying out; whether tonight's has been
local function crate_gone()
  if not crate then return end
  crate.box.remove() crate.lid.remove()
  if crate.pointing then missions.point("play_gold", nil) end
  crate = nil
end
function W.lying() return crate end
function W.drop(at)
  if crate then return false end
  local z = missions.ground(at.X, at.Y, 20)
  local where = z and {X = at.X, Y = at.Y, Z = z}
  if not where then where = missions.spot{from = at, min = 60, max = 400, clear = 60} or at end
  local yaw = random(0, 359)
  crate = {at = where, yaw = yaw, t = 0, sparkle = 0,
    box = missions.thing{model = pack.art("play_goldcrate"), at = where, yaw = yaw},
    lid = missions.thing{model = pack.art("play_goldlid"), at = {X = where.X, Y = where.Y, Z = where.Z + 64}, yaw = yaw}, pointing = 8}
  missions.point("play_gold", where)
  ui.banner("A GOLDEN CRATE!", "Go and see what is in it", {seconds = 2.5, size = 52, color = ui.GOLD})
  sound("Money/Money_Large_Meta", where)
  return true
end
local function open(c, p)
  c.open, c.t = true, 0
  local have = {}
  for i = 0, 3 do local id = W.holding(p, i) if id then have[id] = true end end
  local pool = {}
  for _, id in ipairs(W.order) do if not have[id] then pool[#pool+1] = id end end
  if #pool == 0 then pool = W.order end
  local id = pool[random(#pool)]
  local d = W.guns[id]
  W.give(p, id)
  fx.burst({X = c.at.X, Y = c.at.Y, Z = c.at.Z + 80}, {preset = "stars", count = 24, size = {24, 44}})
  ui.toast(d.name, d.say, {color = d.color, seconds = 5})
  sound("Interface/Interface_Confirm_Meta", c.at)
  if c.pointing then c.pointing = nil missions.point("play_gold", nil) end
end
local function crate_tick(dt)
  local c = crate
  c.t = c.t + dt
  if c.pointing then c.pointing = c.pointing - dt if c.pointing <= 0 then c.pointing = nil missions.point("play_gold", nil) end end
  if c.open then                                -- the lid flies off; the empty box hangs about for a moment
    local k = min(1, c.t / .7)
    c.lid.move({X = c.at.X - cos(rad(c.yaw)) * 130 * k, Y = c.at.Y - sin(rad(c.yaw)) * 130 * k, Z = c.at.Z + 64 + 240 * k * (1 - k) * 2 - 56 * k}, c.yaw + 200 * k)
    if c.t > 3 then crate_gone() end
    return
  end
  c.sparkle = c.sparkle - dt
  if c.sparkle <= 0 then c.sparkle = .5 fx.burst({X = c.at.X, Y = c.at.Y, Z = c.at.Z + 70}, {preset = "stars", count = 3, size = {14, 26}, speed = {60, 140}}) end
  for _, p in ipairs(G.players()) do
    if missions.dist(p:K2_GetActorLocation(), c.at) < W.reach then open(c, p) return end
  end
end

---------------------------------------------------------------- the night
hooks.on("/Script/Exodus.PlayerCharacter:Multicast_FireWeapon", nil, function(self, slot, r)
  local p = self:get()
  local rec = live[key(p, slot:get())]
  if rec and not rec.def.melee then queue[#queue+1] = {p = p, slot = slot:get(), yaw = r:get().Yaw} end
end)
hooks.on("/Script/Exodus.PlayerCharacter:Multicast_BeginMelee", nil, function(self, slot)
  local p = self:get()
  local rec = live[key(p, slot:get())]
  if rec and rec.def.melee then queue[#queue+1] = {p = p, slot = slot:get(), wait = .22} end
end)
-- the game may swap the gun under us (a crate, another pack); ours goes, without a word
local function follow(dt)
  for k, rec in pairs(live) do
    local p = rec.p
    local w = p:IsValid() and G.at(p, rec.slot)
    if not w then take_off(rec) live[k] = nil
    elseif w:GetFName():ToString() ~= rec.weapon then take_off(rec) live[k] = nil
    else
      hide_theirs(w, true)
      local body, theirs = p.CustomMesh, w.RHandMesh
      local show = theirs:IsValid() and theirs.bVisible and not w.bHidden and body.bVisible and not p.IsAGhost and true or false
      if show ~= rec.shown then
        rec.shown = show
        for _, c in ipairs(rec.parts) do if mine(c) then c.c:SetVisibility(show, false) end end
      end
      if not rec.def.melee and w.CurrentAmmo <= 0 then rec.spent = rec.spent or 1 end
      if rec.spent then
        rec.spent = rec.spent - dt
        if rec.spent <= 0 then give_back(k, rec) ui.toast(rec.def.name, "All used up. Here is your own gun back.", {color = ui.ORANGE, seconds = 3}) end
      end
    end
  end
end
local function clear()
  for _, s in ipairs(shots) do s.over() end
  shots, queue = {}, {}
  crate_gone()
  drop_all()
end
bus.on("tick", function(dt)
  if dt <= 0 or not bus.in_mission then return end
  follow(dt)
  for i = #queue, 1, -1 do
    local q = queue[i]
    q.wait = (q.wait or 0) - dt
    if q.wait <= 0 then
      table.remove(queue, i)
      if q.p:IsValid() and not q.p.IsDead then W.fire(q.p, q.slot, q.yaw or q.p:K2_GetActorRotation().Yaw) end
    end
  end
  if #shots > 0 then gear.crowd() end
  for i = #shots, 1, -1 do
    local s = shots[i]
    s.t = s.t + dt
    local ok, done = pcall(s.run, s, dt)
    if not ok then bus.errors[#bus.errors+1] = "wonder: " .. tostring(done) end
    if not ok or done then s.over() table.remove(shots, i) end
  end
  if crate then crate_tick(dt) end
end)
bus.on("kill", function(rec)
  if dropped or not (P.rules.wonder and bus.in_mission and bus.host()) then return end
  if random() >= W.chance * (P.powers.luck or 1) then return end
  local at = rec.z and rec.z:IsValid() and rec.z:K2_GetActorLocation()
  if at and W.drop({X = at.X, Y = at.Y, Z = at.Z}) then dropped = true end
end)
bus.on("mission", function() clear() dropped = false end)
bus.on("mission_end", clear)
bus.on("stop", clear)
bus.on("level", function() live, shots, queue, crate, dropped = {}, {}, {}, nil, false end)
