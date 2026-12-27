-- Challenges: switch them on at the board, the next flights are harder and pay more. Each one puts everything back when the mission is over.
local zcore, pack = ...
local M, bus, fx, ui = zcore.missions, zcore.bus, zcore.fx, zcore.ui
local UEHelpers = require("UEHelpers")
local GS = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local rnd, max, min, floor = math.random, math.max, math.min, math.floor
local me, mode = function() return UEHelpers.GetPlayer() end, function() return UEHelpers.GetGameModeBase() end
local function add(id, d) d.icon = pack.art("icons/" .. id .. ".png") return M.modifier(id, d) end
-- keep(m, object, field, new): change a number of the game and remember the old one; back(m) restores them all
local function keep(m, o, field, new)
  m.data.old = m.data.old or {}
  local v = o[field]
  if type(v) == "userdata" then v = {X = v.X, Y = v.Y} end
  table.insert(m.data.old, {o = o, f = field, v = v})
  o[field] = new
end
local function back(m) for i = #(m.data.old or {}), 1, -1 do local e = m.data.old[i] if e.o:IsValid() then e.o[e.f] = e.v end end m.data.old = {} end
-- every zombie that gets up while the challenge runs, and undo() for each when it lies down again
local function each(m, fit, undo)
  m.data.all = m.data.all or {}
  local seen = {}
  for _, z in ipairs(M.living()) do
    local a = z:GetAddress()
    seen[a] = true
    if not m.data.all[a] then m.data.all[a] = fit(z, a) or {} m.data.all[a].z = z end
  end
  for a, e in pairs(m.data.all) do if not seen[a] or not e.z:IsValid() then m.data.all[a] = nil if e.z:IsValid() then undo(e) end end end
end
local function undo_all(m, undo) for _, e in pairs(m.data.all or {}) do if e.z:IsValid() then undo(e) end end m.data.all = {} end

add("glass_jaw", {name = "Glass Jaw", bonus = .6, text = "You only get a quarter of your health. Please do not get hit. Or sneezed on.",
  tick = function(m) local p = me() local cap = p.MaxHealth * .25 if p.CurrentHealth > cap then p.CurrentHealth = cap M.saw_health(cap) if not m.data.shown then m.data.shown = true pcall(function() p:UpdateHealthBar(false) end) end end end})

-- a second, posable copy of the body with a bigger head bone; the real one is hidden underneath and keeps working
local PMC = StaticFindObject("/Script/Engine.PoseableMeshComponent")
local IDENT = {Rotation = {X=0,Y=0,Z=0,W=1}, Translation = {X=0,Y=0,Z=0}, Scale3D = {X=1,Y=1,Z=1}}
local HEAD, BIG = FName("Head"), {X = 2, Y = 2, Z = 2}
local function small_head(e)
  if e.c and e.c:IsValid() then e.c:K2_DestroyComponent(e.c) end
  if e.c and not zcore.zombies.record(e.z) then e.z.Mesh:SetHiddenInGame(false, false) end
  if e.tick then e.z.Mesh.VisibilityBasedAnimTickOption = e.tick end
  e.c = nil
end
add("big_head", {name = "Big Head Mode", bonus = .1, text = "The zombies got smarter. Not better, just bigger heads. Easier to hit, harder to look at.",
  tick = function(m)
    each(m, function(z)
      local rec = zcore.zombies.record(z)
      if rec and rec.creature then return end                       -- our own creatures have other heads
      if z.Mesh.bHiddenInGame then return end
      local c = z:AddComponentByClass(PMC, true, IDENT, false)
      c:K2_AttachToComponent(z.Mesh, FName("None"), 2, 2, 2, false)
      c:SetSkinnedAssetAndUpdate(z.Mesh:GetSkeletalMeshAsset(), true)
      if z.myDMI:IsValid() then c:SetMaterial(0, z.myDMI) end
      c:SetCollisionEnabled(0)
      local e = {c = c, tick = z.Mesh.VisibilityBasedAnimTickOption}
      z.Mesh.VisibilityBasedAnimTickOption = 0
      z.Mesh:SetHiddenInGame(true, false)
      return e
    end, small_head)
    for _, e in pairs(m.data.all) do if e.c and e.c:IsValid() then e.c:CopyPoseFromSkeletalComponent(e.z.Mesh) e.c:SetBoneScaleByName(HEAD, BIG, 0) end end
  end,
  off = function(m) undo_all(m, small_head) end})

