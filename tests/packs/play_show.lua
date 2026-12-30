-- Pack play, in pictures: the board in town and its pages, the four drops, and the escape from the ring to home.
--   python tools/ztest.py run tests/packs/play_show.lua --mode hidden --start town --timeout 400
local P, C, W
local function stand(at) player():K2_SetActorLocation({X = at.X, Y = at.Y, Z = (at.Z or 0) + 90}, false, {}, true) end

step(function()
  zc_load({"carnival", "frost", "graves", "beach", "area52", "jobs", "couch", "play"})
  P = zcore.packs.loaded.play.api C, W = P.chopper, P.powers
  C.minutes, C.hold = .05, 12
  W.chance, W.soda_chance, W.flavor_chance = 0, 0, 0
  zc_guns(false) god(true)
end)
wait_for(function() return town_ready() end, 60, "town")
wait(3)
step(function() stand({X = 6830, Y = -7900, Z = 12}) end)
wait(2)
shot("town_board")
step(function() P.open() end) wait(1) shot("menu_mode")
step(function() P.menu.set_tab(2) end) wait(.8) shot("menu_map")
step(function() P.menu.set_tab(3) end) wait(.8) shot("menu_rules")
step(function() P.menu.set_tab(4) end) wait(.8) shot("menu_team")
step(function() P.menu.set_tab(5) end) wait(.8) shot("menu_challenges")
step(function() P.menu.close() local c = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation() stand({X = c.X, Y = c.Y, Z = 0}) end)
wait_for(function() return mission_ready() end, 50, "mission")
step(function() god(true) zc_quiet(true) zombies.natural = false zc_guns(false) end)
wait(2)
step(function()
  for i, id in ipairs(W.order) do
    local at = zc_ahead(330, -330 + 165 * (i - 1) + 80)
    W.spawn(id, {X = at.X, Y = at.Y, Z = at.Z - 90})
    local d = W.lying()
    -- keep all four for the picture: the pack only ever holds one
    KEEP = KEEP or {}
    KEEP[#KEEP+1] = {zcore.missions.thing{model = P.pack.art("play_" .. id), at = {X = d.at.X, Y = d.at.Y, Z = d.at.Z + 45}, spin = 80, bob = 14}}
  end
end)
wait(1.2)
shot("drops")
step(function() for _, k in ipairs(KEEP) do k[1].remove() end local d = W.lying() if d then d.thing.remove() d.ring.remove() end W.take("coupon") end)
wait(.4) shot("drop_taken")
wait_for(function() return C.state() and C.state().phase == "ready" end, 30, "the ring")
wait(.6) shot("ring_far")
step(function() local at = C.state().at stand({X = at.X - 260, Y = at.Y, Z = at.Z}) end) wait(1.2) shot("ring_near")
step(function() stand(C.state().at) end)
wait_for(function() return C.state() and C.state().phase == "called" end, 8, "the call")
wait(1) shot("hold")
wait_for(function() return C.state() and C.state().heli ~= nil end, 20, "it flies in")
wait(2) shot("flying_in1")
wait(2) shot("flying_in")
step(function() local at = C.state().at stand({X = at.X - 300, Y = at.Y, Z = at.Z}) end)
wait_for(function() return C.state() and C.state().phase == "boarding" end, 20, "the chopper")
wait(1.5) shot("waiting")
step(function() stand(C.state().at) end)
wait(.7) shot("ladder")
wait_for(function() if C.state() and C.state().phase == "boarding" then stand(C.state().at) end return C.state() and C.state().phase == "leaving" end, 8, "boarding")
wait(1.2) shot("leaving1")
wait(.8) shot("leaving2")
wait_for(function() return C.state() and C.state().phase == "gone" end, 8, "black")
wait(.5) shot("escaped")
wait(1.2) shot("escaped_late")
wait_for(function() return C.state() == nil end, 30, "home")
wait(.4) shot("home")
wait(3) shot("home_later")
step(function() check(#bus.errors == 0, "no errors", bus.errors[1]) end)
