-- The black market, without pictures: buying, carrying, using, cooldown, every gadget against real zombies, trinkets, pets, saving, cleaning up.
-- Run with --mode null --start mission --timeout 330      (pictures: market_clips.lua, town and Golden Ticket: market_town.lua)
local M, S, gear, money, save, m, g0, list, before
local function up(pool, at, lvl) local f = free_zombie(UEHelpers.GetGameModeBase()[pool]) if not f then return end f:Spawn(at, player(), 1, lvl or 5, false) return f end
local function me() return player():K2_GetActorLocation() end
-- a crowd of n in a ring around the player (or ahead of them)
local function crowd(n, far, spread) step(function()
  list = {}
  local p = me()
  local _, look = gear.me()
  for i = 1, n do
    local a = spread and math.rad(look) + (i / n - .5) * spread or i / n * 2 * math.pi
    local z = up(i % 4 == 0 and "FastZombies" or "BasicZombies", {X = p.X + math.cos(a) * far, Y = p.Y + math.sin(a) * far, Z = p.Z + 10})
    if z then list[#list+1] = z end
  end
end) wait_for(function() if #list == 0 then return true end for _, z in ipairs(list) do if z.ZombieState == 1 then return false end end return true end, 6, "zombies to climb out")
step(function() before = {} for i, z in ipairs(list) do local q = z:K2_GetActorLocation() before[i] = {hp = z.ZcoreHealth, x = q.X, y = q.Y} end end) end
local function result() -- lost health in ordinary zombies, dead
  local lost, dead = 0, 0
  for i, z in ipairs(list) do if z.ZombieState ~= 2 then dead = dead + 1 lost = lost + before[i].hp else lost = lost + before[i].hp - z.ZcoreHealth end end
  return lost / gear.unit(), dead
end
local function home() step(function() for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 2 or z.ZombieState == 1 then z:ReturnToPool() end end if PLACE then player():K2_SetActorLocation({X = PLACE.X, Y = PLACE.Y, Z = PLACE.Z + 55}, false, {}, true) end end) wait(.4) end
step(function() local r = zc_load({"market"}) equal(#r.failed, 0, "the pack loads") for _, f in ipairs(r.failed) do note("failed", f) end
  M = zcore.market S, gear, money, save = M.S, zcore.gear, zcore.money, zcore.save god(true) end) wait(1.2)
step(function() zc_quiet(true) zc_guns(false) if money.get() < 900000 then money.add(900000) end end) wait(.5)
step(function()                                            -- a wide flat place on the ground, so that the crowds stand where the test puts them
  local best, far = nil, 0
  for i = 1, 60 do
    local k = zcore.missions.spot{min = 0, max = 7000, clear = 200}
    if k and k.Z < 40 then local least = 900 for a = 0, 330, 30 do least = math.min(least, (gear.wall({X = k.X, Y = k.Y, Z = k.Z + 50}, a, 900))) end if least > far then best, far = k, least end end
  end
  note("place", {best, far, me().Z})
  PLACE = best
end) wait(1)

-- buying in the menu
step(function() g0 = money.get() m = M.open() equal(m.items[1].label, "Leaf Me Alone 3000", "first on the shelf") m.pick() end) wait(.2)
step(function() equal(g0 - money.get(), 12000, "price taken") equal(M.level("blower"), 1, "level 1") equal(S.slot1, "blower", "goes into pocket 1") g0 = money.get() m.pick() end) wait(.2)
step(function() equal(g0 - money.get(), 18000, "upgrade price") equal(M.level("blower"), 2, "level 2") m.pick() equal(M.level("blower"), 3, "level 3") equal(m.items[1].price, nil, "nothing more to buy")
  m.at = 2 m.draw() m.pick() equal(S.slot2, "boombox", "the second gadget goes into pocket 2") M.carry("boombox", 1) equal(S.slot1, "boombox", "moved to pocket 1") equal(S.slot2, "blower", "they swap") M.carry("blower", 1)
  local n = 0 for _, k in ipairs({"gadgets", "trinkets", "pets", "glory"}) do n = n + #M.items[k]() end note("things for sale", n)
  m.set_tab(2) m.pick() equal(S.trinket.shoes, true, "clown shoes bought") equal(S.worn1, "shoes", "and put on") m.pick() equal(S.worn1, "", "and taken off")
  m.set_tab(3) m.set_tab(4) check(m.items[2].locked, "retirement is locked at first") g0 = money.get() m.at = 2 m.draw() m.pick() equal(money.get(), g0, "locked costs nothing") m.close() end)
wait(.4)
-- using, cooldown
step(function() local u = S.uses M.fire(1) equal(S.uses, u + 1, "it goes off") M.fire(1) equal(S.uses, u + 1, "not again while it cools down") check(M.left("blower") > 25, "cooldown", M.left("blower")) equal(#M.runs, 1, "one at work") M.stop_all() end) wait(.3)
step(function() equal(gear.count().props, 0, "nothing left standing") M.ready_at = {} end)

-- every gadget at level 1 against a crowd: {id, seconds, zombies, how far, spread, check}
local seen
local function try(id, secs, n, far, spread, fn, level)
  home() crowd(n, far, spread)
  step(function() seen = {hold = 0, lift = 0, min = 1e9, still = 0, cash = money.get(), hp = player().CurrentHealth, at = me(), t = 0}
    local ok = M.use(id, level or 1) check(ok, id .. ": goes off")
    local r = M.runs[#M.runs]
    seen.h = bus.on("tick", function(dt) seen.t = seen.t + dt local c = 0
      if id == "beans" and not seen.put and seen.t > .8 and r and r.to then seen.put = true  -- four of them wait where the can comes down (the crowd walks around, so its place is luck)
        for i = 1, 4 do local z = list[i] if z and z.ZombieState == 2 then z:K2_SetActorLocation({X = r.to.X + 140 * math.cos(i * 1.57), Y = r.to.Y + 140 * math.sin(i * 1.57), Z = r.to.Z + 5}, false, {}, true) end end end for _, z in ipairs(list) do if z.ZombieState == 2 then local v = z:GetVelocity() if v.X * v.X + v.Y * v.Y < 25 then c = c + 1 end end end seen.still = math.max(seen.still, c)
      local hp = player().CurrentHealth if hp < (seen.last or hp) - .5 then seen.drops = seen.drops or {} seen.drops[#seen.drops+1] = string.format("%.2fs -%.1f runs %d state %s", seen.t, seen.last - hp, #M.runs, tostring(player().IsDead)) end seen.last = hp
      local h = 0 for _, e in ipairs(gear.held) do if e.hold then h = h + 1 seen.lift = math.max(seen.lift, e.hold.lift) end end seen.hold = math.max(seen.hold, h) end) end)
  wait_for(function() return #M.runs == 0 end, secs, id .. " to finish") wait(.9)
  step(function() seen.h.off() local lost, dead = result() note(id .. (level and " L" .. level or ""), string.format("%.1fs, %d zombies, lost %.1f, dead %d, held %d, lift %.0f, still %d, cash %d", seen.t, #list, lost, dead, seen.hold, seen.lift, seen.still, money.get() - seen.cash))
    fn(lost, dead) equal(gear.count().props, 0, id .. ": tidied up") equal(gear.count().held, 0, id .. ": lets go of everybody") end)
end
try("blower", 14, 9, 480, 1.2, function(lost) check(lost > 1, "blower: hurts", lost) check(seen.hold > 3, "blower: blows them away", seen.hold) end)
try("boombox", 10, 9, 520, nil, function(lost, dead) check(seen.hold >= 7, "boombox: they dance", seen.hold) check(lost > 4, "boombox: the drop hurts", lost) end)
try("gnome", 16, 8, 330, nil, function(lost) check(seen.still >= 3, "gnome: frozen stiff", seen.still) check(lost > 1, "gnome: hurts", lost) end)
try("cow", 9, 10, 520, nil, function(lost, dead) check(dead >= 3, "cows: sit on people", dead) end)
try("mower", 9, 10, 420, 1.6, function(lost, dead) check(dead >= 1, "mower: cuts", dead) end)
try("beans", 5, 8, 700, 1, function(lost) local q = me() local d = math.sqrt((q.X - seen.at.X) ^ 2 + (q.Y - seen.at.Y) ^ 2) check(d > 280, "beans: the player flew", d) check(math.abs(q.Z - seen.at.Z) < 40, "beans: and landed", q.Z) equal(player().CharacterMovement.MovementMode, 1, "beans: walks again") check(lost > .5, "beans: the landing hurts", lost) end)
try("jar", 14, 10, 560, 1, function(lost, dead) check(seen.lift > 60, "tornado: picks them up", seen.lift) check(lost > 3, "tornado: hurts", lost) end)
try("disco", 12, 9, 450, nil, function(lost, dead) check(lost > 3, "disco: lasers", lost) check(seen.hold >= 4, "disco: dazzled", seen.hold) end)
try("magnet", 12, 9, 520, nil, function(lost) check(money.get() - seen.cash >= 9 * 15, "magnet: pays", money.get() - seen.cash) check(lost > 1, "magnet: hurts", lost) end)
step(function() god(false) end)
try("gum", 9, 9, 380, nil, function(lost) note("bubble drops", seen.drops) check(player().CurrentHealth >= seen.hp - .5, "bubble: no bite counts", {player().CurrentHealth, seen.hp}) check(lost > 2, "bubble: bounce and pop", lost) end)
step(function() god(true) end)
try("bowling", 8, 9, 520, .35, function(lost, dead) check(dead >= 2, "bowling: knocks them down", dead) end)
try("pinata", 10, 10, 560, nil, function(lost, dead) check(seen.hold >= 7, "pinata: they all come", seen.hold) check(dead >= 4, "pinata: surprise", dead) end)
try("moon", 10, 12, 700, nil, function(lost, dead) equal(dead, #list, "the Moon: everybody") end)
try("cow", 11, 12, 520, nil, function(lost, dead) check(dead >= 5, "cows at level 3 with a piano", dead) end, 3)
try("mower", 13, 12, 420, 1.6, function(lost, dead) check(dead >= 3, "two mowers at level 3", dead) end, 3)

-- a zombie that was held is a normal zombie again
home() crowd(4, 400)
step(function() local e = gear.near(me(), 900)[1] seen = {z = e.z, e = e} seen.a, seen.r = e.z.CharacterMovement.MaxAcceleration, e.z.AttackRange gear.push(e, me(), 700, {up = 500}) check(e.hold, "held") equal(e.z.AttackRange, 0, "cannot bite") end) wait(1.4)
step(function() equal(seen.z.CharacterMovement.MaxAcceleration, seen.a, "acceleration back") equal(seen.z.AttackRange, seen.r, "reach back") check(seen.z.TurnSpeed > 10, "turning back", seen.z.TurnSpeed) near(seen.z.Mesh.RelativeLocation.Z, -49, 12, "feet on the ground") end)

-- trinkets
home()
step(function() local p = player() god(false) M.take_off() S.trinket = S.trinket seen = {hp = p.MaxHealth, walk = p.CharacterMovement.MaxWalkSpeed} M.wear("heart", 1) M.wear("shoes", 2) near(M.factor("speed"), 1.2 * .9, .001, "factors multiply") near(M.factor("hurt"), 1.25, .001, "bites hurt more") bus.emit("market_test") end)
wait(.3) step(function() near(player().CharacterMovement.MaxWalkSpeed, seen.walk * 1.08, 1, "faster") M.wear("", 1) M.wear("", 2) end) wait(.3) step(function() near(player().CharacterMovement.MaxWalkSpeed, seen.walk, 1, "and normal again") end)
crowd(3, 500)
local function bite(n) local z = list[1] z.CurrentTarget = player() local h = player().CurrentHealth z:Multicast_DamageMyTarget(n) return h - player().CurrentHealth end
step(function() player().CurrentHealth = player().MaxHealth local a = bite(20) player().CurrentHealth = player().MaxHealth M.wear("shoes", 1) local b = bite(20) note("bite of 20", {a, b}) near(b, a * 1.25, .5, "clown shoes: 25% more pain") M.wear("", 1) end) wait(1)
step(function() player().CurrentHealth = player().MaxHealth M.wear("pig", 1) seen.cash = money.get() bite(10) check(money.get() < seen.cash, "piggy bank: bites cost money", seen.cash - money.get()) M.wear("cactus", 1) seen.hp1 = list[1].ZcoreHealth list[1]:K2_SetActorLocation({X = me().X + 90, Y = me().Y, Z = me().Z}, false, {}, true) bite(10) end) wait(.3)
step(function() check(list[1].ZombieState ~= 2 or list[1].ZcoreHealth < seen.hp1, "cactus: bites back") M.wear("nugget", 1) player().CurrentHealth = 5 bite(80) check(not player().IsDead, "nugget: not dead") end) wait(.4)
step(function() check(player().CurrentHealth > 60, "nugget: back on your feet", player().CurrentHealth) M.wear("", 1) god(true) end)

-- pets
for _, id in ipairs({"stabby", "goose"}) do
  home() crowd(7, 520)
  step(function() S.walk = id S.pet[id] = 2 seen = {k = S.petkills} check(M.pet_arrive(), id .. " arrives") end) wait(9)
  step(function() local lost, dead = result() note(id, string.format("lost %.1f, dead %d", lost, dead)) check(S.petkills > seen.k, id .. " kills", S.petkills - seen.k) local p = M.pet_now() local q = me() note(id .. " is", {p.x - q.X, p.y - q.Y, p.z}) M.pet_leave() end)
end
-- somebody who stands still just out of the knife's reach (biting the player, say) must not be ignored
local GAP = {stabby = 114, goose = 137}
for _, id in ipairs({"stabby", "goose"}) do
  home() crowd(1, 260)
  step(function() S.walk = id S.pet[id] = 1 M.pet_arrive() local p, z = M.pet_now(), list[1] seen = {t = 0}
    seen.h = bus.on("tick", function(dt) seen.t = seen.t + dt if not z or z.ZombieState ~= 2 then return end
      z.CharacterMovement:StopMovementImmediately() z.CharacterMovement.MaxWalkSpeed = 0
      if seen.t < 1 then local q = z:K2_GetActorLocation() p.x, p.y, p.v, p.wait = q.X + GAP[id], q.Y, 0, .2 end end) end)
  wait(4)
  step(function() seen.h.off() local lost = result() check(lost > .3, id .. ": goes for a zombie that stands just out of reach", lost) M.pet_leave() end)
end
step(function() equal(gear.count().puppets, 0, "pets gone") S.walk = "" end)

-- saving
step(function() S.slot1, S.slot2 = "gnome", "cow" save.now() local d = dofile(save.file) equal(d.market.gadget.blower, 3, "level saved") equal(d.market.slot1, "gnome", "pocket saved") equal(d.market.trinket.shoes, true, "trinket saved") check(d.market.kills > 20, "kills saved", d.market.kills) end)

-- Rigor Morty's jobs count what the gadgets do
step(function() S.gadget.cow, S.gadget.mower = 3, 2 local n = 0 for _, id in ipairs(zcore.missions.available()) do if zcore.missions.jobs[id].giver == "rigor" then n = n + 1 end end check(n >= 4, "his notes are on the board", n)
  check(zcore.missions.take("market_moo"), "take the cow job") check(zcore.missions.take("market_field_test"), "take the test job") check(zcore.missions.take("market_demo"), "take the demo job") end) wait(.5)
home() crowd(10, 450) step(function() check(zcore.missions.run.market_moo and zcore.missions.run.market_moo.live, "the job runs") M.use("cow", 3) end) wait(8)
step(function() local r = zcore.missions.run note("jobs", {cow = r.market_moo and r.market_moo.have, uses = r.market_field_test and r.market_field_test.have, demo = r.market_demo and r.market_demo.have}) check(r.market_moo.have >= 3, "cows count", r.market_moo.have) equal(r.market_field_test.have, 1, "a test counts") check(r.market_demo.have >= r.market_moo.have, "every gadget kill counts")
  for _, id in ipairs({"market_moo", "market_field_test", "market_demo"}) do zcore.missions.give_up(id) end end)

-- dying cleans up
home() crowd(8, 450)
step(function() M.use("boombox", 1) M.use("gnome", 1) S.walk = "goose" S.pet.goose = 1 M.pet_arrive() end) wait(1.5)
step(function() check(gear.count().held > 0, "somebody is dancing") god(false) player().CurrentHealth = 0 player():SR_Die() end) wait(1.2)
step(function() check(player().IsDead, "dead") equal(#M.runs, 0, "gadgets stop") local c = gear.count() equal(c.props + c.puppets + c.held, 0, "everything cleaned up", c) note("errors", zcore.bus.errors) check(next(zcore.bus.errors) == nil, "no errors") end)
