-- What stays with you from night to night, with nothing to switch on:
--   GUN MASTERY     every gun counts the kills made while you hold it, and earns its own small bonus at 100, 300 and 800
--   MAP MEDALS      bronze, silver and gold on every map
--   PET EVOLUTION   Biscuit grows up as he fetches, and the Black Market's two pets change shape as they fight
local P = ...
local zcore, pack, G = P.zcore, P.pack, P.guns
local bus, ui, money, gear, missions, maps, hooks, save = zcore.bus, zcore.ui, zcore.money, zcore.gear, zcore.missions, zcore.maps, zcore.hooks, zcore.save
local floor, max = math.floor, math.max

local R = {}
P.progress = R
local S = save.get("play_progress", {})
for _, k in ipairs({"guns", "medals", "pets"}) do S[k] = S[k] or {} end
S.dog = S.dog or 0
R.save = S

---------------------------------------------------------------- guns
R.LEVELS = {100, 300, 800}
-- what a level adds, by kind of gun: the number it changes, how much each level, and how it reads
local KINDS = {
  sidearm   = {guns = {1, 6, 7, 8, 17, 27, 29, 33}, field = "MaxAmmo", each = .15, say = "Bigger magazine", line = "+15% ammo a level"},
  auto      = {guns = {2, 14, 15, 31, 34, 36}, field = "MaxAmmo", each = .10, say = "Longer belt", line = "+10% ammo a level"},
  shotgun   = {guns = {3, 9, 10, 30}, field = "Knockback", each = .30, say = "Kicks harder", line = "+30% knockback a level"},
  long      = {guns = {16, 26, 37}, field = "MaxPiercing", add = 1, say = "Goes through one more", line = "one more zombie pierced a level"},
  boom      = {guns = {18, 19, 21, 22, 35}, field = "MaxAmmo", add = 1, say = "One more round", line = "+1 round a level"},
  element   = {guns = {20, 23, 28, 32}, field = "Damage", each = .08, say = "Runs hotter", line = "+8% damage a level"},
  melee     = {guns = {4, 5, 11, 12, 13, 24, 25, 38}, field = "Damage", each = .12, say = "Hits harder", line = "+12% damage a level"},
}
local NAMES = {"Pistol", "Uzi", "Shotgun", "Baseball Bat", "Katana", "Dual Uzis", "Deagle", "Silenced Pistol", "Sawed-off", "Auto Shotgun", "Sledgehammer", "Fire Axe", "Knife",
  "Assault Rifle", "Minigun", "Sniper Rifle", "Revolver", "Rocket Launcher", "Grenade Launcher", "Cryogun", "Grenade", "Pyro Bomb", "Flamethrower", "Chainsaw", "Fire Knife",
  "Railgun", "Burst Pistol", "Energy Rifle", "Energy Pistol", "Slug Shotgun", "Smart Gun", "Arc Rifle", "Twin Pistols", "Volley Gun", "Apex Launcher", "Explosive AR", "Crossbow", "Ice Sword"}
local kind_of = {}
for _, k in pairs(KINDS) do for _, e in ipairs(k.guns) do kind_of[e] = k end end
function R.gun_name(e) return NAMES[e] or ("Gun " .. e) end
function R.kind(e) return kind_of[e] end
function R.kills(e) return S.guns[tostring(e)] or 0 end
function R.level(e)
  local n, l = R.kills(e), 0
  for i, at in ipairs(R.LEVELS) do if n >= at then l = i end end
  return l
