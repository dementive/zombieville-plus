-- Films of the gadgets from the normal camera. Which ones: the line MARKET_SHOW in the scratch settings, or all.  --mode hidden --start mission --timeout 500
local M, S, gear, list
local f = loadfile(ZMOD .. "/reports/market_show.lua")
local WHAT = f and f() or {"blower", "boombox", "gnome", "cow", "mower", "beans", "jar", "disco", "magnet", "gum", "bowling", "pinata", "moon"}
local SECS = {blower = 7, boombox = 7.5, gnome = 6, cow = 5, mower = 7, beans = 3, jar = 9, disco = 7, magnet = 8, gum = 6.5, bowling = 4, pinata = 7.5, moon = 7.5, stabby = 8, goose = 8}
local function me() return player():K2_GetActorLocation() end
local LANE = {blower = true, bowling = true, mower = true, beans = true, cow = true}       -- these want people coming down the street
local function crowd(n, from, to, lane) step(function()
  list = {}
  player():K2_SetActorRotation({Pitch = 0, Yaw = 25, Roll = 0}, false)
  local p = me()
  for i = 1, n do
    local a, d = i * 2.4, from + (to - from) * (i / n)
    if lane then a, d = math.rad(25 + (i % 5 - 2) * 14), 420 + i * 62 end
    local z = free_zombie(UEHelpers.GetGameModeBase()[i % 7 == 0 and "SlowZombies" or i % 3 == 0 and "FastZombies" or "BasicZombies"])
    if z then z:Spawn({X = p.X + math.cos(a) * d, Y = p.Y + math.sin(a) * d, Z = p.Z + 10}, player(), 1, 5, false) list[#list+1] = z end
  end
end) end
local function home() step(function() for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 2 or z.ZombieState == 1 then z:ReturnToPool() end end end) wait(.3) end
step(function() local r = zc_load({"market"}) equal(#r.failed, 0, "the pack loads") for _, e in ipairs(r.failed) do note("failed", e) end M = zcore.market S, gear = M.S, zcore.gear god(true) end) wait(1.5)
step(function() zc_quiet(true) zc_guns(false) S.gadget.gnome, S.gadget.cow, S.slot1, S.slot2 = 1, 1, "gnome", "cow" end) wait(.5)
step(function()                                            -- the widest open place around: gadgets need room
  local best, far = nil, 0
  for i = 1, 70 do
    local k = zcore.missions.spot{min = 0, max = 7000, clear = 200}
    if k then
      local least, sum = 1300, 0
      for a = 0, 330, 30 do local d = gear.wall({X = k.X, Y = k.Y, Z = k.Z + 50}, a, 1300) or 1300 least = math.min(least, d) sum = sum + d end
      local walls = 0
      for a = 15, 345, 30 do if (gear.wall({X = k.X, Y = k.Y, Z = k.Z + 50}, a, 2600) or 2600) < 2600 then walls = walls + 1 end end
      local v = math.min(least, 800) * 2 + sum / 12 + math.min(walls, 9) * 260          -- open, but not the edge of the world
      if v > far then best, far = k, v end
    end
  end
  note("place", {best, far})
  if best then player():K2_SetActorLocation({X = best.X, Y = best.Y, Z = best.Z + 55}, false, {}, true) SPOT = best end
end) wait(1)
for _, w in ipairs(WHAT) do
  local id, lv = w:match("^(%a+)(%d?)$")
  lv = tonumber(lv) or 2
  step(function() if SPOT then player():K2_SetActorLocation({X = SPOT.X, Y = SPOT.Y, Z = SPOT.Z + 55}, false, {}, true) end end)
  home() if id == "stabby" or id == "goose" then crowd(6, 480, 950) else crowd(14, 380, 820, LANE[id]) end   -- few, or nobody sees the pet
  wait(LANE[id] and 1.45 or 1.7)
  step(function()
    M.ready_at = {}
    player():K2_SetActorRotation({Pitch = 0, Yaw = 25, Roll = 0}, false)       -- the game turns the player to the mouse in between
    if M.gadgets[id] then lv = math.min(lv, #M.gadgets[id].cool) end
    if M.gadgets[id] then S.slot1, S.slot2, S.gadget[id] = id, id == "gnome" and "cow" or "gnome", lv check(M.use(id, lv), id .. " goes off") M.ready_at[id] = bus.now + M.cooldown(id) else S.walk, S.pet[id] = id, lv M.pet_arrive() end
  end)
  clip(id, SECS[id] or 7)
  step(function() M.stop_all() M.pet_leave() end)
end
step(function() note("errors", zcore.bus.errors) check(next(zcore.bus.errors) == nil, "no errors") end)
