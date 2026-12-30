-- Pack "freaks". Logic:    python tools/ztest.py run tests/packs/freaks.lua --mode null --start mission --timeout 170 --owner freaks
-- Pictures: python tools/ztest.py run tests/packs/freaks.lua --mode hidden --start mission --timeout 300 --owner freaks
-- Every enemy alone: it appears, does its special move, the move does what it should, it dies, and the pool zombie is normal again.
local NAMES = {"freaks_mower", "freaks_gnome", "freaks_gnome2", "freaks_grill", "freaks_couch", "freaks_baby", "freaks_paperboy", "freaks_vacuum", "freaks_mailbox"}
local rec, log, home, M = nil, {}, nil, nil
local did = setmetatable({}, {__index = function(_, a) return rec and rec.shown and rec.shown[a] end})  -- did.rev: has it played that animation yet? (noted every frame)
local ONLY = nil                                         -- for the pictures: a list of names, nil = all
local function hp() return player().CurrentHealth end
local function heal() player().CurrentHealth = player().MaxHealth end
local function back() player():K2_SetActorLocation(home, false, {}, true) heal() end
local function face(at) local l = player():K2_GetActorLocation() local r = {Pitch = 0, Yaw = math.deg(math.atan(at.Y - l.Y, at.X - l.X)), Roll = 0} player().desiredFacing = r player():K2_SetActorRotation(r, false) end
local function dist() local a, b = rec.pos(), player():K2_GetActorLocation() return math.sqrt((a.X - b.X) ^ 2 + (a.Y - b.Y) ^ 2) end
local function bring(name, d, o) step(function() zc_quiet(true) back() heal() end) wait(.4) step(function() o = o or {} o.level = o.level or 3 rec = zombies.spawn(name, zc_ahead(d or 600, o.side), o) check(rec, name .. " spawns") end) wait_for(function() return rec.z.ZombieState == 2 end, 4, name .. " to climb out") end
local function bury(style)
  step(function() zombies.kill(rec, style or "normal") end) wait(.3)
  step(function() equal(rec.z.ZombieState, 3, rec.type .. " dies") log.at = rec.pos() end) wait(1)
  step(function() local p = rec.pos() check(math.abs(p.X - log.at.X) + math.abs(p.Y - log.at.Y) < 25, rec.type .. " lies still", p.X - log.at.X) end)
  wait_for(function() return rec.gone end, 9, "the body to go back to the pool")
  step(function() local m = rec.z.CharacterMovement equal(m.MaxWalkSpeed, rec.def.normal, rec.type .. " walking speed put back") equal(m.bUseControllerDesiredRotation, true, rec.type .. " turning put back") equal(rec.z.AttackRange > 100, true, rec.type .. " reach put back") end)
end
local function saw(fn, secs, what) wait_for(fn, secs, what) end

step(function()
  local r = zc_load({"freaks"})
  check(next(r.failed) == nil, "pack loads", next(r.failed) and select(2, next(r.failed)))
  M = r.loaded.freaks.freaks
  bus.on("tick", function() for _, q in ipairs(zombies.live) do if q.creature and q.creature.anim then q.shown = q.shown or {} q.shown[q.creature.anim] = true end end end)
  for _, n in ipairs(NAMES) do check(zombies.types[n], n .. " is defined") end
end)
wait_for(function() return bus.in_mission end, 8, "the mission")
step(function() home = player():K2_GetActorLocation() home = {X = home.X, Y = home.Y, Z = home.Z} zc_guns(false) god(false) end)

local KSL, NONE = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary"), {R = 0, G = 0, B = 0, A = 0}
local function stands(x, y, z)                           -- height of what a zombie would stand on there: the map has blocks that only walkers feel
  local h = {}
  return KSL:LineTraceSingleByProfile(player(), {X = x, Y = y, Z = z + 300}, {X = x, Y = y, Z = z - 300}, FName("Pawn"), false, {}, 0, h, true, NONE, NONE, 0) and h.Location.Z or nil
