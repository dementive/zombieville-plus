-- Pack "people", pictures for the player: the same crowd with and without the pack at the game's own camera, a row close up from both sides, and deaths.
--   python tools/ztest.py run tests/packs/people_show.lua --mode hidden --quality real --start mission --timeout 300 --owner people_show
local M, start
local KSL, NONE = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary"), {R = 0, G = 0, B = 0, A = 0}
local function clear_ground(x, y, z)
  local h = {}
  return KSL:LineTraceSingleByProfile(player(), {X = x, Y = y, Z = z + 500}, {X = x, Y = y, Z = z - 300}, FName("Pawn"), false, {}, 0, h, true, NONE, NONE, 0) and math.abs(h.Location.Z - (z - 60)) < 35
end
local function all() local l = {} for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 1 or z.ZombieState == 2 then l[#l+1] = z end end return l end
local function freeze(on) for _, z in ipairs(all()) do z.CustomTimeDilation = on and .001 or 1 end end
local function people() local n = {} for _, p in pairs(M.wearers) do local t = {} for _, e in ipairs(p.things) do t[#t+1] = e.name end n[#n+1] = p.skin.name .. (p.job and "*" or "") .. " " .. table.concat(t, "+") end return n end
local function errors() local e = {} for k, c in pairs(bus.errors) do e[#e+1] = k .. " x" .. c end return table.concat(e, "\n") end
local function crowd(n, near_, far)
  local g, l, made = UEHelpers.GetGameModeBase(), player():K2_GetActorLocation(), 0
  for i = 1, 400 do
    if made >= n then break end
    local a, d = i * 2.4 + math.random() * .3, near_ + math.random() * (far - near_)
    local x, y = l.X + math.cos(a) * d, l.Y + math.sin(a) * d
    if clear_ground(x, y, l.Z) then local z = free_zombie(g.BasicZombies) if z then z:Spawn({X = x, Y = y, Z = l.Z}, player(), .15, 1, false) made = made + 1 end end
  end
  return made
end
step(function() local r = zc_load({"people"}) check(next(r.failed) == nil, "pack loads", next(r.failed) and select(2, next(r.failed))) M = r.loaded.people.people end)
wait_for(function() return bus.in_mission end, 8, "the mission")
step(function() zc_quiet(true) zc_guns(false) god(true) start = player():K2_GetActorLocation() note("mesh scale", FindFirstOf("ZombieCharacter").Mesh.RelativeScale3D.X) end)
wait_for(function() return M.loaded() end, 90, "everything loaded")
step(function() local b, sum = M.bites, 0 for _, t in ipairs(b) do sum = sum + t end table.sort(b) note("loading: pieces, seconds, slowest ms", string.format("%d %.2f  %.0f %.0f %.0f", #b, sum, b[#b] * 1000, b[#b - 1] * 1000, b[#b - 5] * 1000)) note("slowest piece", M.slow) note("errors after loading", errors()) end)
step(function() note("crowd", crowd(19, 260, 780)) end) wait(2.6)
step(function() freeze(true) hud(false) note("people", people()) note("ms per spawn, slowest", string.format("%.2f %.2f", M.spent / M.dressed * 1000, M.slowest * 1000)) end)
shot("crowd_with")
step(function() local l = {} for a, p in pairs(M.wearers) do l[#l+1] = {p.z, a} end for _, e in ipairs(l) do M.undress(e[1], e[2]) end end)
shot("crowd_without")
step(function() freeze(false) zc_quiet(true) end) wait(1)
local spot
local function flat(x, y, z) local h = {} return KSL:LineTraceSingleByProfile(player(), {X = x, Y = y, Z = z + 700}, {X = x, Y = y, Z = z - 300}, FName("Pawn"), false, {}, 0, h, true, NONE, NONE, 0) and h.Location.Z end
step(function()                                          -- an open piece of ground for a row of eight and the camera
  for i = 1, 600 do
    local x, y, ok, z0 = start.X + math.random(-5000, 5000), start.Y + math.random(-5000, 5000), true, nil
    for dx = -900, 900, 300 do for dy = -480, 480, 160 do local z = flat(x + dx, y + dy, start.Z) z0 = z0 or z if not z or math.abs(z - z0) > 4 then ok = false break end end if not ok then break end end
    if ok then spot = {X = x, Y = y, Z = z0} break end
  end
  note("open ground", spot) if spot then player():K2_SetActorLocation({X = spot.X + 60, Y = spot.Y + 900, Z = spot.Z + 90}, false, {}, true) end
end) wait(1)
for round = 1, 3 do
  local row = {}
  step(function() crowd(8, 500, 900) end) wait(2.4)
  step(function()
    row = all() table.sort(row, function(a, b) return a:GetAddress() < b:GetAddress() end)
    for i, z in ipairs(row) do z.CustomTimeDilation = .001 local h = z.CapsuleComponent:GetScaledCapsuleHalfHeight()
      z:K2_SetActorLocation({X = spot.X, Y = spot.Y + (i - (#row + 1) / 2) * 118, Z = spot.Z + h}, false, {}, true) z:K2_SetActorRotation({Pitch = 0, Yaw = 180, Roll = 0}, false) end
    look({X = spot.X, Y = spot.Y, Z = spot.Z + 78}, {dist = 1000, yaw = 10, pitch = 16, fov = 52}) hud(false) note("row " .. round, people())
  end)
  shot("row_front_" .. round)
  step(function() look({X = spot.X, Y = spot.Y, Z = spot.Z + 78}, {dist = 1000, yaw = 190, pitch = 34, fov = 52}) end)
  shot("row_back_" .. round)
  step(function() freeze(false) zc_quiet(true) end) wait(1)
end
step(function() look_normal() player():K2_SetActorLocation(start, false, {}, true) end) wait(1)
-- coming out of the ground, close
local one
step(function() crowd(4, 200, 330) look(start, {dist = 900, yaw = 20, pitch = 35, fov = 45}) end)
clip("climb", 4)
step(function() zc_quiet(true) M.on = false end) wait(1)
step(function() crowd(4, 200, 330) end)
clip("climb_without", 4)
step(function() zc_quiet(true) M.on = true look_normal() end) wait(1)
-- speed: the same standing crowd, dressed and undressed in turns
local sum, frames, on = {[true] = 0, [false] = 0}, {[true] = 0, [false] = 0}, nil
local last_t
step(function() lab_fps = 500 KSL:ExecuteConsoleCommand(pc(), "t.MaxFPS 500", nil) crowd(19, 260, 780) bus.on("tick", function() local t = os.clock() if on ~= nil and last_t then sum[on] = sum[on] + t - last_t frames[on] = frames[on] + 1 end last_t = t end) end) wait(3)
for i = 1, 16 do
  step(function() on = nil M.on = i % 2 == 1 for _, z in ipairs(all()) do if M.on then M.undress(z) M.dress(z) else M.undress(z) end end end) wait(.3)
  step(function() last_t = nil on = i % 2 == 1 end) wait(1.6) step(function() on = nil end)
end
step(function() lab_fps = nil KSL:ExecuteConsoleCommand(pc(), "t.MaxFPS 20", nil) M.on = true note("frame ms with, without", string.format("%.2f %.2f (%d %d frames)", sum[true] / frames[true] * 1000, sum[false] / frames[false] * 1000, frames[true], frames[false])) zc_quiet(true) end) wait(1)
step(function() zc_guns(false) crowd(16, 250, 480) end) wait(2.2)
step(function() M.rare, M.gap = 1, 2.2 local i = 0 bus.every(.4, function() i = i + 1 local l = all() if #l == 0 or i > 18 then return false end zombies.kill(l[1], i % 3 == 0 and "explosion" or "normal") end) end)
clip("names", 7)
wait(1)
step(function() note("names said", M.said) M.rare, M.gap = 1 / 12, 8 local n = 0 for _ in pairs(M.wearers) do n = n + 1 end note("still wearing", n)
  local t = {} for i = 1, 25 do t[i] = M.who({skin = {name = ({"chef", "granny", "mail", "suit", "hawaiian"})[i % 5 + 1]}, job = i % 2 == 0 and "x" or nil}) end note("examples", t)
  note("errors", errors()) equal(errors(), "", "no errors") hud(true) end)
