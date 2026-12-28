-- Pack "people", pictures of everybody: each body of the game in a row from both sides, our own creatures the same way, and a mixed crowd at the game's own camera.
--   python tools/ztest.py run tests/packs/people_gallery.lua --mode hidden --quality real --start mission --timeout 600 --owner people_gal
local M, start, spot
local KSL, NONE = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary"), {R = 0, G = 0, B = 0, A = 0}
local KINDS = {"Basic", "Fast", "Slow", "Boomer", "Spitter"}
local function flat(x, y, z) local h = {} return KSL:LineTraceSingleByProfile(player(), {X = x, Y = y, Z = z + 700}, {X = x, Y = y, Z = z - 300}, FName("Pawn"), false, {}, 0, h, true, NONE, NONE, 0) and h.Location.Z end
local function all() local l = {} for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 1 or z.ZombieState == 2 then l[#l+1] = z end end return l end
local function freeze(on) for _, z in ipairs(all()) do z.CustomTimeDilation = on and .001 or 1 end end
local function errors() local e = {} for k, c in pairs(bus.errors) do e[#e+1] = k .. " x" .. c end return table.concat(e, "\n") end
local function crowd(n, near_, far, kinds)
  local g, l, made = UEHelpers.GetGameModeBase(), player():K2_GetActorLocation(), 0
  for i = 1, 400 do
    if made >= n then break end
    local a, d = i * 2.4 + math.random() * .3, near_ + math.random() * (far - near_)
    local x, y = l.X + math.cos(a) * d, l.Y + math.sin(a) * d
    local h = flat(x, y, l.Z)
    if h and math.abs(h - (l.Z - 60)) < 60 then local z = free_zombie(g[kinds[made % #kinds + 1] .. "Zombies"]) if z then z:Spawn({X = x, Y = y, Z = l.Z}, player(), .15, 1, false) made = made + 1 end end
  end
  return made
end
local function in_row(list, gap) for i, z in ipairs(list) do z.CustomTimeDilation = .001 local h = z.CapsuleComponent:GetScaledCapsuleHalfHeight()
  z:K2_SetActorLocation({X = spot.X, Y = spot.Y + (i - (#list + 1) / 2) * gap, Z = spot.Z + h}, false, {}, true) z:K2_SetActorRotation({Pitch = 0, Yaw = 180, Roll = 0}, false) end end
local function view(side, dist) look({X = spot.X, Y = spot.Y, Z = spot.Z + 78}, {dist = dist or 1050, yaw = side == "front" and 10 or 190, pitch = side == "front" and 14 or 26, fov = 52}) hud(false) end
step(function() local r = zc_load({"example", "carnival", "frost", "graves", "beach", "area52", "freaks", "people"}) check(next(r.failed) == nil, "packs load", next(r.failed) and select(2, next(r.failed))) M = r.loaded.people.people M.hurry = true end)
wait_for(function() return bus.in_mission end, 8, "the mission")
step(function() zombies.natural = false zc_quiet(true) zc_guns(false) god(true) start = player():K2_GetActorLocation() for _, id in ipairs({"carnevil", "frost", "graves", "beach", "area52"}) do M.load(id) end end)
wait_for(function() return M.loaded() end, 400, "everything loaded")
step(function()
  for i = 1, 4000 do local tight = i > 1500
    local x, y, ok, z0 = start.X + math.random(-1500 - i * 2, 1500 + i * 2), start.Y + math.random(-1500 - i * 2, 1500 + i * 2), true, nil
    for dx = tight and -450 or -900, tight and 450 or 900, 150 do for dy = tight and -480 or -640, tight and 480 or 640, 160 do local z = flat(x + dx, y + dy, start.Z) z0 = z0 or z if not z or math.abs(z - z0) > 8 then ok = false break end end if not ok then break end end
    if ok then spot = {X = x, Y = y, Z = z0} break end
  end
  check(spot, "open ground")
end)
for _, k in ipairs(KINDS) do for round = 1, 2 do
  step(function() player():K2_SetActorLocation(start, false, {}, true) M.on = true zc_guns(false) crowd(8, 260, 700, {k}) end) wait(3.4)
  step(function() zc_guns(false) local l = all() player():K2_SetActorLocation({X = spot.X + 60, Y = spot.Y + 850, Z = spot.Z + 90}, false, {}, true) in_row(l, (k == "Slow" or k == "Boomer") and 150 or 120) view("front")
    local n = {} for _, p in pairs(M.wearers) do local t = {} for _, e in ipairs(p.things) do t[#t+1] = e.name end n[#n+1] = p.skin.name .. " " .. table.concat(t, "+") end note(k .. round, n) end) wait(.3)
  shot("row_" .. k .. round .. "_front") step(function() view("back") end) shot("row_" .. k .. round .. "_back")
  step(function() freeze(false) zc_quiet(true) end) wait(.8)
end end
local TYPES = ONLY_TYPES or {"slime", "gentleman_spider", "freaks_baby", "freaks_couch", "freaks_gnome", "freaks_gnome2", "freaks_grill", "freaks_mailbox", "freaks_mower", "freaks_paperboy", "freaks_vacuum", "carnival_car", "carnival_dog", "carnival_mime", "carnival_sad", "carnival_stilts", "carnival_strongman", "carnival_tiny",
  "frost_boney", "frost_ginger", "frost_penguin", "frost_skier", "frost_snowman", "graves_bog", "graves_bones", "graves_coffin", "graves_ghost", "graves_hand", "graves_scarecrow", "beach_crab", "beach_floatie", "beach_guard", "beach_surfer", "beach_tourist", "area52_cactus", "area52_cow", "area52_coyote", "area52_grey", "area52_hazmat", "area52_jockey"}
for _, n in ipairs(TYPES) do
  local row
  step(function() player():K2_SetActorLocation({X = spot.X + 60, Y = spot.Y + 850, Z = spot.Z + 90}, false, {}, true) zc_guns(false) row = {} for i = 1, 6 do local r = zombies.spawn(n, {X = spot.X, Y = spot.Y + (i - 3.5) * 170, Z = spot.Z + 4}, {level = 1}) if r then row[#row+1] = r end end
    bus.after(3.4, function() zc_guns(false) local l = {} for i, r in ipairs(row) do if r.z:IsValid() and r.z.ZombieState > 0 then l[#l+1] = r.z end end in_row(l, 170) end) end) wait(3.7)
  step(function() view("front", 1100) local t = {} for _, r in ipairs(row) do local p = r.creature and r.creature.people t[#t+1] = p and p.look.i .. (p.thing and p.thing.name or "") or "-" end note(n, table.concat(t, " ")) end) wait(.3)
  shot("b_" .. n .. "_front") step(function() view("back", 1100) end) shot("b_" .. n .. "_back")
  step(function() freeze(false) zc_quiet(true) end) wait(.5)
end
step(function() look_normal() hud(true) player():K2_SetActorLocation(start, false, {}, true) end) wait(1)
step(function() crowd(20, 260, 780, KINDS) local l = player():K2_GetActorLocation() for i, n in ipairs({"slime", "freaks_gnome", "freaks_mailbox", "freaks_grill"}) do zombies.spawn(n, {X = l.X + math.cos(i * 1.57 + .5) * 420, Y = l.Y + math.sin(i * 1.57 + .5) * 420, Z = l.Z}, {level = 1}) end end) wait(2.8)
step(function() freeze(true) hud(false) end) shot("crowd_mixed")
step(function() freeze(false) hud(true) zc_quiet(true) note("errors", errors()) equal(errors(), "", "no errors") end)
