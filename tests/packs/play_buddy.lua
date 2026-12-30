-- Pack play, buddies: Biscuit digs up cash and brings it, fetches a drop left lying, grows up; a hired helper costs money, keeps
-- up and shoots; both are gone when the night ends.
--   python tools/ztest.py run tests/packs/play_buddy.lua --mode null --start mission --timeout 400
local P, B, b, had
local function alive() local l = {} for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 2 then l[#l+1] = z end end return l end
local function near(x, y) local l = player():K2_GetActorLocation() return math.sqrt((x - l.X) ^ 2 + (y - l.Y) ^ 2) end

step(function()
  zc_load({"play"}) P = zcore.packs.loaded.play.api B = P.buddy
  P.powers.chance, P.powers.soda_chance, P.powers.flavor_chance = 0, 0, 0
  P.wonder.chance = 0
  P.progress.save.dog = 0
  zombies.define("b4", {base = "Basic", chance = 0, health = 1})
end)
wait_for(function() return bus.in_mission end, 10, "mission")
step(function() zombies.natural = false zc_quiet(true) zc_guns(false) god(true) end)
wait(3)

---------------------------------------------------------------- the dog
step(function()
  b = B.arrive("dog")
  check(b ~= nil and b.h.ok(), "Biscuit is here")
  b.wait = 0.5
  had = zcore.money.get()
end)
wait_for(function() return b.task == "dig" end, 12, "digging")
step(function() check(near(b.x, b.y) > 150, "he has run off to dig", math.floor(near(b.x, b.y))) end)
wait_for(function() return b.task == "follow" end, 15, "back again")
step(function()
  check(zcore.money.get() > had, "with cash", zcore.money.get() - had)
  equal(P.progress.count("dog"), 1, "one thing fetched")
end)
-- a drop left lying: he brings it over, and walking into it takes it
step(function()
  local l = player():K2_GetActorLocation()
  P.powers.spawn("ammo", {X = l.X + 500, Y = l.Y, Z = l.Z - 90})
  b.wait, b.task = -1, "follow"
end)
wait_for(function() return b.task == "collect" end, 5, "he notices it")
wait_for(function() return P.powers.lying() == nil end, 15, "brought over")
step(function() check(true, "the drop came to you and was taken") end)
-- growing up
step(function() P.progress.save.dog = 14 P.progress.fetched() end)
wait(.5)
step(function()
  equal(P.progress.stage("dog"), 1, "fifteen things make a grown dog")
  check(B.now().h.ok(), "and he is still here, in his new size")
  P.progress.save.dog = 59 P.progress.fetched()
end)
wait(.5)
step(function() equal(P.progress.stage("dog"), 2, "sixty make a hero") check(B.now().h.ok(), "still here") end)

---------------------------------------------------------------- the hired help
step(function() b = B.arrive("cop") check(b ~= nil and b.actor:IsValid(), "Officer Dumpling is here") end)
wait(2)
step(function()
  check(b.anim == "Idle" or b.anim == "Run", "standing or running as people do", b.anim)
  zombies.spawn("b4", zc_ahead(500, 0), {level = 3})
end)
wait(7)
step(function() equal(#alive(), 0, "he has shot the zombie") end)
step(function()
  local l = player():K2_GetActorLocation()
  player():K2_SetActorLocation({X = l.X + 900, Y = l.Y, Z = l.Z}, false, {}, true)
end)
wait(5)
step(function() check(near(b.x, b.y) < 500, "he keeps up", math.floor(near(b.x, b.y))) end)
step(function()
  check(#zcore.bus.errors == 0, "no errors", zcore.bus.errors[1])
  local a = b.actor
  bus.emit("mission_end", false)
  check(B.now() == nil, "nobody left when the night ends")
  P.progress.save.dog = 0
end)
