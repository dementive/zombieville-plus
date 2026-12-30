-- The staff of the Carnevil. They live only here; their bodies come from art/creature_src/carnival.py.
--   stilts      walks high above the crowd. Shot down, falls like a tree on whatever stands in front
--   car         one tiny clown after the other climbs out, and the rest when it breaks down
--   mime        pushes an invisible wall: shots from the front go "TINK". Six of them break it, or go around
--   strongman   throws a barbell where you stand. Zombies who stand there have bad luck
--   dog         a balloon animal. Fast, light, and it does not survive a needle
--   sad         a round clown who holds it in as long as possible (a Boomer)
local zcore, pack, L, R = ...
local bus, fx, zombies, creatures, danger, ui, assets = zcore.bus, zcore.fx, zcore.zombies, zcore.creatures, zcore.danger, zcore.ui, zcore.assets
local UEHelpers = require("UEHelpers")
local rad, deg, sin, cos, atan, sqrt, max, min, abs, floor, rnd = math.rad, math.deg, math.sin, math.cos, math.atan, math.sqrt, math.max, math.min, math.abs, math.floor, math.random
local HERE = {"carnevil"}
local PARTY = {{.95, .18, .16}, {1, .72, .15}, {.20, .70, .80}, {.80, .25, .60}, {.95, .90, .75}}
local N = {tiny = 0, walls = {}, sad = {}}
R.natives = N

local function yaw_of(rec) return rec.z:K2_GetActorRotation().Yaw end
local function ahead(p, yaw, f, s, up) local a = rad(yaw) return {X = p.X + cos(a) * f - sin(a) * (s or 0), Y = p.Y + sin(a) * f + cos(a) * (s or 0), Z = p.Z + (up or 0)} end
local function player_near(p) local q = danger.nearest(p) if not q then return end local l = q:K2_GetActorLocation() return q, {X = l.X, Y = l.Y, Z = l.Z}, sqrt((l.X - p.X) ^ 2 + (l.Y - p.Y) ^ 2) end
local function pop(p, text, size, color, up) ui.pop({X = p.X, Y = p.Y, Z = p.Z + (up or 0)}, text, {size = size or 30, color = color, seconds = 1}) end
local function confetti(p, n, speed) fx.burst(p, {shape = {"confetti", "star5"}, colors = PARTY, glow = 1.3, count = n, clump = n > 14 and 3 or nil, size = {16, 32}, speed = speed or {200, 520}, up = 1.2, gravity = 420, drag = 1.6, life = {1, 1.8}}) end
local function throw(shape, power, ride) -- everybody of the living dead inside a danger shape goes flying
  R.scan(true)
  for _, e in ipairs(R.near(shape.at.X, shape.at.Y, (shape.length or shape.radius) + 80)) do if danger.inside(shape, {X = e.x, Y = e.y}, 20) then R.fling_from(e, shape.at.X, shape.at.Y, power, 520 + rnd() * 240, ride) end end
end
local function whole(style) return style ~= "explode" and style ~= "volley" and style ~= "freeze" end

---------------------------------------------------------------- on stilts
zombies.define("carnival_stilts", {base = "Basic", creature = pack.art("carnival_stilts"), maps = HERE, chance = .10, health = 1.5, speed = 1.35, damage = 1.2, money = 1.6,
  on_death = function(rec, style)
    if not whole(style) then return end
    local p, yaw = rec.pos(), yaw_of(rec)
    local lane = {at = ahead(p, yaw, 25), yaw = yaw, length = 225, width = 105}
    pop(p, "TIMBERRR!", 34, nil, 60)
    danger.warn(lane, .66, {damage = 14, push = 500, owner = "carnival", done = function()
      for i = 0, 3 do fx.burst(ahead({X = p.X, Y = p.Y, Z = p.Z - 45}, yaw, 40 + i * 60), {preset = "dust", count = 4}) end
      R.sound("BaseballBat/BaseballBat_Hit_Meta", p, .9, .6) zcore.camera.shake(.5, .25)
      throw(lane, 420, "timber")
    end})
  end})

---------------------------------------------------------------- the clown car and what is in it
zombies.define("carnival_tiny", {base = "Fast", creature = pack.art("carnival_tiny"), maps = HERE, chance = .04, health = .35, speed = 1.0, damage = .5, money = .5,
  on_death = function(rec) confetti(rec.pos(), 5, {120, 300}) end,
  on_gone = function(rec) if rec.data.rider then N.tiny = N.tiny - 1 end end})
local function let_out(p, level)
  if N.tiny >= 12 then return end
  local r = zombies.spawn("carnival_tiny", p, {level = level, hurry = .32 + rnd() * .2})
  if r then r.data.rider = true N.tiny = N.tiny + 1 N.let_out = (N.let_out or 0) + 1 end
