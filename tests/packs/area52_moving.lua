-- Area 52, step B: every moving part of the crash, checked and filmed from the normal camera. --mode hidden --start mission --timeout 420 (or null: checks only)
local maps, F, S, gear, danger, C, crowd
local function put(q, z) player():K2_SetActorLocation({X = q.X, Y = q.Y, Z = z or 75}, false, {}, true) end
local function some(n, at, r) local l = {} for i = 1, n do local a = i / n * 2 * math.pi local z = free_zombie(UEHelpers.GetGameModeBase()[i % 4 == 0 and "FastZombies" or "BasicZombies"]) if z then z:Spawn({X = at.X + math.cos(a) * r, Y = at.Y + math.sin(a) * r, Z = 60}, player(), 1.0, 5, false) l[#l+1] = z end end return l end
local function film(n, s) if T.mode == "null" then wait(s) else clip(n, s) end end
local function count(k) return F.count[k] or 0 end
local function clear() zc_quiet(true) hud(true) S.calm = 60 end
local function slow(k) for _, e in ipairs(gear.crowd()) do e.z.CharacterMovement.MaxWalkSpeed = k end end
local function run(x, y) push = LoopInGameThreadAfterFrames(1, function() player():AddMovementInput({X = x, Y = y, Z = 0}, 1, true) end) end
local function halt() if push then CancelDelayedAction(push) push = nil end end
step(function() local l = zc_load({"area52"}) check(next(l.failed) == nil, "pack loads") maps, F, gear, danger = zcore.maps, zcore.area52, zcore.gear, zcore.danger end)
wait_for(function() return bus.in_mission end, 8, "mission")
step(function() zc_quiet(true) zc_guns(false) hud(false) maps.build("area52") end)
wait_for(function() return maps.live and maps.live.ready end, 60, "map")
step(function() S = F.state F.auto = false maps.enter(1) god(true) C = {X = S.mid.X, Y = S.mid.Y, Z = 60} hud(true) end) wait(2)
-- the orbit, first empty, then with a crowd
step(function() put(maps.at(6.9, 11.0)) end) wait(1.2) step(clear) film("orbit_quiet", 6)
step(function() put(maps.at(6.6, 11.25)) some(12, maps.at(6.6, 9.9), 260) end) wait(1.1) step(function() slow(70) end) film("orbit", 8)
step(function() check(count("bonk") >= 2, "junk knocks zombies over", count("bonk")) clear() local g = S.orbit.list[1] local a = S.orbit.turn + g.a + .45 put({X = C.X + math.cos(a) * 1090, Y = C.Y + math.sin(a) * 1090}) hp = player().CurrentHealth end)
film("orbit_you", 4) step(function() check(count("bonk_player") >= 1, "and you", count("bonk_player")) end)
-- the scar: leaps, then the pulse
step(function() clear() put(maps.at(9.9, 6.9)) g0 = player().CharacterMovement.GravityScale end) wait(.6)
step(function() high = 0 watch = LoopInGameThreadAfterFrames(1, function() high = math.max(high, player():K2_GetActorLocation().Z) end) run(.55, .83) end) film("leaps", 5)
step(function() halt() check(count("leap") >= 2, "you leap", count("leap")) check(high > 190, "high", high) put(maps.at(9.9, 11.1)) end) wait(2.8)
step(function() near(player().CharacterMovement.GravityScale, 1, .6, "gravity is back") check(player().CharacterMovement.GravityScale > .8, "all of it", player().CharacterMovement.GravityScale) put(maps.at(12.3, 5.85)) local a, b = maps.at(12.4, 4.6), maps.at(11.0, 5.5) some(7, a, 170) some(6, b, 170) end)
wait(1.1) step(function() slow(25) F.call("pulse") end) wait(.9) film("pulse", 7)
step(function() CancelDelayedAction(watch) check(count("scar_lift") >= 5, "zombies float down the scar", count("scar_lift")) end) wait(1.5) step(function() equal(gear.count().held, 0, "all of them came down") clear() end)
-- the crystals
step(function() put(maps.at(12.6, 5.75)) local c = S.crystals[4] some(8, {X = c.x, Y = c.y}, 190) end) wait(1.1)
step(function() slow(25) for i = 1, 3 do bus.after(.5 + i * .35, function() local c, l = S.crystals[4], player():K2_GetActorLocation() F.shoot(player(), math.deg(math.atan(c.y - l.Y, c.x - l.X)), 1400) end) end end) film("crystal", 4.5)
step(function() check(count("crystal") == 1, "it burst", count("crystal")) check(count("crystal_kill") + count("crystal_lift") >= 3, "and took some along", count("crystal_kill") + count("crystal_lift")) check(S.crystals[4].gone, "gone for now") S.crystals[4].gone = 37.5 clear() end)
wait(8) step(function() check(not S.crystals[4].gone, "it grew again") end)
-- the circle: small, squish
step(function() local q = S.crop.at put({X = q.X - 640, Y = q.Y - 60}) small = some(9, q, 260) end) wait(1.1) step(function() slow(20) F.call("crop") tiny = 0 bus.after(3.4, function() for _, z in ipairs(small) do if z:IsValid() and z:GetActorScale3D().X < .9 then tiny = tiny + 1 end end end) end) wait(1.6) film("shrink", 4)
step(function() check(count("shrunk") >= 6, "they are small", count("shrunk")) check(tiny >= 3, "really", tiny) end)
-- filming takes longer than they stay small, so the squish gets a crowd of its own
step(function() zc_quiet(true) end) wait(1) step(function() local q = S.crop.at put({X = q.X - 640, Y = q.Y - 60}) small = some(9, q, 260) end) wait(1.1) step(function() slow(20) F.call("crop") end) wait(3.4)
step(function() slow(60) run(1, .08) end) film("squish", 4)
step(function() halt() check(count("stomp") >= 1, "squish", count("stomp")) end) wait(9)
step(function() local n = 0 for _, z in ipairs(small) do if z.ZombieState == 2 and math.abs(z:GetActorScale3D().X - 1) > .25 then n = n + 1 end end equal(n, 0, "the others are big again") clear() end)
-- it wakes up: you with the crowd first, then from outside
step(function() put(maps.at(6.8, 11.9)) some(9, maps.at(5.6, 10.4), 230) some(9, maps.at(8.0, 10.4), 230) end) wait(1.1) step(function() slow(30) check(F.call("wake"), "wakes") end) film("wake", 8.5)
step(function() check(count("wave_hit") >= 8, "the wave throws them", count("wave_hit")) check(count("wave_kill") >= 5, "and clears the crater", count("wave_kill")) clear() end) wait(2)
step(function() put(maps.at(6.9, 10.35)) F.call("wake") look({X = C.X - 300, Y = C.Y + 200, Z = 0}, {dist = 3900, pitch = 48, yaw = 0, fov = 55}) some(10, maps.at(4.6, 8.4), 260) some(10, maps.at(8.4, 9.6), 260) end) wait(1) step(function() slow(30) end) film("wake_wide", 7)
step(function() check(count("wave_player") >= 1, "you too when you stay", count("wave_player")) end) wait(3)
step(function() near(S.orbit.boost, 1, .3, "it calms down") for _, g in ipairs(S.orbit.list) do check(math.abs(g.out) < 60, "junk is back: " .. g.name, g.out) end end)
step(function() look(maps.at(8.6, 7.3), {dist = 6400, pitch = 55, yaw = 0, fov = 55}) hud(false) end) wait(.8) shot("ground_goes_on")
step(function() look(maps.at(8.6, 7.3), {dist = 5200, pitch = 25, yaw = -30, fov = 60}) end) wait(.6) shot("horizon")
step(function() look_normal() local e = {} for k, v in pairs(bus.errors) do e[#e+1] = k .. " x" .. v end equal(#e, 0, "no errors: " .. table.concat(e, " | ")) end)
