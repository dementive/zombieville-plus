-- The guns. The game has a fixed list of weapon kinds, so each of ours BORROWS one (its hold, its firing sound and flash, its ammo counter).
-- The borrowed gun does no damage; its model is hidden and ours hangs on the hand; its shot is what starts our trick.
--
-- A GUN (one file in guns/, gets `local zcore, pack, D = ...`):
--   D.gun("chrono", {
--     name = "Chrono Rifle",                      short: the HUD and the game's own messages
--     title = "Reverse-Tuesday Chrono Rifle",     long: the shop
--     price = 30000, ammo = 12, rate = 1.2,       rate = shots a second at most
--     base = "EnergyRifle",                       which of the game's guns it borrows (D.BASE)
--     model = "dex_chrono",                       art/map/dex_chrono.lua + .png (a modelkit BUILDING, so parts of it can glow)
--     icon = "dex_chrono",                        art/icons/dex_chrono.png
--     pitch = "Uncle Dex, talking.", does = "What it does, plainly.", facts = {{"Shots", "12"}},
--     fire = function(run, s) ... end })          one pull of the trigger
--
-- s, THE SHOT: s.player, s.yaw (degrees), s.dir = {X=,Y=}, s.at (middle of the player), s.from (the muzzle), s.floor (ground height)
-- run, ONE SHOT AT WORK: run.prop(model, options) and run.puppet(creature, options) are gear.prop / gear.puppet and are taken away by themselves;
--   run.keep(thing with remove or stop); run.tick = function(dt) ... end is called every frame until run.over(); run.t = seconds so far;
--   run.ending = function() ... end is called once when it is over. Without a tick the run ends at once and takes its props along,
--   so anything you want to see needs a tick. A mission ending or the player dying ends every run.
--   run.hit(e, units, {style=, from=, speed=, up=, fly=, spin=, secs=}) -> died     units: 1 = one ordinary zombie's health right now
--   run.blast(at, radius, units, options) -> how many hit, how many died
-- FINDING THINGS
--   D.lane(s, range, width) -> zombies in a lane ahead, nearest first (e.d = how far)     D.aim(s, range, width) -> the first one
--   D.point(s, distance [, margin]) -> a spot on the ground ahead, never behind a wall    D.spot(x, y, z) -> {X, Y, Z = ground}
--   gear.near(at, radius), gear.hold(e, secs, fn), gear.push(e, from, speed, o), gear.debuff: zcore/gear.lua
-- LOOKS:  D.light(at, color, alpha) a soft beam 100 long along the prop's X · D.patch(at, color, alpha) a spot of light on the floor, 100 wide
--         D.model(name) path of art/models or art/map · D.sound(name, at, volume, pitch)
-- MODELS IN THE HAND are made with the barrel along +X, up +Z, the grip (right hand) at 0,0,0; 1 unit = 100 game units; 0.9 to 1.2 long.
local zcore, pack, D = ...
local gear, bus, save, money, fx, ui, hooks, assets = zcore.gear, zcore.bus, zcore.save, zcore.money, zcore.fx, zcore.ui, zcore.hooks, require("zcore.assets")
local UEHelpers = require("UEHelpers")
local KMath = StaticFindObject("/Script/Engine.Default__KismetMathLibrary")
local min, max, floor, sqrt, sin, cos, rad, abs = math.min, math.max, math.floor, math.sqrt, math.sin, math.cos, math.rad, math.abs

D.BASE = {Pistol = 1, Uzi = 2, Shotgun = 3, Deagle = 7, SawedOff = 9, AutoShotgun = 10, AssaultRifle = 14, Minigun = 15, SniperRifle = 16, Revolver = 17,
  RPG = 18, GrenadeLauncher = 19, Cryogun = 20, Railgun = 26, EnergyRifle = 28, EnergyPistol = 29, SmartGun = 31, ArcRifle = 32, VolleyGun = 34, ApexLauncher = 35}
