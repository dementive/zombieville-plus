-- Twelve small things to carry in a pocket, two at a time. Every one of them has a catch.
-- mods = what is multiplied while it is worn: speed health hurt (damage you take) stamina rest (stamina coming back) cash power (gadgets) cool (their wait)
local zcore, pack, M = ...
local gear, bus, fx, ui, money, danger, hooks = zcore.gear, zcore.bus, zcore.fx, zcore.ui, zcore.money, zcore.danger, zcore.hooks
local UEHelpers = require("UEHelpers")
local min, max, floor, rnd = math.min, math.max, math.floor, math.random
local S = M.S
function M.trinket(id, d) d.id, d.icon = id, "t_" .. id M.trinkets[id] = d M.charms[#M.charms+1] = id return d end
function M.worn(id) return S.worn1 == id or S.worn2 == id end

M.trinket("shoes", {name = "Clown Shoes", price = 15000, good = "20% faster", bad = "Bites hurt 25% more", mods = {speed = 1.20, hurt = 1.25},
  joke = "Size 19. They squeak when you run. They squeak when you hide."})
M.trinket("pig", {name = "Piggy Bank With a Hole", price = 18000, good = "35% more cash", bad = "Every bite costs you money", mods = {cash = 1.35},
  joke = "It is fine. The hole is on the inside."})
M.trinket("heart", {name = "Deep Fried Heart", price = 20000, good = "40% more health", bad = "10% slower", mods = {health = 1.40, speed = .90},
  joke = "On a stick, so you can share it. Nobody wants to share it."})
M.trinket("cactus", {name = "Cactus Underpants", price = 22000, good = "Whoever bites you regrets it", bad = "Stamina comes back 40% slower", mods = {rest = .60},
  joke = "Worn once. By the cactus."})
M.trinket("sock", {name = "Sock of Doom", price = 24000, good = "Zombies close to you slow down by 35%", bad = "30% less stamina (you hold your breath)", mods = {stamina = .70},
  joke = "Its other half was declared a crime scene."})
M.trinket("bell", {name = "Dinner Bell", price = 25000, good = "60% more cash", bad = "More guests. Every few seconds. Forever.", mods = {cash = 1.60},
  joke = "Ding ding. You are the special."})
M.trinket("rabbit", {name = "Wrong End of the Rabbit", price = 28000, good = "One bite in five misses you", bad = "20% less cash", mods = {cash = .80},
  joke = "The lucky foot was sold out."})
M.trinket("watch", {name = "Overclocked Watch", price = 30000, good = "Gadgets are ready 30% sooner", bad = "Gadgets hit 20% softer", mods = {cool = .70, power = .80},
  joke = "It is always 5 o'clock. Sometimes twice a minute."})
M.trinket("teeth", {name = "Vampire Dentures", price = 35000, good = "Every kill heals you a little", bad = "25% less health", mods = {health = .75},
  joke = "Previous owner: Count somebody."})
M.trinket("cannon", {name = "Glass Cannonball", price = 40000, good = "Gadgets hit 60% harder", bad = "Bites hurt 40% more", mods = {power = 1.60, hurt = 1.40},
  joke = "Looks great. Do not sneeze."})
M.trinket("voodoo", {name = "Voodoo Voter", price = 45000, good = "One kill in six takes a neighbor along", bad = "Each time, it pokes you too", mods = {},
  joke = "It has a tiny you in its pocket."})
M.trinket("nugget", {name = "Phoenix Nugget", price = 60000, good = "Die once per mission for free", bad = "15% less health, gadgets 20% slower", mods = {health = .85, cool = 1.20},
  joke = "Extra crispy. Rises again around 2 a.m."})

---------------------------------------------------------------- wearing them
-- wear(id, slot): slot 1 or 2; "" takes it off
function M.wear(id, slot)
  local other = slot == 1 and "worn2" or "worn1"
  if id ~= "" and S[other] == id then S[other] = S["worn" .. slot] end          -- it swaps places
  S["worn" .. slot] = id
  zcore.save.soon()
  M.dress()
end
function M.dress()                                         -- puts the numbers of what is worn into M.mods
  for _, id in ipairs(M.charms) do M.mods["t_" .. id] = M.worn(id) and M.trinkets[id].mods or nil end
end
M.dress()

---------------------------------------------------------------- numbers of the player
-- The game (perks, sprinting, other packs) may write these numbers too. So we remember what we wrote: anything else is a new normal value.
local mine = {}
local function scale(o, key, k, who)
  local v, m = o[key], mine[who]
  if not m or math.abs(v - m.wrote) > .01 then m = {base = v} mine[who] = m end
  local want = m.base * k
  if math.abs(want - v) > .01 then o[key] = want end
  m.wrote = want
  return m.base
end
local function unscale(o, key, who) local m = mine[who] if m and math.abs(o[key] - m.wrote) <= .01 then o[key] = m.base end mine[who] = nil end
local function me() local p = UEHelpers.GetPlayer() return p:IsValid() and p:GetClass():GetFName():ToString() == "BP_PlayerCharacter_C" and p or nil end
local on = false
local function put_on()
  local p = me()
  if not p then return end
  on = true
  local k = M.factor("health")
  if k ~= 1 then
    local full = p.CurrentHealth >= p.MaxHealth - 1
    scale(p, "MaxHealth", k, "health")
    p.CurrentHealth = full and p.MaxHealth or min(p.CurrentHealth, p.MaxHealth)
    p:UpdateHealthBar(false)
  end
  if M.factor("stamina") ~= 1 then scale(p, "MaxStamina", M.factor("stamina"), "stamina") p.CurrentStamina = min(p.CurrentStamina, p.MaxStamina) end
  if M.factor("rest") ~= 1 then scale(p, "staminaRegen", M.factor("rest"), "rest") end
end
local function take_off()
  local p = me()
  on = false
  if p then
    if mine.health then unscale(p, "MaxHealth", "health") p.CurrentHealth = min(p.CurrentHealth, p.MaxHealth) end
    unscale(p, "MaxStamina", "stamina") unscale(p, "staminaRegen", "rest") unscale(p.CharacterMovement, "MaxWalkSpeed", "speed")
  end
  mine = {}
end
M.take_off = take_off

---------------------------------------------------------------- what they do in a mission
local cash, owed, nugget, ring, slow, heal, last_poke = nil, 0, false, 0, {}, 0, -9
local game
local function gi() if not (game and game:IsValid()) then game = FindFirstOf("BP_MyGameInstance_Steam_C") end return game and game:IsValid() and game or nil end
local function wake() for z in pairs(slow) do if z:IsValid() and math.abs(z.CustomTimeDilation - .65) < .01 then z.CustomTimeDilation = 1 end end slow = {} end
bus.on("mission", function() cash, owed, nugget, ring, heal = nil, 0, false, bus.now + 8, 0 M.dress() put_on() end)
local function pay()
  local n = floor(math.abs(owed))
  if n < 1 then return end
  if owed > 0 then money.add(n) else money.spend(min(n, money.get())) end
  owed = 0
end
bus.on("mission_end", function() pay() wake() take_off() end)
bus.on("stop", function() wake() take_off() end)
bus.on("level", function() mine, slow, on, game = {}, {}, false, nil end)
bus.on("tick", function(dt)
  if not bus.in_mission or dt <= 0 then return end
  local p, g = me(), gi()
  if not (p and g) or p.IsDead then return end
  local k = M.factor("speed")
  if k ~= 1 or mine.speed then scale(p.CharacterMovement, "MaxWalkSpeed", k, "speed") end
  -- cash: what was picked up, times the trinkets
  local c = g.MoneyThisRun
  if cash and c > cash then owed = owed + (c - cash) * (M.factor("cash") - 1) end
  cash = c
  if math.abs(owed) >= 60 then pay() end
  if heal > 0 and p.CurrentHealth < p.MaxHealth then local h = min(heal, p.MaxHealth * .06 * dt) heal = heal - h p.CurrentHealth = min(p.MaxHealth, p.CurrentHealth + h) M.heal_t = (M.heal_t or 0) + dt if M.heal_t > .25 then M.heal_t = 0 p:UpdateHealthBar(false) end else heal = 0 end
  if not gear.host() then return end
  if M.worn("bell") and bus.now > ring then
    ring = bus.now + 11
    zcore.missions.horde(3 + floor(M.threat() / 6))
    gear.sound("CountdownBeep/CountdownBeep_Meta", nil, .6, .7)
  end
end)
bus.every(.2, function()                                   -- the sock works five times a second
  if not bus.in_mission or not M.worn("sock") then if next(slow) then wake() end return end
  local at = gear.me()
  if not at or not gear.host() then return end
  local now = {}
  for _, e in ipairs(gear.near(at, 340)) do
    now[e.z] = true
    if not slow[e.z] and e.z.CustomTimeDilation == 1 then slow[e.z] = true e.z.CustomTimeDilation = .65 end
  end
  for z in pairs(slow) do if not now[z] then if z:IsValid() and math.abs(z.CustomTimeDilation - .65) < .01 then z.CustomTimeDilation = 1 end slow[z] = nil end end
  if rnd() < .5 then fx.burst({X = at.X, Y = at.Y, Z = at.Z - 30}, {shape = "puff", soft = true, color = {.45, .55, .15}, alpha = .3, count = 1, radius = 60, speed = {20, 50}, gravity = -40, life = {.8, 1.3}, size = {50, 90}, fade = true, rank = .5}) end
end)

-- being bitten: the hook runs before the damage counts, so it may be changed
local function rise(p)                                     -- the nugget
  nugget = true
  p.CurrentHealth = p.MaxHealth * .6
  p:UpdateHealthBar(false)
  danger.grace(2.5)
  local at = gear.me()
  ui.banner("EXTRA CRISPY", "The nugget died so you can live", {seconds = 2.2, color = {1, .6, .2}})
  fx.play("Explosion", at, {scale = 1.4})
  fx.burst(at, {shape = {"flame", "feather"}, colors = {{1, .45, .08}, {1, .75, .2}}, glow = 4, count = 36, clump = 3, speed = {300, 800}, up = 2, gravity = -100, life = {.6, 1.2}, size = {40, 80}})
  gear.sound("Molotov/Molotov_Burst_Meta", at)
  zcore.camera.shake(1.6, .5)
  M.blast(at, 480, 1.5, {style = "burn", speed = 1000, fly = 500, up = 600})
end
local function bitten(self, arg, near_only)
  if not bus.in_mission then return end
  local p, z = me(), self:get()
  if not p or p.IsDead or not z:IsValid() then return end
  if near_only then if #danger.players() > 1 then return end
  else local t = z.CurrentTarget if not (t:IsValid() and t:GetAddress() == p:GetAddress()) then return end end
  local d = arg:get()
  if d <= 0 then return end
  if M.worn("rabbit") and rnd() < .2 then
    arg:set(0)
    ui.pop(p, "LUCKY", {color = ui.GREEN, size = 28})
    return
  end
  d = d * M.factor("hurt")
  -- armor first: no nugget for a bite you would live through anyway
  if M.worn("nugget") and not nugget and zcore.armor.soften(d) >= p.CurrentHealth - .5 then arg:set(0) bus.after(0, function() rise(p) end) nugget = true return end
  arg:set(d)
  if M.worn("pig") then
    local n = min(money.get(), 20 + 3 * M.threat())
    if n > 0 and money.spend(n) then
      ui.pop(p, "-$" .. n, {color = ui.RED, size = 26})
      fx.burst(p, {shape = "coin", color = {1, .78, .2}, glow = 1.3, count = 5, speed = {180, 340}, gravity = 900, life = {.5, .8}, size = {16, 24}})
    end
  end
  if M.worn("cactus") and not near_only then
    bus.after(0, function()
      for _, e in ipairs(gear.near(gear.me() or {X = 0, Y = 0}, 260)) do if e.z:GetAddress() == z:GetAddress() then
        fx.burst({X = e.x, Y = e.y, Z = e.h}, {shape = "shard", colors = {{.25, .5, .15}, {.7, .75, .4}}, count = 8, speed = {200, 450}, life = {.3, .6}, size = {14, 26}})
        M.hit(e, .7, {from = gear.me(), speed = 650, fly = 260, src = "cactus"})
      end end
    end)
  end
end
hooks.on("/Script/Exodus.ZombieCharacter:Multicast_DamageMyTarget", function(self, dmg) bitten(self, dmg, false) end)
for _, f in ipairs({"SpitExplosion", "SelfDestructDamage"}) do hooks.on("/Script/Exodus.ZombieCharacter:Multicast_" .. f, function(self, dmg) bitten(self, dmg, true) end) end

local chain = false
bus.on("kill", function(rec)
  if not bus.in_mission then return end
  local p = me()
  if not p or p.IsDead then return end
  if M.worn("teeth") then heal = min(heal + p.MaxHealth * .025, p.MaxHealth * .3) end
  if M.worn("voodoo") and not chain and gear.host() and rnd() < 1 / 6 and bus.now - last_poke > .25 then
    local z = rec.z
    if not z:IsValid() then return end
    local l = z:K2_GetActorLocation()
    local at = {X = l.X, Y = l.Y, Z = l.Z}
    last_poke = bus.now
    bus.after(.12, function()
      for _, e in ipairs(gear.near(at, 650)) do if e.z:GetAddress() ~= z:GetAddress() and not e.boss then
        chain = true
        fx.burst({X = e.x, Y = e.y, Z = e.h}, {shape = {"skull", "ghost"}, color = {.6, .95, .5}, glow = 1.6, count = 4, speed = {80, 180}, up = 2, gravity = -120, life = {.7, 1.1}, size = {28, 44}})
        ui.pop({X = e.x, Y = e.y, Z = e.h}, "POKE", {color = {.65, 1, .55}, size = 26})
        M.hit(e, 9, {src = "voodoo"})
        chain = false
        if p:IsValid() and not p.IsDead then p.CurrentHealth = max(1, p.CurrentHealth - p.MaxHealth * .015) p:UpdateHealthBar(true) end
        break
      end end
    end)
  end
end)