local CURVE, made = StaticFindObject("/Script/Engine.CurveFloat"), 0
add("fast_food", {name = "Fast Food", bonus = .6, text = "Only the fast ones come. Everybody is in a hurry and you are the drive-through.",
  on = function(m)
    local g, old = mode(), {}
    g.SpawningTable:ForEach(function(k, v)
      made = made + 1
      old[k:get()] = v:get()
      local c = StaticConstructObject(CURVE, g, FName("jobs_curve_" .. made))
      c.FloatCurve.DefaultValue = k:get() == 1 and 1 or 0
      v:set(c)
    end)
    m.data.g, m.data.table = g, old
  end,
  off = function(m)
    if m.data.g and m.data.g:IsValid() then m.data.g.SpawningTable:ForEach(function(k, v) local c = m.data.table[k:get()] if c then v:set(c) end end) end
  end})

add("low_gravity", {name = "Low Gravity", bonus = .2, text = "Somebody turned the planet down. Everything that dies goes to space for a bit.",
  on = function(m) local w = FindFirstOf("WorldSettings") m.data.w, m.data.z, m.data.set = w, w.WorldGravityZ, w.bWorldGravitySet
    w.WorldGravityZ = -180 w.bWorldGravitySet = true end,
  off = function(m) local w = m.data.w if w and w:IsValid() then w.WorldGravityZ, w.bWorldGravitySet = m.data.z, m.data.set end end})

local function look() local maps = zcore.maps return maps.on_map and maps.live and maps.live.def.look or nil end
local function mixed(over) local l = {} for k, v in pairs(look() or {}) do l[k] = v end for k, v in pairs(over) do l[k] = v end return l end
local DARK = {sun = {strength = 0}, sky = {strength = .22}, fog = {density = .012}}
add("lights_out", {name = "Lights Out", bonus = .4, text = "Nobody paid the electric bill. Bring your flashlight and your best scream.",
  on = function(m) zcore.maps.light(look()) zcore.maps.light(mixed(DARK)) m.data.on = true end,
  tick = function(m, dt) m.data.t = (m.data.t or 0) + dt if m.data.t > 2 then m.data.t = 0 if zcore.maps.here() ~= m.data.map then m.data.map = zcore.maps.here() zcore.maps.light(mixed(DARK)) end end end,
  off = function() zcore.maps.light(look()) end})

local copying = false
add("double_trouble", {name = "Double Trouble", bonus = .7, text = "Every zombie brings a friend. They share everything, starting with you.",
  spawn = function(m, z)
    if copying or not z:IsValid() then return end
    local kind = ({[0] = "Basic", "Fast", "Slow", "Boomer", "Spitter"})[z.ZombieType]
    local q = z:K2_GetActorLocation()
    local at = {X = q.X, Y = q.Y, Z = q.Z}
    bus.after(.5, function()
      if not M.is_running("double_trouble") or not kind then return end
      local a = rnd() * 6.28
      local x, y = at.X + math.cos(a) * 130, at.Y + math.sin(a) * 130
      if not M.ground(x, y, 30) then x, y = at.X + 20, at.Y end
      copying = true
      local ok, e = pcall(function() M.horde(1, {at = {X = x, Y = y}, min = 0, max = 60, type = kind}) end)
      copying = false
      if not ok then error(e) end
    end, "jobs")
  end})

