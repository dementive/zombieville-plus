-- Sodas: little powers that last until the mission ends or you go down. Found as cans, or bought from the machines.
local P = ...
local zcore, G = P.zcore, P.guns
local UEHelpers = require("UEHelpers")
local bus, ui, fx, missions = zcore.bus, zcore.ui, zcore.fx, zcore.missions

local S = {have = {}}                          -- by character: {p, ids = {soda id = its own notes}, health}
P.sodas = S
S.order = {"gulp", "zoomy", "fizz", "wind", "static"}
S.list = {
  gulp = {name = "Big Gulp", say = "You feel enormous.", color = ui.RED, price = 900, text = "Much more health. 75 percent more, and topped up."},
  zoomy = {name = "Zoomy Juice", say = "Legs. Fast ones.", color = ui.ORANGE, price = 600, text = "Sprint faster, and catch your breath twice as fast."},
  fizz = {name = "Double Fizz", say = "Every shot, twice.", color = ui.BLUE, price = 1200, text = "Every shot fires twice. The second one is on the house."},
  wind = {name = "Second Wind Seltzer", say = "One free get up.", color = ui.GREEN, price = 1500, text = "The hit that would put you down does not. Once."},
  static = {name = "Static Shock Soda", say = "Do not touch.", color = ui.PURPLE, price = 800, text = "When you are bitten, everything close gets zapped."},
}
local GULP, FAST, BREATH = 1.75, 1.2, 2
local WALK = .5                                 -- the game's walking pace, as a share of full speed

local function mine(p)
  local a = p:GetAddress()
  local h = S.have[a]
  if not h then h = {p = p, ids = {}, health = p.CurrentHealth} S.have[a] = h end
  return h
end
function S.has(p, id) local h = p:IsValid() and S.have[p:GetAddress()] return h and h.ids[id] ~= nil or false end
local function bar(p) pcall(function() p:UpdateHealthBar(false) end) end

-- where the rescue can sit: a slot with something in it, no trick on it yet if there is one
local function free_slot(p)
  local any
  for _, i in ipairs({2, 3, 1, 0}) do
    local w = G.at(p, i)
    if w and w.MyEnum ~= G.EMPTY then
      if w.ActiveTrait == 0 then return i end
      any = any or i
    end
  end
  return any
end
local function arm(p, note)                    -- Second Wind is the game's own "rescue me once" trait, on one of your things
  local slot = free_slot(p)
  if not slot then return end
  G.retrait(p, slot, G.TRAIT.protective)
  note.slot, note.wait = slot, .5              -- the new one is in hand a moment later
  note.gun = nil
end

function S.give(p, id)
  if not (p:IsValid() and S.list[id]) or p.IsDead or S.has(p, id) then return false end
  local h, note = mine(p), {}
  h.ids[id] = note
  if id == "gulp" then
    note.was = p.MaxHealth
    p.MaxHealth = note.was * GULP
    p.CurrentHealth = p.MaxHealth
    bar(p)
  elseif id == "zoomy" then
    -- the game writes moveSpeedMult itself every frame (.5 walking, plus sprintBonus sprinting), so only the bonus sticks
    note.speed, note.breath = p.sprintBonus, p.staminaRegen
    p.sprintBonus, p.staminaRegen = note.speed + (WALK + note.speed) * (FAST - 1), note.breath * BREATH
  elseif id == "wind" then arm(p, note) end
  h.health = p.CurrentHealth
  return true
end
local function take_back(p, h)
  local n = h.ids
  if p:IsValid() then
    if n.gulp then p.MaxHealth = n.gulp.was p.CurrentHealth = math.min(p.CurrentHealth, p.MaxHealth) bar(p) end
    if n.zoomy then p.sprintBonus, p.staminaRegen = n.zoomy.speed, n.zoomy.breath end
    local w = n.wind
    if w and w.slot and not p.IsDead then
      local g = G.at(p, w.slot)
      if g and g.ActiveTrait == G.TRAIT.protective then G.retrait(p, w.slot, 0) end
    end
  end
