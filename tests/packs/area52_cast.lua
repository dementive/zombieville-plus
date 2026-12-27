-- Portraits of the natives of Area 52 on the studio stage (no map needed): python tools/ztest.py run tests/packs/area52_cast.lua --mode hidden --start mission
local NAMES = {"jockey", "grey", "cow", "tinfoil", "hazmat", "coyote", "cactus"}
local list = {}
local function up() for _, r in ipairs(list) do if r.z.ZombieState ~= 2 then return false end end return #list > 0 end
step(function() local l = zc_load({"area52"}) for k, v in pairs(l.failed) do check(false, "pack " .. k, v) end zcore.area52.auto = false zc_quiet(true) zc_guns(false) god(true) end) wait(.5)
step(function() local at = zc_ahead(900) for i, n in ipairs(NAMES) do local r = zombies.spawn("area52_" .. n, {X = at.X, Y = at.Y + (i - 4) * 170, Z = 60}) check(r, n .. " is there") if r then r.data.milk, r.data.look, r.data.next = 1e9, 1e9, 1e9 list[#list+1] = r end end end)
wait_for(up, 6, "everybody up")
step(function()
  local zs = {} for i, r in ipairs(list) do zs[i] = r.z end
  hud(false) mid = pose(zs, 190)
  for _, r in ipairs(list) do if r.data.asleep then r.data.asleep = false if r.data.hold then zcore.gear.free(r.data.hold) end zcore.creatures.stop(r.creature) zcore.creatures.play(r.creature, "idle") end end
  look(mid, {dist = 1380, pitch = 7, fov = 50})
end) wait(1) shot("cast")
for i, n in ipairs(NAMES) do step(function() local l = list[i].z:K2_GetActorLocation() look({X = l.X, Y = l.Y, Z = l.Z + 45}, {dist = 620, pitch = 10, yaw = 18, fov = 40}) end) wait(.3) shot("portrait_" .. n) end
step(function() local e = {} for k, v in pairs(bus.errors) do e[#e+1] = k .. " x" .. v end equal(#e, 0, "no errors: " .. table.concat(e, " | ")) end)
