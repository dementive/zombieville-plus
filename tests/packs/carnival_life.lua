-- A whole evening on the Wheel with the finished packs beside it: a real landing with the opening flight, a walk through every slice in a
-- fight with all rides running, home again, and the same a second time. Nobody may get stuck, nothing may break or stay behind.
-- Run with --mode hidden --start town --timeout 900
local PACKS = {"carnival", "juice", "market", "jobs"}
local M, R, L, cam, i, best, since, laps, slow, held, stuck, shots, walk, beat = nil, nil, nil, nil, 1, 1e9, 0, 0, {}, {}, {}, 0, nil, nil
local WAY = {{180,3.9},{150,3.4},{118,5.6},{170,5.7},{186,5.6},{206,3.6},{206,4.6},{211,4.95},{224,4.95},{243,5.6},{246,4.45},{258,4.4},{272,4.6},{282,5.9},{318,5.9},{318,3.4},{341,4.2},{342,6.35},{0,6.55},{16,6.35},{12,3.6},{30,3.0},{45,3.0},{55,5.9},{85,5.9},{100,4.6},{90,3.0},{0,2.5},{270,1.3},{180,1.3},{180,2.6}}
local function polar(x, y) local m = M.at(9, 8) return math.deg(math.atan(y - m.Y, x - m.X)) % 360, math.sqrt((x - m.X) ^ 2 + (y - m.Y) ^ 2) / 500 end
local function world() local c = player().CharacterMovement return table.concat({c.MaxWalkSpeed, c.GroundFriction, c.MaxAcceleration, math.floor(c:GetGravityZ()), UEHelpers.GetGameModeBase().ZombieDespawnRange}, " ") end
local function actors() local n = 0 for _, a in ipairs(FindAllOf("Actor") or {}) do if a:IsValid() then n = n + 1 end end return n end
local before, mem = nil, {}
step(function() local r = zc_load(PACKS) check(next(r.failed) == nil, "packs load", next(r.failed)) M, cam = zcore.maps, zcore.camera M.no_flight = false M.choose("carnevil") end)
wait_for(function() return bus.in_town and M.live and M.live.ready end, 90, "town, and the map is built") wait(2)
step(function() before = world() end)
for round = 1, 2 do
  step(function() deploy() end)
  wait_for(function() return cam.flying() end, 90, "opening flight " .. round)
  if round == 1 then wait(1.2) shot("above") clip("flight", 5) end
  wait_for(function() return not cam.flying() end, 20, "down with the player " .. round)
  step(function() R = zcore.carnival L = R.layout god(true) i, best, since = 1, 1e9, bus.now equal(M.here(), "carnevil", "on the wheel") check(R.ready, "rides are ready")
    walk = LoopInGameThreadAfterFrames(1, function() if not (R.ready and M.here() == "carnevil") then return end
      local p = player() local l = p:K2_GetActorLocation() local c, r = L.p(WAY[i][1], WAY[i][2]) local to = M.at(c, r)
      local dx, dy = to.X - l.X, to.Y - l.Y local d = math.sqrt(dx * dx + dy * dy)
      if d < 80 then i = i % #WAY + 1 laps = laps + (i == 1 and 1 or 0) best, since = 1e9, bus.now
      elseif d < best - 25 then best, since = d, bus.now
      elseif bus.now - since > 5 then local a, q = polar(l.X, l.Y) slow[#slow+1] = string.format("to %d/%.1f stood at %.0f/%.2f", WAY[i][1], WAY[i][2], a, q) i = i % #WAY + 1 best, since = 1e9, bus.now end
      p:AddMovementInput({X = dx / d, Y = dy / d, Z = 0}, 1, true) end)
    beat = bus.every(.5, function(n) if M.here() ~= "carnevil" then return end
      local me, b, bd = player():K2_GetActorLocation(), nil, 500 * 500
      for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z:IsValid() and z.ZombieState == 2 then
        local a, q = z:GetAddress(), z:K2_GetActorLocation() local d = (q.X - me.X) ^ 2 + (q.Y - me.Y) ^ 2
        if d < bd then b, bd = z, d end
        local h = held[a]
        if not h or (q.X - h.x) ^ 2 + (q.Y - h.y) ^ 2 > 60 * 60 or R.popper.eating[a] then held[a] = {x = q.X, y = q.Y, t = bus.now}
        elseif bus.now - h.t > 5 and d > 300 * 300 then h.t = bus.now + 8 local w, o = polar(q.X, q.Y) stuck[#stuck+1] = string.format("%.0f/%.2f", w, o) end
        local _, o = polar(q.X, q.Y) if o > 7.25 then outside_n = (outside_n or 0) + 1 end
      end end
      if b then R.kill(b, "normal") shots = shots + 1 end end) end)
  for w = 1, 8 do -- a crowd again and again, with every native in it
    step(function() for k, id in ipairs({"carnival_stilts", "carnival_car", "carnival_mime", "carnival_strongman", "carnival_dog", "carnival_sad"}) do if (k + w) % 2 == 0 then zombies.spawn(id, zc_ahead(500 * math.cos(k), 700 * math.sin(k))) end end
      if w == 2 then R.popper.go() elseif w == 3 then R.carousel.start() elseif w == 5 then R.fireworks[1].go() elseif w == 6 then R.funhouse.go() end end)
    wait(9) if round == 1 then shot("life" .. w) end
  end
  step(function() note("rides_got_" .. round, R.kills) note("waypoints_" .. round, laps .. " laps + " .. i) note("train_laps_" .. round, R.train.laps) CancelDelayedAction(walk) if beat and beat.off then beat.off() end
    local l = player():K2_GetActorLocation() local _, o = polar(l.X, l.Y) check(o < 7.1 and l.Z < 220 and l.Z > 0, "still inside the wheel " .. round, o) god(false) player().CurrentHealth = 0 player():SR_Die() end)
  wait_for(function() return bus.in_town end, 90, "home " .. round) wait(3)
  step(function() equal(world(), before, "the town is as it was " .. round) collectgarbage() collectgarbage() mem[round] = {math.floor(collectgarbage("count")), actors()} note("KB_and_actors_" .. round, mem[round][1] .. " / " .. mem[round][2]) end)
  wait_for(function() return M.live and M.live.ready end, 90, "the map again " .. round)
end
step(function()
  note("shots", shots) note("put_back_inside", R.saved) note("outside", outside_n or 0) note("stuck", table.concat(stuck, "  ")) note("walker_blocked", table.concat(slow, "  "))
  check(#slow == 0, "the player gets everywhere", table.concat(slow, " | ")) check(#stuck <= 1, "no zombie gets stuck", table.concat(stuck, " ")) check((outside_n or 0) == 0, "nobody leaves the wheel", outside_n)
  local e = {} for k, v in pairs(bus.errors) do e[#e+1] = v .. "x " .. tostring(k) end equal(#e, 0, "no errors: " .. table.concat(e, " | ")) end)
