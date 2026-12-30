-- zcore.zombies: custom zombie types. They use a normal zombie's AI, hit box and money, with your looks, numbers and tricks.
--
--   zombies.define("top_hat_spider", {
--     base = "Basic",                    whose behaviour: Basic, Fast, Slow (brute), Spitter (ranged), Boomer (explodes)
--     creature = pack.art("spider"),     an original body from creaturekit, OR keep the zombie's body and use:
--     skin = pack.art("lava.png"),       a repainted texture
--     wear = {{pack.art("crown"), "Head"}},   gear made with modelkit FITTED (name without the body type: it is added)
--     scale = 1.2,
--     health = 3, damage = 1.5, speed = 1.2, money = 2,     multiples of a normal zombie at the current threat level
--     chance = 0.15,                     share of natural spawns of that base that become this type (0 = only by spawn())
--                                        when many types want the same base, all shares shrink so that 40% stay normal zombies
--     maps = {"carnevil"},               only on these maps ("old" = the game's own); leave out = everywhere
--     min_level = 3, max_level = nil,    threat level (skulls) it appears at
--     boss = true,                       counts as a boss for the game (purple aura unless aura = false)
--     on_spawn = function(rec) end, on_tick = function(rec, dt) end, on_attack = , on_bite = function(rec, damage),
--     on_hit = function(rec, damage) end, on_death = function(rec, style) end, on_gone = function(rec) end (back in the pool, dead or not)
--     hitbox = {radius, height},         for big bodies: what bullets hit (a zombie is 42 x 100, the brute 60 x 120), in units
--     lazy = true,                       read the creature's files at the first spawn (or zcore.assets.creature(path)) instead of now })
--   zombies.spawn("top_hat_spider", {X=,Y=,Z=} [, {level=, ...any field above}])  -> rec, or nil when that pool is empty
--   rec: z (the game's zombie), type, def, age (seconds), pos(), data (your own table), creature (zcore.creatures handle),
--        hp() health left (nil if it cannot be read), set_hp(n), health (what it started with)
--   Attacks of your own with warnings on the ground, thrown things, puddles: zcore.danger. Whole boss fights: zcore.bosses.
--   zombies.live: every custom zombie alive now. zombies.near(pos, radius): records and plain zombies around a point.
local M = {types = {}, live = {}, natural = true, MOST = .6}
local B, H, A, C = require("zcore.bus"), require("zcore.hooks"), require("zcore.assets"), require("zcore.creatures")
local fx = require("zcore.fx")
local UEHelpers = require("UEHelpers")
local BASE = {[0] = "Basic", "Fast", "Slow", "Boomer", "Spitter"}
local STYLE = {[0] = "normal", "burn", "explode", "axe", "freeze", "energy", "volley"}
local by_address, pending, dying = {}, nil, nil
local FLASH = FName("DamageFlash")
-- The game does not show us how much health a zombie has left, but it lies in a known place. hp_ok is checked against the
-- health every zombie should have at its spawn; if a game update moves it, everything falls back to the red flash.
local hp_ok = _G.ZCORE_HP or pcall(RegisterCustomProperty, {Name = "ZcoreHealth", Type = PropertyTypes.FloatProperty, BelongsToClass = "/Script/Exodus.ZombieCharacter", OffsetInternal = 0x6D0})
_G.ZCORE_HP = hp_ok

function M.define(name, def)
  local bases = {Basic = 1, Fast = 1, Slow = 1, Boomer = 1, Spitter = 1}
  def.base = def.base or "Basic"
  assert(bases[def.base], name .. ": base must be Basic, Fast, Slow, Boomer or Spitter")
  assert(not (def.creature and (def.skin or def.wear)), name .. ": use creature OR skin/wear, not both")
  if def.creature and not def.lazy then A.creature(def.creature) end -- report missing files now, not in the middle of a fight
  def.name = name
  M.types[name] = def
  M.news = true                                                -- its body is made ready ahead of time (see ahead)
  return def
end

---------------------------------------------------------------- numbers
-- Health, damage and speed come from curves over the threat level. A curve without points always answers its default
-- value, so each custom zombie gets its own flat curves. (MaxHealth and ScalingMaxHealth do nothing.)
local CURVE = StaticFindObject("/Script/Engine.CurveFloat")
local made = 0
local function flat(owner, v)
  made = made + 1
  local c = StaticConstructObject(CURVE, owner, FName("zcore_curve_" .. made))
  c.FloatCurve.DefaultValue = v
  return c
end
local SAVE = {"MaxHealthCurve", "BaseAttackPowerCurve", "SpeedCurve", "MoneyDropChance", "AttackRate", "AttackRange"}
local function set_numbers(rec, level, boss)
  local z, d, old = rec.z, rec.def, {}
  for _, k in ipairs(SAVE) do old[k] = z[k] end
  local m = z.MoneyRange
  old.money = {X = m.X, Y = m.Y}
  rec.old = old
  local hp = old.MaxHealthCurve:GetFloatValue(level) * (d.health or 1)
  rec.health = hp * (boss and z.BossHealthMod or 1)
  if d.health then z.MaxHealthCurve = flat(z, hp) end
  if d.damage then z.BaseAttackPowerCurve = flat(z, old.BaseAttackPowerCurve:GetFloatValue(level) * d.damage) end
  if d.speed then z.SpeedCurve = flat(z, old.SpeedCurve:GetFloatValue(level) * d.speed) end
  if d.money then                              -- on average `money` times a normal zombie of this level (tests/core/payday.lua)
    local k, chance, bonus = d.money, old.MoneyDropChance, 4.4 * level       -- the game pays (range + about 4.4 a level) * 1.2, now and then double or triple
    if k >= 4 and chance > 0 and chance < 100 then k, z.MoneyDropChance = k * chance / 100, 100 end      -- percent, the game's own: 60. The big ones never leave nothing
    z.MoneyRange = {X = k * (m.X + bonus) - bonus, Y = k * (m.Y + bonus) - bonus}
    if k <= 0 then z.MoneyRange, z.MoneyDropChance = {X = 0, Y = 0}, 0 end
  end
end
local function restore(rec)
  local z, o = rec.z, rec.old
  if not z:IsValid() then return end
  for _, k in ipairs(SAVE) do if o[k] ~= nil then z[k] = o[k] end end
  z.MoneyRange = o.money
  z.CustomTimeDilation = 1
  z:SetActorScale3D({X = 1, Y = 1, Z = 1})
  if rec.old_box then z.CapsuleComponent:SetCapsuleSize(rec.old_box[1], rec.old_box[2], true) end
  if rec.old_skin then z.myDMI:SetTextureParameterValue(FName("MainColor"), rec.old_skin) end
  for _, c in ipairs(rec.worn) do if c:IsValid() then c:K2_DestroyComponent(c) end end
  if rec.creature then C.remove(rec.creature) end
end

---------------------------------------------------------------- appearing and disappearing
local function forget(rec)
  if rec.gone then return end
  rec.gone = true
  by_address[rec.address] = nil
  for i = #M.live, 1, -1 do if M.live[i] == rec then table.remove(M.live, i) end end
  if rec.def.on_gone then B.guard(rec.h, "on_gone", rec.def.on_gone, rec) end
  B.guard(rec.h, "restore", restore, rec)
end
local function dress(rec)
  local z, d = rec.z, rec.def
  local s = d.scale or 1
  if s ~= 1 then z:SetActorScale3D({X = s, Y = s, Z = s}) end
  if d.hitbox then
    local c = z.CapsuleComponent
    local r, h = c:GetUnscaledCapsuleRadius(), c:GetUnscaledCapsuleHalfHeight()
    rec.old_box = {r, h}
    local half = math.max(d.hitbox[1], d.hitbox[2] / 2)
    c:SetCapsuleSize(d.hitbox[1], half, true)
    local q = z:K2_GetActorLocation()
    z:K2_SetActorLocation({X = q.X, Y = q.Y, Z = q.Z + (half - h) * s}, false, {}, true)
  end
  if d.creature then rec.creature = C.put(z, d.creature, {height = d.height}) end
  if d.skin then
    rec.old_skin = z.myDMI:K2_GetTextureParameterValue(FName("MainColor"))
    rec.skin = A.texture(d.skin) or error("cannot read skin " .. d.skin)
    z.myDMI:SetTextureParameterValue(FName("MainColor"), rec.skin)
  end
  for _, w in ipairs(d.wear or {}) do
    local path = w[1] .. "_" .. d.base
    local f = io.open(path .. ".lua", "r")
    if f then f:close() else path = w[1] end
    rec.worn[#rec.worn+1] = A.attach(z, w[2] or "Head", A.model(path), w[3])
    rec.gear = rec.gear or {} rec.gear[#rec.gear+1] = path
  end
  if rec.boss and d.aura == false then pcall(function() z.NS_BossAura:SetVisibility(false, true) z.BossOutline:SetVisibility(false, true) end) end
end
local function call(rec, name, ...)
  if rec.def[name] then B.guard(rec.h, name, rec.def[name], rec, ...) end
end

function M.choose(base, level)
  if not M.natural then return nil end
  local where, fit, sum = require("zcore.maps").here(), {}, 0
  for _, d in pairs(M.types) do
    if d.base == base and (d.chance or 0) > 0 and level >= (d.min_level or 0) and level <= (d.max_level or math.huge) then
      local ok = not d.maps
      for _, m in ipairs(d.maps or {}) do ok = ok or m == where end
      if ok then fit[#fit+1] = d sum = sum + d.chance end
    end
  end
  local roll = math.random() * math.max(1, sum / M.MOST)
  for _, d in ipairs(fit) do
    roll = roll - d.chance
    if roll < 0 then return d end
  end
end

-- spawn(name, where, options): options may override any field of the type for this one zombie.
-- It walks as fast as one that the game brings by itself (the game hands .09 to .26 to its own zombies; 1 = flat out). options.hurry = 1: a sprinter.
function M.spawn(name, where, o)
  local d = M.types[name] or error("no zombie type called " .. tostring(name))
  if o then d = setmetatable({}, {__index = d}) for k, v in pairs(o) do d[k] = v end end
  local g, p = UEHelpers.GetGameModeBase(), UEHelpers.GetPlayer()
  local free
  g[d.base .. "Zombies"].PoolArray:ForEach(function(_, e) local z = e:get() if z:IsValid() and z.ZombieState == 0 then free = z return true end end)
  if not free then return nil end
  pending = {def = d}
  free:Spawn({X = where.X, Y = where.Y, Z = where.Z}, p, (o and o.hurry) or .09 + math.random() * .17, (o and o.level) or g.DifficultyLevel, d.boss or false)
  local rec = pending and pending.rec
  pending = nil
  return rec
end

-- near(pos, radius): {rec=, z=, dist=} for everything alive around a point (rec is nil for the game's own zombies).
function M.near(pos, radius)
  local out = {}
  for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do
    if z.ZombieState == 2 then
      local q = z:K2_GetActorLocation()
      local d = math.sqrt((q.X - pos.X) ^ 2 + (q.Y - pos.Y) ^ 2)
      if d <= radius then out[#out+1] = {z = z, rec = by_address[z:GetAddress()], dist = d} end
    end
  end
  table.sort(out, function(a, b) return a.dist < b.dist end)
  return out
end
-- kill(rec_or_zombie [, style, push]): style: normal burn explode axe freeze energy volley
-- A boss of zcore.bosses does not die from this, it only takes a good knock (rec.def.on_kill decides).
function M.kill(r, style, push)
  local z = type(r) == "table" and r.z or r -- a bare zombie answers .z with an empty object, not with nil
  local own = z:IsValid() and by_address[z:GetAddress()]
  if own and own.def.on_kill and own.def.on_kill(own, style) == false then return end
  local n = 0
  for k, v in pairs(STYLE) do if v == style then n = k end end
  if z:IsValid() and z.ZombieState == 2 then UEHelpers.GetPlayer():SR_KillZombie(z, n, push or {X = 0, Y = 0, Z = 200}) end
end
function M.record(z) return by_address[z:GetAddress()] end

---------------------------------------------------------------- listening to the game
local function on_spawn_before(self, _, _, _, level, boss)
  local z = self:get()
  local a = z:GetAddress()
  if by_address[a] then forget(by_address[a]) end
  local def = pending and pending.def or (not pending and M.choose(BASE[z.ZombieType], level:get()))
  if not def then return end
  local is_boss = boss:get()
  if is_boss and not (pending or def.boss) then return end -- leave the game's own bosses alone
  local rec = {z = z, address = a, type = def.name, def = def, age = 0, data = {}, worn = {}, boss = is_boss, level = level:get(), h = {owner = def.name}}
  local px, py, pz, when                                       -- asked by many parts in one frame, but the engine only once
  function rec.pos(fresh)
    if when ~= B.frame or fresh then local q = z:K2_GetActorLocation() px, py, pz, when = q.X, q.Y, q.Z, B.frame end
    return {X = px, Y = py, Z = pz}
  end
  function rec.hp() return rec.hp_ok and z.ZcoreHealth or nil end
  function rec.set_hp(n) if rec.hp_ok then z.ZcoreHealth = n rec.last_hp = n end end
  by_address[a] = rec
  set_numbers(rec, rec.level, is_boss)
  if pending then pending.rec = rec end
end
local function on_spawn_after(self)
  local rec = by_address[self:get():GetAddress()]
  if not rec or rec.dressed then return end
  rec.dressed = true
  if hp_ok then local v = rec.z.ZcoreHealth rec.hp_ok = type(v) == "number" and math.abs(v - rec.health) < rec.health * .02 + 1 rec.last_hp = v end
  B.guard(rec.h, "dress", dress, rec)
  M.live[#M.live+1] = rec
  call(rec, "on_spawn")
  B.emit("spawn", rec)
end

-- Corpses are separate actors the game shows for a few seconds and then reuses, so each use sets everything it needs.
local touched = {}
local function on_corpse(self)
  if not dying then return end
  local c, rec = self:get(), dying.look
  local a = c:GetAddress()
  local t = touched[a]
  if not rec and not t then return end
  if t then -- put back what an earlier custom zombie changed
    c:SetActorHiddenInGame(false) c:SetActorScale3D({X = 1, Y = 1, Z = 1})
    for _, e in ipairs(t) do
      if e.part then if e.part:IsValid() and e.old:IsValid() then e.part:SetMaterial(e.slot, e.old) end
      elseif e.m:IsValid() then e.m:SetTextureParameterValue(FName("MainColor"), e.tex) end
    end
    touched[a] = nil
  end
  if not rec then return end
  t = {}
  touched[a] = t
  if rec.creature then c:SetActorHiddenInGame(true) return end
  local s = rec.def.scale or 1
  if s ~= 1 then c:SetActorScale3D({X = s, Y = s, Z = s}) end
  if rec.skin then
    for _, k in ipairs({"DMI1", "DMI2", "DMI3", "myDMI"}) do pcall(function()
      local m = c[k]
      if m and m:IsValid() then
        local old = m:K2_GetTextureParameterValue(FName("MainColor"))
        if old and old:IsValid() then t[#t+1] = {m = m, tex = old} m:SetTextureParameterValue(FName("MainColor"), rec.skin) end
      end end) end
    -- the loose hand of an exploding zombie is the one piece that wears the game's plain material: give it a copy with our skin
    local parts = c:K2_GetComponentsByClass(StaticFindObject("/Script/Engine.SkeletalMeshComponent"))
    local copy = StaticFindObject("/Script/Engine.MaterialInstanceDynamic")
    for i = 1, #parts do
      local part = parts[i]:get()
      for slot = 0, part:IsValid() and part:GetNumMaterials() - 1 or -1 do
        local old = part:GetMaterial(slot)
        if old:IsValid() and not old:IsA(copy) and not old:GetFullName():find("Stump") then
          local m = part:CreateDynamicMaterialInstance(slot, old, FName("None"))
          if m:IsValid() then m:SetTextureParameterValue(FName("MainColor"), rec.skin) t[#t+1] = {part = part, slot = slot, old = old} end
        end
      end
    end
  end
end
local function on_kill_before(_, z, style)
  local rec = by_address[z:get():GetAddress()]
  if rec and rec.dead then rec = nil end
  local look = rec
  if not rec and M.look_of then                           -- M.look_of(z) -> {skin = texture, def = {scale = 1}}: what the corpse of one of the game's own zombies wears (pack people)
    local ok, r = pcall(M.look_of, z:get())
    if ok then look = r end
  end
  dying = {rec = rec, look = look, style = STYLE[style:get()] or "normal"}
end
local function on_kill_after(_, z)
  local d = dying
  dying = nil
  if not d then return end
  local rec = d.rec
  if rec then
    rec.dead = true
    if rec.creature then C.die(rec.creature, d.style) end
    local p = rec.pos()
    for _, c in ipairs(rec.worn) do if c:IsValid() then c:K2_DestroyComponent(c) end end
    rec.worn = {}                                             -- once only: by the time the body goes back to the pool these may be anything
    for _, g in ipairs(rec.gear or {}) do fx.burst({X = p.X, Y = p.Y, Z = p.Z + 60}, {solid = g, count = 1, size = 1, speed = {250, 420}, up = 2, gravity = 1000, life = 1.6, floor = p.Z - 80, bounce = .4}) end
    call(rec, "on_death", d.style)
    B.emit("kill", rec, d.style)
  else B.emit("kill", {z = z:get(), type = BASE[z:get().ZombieType], vanilla = true}, d.style) end
end

-- clear(): turn every custom zombie back into a normal one
function M.clear() for i = #M.live, 1, -1 do forget(M.live[i]) end end

function M.install()
  if M.installed then return end
  M.installed = true
  local Z, P = "/Script/Exodus.ZombieCharacter:", "/Script/Exodus.PlayerCharacter:"
  H.on(Z .. "Spawn", on_spawn_before, on_spawn_after)
  H.on(P .. "Multicast_KillZombie", on_kill_before, on_kill_after)
  H.on(Z .. "Multicast_Lunge", nil, function(self, on)
    local rec = by_address[self:get():GetAddress()]
    if rec and on:get() then if rec.creature then C.play(rec.creature, "attack") end call(rec, "on_attack") B.emit("attack", rec) end
  end)
  H.on(Z .. "Multicast_DamageMyTarget", nil, function(self, dmg)
    local rec = by_address[self:get():GetAddress()]
    if rec then call(rec, "on_bite", dmg:get()) B.emit("bite", rec, dmg:get()) end
  end)
  -- Blueprint events, per class; found once the level has them
  local done = {}
  B.on("ready", function()
    for _, c in ipairs(FindAllOf("SkelMeshEffect") or {}) do
      local n = c:GetClass():GetFullName():match("%S+$")
      if not done[n] then done[n] = true if not n:find("Erupt") then H.on(n .. ":BlueprintSequence", on_corpse) end end
    end
  end, "zombies")
  -- Creatures are read ahead of time: all of them in town, those of a new map when it is built, and a few bodies of each kind that lives here.
  local function ahead(stock)
    local where = require("zcore.maps").here()
    local seen = {}
    for _, d in pairs(M.types) do if d.creature and not seen[d.creature] then
      local here = not d.maps
      for _, m in ipairs(d.maps or {}) do here = here or m == where end
      if stock then if here and (d.chance or 0) > 0 then seen[d.creature] = true C.stock(d.creature, 2) end
      elseif not d.maps or here then seen[d.creature] = true C.stock(d.creature) end
    end end
  end
  B.on("ready", function() M.news = true end, "zombies")
  B.on("map_built", function(map)
    for _, d in pairs(M.types) do if d.creature then for _, m in ipairs(d.maps or {}) do if m == map.def.id then C.stock(d.creature, 2) end end end end
  end, "zombies")
  B.on("level", function() by_address, M.live, touched, pending, dying = {}, {}, {}, nil, nil end, "zombies")
  B.on("tick", function(dt)
    if M.news and B.ready then M.news = false ahead(not B.in_town) end
    for i = #M.live, 1, -1 do
      local rec = M.live[i]
      if rec then
        local z = rec.z
        local state = z:IsValid() and z.ZombieState or 0
        if state == 0 then forget(rec)
        else
          rec.age = rec.age + dt
          -- Bullets call no event we can hook, but the game flashes the zombie red on every hit.
          -- So we watch its health, or that flash where the health cannot be read.
          local lost
          if rec.hp_ok then
            local v = rec.dead and rec.last_hp or z.ZcoreHealth
            if v < rec.last_hp - .01 then lost = rec.last_hp - v end
            rec.last_hp = v
          else
            local flash = rec.dead and 0 or rec.z.myDMI:K2_GetScalarParameterValue(FLASH)
            if flash > (rec.flash or 0) + .02 then lost = 0 end
            rec.flash = flash
          end
          if lost then rec.lost = (rec.lost or 0) + lost end
          if rec.lost and rec.age - (rec.hit_at or -1) > .07 then -- fire hurts every frame: put that together
            lost, rec.lost, rec.hit_at = rec.lost, nil, rec.age
            if rec.creature then C.hurt(rec.creature) end
            call(rec, "on_hit", lost) B.emit("hit", rec, lost)
          end
          if not rec.dead and state == 2 then call(rec, "on_tick", dt) end
        end
      end
    end
  end, "zombies")
end
return M
