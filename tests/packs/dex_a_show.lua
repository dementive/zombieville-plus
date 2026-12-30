-- Films of Uncle Dex's batch a from the game's own camera.
--   python tools/ztest.py run tests/packs/dex_a_show.lua --mode hidden --start mission --timeout 500
-- To film only some: set DEX_ONLY in a copy, e.g. {catfish = true}.
assert(loadfile(ZMOD .. "/tests/dex_kit.lua", "t", _ENV))()
dex_start()

local DEG = 35                                               -- where the crowd comes from: up the screen and to the right
local function spot(d, side)
  local a = math.rad(DEG)
  local l = player():K2_GetActorLocation()
  return {X = l.X + math.cos(a) * d - math.sin(a) * side, Y = l.Y + math.sin(a) * d + math.cos(a) * side, Z = l.Z}
end
local function crowd(n, dist)
  for i = 1, n do
    local side = ((i % 3) - 1) * 105 + (i % 2) * 30
    zombies.spawn("dex_dummy", spot(dist + math.floor((i - 1) / 3) * 105, side), {level = 3, hurry = 1.1})
  end
end
local function keep_up()                                     -- the film is about the gun, not about dying
  bus.every(.25, function() local p = player() if p:IsValid() then p.CurrentHealth = p.MaxHealth end end, "dexa")
end
step(keep_up)

local function film(id, name, seconds, o)
  if DEX_ONLY and not DEX_ONLY[id] then return end
  step(function() zcore.dex.stop_all() zc_quiet(true) dex_gun(id) end)
  wait(1.5)
  step(function()
    for _, x in ipairs(FindAllOf("BP_WeaponPickup_C") or {}) do          -- the swept-away old gun still shows its name tag
      if x:IsValid() and x:K2_GetActorLocation().Z < -10000 then
        for _, w in ipairs(FindAllOf("WidgetComponent") or {}) do if w:IsValid() and w:GetOwner():IsValid() and w:GetOwner():GetAddress() == x:GetAddress() then w:SetVisibility(false, true) end end
      end
    end
    if o.setup then o.setup() else crowd(o.n or 9, o.dist or 900) end
  end)
  wait(o.settle or 3.2)
  step(function()
    zcore.bus.after(.35, function()
      local p = player()
      local yaw = o.yaw or DEG
      p.desiredFacing = {Pitch = 0, Yaw = yaw, Roll = 0}
      p:SR_FireWeapon(0, {Pitch = 0, Yaw = yaw, Roll = 0})
    end)
    if o.during then o.during() end
  end)
  clip(name, seconds)
  wait(o.after or 1)
end

film("gravity", "gravity", 4.8, {n = 8, dist = 750})
film("catfish", "catfish", 5.2, {n = 8, dist = 760})
local function around(i, d, dr, hurry)                      -- from all sides at once: what a hula hoop is for
  local a = i / 12 * 6.283 + dr
  local l = player():K2_GetActorLocation()
  zombies.spawn("dex_dummy", {X = l.X + math.cos(a) * d, Y = l.Y + math.sin(a) * d, Z = l.Z}, {level = 3, hurry = hurry})
end
film("saturn", "saturn", 6, {settle = 2.6, setup = function()
  for i = 1, 12 do around(i, 560 + (i % 3) * 110, 0, 1.5) end
end, during = function()                                      -- and more keep coming
  for i = 1, 10 do zcore.bus.after(.2 + i * .25, function() around(i * 5 % 12 + 1, 620, .26, 1.8) end, "dexa") end
end})
local function at_angle(yaw, d)                               -- a spot d away at this heading
  local l = player():K2_GetActorLocation()
  return {X = l.X + math.cos(math.rad(yaw)) * d, Y = l.Y + math.sin(math.rad(yaw)) * d, Z = l.Z}
end
film("satellite", "satellite", 4.6, {yaw = DEG - 30, settle = 1.6, setup = function()
  -- three little groups where the line is going to be
  for g, q in ipairs({{DEG - 26, 470}, {DEG - 6, 640}, {DEG + 14, 790}}) do
    for i = 1, 3 do zombies.spawn("dex_dummy", at_angle(q[1] + (i - 2) * 7, q[2] + (i % 2) * 70), {level = 3, hurry = .25}) end
  end
end, during = function()                                      -- turn while the dot runs out, so that the line bends
  local t0
  zcore.bus.every(.02, function()
    local now = zcore.bus.now
    t0 = t0 or now
    local k = math.min(1, math.max(0, (now - t0 - .55) / .9))
    local p, yaw = player(), DEG - 30 + k * 55
    if now - t0 > 2.2 then return end
    p:K2_SetActorRotation({Pitch = 0, Yaw = yaw, Roll = 0}, false)
    p.desiredFacing = {Pitch = 0, Yaw = yaw, Roll = 0}
  end, "dexa")
end})
film("trapdoor", "trapdoor", 5, {setup = function()
  crowd(6, 720)
  for i = 1, 6 do zombies.spawn("dex_dummy", spot(1130 + math.floor((i - 1) / 3) * 110, ((i % 3) - 1) * 120), {level = 3, hurry = 1.5}) end
end})
step(function() check(next(zcore.bus.errors) == nil, "no errors", next(zcore.bus.errors)) end)
