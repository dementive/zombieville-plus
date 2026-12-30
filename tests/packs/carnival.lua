-- The Carnevil: every ride and every native once.   python tools/ztest.py run tests/packs/carnival.lua --mode null --start mission --timeout 240
-- (--mode hidden films all of it from the player's own camera)
local R, N, M, z
local film = clip
local function clip(name, secs) if T.mode ~= "null" then film(name, secs) else wait(secs) end end -- nobody films in null mode, but the time must pass
local held = {}
local function errs() local e = {} for k, v in pairs(bus.errors) do e[#e+1] = k .. " x" .. v end return table.concat(e, " | ") end
local function at(name, c, r, still) local q = zombies.spawn(name, M.at(c, r, 80), {level = 1}) if q and still ~= false then held[#held+1] = q end return q end
local function crowd(c, r, n, rad) for i = 1, n do local a = i / n * 6.28 at("carnival_t", c + math.cos(a) * rad / 500, r + math.sin(a) * rad / 500) end end
local function me(c, r) player():K2_SetActorLocation(M.at(c, r, 82), false, {}, true) end
local function yaw_to(c, r) local p, l = M.at(c, r), player():K2_GetActorLocation() return math.deg(math.atan(p.Y - l.Y, p.X - l.X)) end
local function clear() held = {} zc_quiet(true) end
local function pol(a, r) return R.layout.p(a, r) end                         -- places as in layout.lua: angle (0 = up, clockwise), tiles from the middle of the wheel
local function me_at(a, r) me(pol(a, r)) end
local function crowd_at(a, r, n, rad) local c, w = pol(a, r) crowd(c, w, n, rad) end
local function at_p(name, a, r, still) local c, w = pol(a, r) return at(name, c, w, still) end
local function kills(what, n) return function() return (R.kills[what] or 0) >= n end end
local function living(r) return r and r.z:IsValid() and r.z.ZombieState == 2 end

step(function()
  zc_load({"carnival"}) M = zcore.maps zombies.define("carnival_t", {base = "Basic"}) zc_quiet(true) zc_guns(false) god(true) M.build("carnevil")
  bus.on("tick", function() for _, q in ipairs(held) do if living(q) then q.z.CharacterMovement.MaxWalkSpeed = 4 end end end) -- the crowd stands still
end)
wait_for(function() return M.live and M.live.ready end, 60, "the map is built")
wait_for(function() return zcore.carnival and zcore.carnival.ready end, 30, "the rides are ready")
step(function() R, N = zcore.carnival, zcore.carnival.natives M.enter(2) R.train.next, R.funhouse.wait = 999, 999 end) wait(5.5)

---------------------------------------------------------------- rides
local function range(n) UEHelpers.GetGameModeBase().ZombieDespawnRange = n end                        -- the game drops zombies farther than 1350 from the player; the wheel is bigger than that
step(function() range(5000) me_at(202, 3.6) crowd(9, 8, 9, 620) crowd_at(200, 2.2, 5, 200) end) wait(1.6)
step(function() R.shoot(player(), yaw_to(R.layout.switch[1], R.layout.switch[2])) check(R.carousel.mode == "wind", "a shot at its bullseye starts the carousel", R.carousel.mode) end) clip("carousel", 5.5)
step(function() check((R.kills.carousel or 0) > 0, "the carousel throws zombies off", R.kills.carousel) check((R.kills.horses or 0) > 0, "the horses run zombies over", R.kills.horses) clear() range(1350) end) wait(.8)

step(function() me_at(-26, 3.75) at("carnival_t", R.layout.cannon_pad[1], R.layout.cannon_pad[2]) note("range", UEHelpers.GetGameModeBase().ZombieDespawnRange) end)
wait_for(function() return R.cannon.mode ~= "idle" end, 8, "a zombie on the star gets loaded") clip("cannon", 5)
step(function() check(R.cannon.shots == 1, "the cannon fires", R.cannon.shots) check((R.kills.cannon or 0) >= 1, "the cannonball does not survive", R.kills.cannon) clear() end) wait(1.5)
step(function() equal(UEHelpers.GetGameModeBase().ZombieDespawnRange, 1350, "the despawn range is back") me(R.layout.cannon_pad[1], R.layout.cannon_pad[2]) end)
wait_for(function() return R.cannon.flown == 1 end, 8, "the player gets fired too") step(function() crowd(R.layout.bullseye[1], R.layout.bullseye[2], 7, 200) end) clip("cannon_me", 3.5)
step(function() local l, b = player():K2_GetActorLocation(), M.at(R.layout.bullseye[1], R.layout.bullseye[2]) check(math.abs(l.X - b.X) + math.abs(l.Y - b.Y) < 160 and l.Z < 130, "and lands on the other side of the wheel", l.X - b.X .. " " .. l.Y - b.Y .. " " .. l.Z) equal(player().CharacterMovement.GravityScale, 1, "with normal gravity") clear() end) wait(.8)

step(function() me_at(50, 2.7) crowd(R.layout.striker_pad[1], R.layout.striker_pad[2], 4, 60) end) wait_for(kills("striker", 1), 8, "the high striker launches zombies") clip("striker", 3.5)
step(function() check((R.striker.dings or 0) > 0, "the bell rings") clear() end) wait(.8)

step(function() local f = R.layout.fireworks[3] me_at(238, 4.7) crowd_at(228, 4.4, 9, 420) note("rack", f) end) wait(1.4)
step(function() R.shoot(player(), yaw_to(R.layout.fireworks[3][1], R.layout.fireworks[3][2])) check(R.fireworks[3].mode == "fuse", "a shot lights the fireworks", R.fireworks[3].mode) end) clip("fireworks", 4)
step(function() check((R.kills.fireworks or 0) > 0, "the rockets find zombies", R.kills.fireworks) clear() end) wait(.8)

step(function() me_at(243, 4.6) player().CurrentHealth = 60 bus.every(.3, function()
  local l = player():K2_GetActorLocation() for _, d in ipairs(R.gallery.ducks) do if d.high and d.down == 0 then R.shoot(player(), math.deg(math.atan(d.target.y - l.Y, d.target.x - l.X))) break end end return R.gallery.wins == 0 end) end) clip("gallery", 5)
step(function() check(R.gallery.wins == 1, "ten ducks win", R.gallery.wins) check(player().CurrentHealth > 200, "health", player().CurrentHealth) check(player().EquippedWeapons[1].CurrentAmmo > 0, "and bullets") zc_guns(false) end)

step(function() clear() me_at(82, 3.1) local f = R.layout.funhouse local a = math.rad(f[3]) for i = 1, 6 do local far, side = .55 + i * .07, (i % 2 - .5) * .2 at("carnival_t", f[1] + math.sin(a) * far + math.cos(a) * side, f[2] - math.cos(a) * far + math.sin(a) * side) end end) wait(1.4) step(function() R.funhouse.go() end) clip("funhouse", 5)
step(function() check(R.funhouse.eaten > 1, "the funhouse eats", R.funhouse.eaten) clear() end) wait(.8)

step(function() me_at(142, 4.35) crowd(R.layout.arena.c, R.layout.arena.r, 9, 420) end) clip("bumper", 7)
step(function() check((R.kills.bumper or 0) > 0, "bumper cars ram", R.kills.bumper) clear() end) wait(.8)

---------------------------------------------------------------- what always moves: the disc and the train
local z, a0, r0, b0, when
local function polar(x, y) local m = M.at(9, 8) return math.deg(math.atan(y - m.Y, x - m.X)) % 360, math.sqrt((x - m.X) ^ 2 + (y - m.Y) ^ 2) / 500 end
local function my_polar() local l = player():K2_GetActorLocation() return polar(l.X, l.Y) end
local function its_polar() local l = z.z:K2_GetActorLocation() return polar(l.X, l.Y) end
step(function() R.carousel.reset() R.carousel.next = 99 me_at(200, 1.3) z = at_p("carnival_t", 170, 1.3) end) wait(1.2) step(function() a0, r0 = my_polar() b0 = its_polar() when = bus.now end) clip("disc_slow", 4)
step(function() local a, r = my_polar() local mine, its = (a - a0) % 360, (its_polar() - b0) % 360
  check(math.abs(r - r0) < .05, "the disc carries me on a circle", r - r0) local want = (bus.now - when) * 11 check(math.abs(mine - want) < 12 + want * .1, "slowly round", mine .. " of " .. want) check(math.abs(its - mine) < 12, "and the zombie as fast as me", its - mine) end)
step(function() clear() range(5000) crowd(9, 8, 8, 640) me_at(210, 1.35) R.carousel.next = .1 end) clip("disc_fast", 5)
step(function() local a, r = my_polar() check(R.carousel.me == 1, "the fast disc throws me off", R.carousel.me) check(r > 2.2 and r < 3.1, "onto the sawdust", r) check(R.carousel.thrown > 6, "and the zombies too", R.carousel.thrown)
  equal(player().CharacterMovement.GravityScale, 1, "gravity is back") equal(R.carousel.wild, false, "without the horses") clear() range(1350) end) wait(.6)
step(function() zc_quiet(true) me_at(180, 5.6) R.train.a = 118 for i = -1, 1 do at_p("carnival_t", 180 + i * 7, 6.62) end end) wait(1.2)
step(function() check(R.train.k and R.train.k > 0, "red lights at the crossing before the train comes", R.train.k) end) clip("train", 5)
step(function() check((R.kills.train or 0) >= 3, "the train takes all three", R.kills.train) clear() end) wait(3)
step(function() equal(R.train.k, 0, "the lights go out again") god(false) end) wait(.3)     -- the god loop may still have one refill on the way
step(function() player().CurrentHealth = 250 me_at((R.train.a + 24) % 360, 6.62) end) wait_for(function() return R.train.ouch end, 5, "standing on the rails hurts") clip("train_me", 1)
step(function() local _, r = my_polar() check(player().CurrentHealth < 235 and player().CurrentHealth > 120, "but does not kill", player().CurrentHealth) check(r < 7.1, "and the wall holds", r) god(true) end)

---------------------------------------------------------------- one thing in every slice
step(function() me_at(276, 3.7) zc_quiet(true) local w = R.layout.cages[1] local a = math.rad(w[3])
  for i = 1, 4 do at("carnival_t", w[1] + math.sin(a) * (.35 + i * .07) + math.cos(a) * (i - 2.5) * .08, w[2] - math.cos(a) * (.35 + i * .07) + math.sin(a) * (i - 2.5) * .08) end R.cages[1].wait = 1.2 end) clip("cage", 4)
step(function() check(R.cages[1].hits >= 2, "something in the cage grabs zombies", R.cages[1].hits) clear() end) wait(.6)
step(function() me_at(207.5, 4.25) for i = 1, 14 do local c, w = pol(200 + (i % 5) * 9, 4.1 + (i % 4) * .4) zombies.spawn("carnival_t", M.at(c, w, 80), {level = 1}) end end) wait(1.4)
step(function() R.shoot(player(), yaw_to(R.layout.popper_switch[1], R.layout.popper_switch[2])) check(R.popper.mode == "pop", "a shot starts the popcorn", R.popper.mode) end) clip("popcorn", 7)
step(function() check(R.popper.ate >= 3, "zombies stop to eat", R.popper.ate) local n = 0 for _ in pairs(R.popper.eating) do n = n + 1 end note("eating", n) end) wait(8)
step(function() local slow = 0 R.scan(true) for _, e in ipairs(R.alive) do if e.z.CharacterMovement.MaxWalkSpeed < 100 then slow = slow + 1 end end check(slow == 0, "and walk on afterwards", slow) clear() end)
step(function() me_at(62, 3.0) zc_quiet(true) local j = R.layout.jacks[1] R.jacks[1].wait = 1 for i = 1, 4 do at("carnival_t", j[1] + math.cos(i * 1.57) * .3, j[2] + math.sin(i * 1.57) * .3) end end) clip("jack", 4)
step(function() check(R.jacks[1].hits >= 2, "the jack in the box says boo", R.jacks[1].hits) clear() end) wait(.6)

---------------------------------------------------------------- natives, on the sawdust
step(function() me(11.3, 8.6) z = at("carnival_stilts", 11.3, 7.7) for i = -1, 1 do at("carnival_t", 11.3 + i * .12, 8.0) end end) wait(2.4)
step(function() z.z:K2_SetActorRotation({Pitch = 0, Yaw = 180, Roll = 0}, false) R.kill(z.z, "normal") end) clip("timber", 2)
step(function() check((R.kills.timber or 0) > 0, "the clown on stilts falls on zombies", R.kills.timber) clear() z = at("carnival_car", 11.1, 7.5, false) end) clip("car", 6)
step(function() check((N.let_out or 0) >= 1, "tiny clowns climb out of the car", N.let_out) z.data.before = N.let_out R.kill(z.z, "normal") end) clip("car_death", 1.5)
step(function() check(N.let_out > z.data.before or z.data.before >= 6, "and the rest when it breaks", N.let_out) clear() end) wait(.8)
step(function() z = at("carnival_strongman", 11.3, 7.15) for i = -1, 1 do at("carnival_t", 11.3 + i * .2, 8.45) end end) clip("strongman", 5)
step(function() check((z.data.thrown or 0) >= 1, "the strongman throws", z.data.thrown) clear() end) wait(.8)
step(function() z = at("carnival_dog", 11.3, 7.8) end) wait(2.4) step(function() R.kill(z.z, "normal") end) clip("dog", 1.6)
step(function() clear() z = at("carnival_sad", 11.3, 7.6) end) wait(2.4) step(function() R.kill(z.z, "normal") end) clip("sad", 1.5)
step(function() check((N.parties or 0) >= 1, "the sad clown bursts into confetti", N.parties) clear() end) wait(.8)
step(function() z = at("carnival_mime", 11.3, 7.7) end) wait_for(function() return z.data.wall and living(z) and z.age > 3 end, 6, "the mime puts his wall up")
step(function() local n = 0 bus.every(.3, function() n = n + 1 if living(z) then zc_shoot(1, z.z) end return n < 5 end) end) clip("mime", 2.2)
step(function() check(living(z), "the wall stops bullets") check((z.data.total or 0) >= 5, "and counts them", z.data.total) if living(z) then zc_shoot(1, z.z) end end) wait(.35) step(function() if living(z) then zc_shoot(1, z.z) end end) wait(.5)
step(function() check((N.broken or 0) == 1, "six shots break it", N.broken) clear() end) wait(.8)

---------------------------------------------------------------- the show, and going home
step(function() me(R.layout.stage_pad[1], R.layout.stage_pad[2]) end) wait_for(function() return R.show.left > 0 end, 5, "the organ starts the show") clip("showtime", 6)
step(function() R.scan(true) check(#R.alive > 2, "a bigger crowd", #R.alive) for i = 1, math.min(6, #R.alive) do R.fling(R.alive[i], 0, 0, 500, "test") end end)
wait_for(function() return R.show.cash > 0 end, 5, "double money")
step(function() note("kills", R.kills) check(errs() == "", "no errors", errs()) clear() M.clear() end) wait(.5)
step(function() check(errs() == "", "nothing breaks when the map goes away", errs()) end)
