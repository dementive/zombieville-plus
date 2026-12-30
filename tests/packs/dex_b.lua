-- Uncle Dex, guns 7 to 11 (shrink, chicken, penguin, pinball, pause): logic.
--   python tools/ztest.py run tests/packs/dex_b.lua --mode null --start mission --timeout 300
assert(loadfile(ZMOD .. "/tests/dex_kit.lua", "t", _ENV))()
dex_start()
local D, gear
local zs, boss = {}, nil                                     -- records of what was spawned for the part at hand

local function P() return player() end
local function healthy() P().CurrentHealth = P().MaxHealth end
local function here() return P():K2_GetActorLocation() end
local function off(e) local l = here() return math.sqrt((e.x - l.X) ^ 2 + (e.y - l.Y) ^ 2) end
local function list() return gear.near(here(), 3000) end
local function hp(e) return (gear.hp(e) or -1) / gear.unit() end
local function fire(id, yaw)
  if not yaw then
    local e = list()[1]
    yaw = e and math.deg(math.atan(e.y - here().Y, e.x - here().X)) or P():K2_GetActorRotation().Yaw
  end
  local r = {Pitch = 0, Yaw = yaw, Roll = 0}
  P().desiredFacing = r
  P():SR_FireWeapon(0, r)
end
local function clean()
  step(function()
    D.stop_all()
    for _, e in ipairs(gear.crowd()) do zombies.kill({z = e.z}) end
    healthy()
  end)
  wait(6.5)                                                  -- back into the pool
