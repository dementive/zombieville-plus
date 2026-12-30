-- The ultimate move: kills charge it, one button lets it go. The one you picked on the board.
local P = ...
local zcore, G = P.zcore, P.guns
local UEHelpers = require("UEHelpers")
local bus, ui, fx, missions = zcore.bus, zcore.ui, zcore.fx, zcore.missions

local U = {need = 40, base = 40, charge = 0}     -- base: what Short Fuse starts from
P.ultimate = U
U.order = {"stomp", "horn", "burp"}
U.list = {
  stomp = {name = "Earthquake Stomp", text = "Everything near you goes flying."},
  horn = {name = "Air Horn", text = "Everything near you stops and backs off. A long while."},
  burp = {name = "Turbo Burp", text = "A wall of green, straight ahead. Excuse you."},
}
function U.ready() return U.charge >= U.need end

local function big(z) local r = zcore.zombies.record(z) return (r and r.boss) or z.IsMiniBoss end
local function around(at, radius)
  local out = {}
  for _, z in ipairs(missions.living()) do
    local q = z:K2_GetActorLocation()
    if missions.dist(at, q) < radius then out[#out+1] = {z = z, at = q} end
  end
  return out
end
local function floor_under(p)                  -- where their feet are: rings lie on the ground, not under it
  local l = p:K2_GetActorLocation()
  return {X = l.X, Y = l.Y, Z = l.Z - p.CapsuleComponent.CapsuleHalfHeight + 8}
end
local function ring(at, size, color, after)
  bus.after(after or 0, function() fx.burst(at, {preset = "shock", size = size, color = color, glow = 2.2, life = .55, exact = true, rank = 2}) end)
end
local function kill(z, style, push) if z:IsValid() and z.ZombieState == 2 then zcore.zombies.kill({z = z}, style, push) end end

local move = {}
function move.stomp(p)
  local at = p:K2_GetActorLocation()
  local floor = floor_under(p)
  zcore.camera.shake(1.0, .6)
  for i = 0, 1 do ring(floor, 130 - 40 * i, {1, .55, .15}, .14 * i) end
  fx.burst({X = floor.X, Y = floor.Y, Z = floor.Z + 30}, {preset = "dust", count = 30, speed = {420, 900}, size = {90, 170}, up = .2, rank = 2})
  missions.sound("RocketLauncher/RPG_Explosion_Meta", at)
  for _, e in ipairs(around(at, 600)) do
    if not big(e.z) then
      local d = math.max(1, missions.dist(at, e.at))
      kill(e.z, "normal", {X = (e.at.X - at.X) / d * 1600, Y = (e.at.Y - at.Y) / d * 1600, Z = 2200})
    end
  end
end
function move.horn(p)
  local at = p:K2_GetActorLocation()
  missions.sound("Buzzer/Buzzer_Meta")
  zcore.camera.shake(.4, .5)
  local floor = floor_under(p)
  for i = 0, 2 do ring(floor, 150 - 40 * i, {.3, .65, 1}, .16 * i) end
  local found = around(at, 900)
  if #found == 0 then return end
  local list = {}
  for i, e in ipairs(found) do list[i] = e.z end
  p:SR_DebuffZombies(list, 1, 6.0, 1.0)        -- the game's own shock: they stand there
  for _, e in ipairs(found) do
    local d = math.max(1, missions.dist(at, e.at))
    if not big(e.z) then e.z:LaunchCharacter({X = (e.at.X - at.X) / d * 1100, Y = (e.at.Y - at.Y) / d * 1100, Z = 250}, true, true) end
    fx.burst({X = e.at.X, Y = e.at.Y, Z = e.at.Z + 80}, {preset = "stars", count = 3})
  end
end
function move.burp(p)
  local at = p:K2_GetActorLocation()
  local yaw = math.rad(p:K2_GetActorRotation().Yaw)
  local fwd = {X = math.cos(yaw), Y = math.sin(yaw)}
  missions.sound("ZombieSpit/ZombieGurgle_LowFrequency_Meta")
  missions.sound("ZombieSpit/ZombieSpit_Launch_Meta")
  zcore.camera.shake(.5, .7)
  for i = 1, 6 do                              -- the cloud rolls out
    bus.after(.06 * i, function()
      local spot = {X = at.X + fwd.X * 140 * i, Y = at.Y + fwd.Y * 140 * i, Z = at.Z}
      fx.play("NS_GasExplosion", spot, {scale = .45 + .12 * i})
      fx.burst(spot, {preset = "bubbles", count = 8, size = {24, 60}})
    end)
  end
  for _, e in ipairs(around(at, 900)) do
    local dx, dy = e.at.X - at.X, e.at.Y - at.Y
    local d = math.max(1, math.sqrt(dx * dx + dy * dy))
    if (dx * fwd.X + dy * fwd.Y) / d > .8 and not big(e.z) then          -- about 37 degrees to either side
      bus.after(.06 * math.ceil(d / 150), function() kill(e.z, "explode", {X = fwd.X * 400, Y = fwd.Y * 400, Z = 350}) end)
    end
  end
end

-- One button for everybody: in split screen all of them do it together.
function U.fire()
  local id = P.rules.ultimate
  if not (bus.in_mission and bus.host() and move[id] and U.ready()) then return false end
  local players = G.players()
  if #players == 0 then return false end
  U.charge = 0
  ui.banner(U.list[id].name:upper() .. "!", nil, {seconds = 1.1, size = 74, color = ui.GOLD})
  for _, p in ipairs(players) do move[id](p) end
  return true
end
zcore.input.action("ultimate", {"B", "Gamepad_LeftThumbstick"}, "Ultimate move", function() if not ui.open_menu then U.fire() end end)

local spark = 0
bus.on("kill", function()
  local id = P.rules.ultimate
  if not (bus.in_mission and U.list[id]) or U.ready() then return end
  U.charge = U.charge + 1
  if U.ready() then
    local p = G.players()[1]
    if p then ui.pop(p, U.list[id].name .. " ready!   B  /  left stick", {size = 34, color = ui.GOLD, seconds = 3}) end
    missions.sound("ArcRifle/ArcRiflePowerUp_Meta")
  end
end)
bus.on("tick", function(dt)                    -- ready and waiting: a sparkle at their feet, nothing on the screen
  if dt <= 0 or not (bus.in_mission and U.ready()) then return end
  spark = spark - dt
  if spark > 0 then return end
  spark = 1.4
  for _, p in ipairs(G.players()) do
    local l = p:K2_GetActorLocation()
    fx.burst({X = l.X, Y = l.Y, Z = l.Z - 30}, {preset = "stars", count = 4, size = {12, 22}, speed = {80, 160}})
  end
end)
bus.on("mission", function() U.charge = 0 end)
bus.on("level", function() U.charge = 0 end)