end
function S.strip(p)
  local a = p:GetAddress()
  if S.have[a] then take_back(S.have[a].p, S.have[a]) S.have[a] = nil end
end
local function strip_all() for a, h in pairs(S.have) do take_back(h.p, h) S.have[a] = nil end end

---------------------------------------------------------------- Second Wind: was it used, or did the thing it sat on just change?
local function wind(p, h, note, dt)
  if note.wait then
    note.wait = note.wait - dt
    if note.wait > 0 then return end
    note.wait = nil
    local w = G.at(p, note.slot)
    note.gun = w and w:GetAddress()
    return
  end
  local w = G.at(p, note.slot)
  if w and w:GetAddress() == note.gun then
    if w.ActiveTrait ~= G.TRAIT.protective then              -- the game used it up
      h.ids.wind = nil
      ui.banner("SECOND WIND!", "Up you get.", {seconds = 1.6, color = ui.GREEN})
      missions.sound("ProtectiveShield/ProtectiveShield_Meta")
    end
  else arm(p, note) end                                      -- swapped for something else: move it there
end

---------------------------------------------------------------- Static Shock
local function zap(p)
  local at, list = p:K2_GetActorLocation(), {}
  for _, z in ipairs(missions.living()) do
    if missions.dist(at, z:K2_GetActorLocation()) < 420 then list[#list+1] = z end
  end
  fx.play("NS_ShockParticles_Large", {X = at.X, Y = at.Y, Z = at.Z}, {scale = 1.2})
  missions.sound("ArcRifle/ArcRifleShot_Meta", at)
  if #list == 0 then return end
  p:SR_DebuffZombies(list, 1, 2.5, 1.0)        -- the game's own shock
  for _, z in ipairs(list) do
    local l = z:K2_GetActorLocation()
    fx.burst({X = l.X, Y = l.Y, Z = l.Z + 30}, {preset = "zap", count = 5})
    if not (z.IsMiniBoss) then
      if z.ZcoreHealth <= 120 then zcore.zombies.kill({z = z}, "energy") else z.ZcoreHealth = z.ZcoreHealth - 120 end
    end
  end
end

bus.on("tick", function(dt)
  if dt <= 0 then return end
  for a, h in pairs(S.have) do
    local p = h.p
    if not p:IsValid() then S.have[a] = nil
    elseif p.IsDead then take_back(p, h) S.have[a] = nil             -- going down loses them
    else
      local now = p.CurrentHealth
      h.rest = (h.rest or 0) - dt
      if h.ids.static and now < h.health - 1 and h.rest <= 0 then h.rest = 3 zap(p) end
      h.health = now
      if h.ids.wind then wind(p, h, h.ids.wind, dt) end
    end
  end
end)

---------------------------------------------------------------- Double Fizz: the same shot again, a moment later
local echoing = false
zcore.hooks.on("/Script/Exodus.PlayerCharacter:Multicast_FireWeapon", nil, function(self, slot, rotation)
  if echoing or not next(S.have) then return end
  local p = self:get()
  if not S.has(p, "fizz") then return end
  local i, r = slot:get(), rotation:get()
  local aim = {Pitch = r.Pitch, Yaw = r.Yaw, Roll = r.Roll}
  bus.after(.07, function()
    if not (p:IsValid() and not p.IsDead) then return end
    local w = G.at(p, i)
    if not w or w.CurrentAmmo <= 0 then return end
    echoing = true
    w.CurrentAmmo = w.CurrentAmmo + 1          -- free
    local ok, err = pcall(function() p:SR_FireWeapon(i, aim) end)
    echoing = false
    if not ok then bus.log("play: the second shot: " .. tostring(err)) end
  end)
end)

bus.on("mission", strip_all)
bus.on("mission_end", strip_all)
bus.on("level", function() S.have = {} end)
bus.on("stop", strip_all)