end
function R.used()                               -- guns with any kills, the most used first
  local l = {}
  for k, n in pairs(S.guns) do if n > 0 then l[#l+1] = tonumber(k) end end
  table.sort(l, function(a, b) return R.kills(a) > R.kills(b) end)
  return l
end

-- another pack's gun on top of one of the game's, or one of the wonder guns: the kill is not the game gun's
local function borrowed(p, slot)
  if P.wonder.holding(p, slot) then return true end
  local dex = zcore.packs.loaded.dex
  return dex and dex.api and dex.api.holding and dex.api.holding(p, slot) and true or false
end
-- helpers (cannons, the buddy, upgrades) hurt through here, so their kills do not count for the gun you happen to hold
local quiet = 0
function R.quietly(fn, ...)
  quiet = quiet + 1
  local ok, a = pcall(fn, ...)
  quiet = quiet - 1
  if not ok then error(a, 0) end
  return a
end
function R.gun_kill(p)
  if quiet > 0 then return end
  local slot = G.held(p)
  local e = G.enum(p, slot)
  if not kind_of[e] or borrowed(p, slot) then return end
  local had = R.level(e)
  S.guns[tostring(e)] = R.kills(e) + 1
  save.soon()
  if R.level(e) > had then
    ui.toast(R.gun_name(e) .. " mastery " .. R.level(e), kind_of[e].say, {color = ui.GOLD, seconds = 4})
    missions.sound("Applause/NewRecord_Meta")
  end
end
hooks.on("/Script/Exodus.PlayerCharacter:Multicast_KillZombie", nil, function(self)
  if not (bus.in_mission and bus.host()) then return end
  local p = self:get()
  if p:IsValid() then R.gun_kill(p) end
end)

-- put the bonus on whatever is carried. A gun is a new object every time it is handed out, so each is done once per level.
local done = {}
function R.tune(w, e)
  local k = kind_of[e]
  local name = w:GetFName():ToString()
  local rec = done[name]
  local level = R.level(e)
  if not rec then
    if level == 0 then return end
    rec = {level = 0, base = w[k.field]}
    done[name] = rec
  end
  if rec.level == level then return end
  local v = k.add and rec.base + k.add * level or rec.base * (1 + k.each * level)
  if k.field == "MaxAmmo" then
    local full = w.CurrentAmmo >= w.MaxAmmo
    v = floor(v + .5)
    w.MaxAmmo = v
    if full then w.CurrentAmmo = v end
  elseif k.field == "MaxPiercing" then w.MaxPiercing = floor(v)
  else w[k.field] = v end
  rec.level = level
end
-- .stays on both timers: they are made while the packs load, and in a real start a level change drops them otherwise
local tuning = bus.every(1, function()
  if not (bus.in_mission and bus.host()) then return end
  for _, p in ipairs(G.players()) do
    for slot = 0, 3 do
      local w = G.at(p, slot)
      if w and kind_of[w.MyEnum] and not borrowed(p, slot) then R.tune(w, w.MyEnum) end
    end
  end
end)
tuning.stays = true

---------------------------------------------------------------- medals
R.MEDALS = {
  {name = "Bronze", goal = "Pop 100 in one night", pay = 500, color = {.80, .48, .22, 1}},
  {name = "Silver", goal = "Get out by chopper", pay = 1500, color = {.75, .78, .84, 1}},
  {name = "Gold", goal = "Pop 300, then escape", pay = 5000, color = ui.GOLD},
}
local night = {kills = 0}
function R.night() return night end
function R.medals(map) return S.medals[map] or {} end
function R.best(map) local m, best = R.medals(map), nil for i, d in ipairs(R.MEDALS) do if m[tostring(i)] then best = d end end return best end
function R.award(i)
  local map = maps.here()
  local m = S.medals[map] or {}
  S.medals[map] = m
  if m[tostring(i)] then return end
  m[tostring(i)] = true
  local d = R.MEDALS[i]
  money.add(d.pay)
  save.soon()
  ui.banner(d.name:upper() .. " MEDAL", d.goal .. ": " .. money.text(d.pay), {seconds = 2.5, size = 54, color = d.color})
  missions.sound("Applause/Applause_Meta")
end
bus.on("kill", function()
  if not (bus.in_mission and bus.host()) then return end
  night.kills = night.kills + 1
  if night.kills == 100 then R.award(1) end
end)
bus.on("play_escaped", function()
  if not bus.host() then return end
  R.award(2)
  if night.kills >= 300 then R.award(3) end
end)

---------------------------------------------------------------- pets
R.PETS = {
  dog = {name = "Biscuit", at = {15, 60}, unit = "things fetched", forms = {"Puppy", "Grown dog", "Hero dog"}},
  stabby = {name = "Stabby", at = {100, 400}, unit = "kills", forms = {"Stabby", "Triple Stabby", "King Stabby"}},
  goose = {name = "Sir Honksalot", at = {100, 400}, unit = "kills", forms = {"Sir Honksalot", "Armored goose", "His Majesty"}},
}
function R.count(id) return id == "dog" and S.dog or S.pets[id] or 0 end
function R.stage(id)
  local n, s = R.count(id), 0
  for i, at in ipairs(R.PETS[id].at) do if n >= at then s = i end end
  return s
end
local function grew(id)
  ui.toast(R.PETS[id].name .. " grew up!", "Say hello to " .. R.PETS[id].forms[R.stage(id) + 1], {color = ui.GOLD, seconds = 5})
  missions.sound("Applause/NewRecord_Meta")
end
function R.fetched()
  local had = R.stage("dog")
  S.dog = S.dog + 1
  save.soon()
  if R.stage("dog") > had then grew("dog") P.buddy.grow() end
end
bus.on("market_pet_kill", function(id)
  if not R.PETS[id] then return end
  local had = R.stage(id)
  S.pets[id] = R.count(id) + 1
  save.soon()
  if R.stage(id) > had then grew(id) end
end)
-- the market's pet, in its new shape: the same creature code, our body on it, and a slightly sharper bite
local evolving = bus.every(.5, function()
  local m = zcore.packs.loaded.market
  local pet = m and m.api and m.api.pet_now and m.api.pet_now()
  if not (pet and pet.h.ok()) then return end
  local id = pet.d.icon
  local stage = R.PETS[id] and R.stage(id) or 0
  if stage == 0 or pet.evolved == stage then return end
  local old = pet.h
  pet.h = gear.puppet(pack.art("creatures/play_" .. id .. (stage + 1)), {at = {X = old.x, Y = old.y, Z = old.z}, yaw = old.yaw})
  old.remove()
  if not pet.plain then pet.plain = pet.d end
  local bite = {}
  for i, v in ipairs(pet.plain.bite) do bite[i] = v * (1 + .15 * stage) end
  pet.d = setmetatable({bite = bite}, {__index = pet.plain})
  pet.evolved, pet.attack = stage, nil
end)
evolving.stays = true

bus.on("mission", function() night, done = {kills = 0}, {} end)
bus.on("level", function() night, done = {kills = 0}, {} end)