D.S = save.get("dex", {own = {}, carry = {"", "", "", ""}})
local SOCKET = "R_GripSocket"
local YAW90 = {Pitch = 0, Yaw = 90, Roll = 0}                      -- the socket points along its Y, our models along their X

function D.gun(id, def)
  def.id = id
  assert(D.BASE[def.base], "no game gun called " .. tostring(def.base))
  D.guns[id] = def
  D.order = {}
  for _, k in ipairs(D.IDS) do if D.guns[k] then D.order[#D.order+1] = k end end
  return def
end
function D.icon(name) return pack.art("icons/" .. name .. ".png") end
function D.model(name)
  local f = io.open(pack.art("models/" .. name .. ".lua"), "rb")
  if f then f:close() return pack.art("models/" .. name) end
  return pack.art("map/" .. name)
end

---------------------------------------------------------------- in the hand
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
  for _, c in ipairs(assets.building(p, D.model(rec.def.model), {X = at.X, Y = at.Y, Z = at.Z}, 0, rec.def.scale or 1)) do
    c:K2_AttachToComponent(mesh, FName(SOCKET), 2, 2, 1, false)
    c:K2_SetRelativeRotation(YAW90, false, {}, false)
    c:SetCastShadow(false)
    rec.parts[#rec.parts+1] = {c = c, id = c:GetFName():ToString()}
  end
end
local function weapon(p, slot)
  local w = p.EquippedWeapons[slot + 1]
  if w and w:IsValid() then return w end
end
local function set_up(w, d)
  w.Damage, w.Knockback, w.KillKnockbackBonus, w.SelfKnockback, w.ChainCount = 0, 0, 0, 0, 0
  w.DisplayName = d.name
  w.RateOfFire = d.rate or 1
  w.MaxAmmo = d.ammo
  local debuff = w.ApplyDebuff
  if debuff then debuff.Duration = 0 end
end
local function key(p, slot) return p:GetAddress() .. ":" .. slot end
local function adopt(p, slot, d)
  local w = weapon(p, slot)
  if not w then return end
  local k = key(p, slot)
  local old = D.live[k]
  if old then take_off(old) end
  set_up(w, d)
  local rec = {p = p, slot = slot, def = d, weapon = w:GetFName():ToString()}
  D.live[k] = rec
  hide_theirs(w, true)
  hang(rec)
  return rec
end
-- The game lays the old gun on the ground when a slot gets a new one. Ours would litter the start of every mission (and hand out free
-- copies of ours), so what appears there is taken away again. The player's own guns are safe: the game gives them back after the mission.
local function pickups()
  local l = {}
  for _, x in ipairs(FindAllOf("BP_WeaponPickup_C") or {}) do if x:IsValid() then l[x:GetAddress()] = x end end
  return l
end
local function no_tag(x)                                      -- its name tag stays switched on by itself
  if not x:IsValid() then return end
  local tip = x["As WB Weapon Tool Tip"]
  if tip and tip:IsValid() then tip:SetVisibility(1) end      -- 1: collapsed
end
local function sweep(before)                                  -- the game does not let these be destroyed: hidden, untouchable and far below
  for a, x in pairs(pickups()) do
    if not before[a] and x:IsValid() then
      no_tag(x)
      bus.after(1, function() no_tag(x) end)
      x:SetActorHiddenInGame(true)
      x:SetActorEnableCollision(false)
      local l = x:K2_GetActorLocation()
      x:K2_SetActorLocation({X = l.X, Y = l.Y, Z = -20000}, false, {}, true)
    end
  end
end
local function spawn(p, slot, enum, rarity, ammo, most, trait)
  local w = weapon(p, slot)
  local held = w and w.RHandMesh:IsValid() and w.RHandMesh.bVisible
  local before = pickups()
  p:SR_SpawnWeaponBP(enum, slot, rarity, ammo, most, trait)
  sweep(before)
  if held then p:SR_ReadyWeapon(slot) end
end
-- give(player, slot 0-3, id): this gun, full, in that slot
function D.give(p, slot, id)
  local d = D.guns[id]
  if not d or not (p and p:IsValid()) then return false end
  local w, rec = weapon(p, slot), D.live[key(p, slot)]
  if w and rec and rec.def == d and w:GetFName():ToString() == rec.weapon then w.CurrentAmmo = d.ammo return true end      -- already there: just fill it
  local own                                                     -- what was there before any of ours, to hand back
  if rec and w and w:GetFName():ToString() == rec.weapon then own = rec.own
  elseif w then own = {w.MyEnum, w.RarityLevel, w.CurrentAmmo, w.MaxAmmo, w.ActiveTrait} end
  spawn(p, slot, D.BASE[d.base], 0, d.ammo, d.ammo, 0)
  local new = adopt(p, slot, d)
  if new then new.own = own end
  return new ~= nil
end
-- restore(player, slot 0-3): take ours out of the slot and hand back what was there before it
function D.restore(p, slot)
  local k = key(p, slot)
  local rec = D.live[k]
  if not rec or not (p and p:IsValid()) then return end
  local own = rec.own
  if not own then return end
  take_off(rec)
  D.live[k] = nil
  spawn(p, slot, own[1], own[2], own[3], own[4], own[5])
end
-- holding(player, slot): which of our guns is there
function D.holding(p, slot) local r = D.live[key(p, slot)] return r and r.def.id end
local function forget(k, rec)
  if rec.p:IsValid() then
    local w = weapon(rec.p, rec.slot)
    if w and w:GetFName():ToString() == rec.weapon then hide_theirs(w, false) end
    take_off(rec)
  end
  D.live[k] = nil
end
-- the game may swap the gun under us (a crate, a trick of another pack, the end of a mission), and it shows and hides what is held
local function follow()
  for k, rec in pairs(D.live) do
    local p = rec.p
    if not p:IsValid() then D.live[k] = nil
    else
      local w = weapon(p, rec.slot)
      if not w then forget(k, rec)
      elseif w:GetFName():ToString() ~= rec.weapon then
        if w.MyEnum == D.BASE[rec.def.base] and w.MaxAmmo == rec.def.ammo then local new = adopt(p, rec.slot, rec.def) if new then new.own = rec.own end      -- the same gun, made again
        else forget(k, rec) end
      else
        hide_theirs(w, true)
        local body, theirs = p.CustomMesh, w.RHandMesh
        local show = theirs:IsValid() and theirs.bVisible and not w.bHidden and body.bVisible and not body.bHiddenInGame and not p.IsAGhost and true or false
        if show ~= rec.shown then
          rec.shown = show
          for _, c in ipairs(rec.parts) do if mine(c) then c.c:SetVisibility(show, false) end end
        end
      end
    end
  end
end
-- the picture of the gun in the game's own corner of the screen (the first player's)
local ICON = FName("Icon")
local function icons()
  local p = UEHelpers.GetPlayer()
  local pc = UEHelpers.GetPlayerController()
  if not (p:IsValid() and pc:IsValid() and pc:GetClass():GetFName():ToString() == "BP_NewPlayerController_C") then return end
  local screen = pc.FullScreenCanvas
  if not (screen and screen:IsValid()) then return end
  for slot = 0, 3 do
    local rec = D.live[key(p, slot)]
    if rec then
      local image = screen["WeaponIcon_" .. (slot + 1)]
      local m = image and image:IsValid() and image.Brush.ResourceObject
      local t = m and m:IsValid() and assets.texture(D.icon(rec.def.icon))
      if t then m:SetTextureParameterValue(ICON, t) end
    end
  end
end
-- The game goes on while the mod loads, and a timer made after its first frame is thrown away with the level: ours last for good.
bus.every(.2, icons).stays = true

---------------------------------------------------------------- damage and places
function D.hit(e, units, o)
  o = o or {}
  local x, y = 0, 0
  if o.from then
    x, y = e.x - o.from.X, e.y - o.from.Y
    local l = max(sqrt(x * x + y * y), 1)
    x, y = x / l, y / l
  end
  local k = o.speed or 500
  local dead = gear.hurt(e, units * gear.unit(), {style = o.style, push = {X = x * k, Y = y * k, Z = o.up or 250}})
  if dead then bus.emit("dex_kill", o.src, e)
  elseif o.from and o.speed then gear.push(e, o.from, o.speed, {up = o.fly, spin = o.spin or (o.fly and (math.random() < .5 and -1 or 1) * 420), secs = o.secs}) end
  return dead
end
function D.blast(at, radius, units, o)
  o = o or {}
  o.from = o.from or at
  local n, dead = 0, 0
  for _, e in ipairs(gear.near(at, radius)) do
    n = n + 1
    if D.hit(e, units * (1 - .4 * e.d / radius), o) then dead = dead + 1 end
  end
  return n, dead
end
function D.spot(x, y, z) return {X = x, Y = y, Z = gear.ground(x, y, z) or z - 50} end
function D.point(s, distance, margin)
  local free = gear.wall(s.at, s.yaw, distance + (margin or 45))
  local d = max(20, min(distance, free - (margin or 45)))
  return D.spot(s.at.X + s.dir.X * d, s.at.Y + s.dir.Y * d, s.at.Z)
end
function D.lane(s, range, width)
  local out = {}
  for _, e in ipairs(gear.crowd()) do
    local x, y = e.x - s.at.X, e.y - s.at.Y
    local ahead, side = x * s.dir.X + y * s.dir.Y, abs(x * s.dir.Y - y * s.dir.X)
    if ahead > 0 and ahead < range and side < (width or 120) then e.d = ahead out[#out+1] = e end
  end
  table.sort(out, function(a, b) return a.d < b.d end)
  return out
end
function D.aim(s, range, width) return D.lane(s, range, width)[1] end

---------------------------------------------------------------- looks and noise
local function flat(name, list)                              -- list of {four corners}; the picture's top edge is at the first two
  local m = {name = name, v = {}, n = {}, uv = {}, t = {}}
  for q, c in ipairs(list) do
    local b = (q - 1) * 4
    for i = 1, 4 do m.v[b+i] = {X = c[i][1], Y = c[i][2], Z = c[i][3]} m.n[b+i] = {X = 0, Y = 0, Z = 1} m.uv[b+i] = {X = (i == 1 or i == 4) and 0 or 1, Y = i < 3 and 0 or 1} end
    for _, k in ipairs({0, 1, 2, 0, 2, 3, 0, 2, 1, 0, 3, 2}) do m.t[#m.t+1] = b + k end
  end
  return m
end
local beam = flat("dex_beam", {{{0, -50, 0}, {0, 50, 0}, {100, 50, 0}, {100, -50, 0}}, {{0, 0, -50}, {0, 0, 50}, {100, 0, 50}, {100, 0, -50}}})
local spot = flat("dex_spot", {{{-50, -50, 0}, {-50, 50, 0}, {50, 50, 0}, {50, -50, 0}}})
function D.light(at, c, a) return gear.prop(beam, {at = at, picture = fx.art .. "/cone.png", tint = {c[1], c[2], c[3], a or .4}, shadow = false}) end
function D.patch(at, c, a) return gear.prop(spot, {at = at, picture = fx.art .. "/glow.png", tint = {c[1], c[2], c[3], a or .6}, shadow = false}) end
function D.sound(name, at, volume, pitch) return gear.sound(name, at, volume, pitch) end

---------------------------------------------------------------- shots
local function new_run(d)
  local r = {def = d, id = d.id, t = 0, kept = {}, owner = "dex"}
  function r.keep(x)
    if x.c and x.remove then      -- a prop: the library hands the same one out again once removed, so never take it away twice
      local real, gone = x.remove
      function gone() if x.remove == gone then x.remove = real real() end end
      x.remove = gone
      r.kept[#r.kept+1] = {remove = gone}
    else r.kept[#r.kept+1] = x end
    return x
  end
  function r.prop(name, o) return r.keep(gear.prop(type(name) == "string" and D.model(name) or name, o)) end
  function r.puppet(name, o) return r.keep(gear.puppet(pack.art("creatures/" .. name), o)) end
  function r.over()
    if r.done then return end
    r.done = true
    if r.ending then bus.guard(r, "dex " .. d.id, r.ending) end
    for _, x in ipairs(r.kept) do if x.stop then x.stop() elseif x.remove then x.remove() end end
  end
  function r.hit(e, units, o) o = o or {} o.src = d.id return D.hit(e, units, o) end
  function r.blast(at, radius, units, o) o = o or {} o.src = d.id return D.blast(at, radius, units, o) end
  return r
end
-- shoot(player, id, yaw): what one pull of that trigger does. The fire hook calls it; tests may, too.
function D.shoot(p, id, yaw)
  local d = D.guns[id]
  if not (d and p and p:IsValid() and gear.host()) then return false end
  local l = p:K2_GetActorLocation()
  yaw = yaw or p:K2_GetActorRotation().Yaw
  local dir = {X = cos(rad(yaw)), Y = sin(rad(yaw))}
  local at = {X = l.X, Y = l.Y, Z = l.Z}
  local s = {player = p, def = d, yaw = yaw, dir = dir, at = at, from = {X = l.X + dir.X * 95, Y = l.Y + dir.Y * 95, Z = l.Z + 10}, floor = gear.ground(l.X, l.Y, l.Z) or l.Z - p.CapsuleComponent:GetScaledCapsuleHalfHeight()}
  local run = new_run(d)
  D.runs[#D.runs+1] = run
  bus.guard(run, "dex " .. id, d.fire, run, s)
  if run.bad or not run.tick then run.over() end
  bus.emit("dex_shot", id)
  return true, run
end
-- the hook only writes the shot down: things are made on the next frame
hooks.on("/Script/Exodus.PlayerCharacter:Multicast_FireWeapon", nil, function(self, slot, r)
  local p = self:get()
  local rec = D.live[key(p, slot:get())]
  if rec then D.queue[#D.queue+1] = {p = p, id = rec.def.id, yaw = r:get().Yaw} end
end)

function D.stop_all() for _, r in ipairs(D.runs) do r.over() end D.runs, D.queue = {}, {} end
bus.on("tick", function(dt)
  if dt <= 0 then return end
  follow()
  local q = D.queue
  if #q > 0 then
    D.queue = {}
    for _, x in ipairs(q) do if x.p:IsValid() then D.shoot(x.p, x.id, x.yaw) end end
  end
  if #D.runs > 0 then gear.crowd() end      -- where the zombies are is only as fresh as the last time somebody asked
  for i = #D.runs, 1, -1 do
    local r = D.runs[i]
    r.t = r.t + dt
    if not r.done and r.tick then bus.guard(r, "dex " .. r.id, r.tick, dt) end
    if r.done or not r.tick or (r.bad or 0) > 5 then r.over() table.remove(D.runs, i) end
  end
end)

---------------------------------------------------------------- missions
local function bat_night()
  local play = zcore.packs.loaded.play
  return play and play.api.rules.start == "bat"
end
-- equip(): the guns chosen in the shop go into their slots
function D.equip()
  local p = UEHelpers.GetPlayer()
  if not (p:IsValid() and not p.IsDead) then return end
  for slot = 1, 4 do
    local id = D.S.carry[slot]
    if id and id ~= "" and D.guns[id] and D.S.own[id] then D.give(p, slot - 1, id) end
  end
end
bus.on("mission", function() bus.after(1.5, function() if bus.in_mission and not bat_night() then D.equip() end end) end)
bus.on("mission_end", D.stop_all)
bus.on("player_died", function() bus.after(.1, D.stop_all) end)
bus.on("stop", function() D.stop_all() for k, rec in pairs(D.live) do forget(k, rec) end end)
bus.on("level", function() D.runs, D.queue, D.live = {}, {}, {} end)