end
local function arm(id) step(function() dex_gun(id) healthy() end) wait(1) end
local function level() return require("UEHelpers").GetGameModeBase().DifficultyLevel end   -- so that an ordinary zombie is one unit
local function spawn(n, dist, o)
  step(function()
    for i = 1, n do                                          -- walkers: the kit's sprinters are on top of the player before anything happens
      local side = ((i % 3) - 1) * 130 + (i % 2) * 40
      zombies.spawn("dex_dummy", zc_ahead(dist + math.floor((i - 1) / 3) * 110, side), {level = level(), hurry = .1})
    end
    if o and o.boss then zombies.define("dex_bigone", {health = 30}) zombies.spawn("dex_bigone", zc_ahead(dist - 150, 0), {level = level(), boss = true, hurry = .1}) end
    healthy()
  end)
  wait(2.2)
  step(function()
    zs, boss = {}, nil
    for _, e in ipairs(list()) do
      if e.boss then boss = e else zs[#zs+1] = {e = e, z = e.z, hp = hp(e), x = e.x, y = e.y} end
    end
    check(#zs >= n - 1, "zombies are there", #zs)
    healthy()
  end)
end

step(function() D, gear = zcore.dex, require("zcore.gear") end)

-- ------------------------------------------------------------ the Cousin Reducer
clean() arm("shrink") spawn(5, 700, {boss = true})
local reach, boss_hp
step(function() check(boss, "a boss is there") boss_hp = hp(boss) reach = zs[1].z.AttackRange fire("shrink", P():K2_GetActorRotation().Yaw) end)
wait(2)
step(function()
  local n, kept = 0, 0
  for _, q in ipairs(zs) do
    if q.z:GetActorScale3D().X < .6 then
      n = n + 1
      if gear.alive(q.e) and math.abs(hp(q.e) - .25) < .05 then kept = kept + 1 end
      check(q.z.AttackRange == 0, "a small one cannot bite")
    end
  end
  check(n >= 3, "several shrank", n)
  check(kept >= n - 1, "small ones keep a quarter", kept .. "/" .. n)
  check(boss.z:GetActorScale3D().X > .9, "a boss stays its size", boss.z:GetActorScale3D().X)
  check(gear.alive(boss) and hp(boss) < boss_hp, "but it is hurt", string.format("%.1f -> %.1f", boss_hp, hp(boss)))
  equal(P().EquippedWeapons[1].CurrentAmmo, D.guns.shrink.ammo - 1, "one shot used")
  healthy()
end)
-- the punt: put a small one at the player's feet
local punted, from
step(function()
  for _, q in ipairs(zs) do if q.e.dex_small and gear.alive(q.e) then punted = q break end end
  check(punted, "one to kick")
  local l = here()
  punted.z:K2_SetActorLocation({X = l.X + 70, Y = l.Y, Z = l.Z - 20}, false, {}, true)
  from = {X = l.X + 70, Y = l.Y}
end)
wait(.45)
step(function()
  check(punted.e.hold and punted.e.hold.lift > 100, "it flies", punted.e.hold and punted.e.hold.lift)
  healthy()
end)
wait(1.4)
step(function()
  check(not gear.alive(punted.e), "it does not come down well")
  local l = punted.z:K2_GetActorLocation()
  note("punt distance", math.floor(math.sqrt((l.X - from.X) ^ 2 + (l.Y - from.Y) ^ 2)))
end)
-- the mission ends halfway: everybody gets their size back
step(function() D.stop_all() end)
wait(.3)
step(function()
  for _, q in ipairs(zs) do
    if gear.alive(q.e) then
      check(math.abs(q.z:GetActorScale3D().X - 1) < .01, "full size again", q.z:GetActorScale3D().X)
      check(q.z.AttackRange == reach, "and bites again", q.z.AttackRange)
      check(q.z.CustomTimeDilation == 1, "and walks at its own pace")
    end
  end
  equal(D.shrink_count(), 0, "nothing left in the books")
end)
wait(6.5)
step(function() check(math.abs(punted.z:GetActorScale3D().X - 1) < .01, "the punted one went back to the pool full size") end)
-- a shot one on its own, and one that dies while small
clean() arm("shrink") spawn(1, 600)
step(function() fire("shrink") end)
wait(1.6)
step(function() check(zs[1].z:GetActorScale3D().X < .6, "a lone one shrinks too") zombies.kill({z = zs[1].z}) end)
wait(6.5)
step(function() check(math.abs(zs[1].z:GetActorScale3D().X - 1) < .01, "its body goes back full size") equal(D.shrink_count(), 0, "books empty") end)

-- ------------------------------------------------------------ the Poultry Converter
clean() arm("chicken") spawn(6, 700, {boss = true})
local hen
step(function() boss_hp = hp(boss) end)
step(function()
  for _, q in ipairs(zs) do if off(q.e) < 100000 then end end
  local best
  for _, q in ipairs(zs) do if not best or off(q.e) < off(best.e) then best = q end end
  local yaw = math.deg(math.atan(best.e.y - here().Y, best.e.x - here().X))
  -- the boss stands in front: move it out of the way of the egg
  local l = here()
  boss.z:K2_SetActorLocation({X = l.X - 900, Y = l.Y, Z = l.Z}, false, {}, true)
  fire("chicken", yaw)
end)
wait(1.1)
step(function()
  for _, q in ipairs(zs) do if q.e.dex_gone then hen = q end end
  check(hen, "one became a chicken")
  check(hen.z.bHidden, "the man is out of sight")
  equal(D.chicken_count(), 1, "one chicken")
  check(require("zcore.gear").count().puppets >= 1, "the chicken is there")
  hen.x, hen.y = hen.e.x, hen.e.y
  hen.near = {}
  for _, q in ipairs(zs) do if q ~= hen and gear.alive(q.e) then hen.near[#hen.near+1] = q end end
  healthy()
end)
wait(.6)
step(function()
  local d = math.sqrt((hen.e.x - hen.x) ^ 2 + (hen.e.y - hen.y) ^ 2)
  check(d > 40, "it runs about", math.floor(d))
  -- the neighbors crowd round for the big moment
  for i, q in ipairs(hen.near) do if i <= 3 then q.z:K2_SetActorLocation({X = hen.e.x + 90 * math.cos(i * 2), Y = hen.e.y + 90 * math.sin(i * 2), Z = hen.e.h}, false, {}, true) end end
end)
wait(1.9)
step(function()
  check(not gear.alive(hen.e), "it popped")
  local hurt = 0
  for i, q in ipairs(hen.near) do if i <= 3 and (not gear.alive(q.e) or hp(q.e) < q.hp - .3) then hurt = hurt + 1 end end
  check(hurt >= 1, "and hurt its neighbors", hurt)
  healthy()
end)
wait(7)
step(function()
  equal(D.chicken_count(), 0, "books empty")
  check(not hen.z.bHidden, "the pooled zombie has its looks back")
  check(not hen.z.Mesh.bHiddenInGame, "all of them")
end)
-- the boss, the mission ending halfway, and shooting the chicken
clean() arm("chicken") spawn(1, 900, {boss = true})
step(function()
  local l = here()
  zs[1].z:K2_SetActorLocation({X = l.X - 900, Y = l.Y, Z = l.Z}, false, {}, true)
  boss_hp = hp(boss)
  fire("chicken", math.deg(math.atan(boss.y - l.Y, boss.x - l.X)))
end)
wait(1.2)
step(function()
  check(gear.alive(boss) and not boss.z.bHidden and not boss.dex_gone, "a boss is no chicken")
  check(hp(boss) < boss_hp - 1, "but the egg hurts", string.format("%.1f -> %.1f", boss_hp, hp(boss)))
  zombies.kill({z = boss.z})
  local l = here()
  zs[1].z:K2_SetActorLocation({X = l.X + 600, Y = l.Y, Z = l.Z}, false, {}, true)
end)
wait(.5)
step(function() fire("chicken", 0) end)
wait(1)
step(function()
  check(zs[1].e.dex_gone, "converted", D.chicken_count())
  D.stop_all()
end)
wait(.3)
step(function()
  check(gear.alive(zs[1].e) and not zs[1].z.bHidden and not zs[1].e.dex_gone, "mission over: a man again")
  equal(require("zcore.gear").count().puppets, 0, "the chicken is gone")
  equal(D.chicken_count(), 0, "books empty")
  fire("chicken")
end)
wait(1)
step(function() check(zs[1].e.dex_gone, "again") zombies.kill({z = zs[1].z}) end)
wait(2.5)
step(function() check(not gear.alive(zs[1].e), "a shot chicken is a dead zombie") end)
wait(5)
step(function() equal(D.chicken_count(), 0, "books empty") check(not zs[1].z.bHidden, "looks back") end)

-- a zombie with a body of its own (a "creature"): the body is used again, and must not stay hidden
clean() arm("chicken")
local bird, root
local function hatch() step(function() zombies.define("dex_bird", {health = 1, creature = ZMOD .. "/mods/ZombievillePlus/packs/dex/art/creatures/dex_penguin"}) zombies.spawn("dex_bird", zc_ahead(650, 0), {level = level(), hurry = .1}) healthy() end) wait(2.5) end
hatch()
step(function() bird = list()[1] check(bird and bird.rec and bird.rec.creature, "a creature zombie is there") root = bird.rec.creature.root fire("chicken") end)
wait(1.2)
step(function() check(bird.dex_gone and root.bHiddenInGame, "a creature becomes a chicken too") end)
wait(4)
step(function() check(not gear.alive(bird), "and pops") check(not root.bHiddenInGame, "its body is not left hidden") healthy() end)
wait(7)
hatch()
step(function()
  local e = list()[1]
  local c = e and e.rec and e.rec.creature
  check(c and not c.root.bHiddenInGame, "the next one can be seen")
  local seen = 0
  for _, part in ipairs(c and c.parts or {}) do if part.bVisible then seen = seen + 1 end end
  check(c and seen == #c.parts, "all of it", seen)
end)

-- ------------------------------------------------------------ the Penguin Dispenser
clean() arm("penguin") spawn(5, 750)
step(function() fire("penguin") end)
wait(.6)
step(function() check(require("zcore.gear").count().puppets == 1, "a penguin is out") fire("penguin") end)
wait(4.5)
step(function()
  local dead, hurt = 0, 0
  for _, q in ipairs(zs) do if not gear.alive(q.e) then dead = dead + 1 elseif hp(q.e) < q.hp - .1 then hurt = hurt + 1 end end
  check(dead >= 2, "penguins blew them up", dead .. " dead, " .. hurt .. " hurt")
  equal(require("zcore.gear").count().puppets, 0, "no penguin left")
  equal(P().EquippedWeapons[1].CurrentAmmo, 14, "two used")
  healthy()
end)
-- at a boss, and with nobody there
clean() arm("penguin") spawn(0, 700, {boss = true})
step(function() boss_hp = hp(boss) fire("penguin") end)
wait(4.5)
step(function()
  check(gear.alive(boss) and hp(boss) < boss_hp - .8, "a boss takes the blast", string.format("%.1f -> %.1f", boss_hp, hp(boss)))
  zombies.kill({z = boss.z})
end)
clean() arm("penguin")
step(function() fire("penguin", 90) end)
wait(5.5)
step(function() equal(require("zcore.gear").count().puppets, 0, "a penguin with nobody to chase goes off anyway") end)
step(function() fire("penguin", 90) end)
wait(.8)
step(function() D.stop_all() end)
wait(.3)
step(function() equal(require("zcore.gear").count().puppets, 0, "mission over: no penguin") end)

-- ------------------------------------------------------------ the Pinball Howitzer
clean() arm("pinball") spawn(9, 700)
local ball
step(function()
  fire("pinball")
end)
wait(.2)
step(function() for _, r in ipairs(D.runs) do if r.id == "pinball" then ball = r.ball end end check(ball, "a ball is out") end)
wait(4)
step(function()
  local dead, hurt = 0, 0
  for _, q in ipairs(zs) do if not gear.alive(q.e) then dead = dead + 1 elseif hp(q.e) < q.hp - .1 then hurt = hurt + 1 end end
  note("pinball", ball.n .. " bounces, " .. dead .. " dead, " .. hurt .. " hurt, score " .. ball.total)
  check(ball.n >= 7, "it bounced round the crowd", ball.n)
  check(dead + hurt >= 6, "and hit many of them", dead + hurt)
  healthy()
end)
clean() arm("pinball") spawn(1, 600)
step(function() fire("pinball") end)
wait(.2)
step(function() for _, r in ipairs(D.runs) do if r.id == "pinball" and not r.done then ball = r.ball end end end)
wait(3)
step(function()
  equal(ball.n, 1, "one bounce off a lone zombie")
  check(not gear.alive(zs[1].e), "and one bounce is enough for it", hp(zs[1].e))
  zombies.kill({z = zs[1].z})
end)
clean() arm("pinball") spawn(2, 900, {boss = true})
step(function() boss_hp = hp(boss) fire("pinball", math.deg(math.atan(boss.y - here().Y, boss.x - here().X))) end)
wait(.3)
step(function() D.stop_all() end)
wait(.3)
step(function() equal(require("zcore.gear").count().props, 0, "mission over: no ball, no lines") end)
step(function() fire("pinball", math.deg(math.atan(boss.y - here().Y, boss.x - here().X))) end)
wait(3.5)
step(function() check(gear.alive(boss) and hp(boss) < boss_hp - .5, "a boss takes the hits", string.format("%.1f -> %.1f", boss_hp, hp(boss))) zombies.kill({z = boss.z}) end)

-- ------------------------------------------------------------ Grandma's Atomic Pause Button
clean() arm("pause") spawn(6, 700, {boss = true})
local life
step(function()
  boss_hp = hp(boss)
  life = gear.hp(zs[1].e)
  fire("pause")
end)
wait(.8)
step(function()
  local still = 0
  for _, q in ipairs(zs) do if q.z.CustomTimeDilation < .01 then still = still + 1 end q.x, q.y = q.e.x, q.e.y end
  equal(still, #zs, "everybody stands still")
  check(boss.z.CustomTimeDilation > .9, "but not the boss")
  healthy()
end)
-- real bullets: a rifle in the second slot
step(function()
  local l = here()                                            -- out of the line of fire
  boss.z:K2_SetActorLocation({X = l.X - 900, Y = l.Y, Z = l.Z}, false, {}, true)
  P():SR_SpawnWeaponBP(14, 1, 0, 30, 30, 0)
end)
wait(.3)
step(function() P():SR_ReadyWeapon(1) end)
wait(.6)
local shot
step(function()
  local moved = 0
  for _, q in ipairs(zs) do moved = math.max(moved, math.sqrt((q.e.x - q.x) ^ 2 + (q.e.y - q.y) ^ 2)) end
  check(moved < 25, "not a step", math.floor(moved))
  shot = zs[1]
  for _, q in ipairs(zs) do if off(q.e) < off(shot.e) then shot = q end end
  local r = {Pitch = 0, Yaw = math.deg(math.atan(shot.e.y - here().Y, shot.e.x - here().X)), Roll = 0}
  P().desiredFacing = r
  P():SR_FireWeapon(1, r)
end)
wait(.4)
step(function()
  local r = {Pitch = 0, Yaw = math.deg(math.atan(shot.e.y - here().Y, shot.e.x - here().X)), Roll = 0}
  P():SR_FireWeapon(1, r)
end)
step(function() P():SR_ReadyWeapon(0) end)                    -- the own gun goes on firing while it is in the hand
wait(.9)                                                     -- every round has landed: one still flying would be counted against the check below
local blows, struck
step(function()
  local banked = 0
  for _, r in ipairs(D.runs) do if r.id == "pause" then for _, f in ipairs(r.frozen) do banked = banked + f.bank end end end
  note("bullets banked (in zombies)", banked / gear.unit())
  check(banked > 0, "bullet damage is written down", banked)
  local clear = {}                                            -- two that no bullet has found
  for _, q in ipairs(zs) do
    for _, r in ipairs(D.runs) do
      local f = r.id == "pause" and r.by[q.e.a]
      if f and f.bank == 0 then clear[#clear+1] = q end
    end
  end
  blows, struck = clear[#clear], clear[#clear - 1]                -- the back of the crowd
  check(not gear.hurt(blows.e, gear.unit() * 3), "a killing blow does not kill yet")
  gear.hurt(struck.e, gear.unit() * .4)
  check(gear.alive(blows.e), "still standing")
  healthy()
end)
wait(3.6)
step(function()
  check(not gear.alive(blows.e), "time starts: it all arrives")
  note("struck", string.format("before %.2f after %.2f", struck.hp, hp(struck.e)))
  check(gear.alive(struck.e) and math.abs(hp(struck.e) - (struck.hp - .4)) < .05 , "a smaller blow is taken off, no more", hp(struck.e))
  for _, q in ipairs(zs) do
    if gear.alive(q.e) then check(q.z.CustomTimeDilation == 1, "moving again") check(hp(q.e) <= q.hp + .01, "own health back", hp(q.e)) end
  end
  check(math.abs(hp(boss) - boss_hp) < .01, "the boss never noticed", hp(boss))
  healthy()
end)
clean() arm("pause") spawn(3, 600)
step(function() fire("pause") end)
wait(1)
step(function()
  gear.hurt(zs[1].e, gear.unit() * .5)
end)
wait(.3)
step(function() D.stop_all() end)
wait(.3)
step(function()
  for _, q in ipairs(zs) do if gear.alive(q.e) then check(q.z.CustomTimeDilation == 1, "mission over: moving") end end
  check(gear.alive(zs[1].e) and math.abs(hp(zs[1].e) - .5) < .05, "and what was done counts", hp(zs[1].e))
  equal(require("zcore.gear").count().props, 0, "nothing left on the floor")
end)

step(function() check(next(zcore.bus.errors) == nil, "no errors", next(zcore.bus.errors)) end)
