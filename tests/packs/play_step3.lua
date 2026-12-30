-- Pack play, step 3: Just a bat and the gun truck, the soda machines, each soda, each flavor, each ultimate move, and everything handed back.
--   python tools/ztest.py run tests/packs/play_step3.lua --mode null --start town --timeout 500
local P, K, S, F, U, G
local loadout, base, fired = nil, {}, 0
local function guns()
  local l, p = {}, player()
  for i = 0, 3 do l[#l+1] = G.enum(p, i) end
  return table.concat(l, ",")
end
local function alive() local l = {} for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 2 then l[#l+1] = z end end return l end
local function stand(at) player():K2_SetActorLocation({X = at.X, Y = at.Y, Z = (at.Z or 0) + 90}, false, {}, true) end
local function put(d, turned)                  -- a dummy zombie d ahead of the player, turned by so many degrees
  local p = player()
  local l, yaw = p:K2_GetActorLocation(), math.rad(p:K2_GetActorRotation().Yaw + (turned or 0))
  zombies.spawn("s3", {X = l.X + math.cos(yaw) * d, Y = l.Y + math.sin(yaw) * d, Z = l.Z}, {level = 3})
end
local function item(m, label) for i, e in ipairs(m.items) do if e.label == label then m.at = i return e end end end
local function clear_all() for _, z in ipairs(alive()) do zombies.kill(z, "normal") end end

step(function()
  local r = zc_load({"couch", "play"})
  check(not r.failed.play, "the pack loads", r.failed.play)
  P = zcore.packs.loaded.play.api
  K, S, F, U, G = P.shops, P.sodas, P.flavors, P.ultimate, P.guns
  P.powers.chance, P.powers.soda_chance, P.powers.flavor_chance = 0, 0, 0
  P.save.start, P.save.sodas, P.save.ultimate, P.save.flavors, P.save.way, P.save.powers = "own", "off", "off", true, "stay", false
  zombies.define("s3", {base = "Basic", chance = 0})
  zcore.hooks.on("/Script/Exodus.PlayerCharacter:Multicast_FireWeapon", nil, function() fired = fired + 1 end)
end)
wait_for(function() return town_ready() end, 60, "town")
wait(3)

---------------------------------------------------------------- the board's new rows
step(function()
  local m = P.open() m.set_tab(3)
  for _, row in ipairs({{"Start with", "start", "bat"}, {"Sodas", "sodas", "found"}, {"Ultimate move", "ultimate", "stomp"}}) do
    local e = item(m, row[1]) check(e ~= nil, row[1] .. " is on the board")
    e.turn(e, m, 1) equal(P.save[row[2]], row[3], row[1] .. " changes") m.refresh()
  end
  local e = item(m, "Sodas") e.turn(e, m, 1) equal(P.save.sodas, "machines", "and on to machines")
  m.close()
  loadout = guns()
  base.health, base.speed, base.breath = player().MaxHealth, player().sprintBonus, player().staminaRegen
  local c = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation() stand({X = c.X, Y = c.Y, Z = 0})
end)
wait_for(function() return mission_ready() end, 60, "mission")
step(function() god(true) zc_quiet(true) zombies.natural = false end)
wait(5)

---------------------------------------------------------------- just a bat
step(function()
  equal(guns(), "4,0,0,0", "a bat and nothing else")
  local g, open = UEHelpers.GetGameModeBase(), 0
  for i = 1, #g.CrateArray do local c = g.CrateArray[i] if c:IsValid() and c.WeaponCrate:IsVisible() then open = open + 1 end end
  equal(open, 0, "no crates")
  for _, id in ipairs({"play_van", "play_soda1", "play_soda2"}) do
    local d = zcore.stands.defs[id]
    check(d and d.actor and d.actor:IsValid(), id .. " is out there")
  end
  local d = zcore.stands.defs.play_van
  stand({X = d.at[1] - 200, Y = d.at[2], Z = d.at[3]})
end)
wait(1)
step(function()
  check(zcore.stands.near == zcore.stands.defs.play_van, "walk up to the truck: it answers")
  check(player().firingLocked, "all quiet: E buys and does not shoot")
  put(400)
end)
wait(3.5)                                      -- it has to climb out of the ground first
step(function()
  check(not player().firingLocked, "a zombie close by: your gun works")
  clear_all()
  local m = K.open_guns()
  check(m.open and #m.items == 10, "the truck sells ten things", #m.items)
  check(item(m, "Pistol").locked ~= nil, "town money does not count tonight")
  m.close()
  zcore.money.add(1000)
end)
wait(.5)
step(function()
  local m = K.open_guns()
  local had = zcore.money.get()
  check(item(m, "Pistol").locked == nil, "tonight's money does")
  m.pick()
  equal(had - zcore.money.get(), 100, "the price is taken")
  item(m, "Medkit") m.pick()
  check(item(m, "Minigun").locked ~= nil, "too dear is locked")
  equal(P.earned(), 1000, "spending does not shrink what you earned")
  m.close()
end)
wait(1)
step(function() equal(guns(), "4,1,39,0", "a pistol and a medkit in their places") end)

---------------------------------------------------------------- sodas
step(function()
  local m = K.open_sodas()
  check(#m.items == 5, "five sodas")
  zcore.money.add(2000) m.refresh()
  item(m, "Big Gulp") m.pick()
  check(S.has(player(), "gulp"), "Big Gulp is down")
  check(item(m, "Big Gulp").owned, "and shows as had")
  m.close()
  equal(math.floor(player().MaxHealth), math.floor(base.health * 1.75), "much more health")
  S.give(player(), "zoomy")
  check(math.abs(.5 + player().sprintBonus - (.5 + base.speed) * 1.2) < .01, "a faster sprint", player().sprintBonus)
  S.give(player(), "fizz")
  player():SR_ReadyWeapon(1)
end)
wait(1)
step(function() clear_all() put(500) end)
wait(3.5)
step(function() fired = 0 zc_shoot(1, alive()[1]) end)
wait(.6)
step(function() equal(fired, 2, "Double Fizz: one shot fires twice") clear_all() end)

-- second wind: a real bite on 5 health
step(function() S.give(player(), "wind") end)
wait(1.2)
step(function()
  local held = false
  for i = 0, 3 do local w = G.at(player(), i) held = held or (w and w.ActiveTrait == 6) end
  check(held, "Second Wind sits on one of your things")
  god(false) zc_guns(false) player().CurrentHealth = 5 put(130) put(130, 180)
end)
wait_for(function() return not S.has(player(), "wind") or player().IsDead end, 20, "the bite")
step(function() check(not player().IsDead and player().CurrentHealth > 50, "got up once", player().CurrentHealth) god(true) clear_all() end)
wait(2)

-- static shock
local before
step(function() S.give(player(), "static") for i = 1, 4 do put(320, i * 90) end end)
wait(1)
step(function()                                -- at full health, still climbing out: a real bite may zap them before ours does
  before = {} for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 1 or z.ZombieState == 2 then before[#before+1] = {z = z, h = z.ZcoreHealth} end end
end)
wait(4)
step(function() god(false) player().CurrentHealth = player().CurrentHealth - 40 end)
wait(.6)
step(function()
  local hurt = 0
  for _, b in ipairs(before) do if not b.z:IsValid() or b.z.ZombieState ~= 2 or b.z.ZcoreHealth < b.h then hurt = hurt + 1 end end
  check(#before > 0 and hurt == #before, "Static Shock zaps what is close", hurt .. " of " .. #before)
  god(true) clear_all()
end)
wait(2)

---------------------------------------------------------------- flavors
step(function() player():SR_ReadyWeapon(1) end)
wait(1)
for _, f in ipairs({{"fire", 10}, {"ice", 9}, {"zap", 11}, {"confetti", 5}}) do
  step(function() F.give(player(), f[1]) end)
  wait(.8)
  step(function() equal(G.at(player(), 1).ActiveTrait, f[2], f[1] .. " is on the gun in hand") end)
end
step(function() put(400) end) wait(3.5)
step(function() clear_all() end) wait(1)

---------------------------------------------------------------- the ultimate moves
local function charge(id) P.rules.ultimate = id U.charge = U.need end
step(function() charge("stomp") for i = 1, 4 do put(300, i * 90) end end)
wait(3.5)
step(function() check(#alive() >= 3, "zombies around", #alive()) check(U.fire(), "stomp goes") end)
wait(1)
step(function() equal(#alive(), 0, "Earthquake Stomp flattens them") check(not U.fire(), "and needs charging again") end)
step(function() charge("horn") for i = 1, 4 do put(420, i * 90) end end)
wait(3.5)
step(function() U.fire() end)
wait(1.5)
step(function()
  local moving, n = 0, 0
  for _, z in ipairs(alive()) do n = n + 1 local v = z:GetVelocity() if v.X ^ 2 + v.Y ^ 2 > 100 ^ 2 then moving = moving + 1 end end
  check(n >= 3 and moving == 0, "Air Horn stops them", moving .. " of " .. n .. " still walking")
  clear_all()
end)
wait(1)
local back
step(function() charge("burp") put(500) put(500, 180) end)
wait(2.2)
step(function() check(#alive() == 2, "one ahead, one behind", #alive()) U.fire() end)
wait(1.5)
step(function() check(#alive() == 1, "Turbo Burp takes what is ahead, not what is behind", #alive()) clear_all() end)
step(function()
  local n = U.charge
  P.rules.ultimate = "stomp" U.charge = 0 put(400)
end)
wait(3.5)
step(function() clear_all() end)
wait(1)
step(function() check(U.charge >= 1, "kills charge it", U.charge) end)

---------------------------------------------------------------- a drop
step(function()
  S.strip(player())
  check(not S.has(player(), "gulp") and math.floor(player().MaxHealth) == math.floor(base.health), "losing them puts your health back")
  P.rules.sodas = "found"
  P.powers.soda_chance = 1
  check(S.list[P.powers.pick()] ~= nil, "a found night can drop a soda")
  P.powers.soda_chance = 0
  local at = player():K2_GetActorLocation() P.powers.spawn("zoomy", {X = at.X + 400, Y = at.Y, Z = at.Z - 90})
end)
wait(1)
step(function() stand(P.powers.lying().at) end)
wait(.8)
step(function() check(S.has(player(), "zoomy"), "walking over a can drinks it") end)

---------------------------------------------------------------- and it is all handed back
step(function() god(false) player():SR_Die() end)
wait_for(function() return in_town() and not player().IsDead end, 40, "home")
wait(4)
step(function()
  equal(guns(), loadout, "your own guns again")
  equal(UEHelpers.GetGameModeBase().CrateSpawningEnabled, true, "crates are on again")
  check(zcore.stands.defs.play_van == nil and zcore.stands.defs.play_soda1 == nil, "truck and machines are gone")
  equal(math.floor(player().MaxHealth), math.floor(base.health), "health as before")
  check(math.abs(player().sprintBonus - base.speed) < .01 and math.abs(player().staminaRegen - base.breath) < .01, "speed and breath as before")
  check(#bus.errors == 0, "no errors", bus.errors[1])
end)
