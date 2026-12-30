-- Step 6 in pictures: the board's new rows and page, Biscuit in three ages, the hired help, the golden crate, each wonder gun in
-- hand and at work, and the market's pets grown up.
--   python tools/ztest.py run tests/packs/play_show6.lua --mode hidden --start town --timeout 500
local P, B, W, R, M, C, was, b, z1
local function item(name) for i, e in ipairs(P.menu.items) do if e.label == name then P.menu.at = i P.menu.draw() return e end end end
local function slot_of(id) for s = 0, 3 do if W.holding(player(), s) == id then return s end end end
local function park(dx, dy) local l = player():K2_GetActorLocation() b.x, b.y, b.wait = l.X + dx, l.Y + dy, 900 end
local function yaw_to(z) local a, l = player():K2_GetActorLocation(), z:K2_GetActorLocation() return math.deg(math.atan(l.Y - a.Y, l.X - a.X)) end
local function face(yaw) player().desiredFacing = {Pitch = 0, Yaw = yaw, Roll = 0} player():K2_SetActorRotation({Pitch = 0, Yaw = yaw, Roll = 0}, false) end

step(function()
  zc_load({"market", "play"})
  P = zcore.packs.loaded.play.api
  M = zcore.packs.loaded.market.api
  B, W, R, C = P.buddy, P.wonder, P.progress, zcore.camera
  P.powers.chance, P.powers.soda_chance, P.powers.flavor_chance = 0, 0, 0
  W.chance = 0
  P.save.mode, P.save.way, P.save.start, P.save.buddy, P.save.wonder, P.save.powers = "classic", "stay", "own", "dog", true, true
  local s = R.save
  s.guns, s.pets, s.dog = {["1"] = 340, ["3"] = 45, ["4"] = 820}, {goose = 130}, 20
  s.medals = {old = {["1"] = true, ["2"] = true}}
  zombies.define("s6", {base = "Basic", chance = 0, health = 40})
  was = {zoom = C.wanted().zoom, pitch = C.wanted().pitch}
  zc_guns(false) god(true)
end)
wait_for(function() return town_ready() end, 60, "town")
wait(3)
step(function() P.open() P.menu.set_tab(4) item("Buddy") end)
wait(1) shot("board_team")
step(function() P.menu.set_tab(5) item("Pistol") end)
wait(1) shot("board_progress")
step(function() P.menu.set_tab(2) item("Zombieville") end)
wait(1) shot("board_map")
step(function() P.menu.close() deploy() end)
wait_for(function() return mission_ready() and B.now() ~= nil end, 60, "out with the dog")
step(function() zombies.natural = false zc_quiet(true) god(true) zc_guns(false) end)

---------------------------------------------------------------- the dog
for stage, n in ipairs({0, 20, 70}) do
  step(function() R.save.dog = n C.set{zoom = .45, pitch = -38} b = B.arrive("dog") end)
  wait(.5)
  step(function() park(110, 130) end)
  wait(2.5) shot("dog_age" .. stage)
end
step(function() park(150, 260) b.task, b.took = "dig", -2 end)
wait(1.2) shot("dog_digging")
step(function() b.took = 3 end)
wait(.25) shot("dog_bringing")

---------------------------------------------------------------- the hired help
for _, id in ipairs({"cop", "santa"}) do
  step(function() b = B.arrive(id) end)
  wait(.4)
  step(function() park(60, 160) end)
  wait(2) shot(id .. "_standing")
  step(function() local l = player():K2_GetActorLocation() player():K2_SetActorLocation({X = l.X + 420, Y = l.Y, Z = l.Z}, false, {}, true) b.wait = 900 end)
  wait(.35) shot(id .. "_running")
  step(function() b.wait = 0.2 z1 = zombies.spawn("s6", zc_ahead(520, 160), {level = 3}) end)
  wait(3.6) shot(id .. "_shooting")
  step(function() if z1.z:IsValid() then zombies.kill(z1.z, "normal") end end)
  wait(.5)
end

---------------------------------------------------------------- the crate and the guns
step(function() b = B.arrive("none") W.drop(zc_ahead(330, -120)) end)
wait(1.2) shot("crate")
for _, id in ipairs({"ray", "bubble", "fish"}) do
  step(function()
    W.give(player(), id)
    local s = slot_of(id)
    player():SR_ReadyWeapon(s)
    C.set{zoom = .4, pitch = -34}
    face(40)
  end)
  wait(1.5) shot("gun_" .. id)
  step(function() face(-60) end)
  wait(.8) shot("gun_" .. id .. "_side")
  step(function() C.set{zoom = .65, pitch = -42} z1 = zombies.spawn("s6", zc_ahead(420, 0), {level = 3}) end)
  wait(3.5)
  step(function()
    local y = yaw_to(z1.z)
    face(y)
    if id == "fish" then
      local l = player():K2_GetActorLocation()
      z1.z:K2_SetActorLocation({X = l.X + 150, Y = l.Y, Z = z1.z:K2_GetActorLocation().Z}, false, {}, true)
      player():SR_BeginMelee(slot_of("fish"))
    else W.fire(player(), slot_of(id), y) end
  end)
  wait(.3) shot("use_" .. id)
  wait(.7) shot("use_" .. id .. "_later")
  wait(2)
  step(function() if z1.z:IsValid() then zombies.kill(z1.z, "normal") end end)
  wait(.3)
end

---------------------------------------------------------------- the pets grown up
for _, v in ipairs({{"goose", 130}, {"goose", 450}, {"stabby", 130}, {"stabby", 450}}) do
  step(function()
    M.pet_leave()
    R.save.pets[v[1]] = v[2]
    M.S.walk, M.S.pet[v[1]] = v[1], 1
    C.set{zoom = .45, pitch = -38}
    M.pet_arrive()
  end)
  wait(2.5) shot("pet_" .. v[1] .. "_" .. v[2])
end
step(function()
  M.pet_leave() M.S.walk = ""
  C.set(was)
  check(#zcore.bus.errors == 0, "no errors", zcore.bus.errors[1])
  local s = R.save
  s.guns, s.medals, s.pets, s.dog = {}, {}, {}, 0
  P.save.buddy, P.save.way = "none", "chopper"
end)