end
step(function()                                        -- the widest open spot around, so that nothing stands in the way
  local D, best, most = zcore.danger, nil, -2000
  for i = 1, T.mode == "null" and 1200 or 0 do
    local at = {X = home.X + math.random(-4500, 4500), Y = home.Y + math.random(-4500, 4500), Z = home.Z + 20}
    local g = D.ground(at)
    if g and math.abs(g - (home.Z - 55)) < 30 then
      at.Z = g + 60
      local free = 1000
      for k = 0, 11 do if free > most then free = math.min(free, (D.wall(at, k * 30, 1000))) end end
      for k = 0, 15 do if free > most then local far = k < 8 and 500 or 1900 local h = D.ground({X = at.X + math.cos(k * .785) * far, Y = at.Y + math.sin(k * .785) * far, Z = at.Z}) if not h or math.abs(h - g) > (k < 8 and 14 or 60) then free = -3000 end end end  -- and not at the edge of the world
      local function walk(x1, y1, x2, y2) return not KSL:LineTraceSingleByProfile(player(), {X = at.X + x1, Y = at.Y + y1, Z = g + 60}, {X = at.X + x2, Y = at.Y + y2, Z = g + 60}, FName("Pawn"), false, {}, 0, {}, true, NONE, NONE, 0) end
      if free > most then                               -- elbow room for the player, and a free lane ahead, where the enemies come from
        for k = 0, 11 do if free > most and not walk(0, 0, math.cos(k * .524) * 130, math.sin(k * .524) * 130) then free = -3000 end end
        for y = -90, 90, 45 do if free > most and not walk(0, y, 900, y) then free = -3000 end end
      end
      if free > 0 then                                  -- the stage itself: flat, nothing invisible on it, and no lamp post in front of the camera
        for x = -300, 450, 150 do for y = -900, 900, 150 do if free > most then local h = stands(at.X + x, at.Y + y, g) if not h or math.abs(h - g) > 20 then free = free - 90 end end end end
        local eye = {X = at.X - 1290, Y = at.Y, Z = g + 430}
        for y = -800, 800, 100 do if free > most then
          local h, to = {}, {X = at.X + 150, Y = at.Y + y, Z = g + 70}
          if KSL:LineTraceSingle(player(), eye, to, 0, false, {}, 0, h, true, NONE, NONE, 0) then free = free - 60 end
        end end
      end
      if free > most then best, most = at, free end
    end
  end
  if best then home = {X = best.X, Y = best.Y, Z = best.Z + 10} end
  if T.mode ~= "null" then home, most = {X = 2123.195, Y = 10927.814, Z = 82.49}, "the big empty lawn" end   -- the best stage of the map for pictures
  note("open spot", {X = home.X, Y = home.Y, Z = home.Z, free = most}) back()
end)
wait(1)