add("floor_lava", {name = "The Floor Is Lava", bonus = .5, text = "Stand still and the street melts under your shoes. Works on zombies too, they never look down.",
  on = function(m) m.data.pools, m.data.next = {}, 5 end,
  tick = function(m, dt)
    local d, p = m.data, me()
    d.next = d.next - dt
    if d.next <= 0 and not p.IsDead then
      d.next = 1.5
      local q = M.my_pos()
      local z = M.ground(q.X, q.Y)
      if z and #d.pools < 9 then
        local t = M.thing{model = pack.art("map/jobs_lava"), at = {X = q.X, Y = q.Y, Z = z + 1}, yaw = rnd() * 360, scale = .05, no_shadow = true}
        t.age, t.R = 0, 95 + rnd() * 45
        d.pools[#d.pools+1] = t
      end
    end
    d.check = (d.check or 0) + dt
    local look_now = d.check > .25
    if look_now then d.check = 0 end
    for i = #d.pools, 1, -1 do
      local t = d.pools[i]
      t.age = t.age + dt
      local k = min(1, t.age / 1.1) * min(1, max(0, (7.5 - t.age) / .8))
      if t.age > 7.5 or not t.ok() then t.remove() table.remove(d.pools, i)
      else
        t.scale = max(.05, k * k * (3 - 2 * k)) * t.R / 100
        t.draw(0, math.sin(t.age * 1.3) * 5)
        if look_now and t.age > .9 and k > .9 then
          if rnd() < .3 then fx.burst(t.pos, {preset = "sparks", count = 3, speed = {80, 200}, up = 3, lift = 8, radius = t.R * .6}) end
          if M.dist(t.pos, M.my_pos()) < t.R * .92 and not p.IsDead then zcore.danger.hurt(p, 9) fx.burst(M.my_pos(), {preset = "sparks", count = 6}) end
          for _, z in ipairs(M.living()) do
            local q = z:K2_GetActorLocation()
            if M.dist(t.pos, q) < t.R * .7 and rnd() < .25 then zcore.zombies.kill({z = z}, "burn") end
          end
        end
      end
    end
  end,
  off = function(m) for _, t in ipairs(m.data.pools or {}) do t.remove() end m.data.pools = {} end})

local LUCKY = {"Pistol", "Uzi", "Shotgun", "BaseballBat", "Katana", "DualUzi", "Deagle", "SilencedPistol", "SawedOff", "AutoShotgun", "Sledgehammer", "FireAxe", "AssaultRifle", "Minigun", "SniperRifle", "Revolver", "RPG",
  "GrenadeLauncher", "Cryogun", "Flamethrower", "Chainsaw", "FireKnife", "Railgun", "EnergyRifle", "EnergyPistol", "ArcRifle", "TwinPistols", "VolleyGun", "Crossbow", "IceSword"}
local AMMO = {RPG = 6, GrenadeLauncher = 10, Railgun = 12, SniperRifle = 16, Minigun = 250, Flamethrower = 160, Uzi = 160, DualUzi = 220, AssaultRifle = 150, Cryogun = 120, EnergyRifle = 120, ArcRifle = 120, Chainsaw = 200}
add("roulette", {name = "Weapon Roulette", bonus = .4, text = "Every 20 seconds one of your guns turns into another one. Could be a minigun. Could be a bat.",
  on = function(m) m.data.t = 12 end,
  tick = function(m, dt)
    m.data.t = m.data.t - dt
    if m.data.t > 0 or me().IsDead then return end
    m.data.t = 20
    local p, slots = me(), {}
    for i = 0, 3 do
      local w = p.EquippedWeapons[i + 1]
      if w and w:IsValid() then
        local support = false
        for k = 1, #w.WeaponTags do support = support or w.WeaponTags[k] == 10 end
        if not support then slots[#slots+1] = i end
      end
    end
    if #slots == 0 then return end
    local name = LUCKY[rnd(#LUCKY)]
    m.data.slot, m.data.name = slots[rnd(#slots)], name
    local n = AMMO[name] or 60
    p:SR_SpawnWeaponBP(M.WEAPON[name], m.data.slot, rnd(0, 3), n, n, 0)
    local l = M.my_pos()
    ui.pop({X = l.X, Y = l.Y, Z = l.Z + 60}, name:gsub("(%l)(%u)", "%1 %2") .. "!", {color = ui.GOLD})
    fx.burst({X = l.X, Y = l.Y, Z = l.Z + 20}, {preset = "stars", count = 8}) M.sound("Shotgun/ShotgunReadyMeta")
  end})

add("slippery", {name = "Slippery When Wet", bonus = .3, text = "The rain froze. Your shoes have opinions about where you are going.",
  on = function(m) local c = me().CharacterMovement keep(m, c, "GroundFriction", .5) keep(m, c, "BrakingDecelerationWalking", 60) keep(m, c, "MaxAcceleration", 1500) end, off = back})

local function dilation() return GS:GetGlobalTimeDilation(me()) end
add("speed_freak", {name = "Speed Freak", bonus = .4, text = "Everything runs 30 percent faster. You too. Coffee is a weapon.",
  tick = function(m) if math.abs(dilation() - 1) < .001 then GS:SetGlobalTimeDilation(me(), 1.3) end end,
  off = function() if math.abs(dilation() - 1.3) < .001 then GS:SetGlobalTimeDilation(me(), 1) end end})

add("boom_town", {name = "Boom Town", bonus = .4, text = "Zombies are full of gas now. When one dies, count to one and be somewhere else.",
  kill = function(m, k)
    local d = m.data
    d.left = d.left or 0
    if k.style == "explode" and not k.own and rnd() < .4 or (d.busy or 0) >= 4 then return end    -- chains, but not for ever
    d.busy = (d.busy or 0) + 1
    local at = {X = k.pos.X, Y = k.pos.Y, Z = (M.ground(k.pos.X, k.pos.Y) or k.pos.Z - 55)}
    zcore.danger.warn({at = at, radius = 170}, .85, {damage = 22, push = 500, owner = "jobs_boom", done = function()
      d.busy = d.busy - 1
      if not M.is_running("boom_town") then return end
      fx.play("NS_Explosion", {X = at.X, Y = at.Y, Z = at.Z + 40}, {scale = .8}) M.sound("RocketLauncher/RPG_Explosion_Meta", at)
      for _, z in ipairs(M.living()) do if M.dist(z:K2_GetActorLocation(), at) < 210 then zcore.zombies.kill({z = z}, "explode") end end
    end})
  end,
  off = function() zcore.danger.clear("jobs_boom") end})

local function regrow(e) if e.s and e.z:IsValid() then e.z:SetActorScale3D(e.s) end end
add("tiny", {name = "Tiny Terrors", bonus = .2, text = "The zombies shrank in the wash. Cute! Also very hard to hit.",
  tick = function(m)
    each(m, function(z)
      local rec = zcore.zombies.record(z)
      if rec and (rec.boss or rec.job) or z.IsMiniBoss then return end
      local s, q = z:GetActorScale3D(), z:K2_GetActorLocation()
      z:SetActorScale3D({X = s.X * .58, Y = s.Y * .58, Z = s.Z * .58})
      z:K2_SetActorLocation({X = q.X, Y = q.Y, Z = q.Z - 18}, false, {}, true)
      return {s = {X = s.X, Y = s.Y, Z = s.Z}}
    end, regrow)
  end,
  off = function(m) undo_all(m, regrow) end})

add("no_crates", {name = "Out of Stock", bonus = .2, text = "No weapon crates at all. The shelves are empty and the manager is a zombie.",
  on = function(m)
    local g = mode()
    keep(m, g, "CrateSpawningEnabled", false) keep(m, g, "CrateSpawnMax", 0)
    for i = 1, #g.CrateArray do local c = g.CrateArray[i] if c:IsValid() and not c.bHidden then c:Multicast_DespawnCrate() end end
  end, off = back})

add("extra_spicy", {name = "Extra Spicy", bonus = .6, text = "The threat starts 3 skulls higher and climbs faster. You asked for the hot sauce.",
  on = function(m) local g = mode() keep(m, g, "TimeBetweenDifficultyIncreases", g.TimeBetweenDifficultyIncreases * .6) g.DifficultyLevel = g.DifficultyLevel + 3 pcall(function() g.GameState.DifficultySync = g.DifficultyLevel end) end, off = back})

add("boss_rush", {name = "Boss Rush", bonus = .8, text = "Big ones first, big ones second, and for dessert: a big one.",
  on = function(m)
    local g = mode()
    keep(m, g, "BossRequirementRange", {X = 9, Y = 14}) keep(m, g, "BossMinDifficulty", 0)
    m.data.every = zcore.bosses.every
    zcore.bosses.every = {90, 130}
    if zcore.bosses.next_at then zcore.bosses.next_at = min(zcore.bosses.next_at, bus.now + 45) end
  end,
  off = function(m) back(m) if m.data.every then zcore.bosses.every = m.data.every end end})

add("vampire", {name = "Vampire Diet", bonus = .5, text = "You get hungry all the time. Every kill is a snack. Nobody ever got fat on this diet.",
  tick = function(m, dt)
    local p = me()
    if p.IsDead then return end
    m.data.rest = (m.data.rest or 6) - dt
    if m.data.rest > 0 then return end
    p.CurrentHealth = max(12, p.CurrentHealth - p.MaxHealth * .011 * dt)
    M.saw_health(p.CurrentHealth)
    m.data.t = (m.data.t or 0) + dt
    if m.data.t > .5 then m.data.t = 0 pcall(function() p:UpdateHealthBar(false) end) end
  end,
  kill = function(m, k)
    local p = me()
    if p.IsDead then return end
    p.CurrentHealth = min(p.MaxHealth, p.CurrentHealth + p.MaxHealth * .035)
    M.saw_health(p.CurrentHealth)
    fx.burst(M.my_pos(), {preset = "hearts", count = 2, lift = 40})
  end})

local COLORS = {{R = 1, G = .12, B = .5, A = 1}, {R = .15, G = .55, B = 1, A = 1}, {R = .3, G = 1, B = .25, A = 1}, {R = 1, G = .6, B = .1, A = 1}}
add("disco", {name = "Disco Fever", bonus = .1, text = "Saturday night, forever. The dead still cannot dance, but look at those lights.",
  on = function(m)
    zcore.maps.light(look()) zcore.maps.light(mixed{sun = {strength = 0}, sky = {strength = .5}})
    m.data.lamps, m.data.t = {}, 0
    for i = 1, 4 do
      local a = UEHelpers.GetWorld():SpawnActor(StaticFindObject("/Script/Engine.PointLight"), M.my_pos(), {Pitch = 0, Yaw = 0, Roll = 0})
      local c = a.PointLightComponent
      c:SetMobility(2) c:SetIntensity(26000) c:SetAttenuationRadius(700) c:SetLightColor(COLORS[i], true) c:SetCastShadows(false)
      m.data.lamps[i] = a
    end
  end,
  tick = function(m, dt)
    m.data.t = m.data.t + dt
    local l, beat = M.my_pos(), floor(m.data.t * 2)
    for i, a in ipairs(m.data.lamps) do if a:IsValid() then
      local w = m.data.t * (i % 2 == 0 and .9 or -.7) + i * 1.571
      local r = 330 + 120 * math.sin(m.data.t * 1.7 + i)
      a:K2_SetActorLocation({X = l.X + math.cos(w) * r, Y = l.Y + math.sin(w) * r, Z = l.Z + 150}, false, {}, true)
      if beat ~= m.data.beat then a.PointLightComponent:SetLightColor(COLORS[(i + beat) % 4 + 1], true) end
    end end
    m.data.beat = beat
  end,
  kill = function(m, k) fx.burst(k.pos, {shape = "confetti", colors = {{1, .2, .5}, {.2, .6, 1}, {.4, 1, .3}, {1, .7, .1}}, glow = 1.5, count = 14, clump = 4, up = 2, speed = {200, 420}, size = {20, 34}}) end,
  off = function(m) for _, a in ipairs(m.data.lamps or {}) do if a:IsValid() then a:K2_DestroyActor() end end zcore.maps.light(look()) end})