end
zombies.define("carnival_car", {base = "Slow", creature = pack.art("carnival_car"), maps = HERE, chance = .22, min_level = 1, health = .9, speed = 1.35, damage = .9, money = 2,
  on_spawn = function(rec) rec.data.left, rec.data.next = 6, 2.2 end,
  on_tick = function(rec, dt)
    local d = rec.data
    d.next = d.next - dt
    if d.out then
      d.out = d.out - dt
      if d.out <= 0 then d.out = nil local p, y = rec.pos(), yaw_of(rec) p.Z = p.Z - 20 let_out(ahead(p, y, 10, 100), rec.level) R.sound("CoinPickup/CoinPickup_Meta", p, .6, 1.7) fx.burst(ahead(p, y, 10, 70), {preset = "dust", count = 3}) end
    end
    if d.next > 0 or d.left <= 0 then return end
    local p = rec.pos()
    local _, _, far = player_near(p)
    if not far or far > 1500 then d.next = .5 return end
    d.next, d.left, d.out = 2.6, d.left - 1, .28
    creatures.play(rec.creature, "special")
    pop(p, d.left == 5 and "HONK HONK!" or d.left == 0 and "THAT'S ALL!" or ({"AND ANOTHER!", "ONE MORE!", "SCUSE ME!", "HONK!"})[rnd(4)], 28, nil, 60)
  end,
  on_death = function(rec, style)
    local p, y = rec.pos(), yaw_of(rec)
    local n = style == "freeze" and 0 or min(3, rec.data.left or 0)
    pop(p, "EVERYBODY OUT!", 34, nil, 80)
    fx.burst({X = p.X, Y = p.Y, Z = p.Z + 20}, {shape = {"smoke", "puff2"}, colors = {{.25, .24, .27}, {.4, .38, .4}}, count = 9, clump = 3, size = {60, 110}, speed = {60, 200}, up = 1.5, gravity = -80, drag = 2, life = {.9, 1.5}, grow = .8})
    fx.burst(p, {shape = "gear", colors = {{.5, .5, .55}, {.7, .5, .2}}, count = 6, size = {18, 30}, speed = {250, 520}, gravity = 1100, life = {.7, 1.1}, spin = {-600, 600}})
    for i = 1, n do bus.after(.25 + i * .18, function() if zcore.maps.here() == "carnevil" then let_out(ahead(p, y + i * 120, 95), rec.level) end end) end
  end})

---------------------------------------------------------------- the mime
local WALL, WIDE, HITS = 62, 170, 6
local function ripple(p, big) fx.burst(p, {shape = "ripple", color = {.75, .9, 1}, glow = big and 5 or 1.6, count = 1, size = big and 60 or 34, speed = 0, gravity = 0, life = big and .4 or .55, grow = big and 2.4 or 1.4, spin = 0}) end
local function wall_off(rec) rec.data.wall, N.walls[rec] = nil, nil end
local function wall_on(rec) rec.data.wall, rec.data.hits, N.walls[rec] = true, 0, true end
zombies.define("carnival_mime", {base = "Basic", creature = pack.art("carnival_mime"), maps = HERE, chance = .10, min_level = 1, health = 1.2, speed = .9, money = 2,
  on_spawn = function(rec) rec.data.wait, rec.data.tap = 1, 0 end,
  on_tick = function(rec, dt)
    local d = rec.data
    if d.wall then
      local p, y = rec.pos(), yaw_of(rec)
      d.tap = d.tap - dt
      if d.tap <= 0 then d.tap, d.side = .5, -(d.side or 1) ripple(ahead(p, y, WALL, d.side * 24, 22 + rnd(-14, 18))) end
      for _, q in ipairs(danger.players()) do -- and it is a real wall: he shoves you along with it
        local l = q:K2_GetActorLocation()
        local a = rad(y)
        local f, s = (l.X - p.X) * cos(a) + (l.Y - p.Y) * sin(a), (l.Y - p.Y) * cos(a) - (l.X - p.X) * sin(a)
        if f > 20 and f < WALL + 34 and abs(s) < WIDE / 2 then local k = min(WALL + 34 - f, 420 * dt) q:K2_SetActorLocation({X = l.X + cos(a) * k, Y = l.Y + sin(a) * k, Z = l.Z}, true, {}, false) end
      end
    else
      d.wait = d.wait - dt
      if d.wait <= 0 then wall_on(rec) if d.broken then pop(rec.pos(), "...", 34, nil, 40) end end
    end
  end,
  on_death = function(rec) wall_off(rec) end, on_gone = function(rec) wall_off(rec) end})
