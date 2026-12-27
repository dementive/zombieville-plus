-- Clips of the natives of Area 52, normal camera, and close portraits. python tools/ztest.py run tests/packs/area52_show2.lua --mode hidden --start mission
local maps, F, S, gear
local function put(q, z) player():K2_SetActorLocation({X = q.X, Y = q.Y, Z = z or 75}, false, {}, true) end
local function me() return player():K2_GetActorLocation() end
local function native(n, up, side) local l = me() return zombies.spawn("area52_" .. n, {X = l.X + up, Y = l.Y + side, Z = 60}) end
local function kill_all(style) for _, r in ipairs({table.unpack(zombies.live)}) do zombies.kill(r, style or "normal", {X = 0, Y = 0, Z = 100}) end end
step(function() local l = zc_load({"area52"}) for k, v in pairs(l.failed) do check(false, "pack " .. k, v) end maps, F, gear = zcore.maps, zcore.area52, zcore.gear F.auto = false zc_quiet(true) zc_guns(false) god(true) maps.build("area52") end)
wait_for(function() return maps.live and maps.live.ready end, 90, "map built")
step(function() S = F.state maps.enter(1) hud(true) end) wait(2)
-- jockeys, then the greys get off
step(function() put(maps.at(15.5, 7.75)) for i = -1, 1 do native("jockey", 620 + 60 * i, i * 260) end end) wait(1.1) clip("jockey", 4) step(function() kill_all() end) clip("jockey_death", 3.5) step(function() zc_quiet(true) end) wait(.5)
step(function() put(maps.at(14.7, 12.5)) for i = -1, 1 do native("cow", 640, i * 300).data.milk = 1.2 + i * .5 end end) wait(1.1) clip("cow", 5) step(function() kill_all() end) clip("cow_death", 2.5) step(function() zc_quiet(true) end) wait(.5)
step(function() put(maps.at(15.5, 7.75)) for i = 1, 5 do native("coyote", 560 + (i % 2) * 160, (i - 3) * 190) end end) wait(1.1) clip("coyote", 3.5) step(function() kill_all() end) clip("coyote_death", 2) step(function() zc_quiet(true) end) wait(.5)
step(function() put(maps.at(14.7, 12.5)) for i = -1, 1 do native("hazmat", 820, i * 330).data.look = bus.now + 1.6 end end) wait(1.4) clip("hazmat", 5) step(function() kill_all() end) clip("hazmat_death", 3.5) step(function() zc_quiet(true) end) wait(.5)
step(function() put(maps.at(15.4, 7.8)) local l = me() for i, q in ipairs({{330, -300}, {470, 40}, {330, 330}}) do zombies.spawn("area52_cactus", {X = l.X + q[1] + 40, Y = l.Y + q[2], Z = 60}) end end) wait(2.6) shot("cactus_asleep")
step(function() go = LoopInGameThreadAfterFrames(1, function() player():AddMovementInput({X = 1, Y = 0, Z = 0}, .6, true) end) bus.after(1.1, function() CancelDelayedAction(go) end) end) clip("cactus", 5) step(function() kill_all() end) clip("cactus_death", 2) step(function() zc_quiet(true) end) wait(.5)
step(function() put(maps.at(14.7, 12.5)) for i = -1, 1 do native("tinfoil", 620, i * 220) end end) wait(1.9) shot("tinfoil") step(function() zc_quiet(true) end) wait(.5)
-- everybody, for the family picture
step(function() hud(false) put(maps.at(14.6, 13.3)) local o = maps.at(14.6, 11.15) for i, n in ipairs({"jockey", "grey", "cow", "tinfoil", "hazmat", "coyote", "cactus"}) do local r = zombies.spawn("area52_" .. n, {X = o.X + (i % 2) * 40, Y = o.Y + (i - 4) * 155, Z = 60}) if r then r.data.milk = 99 r.data.look = 1e9 r.data.next = 1e9 end end end) wait(1.2)
step(function() for _, r in ipairs(zombies.live) do r.z.CharacterMovement.MaxWalkSpeed = 0 r.z:K2_SetActorRotation({Pitch = 0, Yaw = 180, Roll = 0}, true) r.z.TurnSpeed = 0 if r.data.asleep then zcore.creatures.stop(r.creature) zcore.creatures.play(r.creature, "idle") r.data.asleep = false if r.data.hold then gear.free(r.data.hold) end end end look(maps.at(14.6, 11.15), {dist = 1250, pitch = 10, fov = 50, up = 90}) end) wait(.8) shot("family")
step(function() local o = maps.at(14.6, 11.15) look({X = o.X, Y = o.Y - 330, Z = 60}, {dist = 640, pitch = 12, fov = 50, up = 60}) end) wait(.4) shot("family_left") step(function() local o = maps.at(14.6, 11.15) look({X = o.X, Y = o.Y + 330, Z = 60}, {dist = 640, pitch = 12, fov = 50, up = 60}) end) wait(.4) shot("family_right")
step(function() local e = {} for k, v in pairs(bus.errors) do e[#e+1] = k .. " x" .. v end equal(#e, 0, "no errors: " .. table.concat(e, " | ")) end)
