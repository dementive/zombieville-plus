-- Records how the five zombies move (every bone, 20 times a second): climbing out, walking at all speeds, lunging, hit, burning, frozen, spitting.
--   python tools/ztest.py run tests/packs/people_record.lua --mode hidden --start mission --timeout 200      then: sh tools/bl.sh peoplekit moves
local OUT = ZMOD .. "/reports/people_raw/"
local BONES = {"MainRoot","Root","Hips","chest","UpperChest","L_Clav","R_Clav","L_Shoulder","R_Shoulder","L_Elbow","R_Elbow","L_Wrist","R_Wrist","Head_Base","Head","Jaw","JawKeyframe","Jaw_Keyframe","Jaw_Physics","L_Hip","R_Hip","L_Knee","R_Knee","joint4","HatWiggle","L_Eye","R_Eye","L_Brow","R_Brow","TieBase","TieEnd"}
local KINDS = {"Basic", "Fast", "Slow", "Boomer", "Spitter"}
local out, n, file, have, names = {}, 0, nil, {}, {}
for i, b in ipairs(BONES) do names[i] = FName(b) end
local function snap(z, kind)
  local m, r = z.Mesh, {}
  have[kind] = have[kind] or {}
  for i, b in ipairs(names) do
    if have[kind][i] == nil then have[kind][i] = m:GetBoneIndex(b) >= 0 end
    if have[kind][i] then local t = m:GetSocketTransform(b, 2) local q, p = t.Rotation, t.Translation r[#r+1] = string.format("%d,%.4f,%.4f,%.4f,%.4f,%.2f,%.2f,%.2f", i, q.X, q.Y, q.Z, q.W, p.X, p.Y, p.Z) end
  end
  n = n + 1
  file:write(kind, ";", z.ZombieState, ";", tostring(z.Attacking), ";", z.BurningAnimation and "burn" or "-", ";", table.concat(r, ";"), "\n")
end
local tick, live = 0, {}
step(function()
  zc_load({}) zc_quiet(true) zc_guns(false) god(true)
  file = assert(io.open(OUT .. "moves.txt", "w"))
end) wait(.6)
step(function()
  bus.on("tick", function(dt)
    tick = tick + dt if tick < .05 then return end tick = 0
    for _, e in ipairs(live) do if e.z:IsValid() and (e.z.ZombieState == 1 or e.z.ZombieState == 2) then snap(e.z, e.kind) end end
  end)
end)
for round = 1, 4 do
  step(function()
    live = {}
    for i, k in ipairs(KINDS) do local z = free_zombie(UEHelpers.GetGameModeBase()[k .. "Zombies"]) if z then z:Spawn(zc_ahead(round == 2 and 150 or 520, (i - 3) * 130), player(), ({.09, .26, .5, 1})[round], 3, false) live[#live+1] = {z = z, kind = k} end end
  end)
  if round == 3 then step(function() run_about(true, 7, .8) end) end
  wait(3)
  step(function() for _, e in ipairs(live) do e.z:PlayHitReact() end end) wait(3)
  if round == 1 then step(function() for i, e in ipairs(live) do pcall(function() e.z.BurningAnimation = true end) end end) wait(2.5) step(function() for i, e in ipairs(live) do pcall(function() e.z.BurningAnimation = false end) end end) end
  wait(5)
  step(function() run_about(false) zc_quiet(true) end) wait(.5)
end
step(function() file:close() note("poses", n) check(n > 800, "enough poses", n) end)
