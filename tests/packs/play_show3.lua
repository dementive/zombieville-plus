-- Pack play, step 3 in pictures: the new rules on the board, the gun truck, the soda machines, the drops and the three ultimate moves.
--   python tools/ztest.py run tests/packs/play_show3.lua --mode hidden --start town --timeout 400
local P, K, S, U, W, G
local keep = {}
local function stand(at) player():K2_SetActorLocation({X = at.X, Y = at.Y, Z = (at.Z or 0) + 90}, false, {}, true) end
local function alive() local l = {} for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 2 then l[#l+1] = z end end return l end
local function put(d, turned)
  local p = player()
  local l, yaw = p:K2_GetActorLocation(), math.rad(p:K2_GetActorRotation().Yaw + (turned or 0))
  zombies.spawn("s3", {X = l.X + math.cos(yaw) * d, Y = l.Y + math.sin(yaw) * d, Z = l.Z}, {level = 3})
end
local function clear_all() for _, z in ipairs(alive()) do zombies.kill(z, "normal") end end
-- stand in front of a stall, on the side it sells from
local function visit(id, back)
  local d = zcore.stands.defs[id]
  local yaw = math.rad(d.yaw)
  -- the model's service side is +X: its front faces where the stall was turned
  stand({X = d.at[1] + math.cos(yaw) * back, Y = d.at[2] + math.sin(yaw) * back, Z = d.at[3]})
end

step(function()
  zc_load({"couch", "play"})
  P = zcore.packs.loaded.play.api
  K, S, U, W, G = P.shops, P.sodas, P.ultimate, P.powers, P.guns
  W.chance, W.soda_chance, W.flavor_chance = 0, 0, 0
  P.save.start, P.save.sodas, P.save.ultimate, P.save.flavors, P.save.way, P.save.powers = "bat", "machines", "stomp", true, "stay", false
  zombies.define("s3", {base = "Basic", chance = 0})
  zc_guns(false) god(true)
end)
wait_for(function() return town_ready() end, 60, "town")
wait(3)
step(function() P.open() P.menu.set_tab(3) end) wait(1) shot("rules")
step(function() P.menu.at = #P.menu.items P.menu.draw() end) wait(.8) shot("rules_bottom")
step(function() P.menu.close() local c = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation() stand({X = c.X, Y = c.Y, Z = 0}) end)
wait_for(function() return mission_ready() end, 50, "mission")
step(function() god(true) zc_quiet(true) zombies.natural = false end)
wait(1)
shot("start")
wait(4)
shot("start_later")
step(function() visit("play_van", 330) end) wait(1.5) shot("truck")
step(function() zcore.money.add(1000) K.open_guns() end) wait(1.2) shot("truck_menu")
step(function() K.menu.close() end) wait(.5)
step(function() visit("play_soda1", 260) end) wait(1.5) shot("machine")
step(function() K.open_sodas() end) wait(1.2) shot("machine_menu")
step(function() K.menu.close() P.rules.start = "own" end) wait(.5)

---------------------------------------------------------------- the cans and bottles
step(function()
  stand({X = zcore.stands.defs.play_van.at[1] + 700, Y = zcore.stands.defs.play_van.at[2], Z = 0})
end)
wait(1)
step(function()
  local ids = {"gulp", "zoomy", "fizz", "wind", "static", "fire", "ice", "zap", "confetti"}
  for i, id in ipairs(ids) do
    local at = zc_ahead(380, (i - 5) * 95)
    keep[#keep+1] = {zcore.missions.thing{model = P.pack.art("play_" .. id), at = {X = at.X, Y = at.Y, Z = at.Z - 45}, spin = 80, bob = 14}}
  end
end)
wait(1.5)
shot("cans")
step(function() for _, k in ipairs(keep) do k[1].remove() end W.take("zoomy") end)
wait(.4) shot("soda_taken")
wait(2)

---------------------------------------------------------------- the three big ones
for _, id in ipairs({"stomp", "horn", "burp"}) do
  step(function()
    P.rules.ultimate = id U.charge = U.need
    if id == "burp" then for i = 0, 3 do put(360 + 130 * i, (i % 2) * 14 - 7) end
    else for i = 1, 8 do put(330 + 60 * (i % 2), i * 45) end end
  end)
  wait(2.6)
  shot(id .. "_before")
  step(function() U.fire() end)
  wait(.15) shot(id .. "_1")
  wait(.35) shot(id .. "_2")
  wait(.8) shot(id .. "_3")
  step(function() clear_all() end)
  wait(2)
end
step(function() check(#bus.errors == 0, "no errors", bus.errors[1]) end)