-- Shots from the front: does the line cross somebody's wall? The game hurts its zombies inside this very call, so while it
-- runs the mime gets far too much health, and right after it he gets his own back.
local safe = {}
local function on_wall(p, yaw)
  local l, a = p:K2_GetActorLocation(), rad(yaw)
  for rec in pairs(N.walls) do if rec.z:IsValid() and not rec.dead and rec.data.wall then
    local q, y = rec.pos(), rad(yaw_of(rec))
    local wx, wy, nx, ny = q.X + cos(y) * WALL, q.Y + sin(y) * WALL, cos(y), sin(y)
    local toward = cos(a) * nx + sin(a) * ny
    if toward < -.15 then
      local t = ((wx - l.X) * nx + (wy - l.Y) * ny) / toward
      local hx, hy = l.X + cos(a) * t, l.Y + sin(a) * t
      local s = (hy - wy) * nx - (hx - wx) * ny
      if t > 0 and t < 1400 and abs(s) < WIDE / 2 then
        local d = rec.data
        local hp = rec.hp()
        if hp then safe[rec] = hp rec.z.ZcoreHealth = 1e7 end
        d.hits, d.total = d.hits + 1, (d.total or 0) + 1
        local at = {X = hx, Y = hy, Z = q.Z + 15}
        ripple(at, true)
        R.sound("CoinPickup/CoinPickup_Meta", at, .5, 2)
        if d.hits >= HITS then
          wall_off(rec)
          d.wait, d.broken = 7, true
          fx.burst({X = wx, Y = wy, Z = q.Z + 20}, {shape = "shard", colors = {{.75, .9, 1}, {.95, 1, 1}}, glow = 2.5, count = 26, clump = 3, size = {18, 44}, speed = {180, 460}, gravity = 900, life = {.6, 1}})
          creatures.play(rec.creature, "special") pop(q, "!!!", 48, nil, 60) R.sound("Interface/Interface_Fail_Meta", at, .8, 1.4)
          N.broken = (N.broken or 0) + 1
        elseif d.hits % 2 == 1 then pop(at, "TINK!", 24, {.75, .9, 1}, 20) end
      end
    end
  end end
end
zcore.hooks.on("/Script/Exodus.PlayerCharacter:Multicast_FireWeapon", function(self, _, r) if next(N.walls) then on_wall(self:get(), r:get().Yaw) end end,
  function() for rec, hp in pairs(safe) do if rec.z:IsValid() and not rec.dead then rec.z.ZcoreHealth = hp end safe[rec] = nil end end)

---------------------------------------------------------------- the strongman
local THROW = .57 * 1.15 -- the moment in his "special" animation when the barbell leaves his hands
zombies.define("carnival_strongman", {base = "Slow", creature = pack.art("carnival_strongman"), maps = HERE, chance = .18, health = 1.25, speed = .95, damage = 1.2, money = 2.5,
  on_spawn = function(rec) rec.data.next = .8 + rnd() end,
  on_tick = function(rec, dt)
    local d = rec.data
    d.next = d.next - dt
    if d.throw then
      d.throw = d.throw - dt
      rec.z.CharacterMovement:StopMovementImmediately() -- he needs both feet for this
      if d.throw <= 0 then
        d.throw = nil
        local p, y = rec.pos(), yaw_of(rec)
        local _, l, far = player_near(p)
        if not l then return end
        local k = min(1, 1250 / max(1, far))
        local to = {X = p.X + (l.X - p.X) * k, Y = p.Y + (l.Y - p.Y) * k, Z = l.Z}
        d.thrown = (d.thrown or 0) + 1
        danger.lob{from = ahead(p, y, 40, 0, 125), to = to, secs = 1.05, height = 300, model = pack.art("map/barbell"), size = .95, spin = 620, radius = 150, damage = 20, by = rec, push = 520, lift = 26, owner = "carnival", on_land = function(at)
          fx.burst({X = at.X, Y = at.Y, Z = at.Z}, {preset = "shock", size = 70}) fx.burst(at, {preset = "dust", count = 9}) R.sound("Grenade/GrenadeBounceMeta", at, 1, .5) zcore.camera.shake(.9, .3)
          pop(at, "CLANG!", 34, nil, 60)
          throw({at = at, radius = 150}, 360, "barbell")
          fx.burst({X = at.X, Y = at.Y, Z = at.Z + 20}, {solid = pack.art("map/barbell"), count = 1, size = .95, speed = {60, 140}, up = 2, gravity = 900, life = 1.3, floor = at.Z + 22, bounce = .3})
        end}
      end
    end
    if d.next > 0 then return end
    local _, l, far = player_near(rec.pos())
    if not l or far < 240 or far > 900 or not danger.turn(rec.pos(), 2.2) then d.next = .4 return end
    d.next, d.throw = 5.5 + rnd() * 2, THROW
    creatures.play(rec.creature, "special")
    if (d.said or 0) < 1 then d.said = 1 pop(rec.pos(), "CATCH!", 32, nil, 110) end
  end,
  on_death = function(rec, style) if whole(style) then bus.after(.2, function() if R.map then local p = rec.data.at or rec.pos() R.sound("Grenade/GrenadeBounceMeta", p, 1, .5) pop(p, "MY FOOT!", 30, nil, 60) end end) end end})