---------------------------------------------------------------- pictures and films
if T.mode ~= "null" then
  wait(1.5)
  local list
  local WIDE = {freaks_mower = 165, freaks_gnome = 112, freaks_gnome2 = 112, freaks_grill = 175, freaks_couch = 175, freaks_baby = 150, freaks_paperboy = 120, freaks_vacuum = 135, freaks_mailbox = 125, normal = 135, player = 330}   -- the game takes back zombies that are more than about 1300 away, so the player stands in the middle
  local function put(a, x, y) a:K2_SetActorLocation({X = home.X + x, Y = home.Y + y, Z = (stands(home.X + x, home.Y + y, home.Z) or home.Z - 60) + a.CapsuleComponent:GetScaledCapsuleHalfHeight() + 3}, false, {}, true) end
  local function turn(a, yaw) a:K2_SetActorRotation({Pitch = 0, Yaw = yaw, Roll = 0}, false) end
  local function hold(anims)                             -- each in its place, facing the camera
    local sum = 0 for _, w in pairs(WIDE) do sum = sum + w end
    local y = -sum / 2
    local function next_y(n) local m = y + WIDE[n] / 2 y = y + WIDE[n] return m end
    for i, q in ipairs(list) do
      put(q.z, 150, next_y(q.type)) turn(q.z, 180)
      q.data.act = function(r3) M.pace(r3, 0) M.steer(r3, 180) return false end creatures_play(q, anims)
      if i == 5 then
        local m = log.normal.CharacterMovement m.MaxWalkSpeed = 0 m.bUseControllerDesiredRotation = false put(log.normal, 150, next_y("normal")) turn(log.normal, 180)
        put(player(), 150, next_y("player")) player().desiredFacing = {Pitch = 0, Yaw = 180, Roll = 0} turn(player(), 180)
      end
    end
  end
  local function stand(anims)                            -- a row of all of them, a normal zombie and the player
    step(function() zc_quiet(true) back() god(true) list = {} end) wait(.5)
    step(function()
      for i, n in ipairs(NAMES) do
        local r2 = zombies.spawn(n, zc_ahead(150, -825 + 150 * i), {level = 1, alone = true, hide = false})
        if r2 then list[#list+1] = r2 end
      end
      zombies.natural = false log.normal = free_zombie(UEHelpers.GetGameModeBase().BasicZombies) log.normal:Spawn(zc_ahead(150, 675), player(), .1, 1, false) zombies.natural = true
    end)
    wait(1.6) step(function() hold() end) wait(3.2) step(function() hold(anims) local c = 0 for _, q in ipairs(list) do if not q.gone then c = c + 1 end end equal(c, #NAMES, "all of them stand in the row") end) wait(.4)
  end
  function creatures_play(q, a) if a then zcore.creatures.play(q.creature, a) end end
  if not ONLY then
    stand("walk")
    step(function() hud(false) look({X = home.X + 150, Y = home.Y, Z = home.Z}, {dist = 1640, yaw = 0, pitch = 16, fov = 62}) end) shot("lineup_front")
    step(function() look({X = home.X + 150, Y = home.Y, Z = home.Z}, {dist = 1640, yaw = 0, pitch = 48, fov = 62}) end) shot("lineup_high")
    step(function() look({X = home.X + 150, Y = home.Y - 480, Z = home.Z + 10}, {dist = 940, yaw = 12, pitch = 16, fov = 48}) end) shot("close_left")
    step(function() look({X = home.X + 150, Y = home.Y + 420, Z = home.Z + 10}, {dist = 940, yaw = -12, pitch = 16, fov = 48}) end) shot("close_right")
    step(function() look_normal() player():K2_SetActorLocation({X = home.X - 130, Y = home.Y, Z = home.Z}, false, {}, true) end) wait(.8) shot("lineup_game_camera")
    step(function() hud(true) for _, q in ipairs(list) do q.data.act = nil end local m = log.normal.CharacterMovement m.MaxWalkSpeed = 500 m.bUseControllerDesiredRotation = true end)
  end
  if not ONLY then                                       -- the other ways to die: everybody at once
    for _, style in ipairs({"burn", "freeze", "explode"}) do
      stand("walk")
      step(function() hud(false) look({X = home.X + 150, Y = home.Y, Z = home.Z}, {dist = 1650, yaw = 0, pitch = 30, fov = 58}) bus.after(.7, function() for _, q in ipairs(list) do if not q.dead then zombies.kill(q, style) end end zombies.kill({z = log.normal}, style) end) end)   -- the normal zombie too, to compare
      clip("all_" .. style, 3.4)
      step(function() hud(true) look_normal() end)
    end
  end
  local SPECIAL = {freaks_mower = {"rev", "charge", "stall"}, freaks_grill = {"spit"}, freaks_couch = {"zap"}, freaks_baby = {"bomb"}, freaks_paperboy = {"throw"}, freaks_vacuum = {"suck"}, freaks_mailbox = {"aim", "leap", "stuck"}, freaks_gnome = {"idle"}}
  for _, n in ipairs(ONLY or {"freaks_mower", "freaks_gnome", "freaks_grill", "freaks_couch", "freaks_baby", "freaks_paperboy", "freaks_vacuum", "freaks_mailbox"}) do
    local short = n:gsub("freaks_", "")
    -- a real fight in the normal camera: it comes from the left, the player waits and then runs
    bring(n, 90, {side = -470, hide = n == "freaks_mailbox" and false or nil})
    step(function() look_normal() hud(true) god(true) rec.data.cool = .8 bus.after(3.6, function() run_about(true, 7, .7) end) end)
    clip(short .. "_fight", 8)
    step(function() run_about(false) end)
    bring(n, 60, {side = -260, hide = false, alone = true})   -- the death: right beside the player, in the middle of the picture
    step(function() god(true) local q = rec q.data.act = function(r3) M.pace(r3, 0) return false end end) wait(3.4)                   -- until the rubble it climbed out of has sunk away
    step(function() local q = rec bus.after(.6, function() if not q.dead then zombies.kill(q) end end) end)
    clip(short .. "_death", 3.2)
    step(function() check(rec.dead, short .. " dies in the picture") end)
    -- close up: every animation, one after the other
    bring(n, 260, {hide = false, alone = true})
    step(function()
      hud(false) player():K2_SetActorLocation({X = home.X - 250, Y = home.Y, Z = home.Z}, false, {}, true)
      local q = rec
      q.data.act = function(r3) M.pace(r3, 0) M.steer(r3, 200) return false end
      local at = q.pos() look({X = at.X, Y = at.Y, Z = at.Z + 22}, {dist = 520, yaw = 8, pitch = 24, fov = 42})
      local order, at = {"walk", "attack", "hurt"}, 0
      for _, a in ipairs(SPECIAL[n]) do order[#order+1] = a end
      for _, a in ipairs(order) do
        local secs = q.creature.d.anims[a].secs
        bus.after(at, function() if not q.gone then zcore.creatures.play(q.creature, a) end end)
        at = at + math.max(secs, a == "walk" and 1.4 or a == "charge" and .8 or a == "suck" and 1.4 or a == "aim" and .6 or 0) + .1
      end
      bus.after(at, function() if not q.dead then zombies.kill(q) end end)
      log.film = at + 2
    end)
    shot(short .. "_close")
    step(function() clip(short .. "_animations", log.film - .5) end)
    step(function() look_normal() end)
  end
  step(function() local e = {} for k2, n2 in pairs(bus.errors) do e[#e+1] = k2 .. " x" .. n2 end note("errors", table.concat(e, "\n")) equal(#e, 0, "no errors") end)
  return
end

-- how fast do the player and the game's own zombies run?
step(function() zombies.natural = false log.v = {} log.s = {} zcore.hooks.on("/Script/Exodus.ZombieCharacter:Spawn", function(self, _, _, k, l) local z = self:get() log.s[#log.s+1] = z.ZombieType .. ": share " .. string.format("%.3f", k:get()) .. " level " .. l:get() .. " curve " .. string.format("%.3f", z.SpeedCurve:GetFloatValue(l:get())) end) log.id = bus.every(.5, function() for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 2 and not z.Attacking then local v = z:GetVelocity() local n = math.floor(math.sqrt(v.X ^ 2 + v.Y ^ 2)) if n > 40 then log.v[#log.v+1] = z.ZombieType .. ":" .. n end end end end) god(true) run_about(true, 8, 1) end)
wait(9)
step(function() local v = player():GetVelocity() note("player speed", math.sqrt(v.X ^ 2 + v.Y ^ 2)) note("natural spawns", table.concat(log.s, " | ")) note("natural speeds", table.concat(log.v, " ")) log.id.off() run_about(false) god(false) zombies.natural = true end)
step(function()
  local missing = {}
  for n in io.open(zcore.root .. "/packs/freaks/pack.lua"):read("a"):gmatch('sound%("([%w_]+)"') do
    local f for _, c in ipairs({"MetaSoundSource", "SoundWave"}) do for _, q in ipairs(FindAllOf(c) or {}) do if q:GetFName():ToString() == n then f = q end end end
    if not f then missing[#missing+1] = n end
  end
  equal(table.concat(missing, " "), "", "every sound exists in the game")
end)

-- every one of them walks at the speed that the pack chose, whatever share the library or the game hands out at the spawn
step(function() log.said = {} end)
for g = 0, 2 do                                          -- three at a time, in the lane that is known to be free
  step(function() zc_quiet(true) back() god(true) log.walk = {} end) wait(.4)
  step(function() zombies.natural = false
    for i = 1, 3 do local r2 = zombies.spawn(NAMES[g * 3 + i], zc_ahead(760, -180 + 90 * i), {level = 3, alone = true, hide = false}) if r2 then log.walk[#log.walk+1] = {r = r2, v = {}} r2.data.cool = 99 end end
    zombies.natural = true equal(#log.walk, 3, "three for the speed test") end)
  wait(1.7)
  step(function() log.id = bus.on("tick", function() player():K2_SetActorRotation({Pitch = 0, Yaw = 180, Roll = 0}, false) player().desiredFacing = {Pitch = 0, Yaw = 180, Roll = 0}
    for _, e in ipairs(log.walk) do e.r.data.cool = 99 if e.r.z.ZombieState == 2 then local v = e.r.z:GetVelocity() e.v[#e.v+1] = math.sqrt(v.X ^ 2 + v.Y ^ 2) end end end) end)
  wait(1)
  step(function() log.id.off()
    for _, e in ipairs(log.walk) do table.sort(e.v) local m = e.v[math.max(1, math.ceil(#e.v * .8))] or 0 log.said[#log.said+1] = string.format("%s %.0f of %.0f", e.r.type:sub(8), m, e.r.walk) near(m, e.r.walk, e.r.walk * .08 + 2, e.r.type .. " walks at its own speed") end end)
end
step(function() note("walking speeds", table.concat(log.said, ", ")) zc_quiet(true) god(false) end)
wait(.5)

-- spending shows "- $28", earning still "+ $28"
local function tally() for _, w in ipairs(FindAllOf("WBP_FullScreenCanvas_C") or {}) do if w:IsValid() and w:IsInViewport() then return w.MoneyTalley:GetText():ToString() end end end
wait(3)
step(function() zcore.money.add(200) log.t1 = tally() end) wait(5)
step(function() zcore.money.spend(28) log.t2 = tally() end) wait(.3) step(function() log.t3 = tally() zcore.money.spend(28) end) wait(.3)
step(function() log.t4 = tally() equal(log.t1, "+ $200", "earning reads") equal(log.t2, "- $28", "spending reads") equal(log.t3, "- $28", "and stays so") equal(log.t4, "- $56", "adds up") zcore.money.spend(144) end)

-- Lawn Mauler: charges straight, hits the player once, mows down a zombie in the way, stalls
local other
step(function() zombies.natural = false zc_quiet(true) end) wait(.4)
step(function() other = free_zombie(UEHelpers.GetGameModeBase().BasicZombies) other:Spawn(zc_ahead(420), player(), .12, 3, false) zombies.natural = true rec = zombies.spawn("freaks_mower", zc_ahead(760), {level = 3}) check(rec, "freaks_mower spawns") end)
wait_for(function() return rec.z.ZombieState == 2 and other.ZombieState == 2 end, 4, "both to climb out")
step(function() rec.data.cool = 0 end)
saw(function() return did.rev end, 4, "mower revs")
saw(function() return did.charge end, 3, "mower charges")
step(function() log.hp = hp() log.top = 0 log.id = bus.on("tick", function() local v = rec.z:GetVelocity() log.top = math.max(log.top, math.sqrt(v.X ^ 2 + v.Y ^ 2)) local a, b = rec.pos(), player():K2_GetActorLocation() log.path = (log.path or '') .. string.format(' %.0f/%.0f', math.sqrt((a.X - b.X) ^ 2 + (a.Y - b.Y) ^ 2), math.sqrt(v.X ^ 2 + v.Y ^ 2)) end) end)
saw(function() return did.stall end, 3, "mower stalls")
step(function() log.id.off() note("mower", {path = log.path, top = log.top, lost = log.hp - hp(), other = other.ZombieState, mowed = M.mowed}) equal(M.mowed, 1, "mower mows down the zombie in its way") check(log.top > 1000, "mower is fast", log.top) check(hp() < log.hp, "mower hits the player", log.hp - hp()) end)
saw(function() return not rec.data.act end, 4, "mower gets going again")
bury("normal")

-- Gnomes: three of them; still while watched, running when not
bring("freaks_gnome", 700)
wait(.6)
step(function() local n = 0 for _, r in ipairs(zombies.live) do if r.type:find("gnome") then n = n + 1 end end equal(n, 3, "a flock of three") face(rec.pos()) end)
wait(.5)
step(function() log.d = dist() log.seen, log.still, log.sneaked = 0, 0, 0   -- the mouse of the test game sometimes turns the player away: only what happens in full view counts
  log.id = bus.on("tick", function(dt) local a, l = rec.pos(), player():K2_GetActorLocation() local v = rec.z:GetVelocity()
    local aside = math.abs((math.deg(math.atan(a.Y - l.Y, a.X - l.X)) - player():K2_GetActorRotation().Yaw + 540) % 360 - 180)
    log.seen = aside < 48 and log.seen + dt or 0
    if log.seen > .2 then if math.sqrt(v.X ^ 2 + v.Y ^ 2) > 5 then log.sneaked = log.sneaked + 1 elseif rec.creature.anim == "idle" then log.still = log.still + 1 end
    elseif log.seen == 0 then                              -- so do not fight the mouse: put the gnome where the player is looking
      local yaw = math.rad(player():K2_GetActorRotation().Yaw) local x, y = l.X + math.cos(yaw) * 430, l.Y + math.sin(yaw) * 430
      rec.z:K2_SetActorLocation({X = x, Y = y, Z = (stands(x, y, home.Z) or home.Z - 60) + rec.z.CapsuleComponent:GetScaledCapsuleHalfHeight() + 3}, false, {}, true) end end) end) wait(1.8)
step(function() note("gnome in full view", {still_frames = log.still, moving_frames = log.sneaked}) equal(log.sneaked, 0, "gnome stands still while watched") check(log.still > 8, "gnome looks like a statue", log.still) log.d = dist() log.id.off() local a = rec.pos() local l = player():K2_GetActorLocation() log.away = {X = 2 * l.X - a.X, Y = 2 * l.Y - a.Y, Z = l.Z} log.y = {} log.id = bus.on("tick", function() log.y[#log.y+1] = math.floor(player():K2_GetActorRotation().Yaw) face(log.away) end) end)
wait_for(function() return dist() < log.d - 170 end, 8, "gnome to run while nobody looks")  -- the mouse of the test game sometimes turns the player back
step(function() note("gnome", {yaws = table.concat(log.y, " "):sub(1, 200), max = rec.z.CharacterMovement.MaxWalkSpeed, look = rec.data.look, state = rec.z.ZombieState, v = rec.z:GetVelocity().X, live = #zombies.live}) check(dist() < log.d - 170, "gnome runs when nobody looks", log.d - dist()) log.id.off() end)
bury("explode")

-- Grill Sergeant: three sausages, and one hits a player who does not move
bring("freaks_grill", 600)
step(function() rec.data.cool = 0 log.hp = hp() log.n = 0 end)
saw(function() return did.spit end, 4, "grill spits")
saw(function() local n = 0 for _, h in ipairs(zcore.danger.live) do if h.parts[1] and h.t < 2 then n = n + 1 end end log.n = math.max(log.n, n) return hp() < log.hp end, 4, "a sausage hits")
step(function() note("grill", {things = log.n, lost = log.hp - hp()}) end)
bury("burn")

-- Couch Potato: pause
bring("freaks_couch", 600, {level = 4})
step(function() rec.data.cool = 0 end)
saw(function() return did.zap end, 4, "couch aims the remote")
saw(function() return #M.paused == 1 end, 3, "player is on pause")
step(function() log.on, log.off, log.ton, log.toff, log.q = 0, 0, 0, 0, nil run_about(true, 30, 1)
  log.id = bus.on("tick", function(dt) local l = player():K2_GetActorLocation() if log.q then local n = math.sqrt((l.X - log.q.X) ^ 2 + (l.Y - log.q.Y) ^ 2) if #M.paused > 0 then log.on, log.ton = log.on + n, log.ton + dt else log.off, log.toff = log.off + n, log.toff + dt end end log.q = {X = l.X, Y = l.Y} end) end)
wait(2.6)
step(function() log.id.off() run_about(false) note("pause", {paused_speed = log.on / math.max(log.ton, .01), normal_speed = log.off / math.max(log.toff, .01), secs = log.ton}) check(log.on / math.max(log.ton, .01) < log.off / math.max(log.toff, .01) * .65, "a paused player is slowed right down", log.on / math.max(log.ton, .01)) check(log.off / math.max(log.toff, .01) > 200, "and runs again afterwards", log.off) equal(#M.paused, 0, "pause is over") end)
bury("freeze")

-- Baby Boomer: diaper and cloud
bring("freaks_baby", 550)
step(function() rec.data.cool = 0 log.hp = hp() end)
saw(function() return did.bomb end, 5, "baby throws")
saw(function() return hp() < log.hp end, 4, "the cloud hurts")
wait(1.5)
step(function() note("baby lost", log.hp - hp()) end)
bury("normal")

-- Paperboy: rides around the player and throws
bring("freaks_paperboy", 650)
step(function() log.min, log.max, log.sum, log.last, log.threw = 9e9, 0, 0, nil, 0 log.v = {} rec.data.cool = 2
  log.id = bus.on("tick", function() if rec.dead then return end local a, l = rec.pos(), player():K2_GetActorLocation() local w = math.deg(math.atan(a.Y - l.Y, a.X - l.X)) if log.last then log.sum = log.sum + math.abs((w - log.last + 540) % 360 - 180) end log.last = w local d = dist() log.min, log.max = math.min(log.min, d), math.max(log.max, d) if rec.creature.anim == "throw" and not log.was then log.threw = log.threw + 1 end log.was = rec.creature.anim == "throw" end) end)
wait(8)
step(function() log.id.off() note("paperboy", {min = log.min, max = log.max, turned = log.sum, threw = log.threw, lost = 250 - hp(), side = rec.data.side}) check(log.sum > 150, "paperboy circles", log.sum) check(log.threw >= 1, "paperboy throws", log.threw) check(log.max < 1300, "paperboy stays near", log.max) end)
bury("normal")

-- Dust in Peace: takes money, pulls, gives back double
local cash
bring("freaks_vacuum", 420)
step(function() cash = zcore.money.get() zcore.money.add(1000) rec.data.cool = 0
  log.found, log.had = 0, zcore.money.get()                 -- bills from the fights before may lie around: what the wallet gains now is a find, not the vacuum
  log.watch = bus.on("tick", function() local n = zcore.money.get() if n > log.had then log.found = log.found + n - log.had end log.had = n end)
  log.p = player():K2_GetActorLocation() log.p = {X = log.p.X, Y = log.p.Y} end)
saw(function() return did.suck end, 4, "vacuum sucks")
wait(2.8)
step(function() local l = player():K2_GetActorLocation() log.pull = math.sqrt((l.X - log.p.X) ^ 2 + (l.Y - log.p.Y) ^ 2) log.loot = rec.data.loot note("vacuum", {loot = log.loot, pulled = log.pull, fat = rec.data.fat}) check((log.loot or 0) > 50, "vacuum takes money", log.loot) log.watch.off() note("bills picked up meanwhile", log.found) equal(zcore.money.get() - log.found, cash + 1000 - (log.loot or 0), "the money is gone from the wallet") check(log.pull > 100, "vacuum pulls", log.pull) end)
step(function() log.loot = rec.data.loot or 0 log.cash = zcore.money.get() end)
bury("volley")
step(function() check(zcore.money.get() - log.cash >= log.loot * 2, "you get it back double", zcore.money.get() - log.cash) zcore.money.spend(zcore.money.get() - cash) end)

-- Chain Letter: hides, wakes up, leaps, gets stuck
bring("freaks_mailbox", 700, {hide = true})
wait(.5)
step(function() log.d = dist() equal(rec.creature.anim, "idle", "mailbox plays innocent") end) wait(.6)
step(function() near(dist(), log.d, 4, "mailbox does not move") local a = rec.pos() player():K2_SetActorLocation({X = a.X - 400, Y = a.Y, Z = home.Z}, false, {}, true) end)
saw(function() return not rec.data.hidden end, 2, "mailbox wakes up")
step(function() log.hp = hp() end)
saw(function() return did.leap end, 6, "mailbox leaps")
saw(function() return did.stuck end, 3, "mailbox is stuck")
step(function() note("mailbox", {lost = log.hp - hp(), landed = dist()}) check(hp() < log.hp, "mailbox lands on the player", log.hp - hp()) end)
bury("axe")

step(function() local e = {} for k, n in pairs(bus.errors) do e[#e+1] = k .. " x" .. n end note("errors", table.concat(e, "\n")) equal(#e, 0, "no errors") equal(#zombies.live, 0, "nobody left") end)