---------------------------------------------------------------- the balloon dog
local PINK = {{.75, .16, .42}, {.95, .35, .62}, {.5, .08, .26}}
zombies.define("carnival_dog", {base = "Fast", creature = pack.art("carnival_dog"), maps = HERE, chance = .22, health = .5, speed = 1.12, damage = .8, money = 1.2,
  on_hit = function(rec) R.sound("CoinPickup/CoinPickup_Meta", rec.pos(), .4, 2.4) end,
  on_bite = function(rec) if rec.age > (rec.data.squeak or 0) then rec.data.squeak = rec.age + 2.5 pop(rec.pos(), "SQUEAK!", 22, {1, .55, .75}, 40) end end,
  on_death = function(rec, style)
    local p = rec.pos()
    fx.burst(p, {shape = {"shard", "drop"}, colors = PINK, count = 12, size = {16, 34}, speed = {240, 560}, gravity = 500, drag = 2, life = {.5, .9}})
    if whole(style) then
      pop(p, "PFFFFFFT", 28, {1, .55, .75}, 60) R.sound("ZombieSpit/ZombieSpit_Launch_Meta", p, .8, 1.8)
      local n = 0
      bus.every(.07, function() n = n + 1 if rec.creature and rec.creature.root:IsValid() and rec.creature.parts[1]:IsValid() then fx.burst(rec.creature.parts[1], {preset = "dust", count = 1, size = {16, 34}, speed = {20, 80}, rank = .5}) end return n < 15 end)
    else pop(p, "POP!", 40, {1, .55, .75}, 60) end
  end})

---------------------------------------------------------------- the sad clown
zombies.define("carnival_sad", {base = "Boomer", creature = pack.art("carnival_sad"), maps = HERE, chance = .45, health = 1, speed = .9, money = 1.6,
  on_spawn = function(rec) rec.data.sob = 1 + rnd() N.sad[rec] = rec.pos() end,
  on_tick = function(rec, dt)
    local d = rec.data
    local p = rec.pos()
    N.sad[rec] = p
    d.sob = d.sob - dt
    if d.sob <= 0 then d.sob = 1.1 + rnd() * .8 local y = yaw_of(rec) for _, s in ipairs({-1, 1}) do fx.burst(ahead(p, y, 26, s * 12, 58), {shape = "drop", colors = {{.35, .65, .95}}, glow = 1.4, count = 2, size = {10, 18}, speed = {60, 140}, up = 1, gravity = 700, life = {.4, .6}, rank = .6}) end end
  end})
-- he bursts when he is shot and when he blows himself up; the second one is no "kill" for the game, so we watch him
local function party(p)
  confetti({X = p.X, Y = p.Y, Z = p.Z + 20}, 48, {320, 900})
  confetti({X = p.X, Y = p.Y, Z = p.Z + 70}, 20, {120, 380})
  pop(p, ({"SURPRISE!", "I FEEL BETTER!", "TA-DAA!"})[rnd(3)], 38, nil, 80)
  R.sound("Applause/Applause_Meta", p, .5, 1.3)
  N.parties = (N.parties or 0) + 1
end
bus.on("tick", function()
  for rec, p in pairs(N.sad) do
    local st = rec.z:IsValid() and rec.z.ZombieState or 0
    if st == 3 or rec.dead then
      N.sad[rec] = nil
      if rec.creature then creatures.die(rec.creature, "explode") end -- nothing is left of him, however he went (and the library does not hear about it when he blows himself up)
      party(p)
    elseif st == 0 then -- gone without a word: he went off, unless he was just too far from everybody
      N.sad[rec] = nil
      local _, _, far = player_near(p)
      if far and far < 700 and R.ready then party(p) end
    end
  end
end)

bus.on("map_leave", function() danger.clear("carnival") end)
bus.on("stop", function() for rec in pairs(N.walls) do if rec.z:IsValid() then wall_off(rec) end end danger.clear("carnival") end)
do local function forget() N.tiny, N.walls, N.sad = 0, {}, {} end bus.on("level", forget) bus.on("map_gone", function(map) if map.def.id == "carnevil" then forget() end end) end
return N
