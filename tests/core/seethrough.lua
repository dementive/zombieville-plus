-- Houses, trees and tents between the camera and the player turn to glass, and come back. Run with --mode hidden --start mission
local g, homes, n0 = nil, {}, 0
local function put(x, y) player():K2_SetActorLocation({X = x, Y = y, Z = 90}, false, {}, true) end
step(function() zc_load({"carnival"}) zc_quiet(true) zc_guns(false) g = zcore.seethrough zcore.camera.view("classic") end)
wait_for(function() return g.ready end, 10, "the town to be looked at")
step(function()
  for _, n in ipairs({"BP_House1A_C", "BP_House2A_C", "BP_House3B_C"}) do for _, a in ipairs(FindAllOf(n) or {}) do if a:IsValid() and not homes[n] then homes[n] = a homes[#homes+1] = a end end end
  local l = homes[1]:K2_GetActorLocation() put(l.X + 420, l.Y) end) wait(1)
local mat
step(function() check(g.count() >= 1, "the house in front is glass", g.count()) end) shot("house_classic")
step(function() zcore.camera.view("roomy") end) wait(1) shot("house_roomy")
step(function() zcore.camera.set{yaw = 120} end) wait(1) shot("house_turned")
step(function() zcore.camera.set{yaw = 0} local l = homes[1]:K2_GetActorLocation() put(l.X - 700, l.Y) end) wait(1.2)
step(function() local l = homes[1]:K2_GetComponentsByClass(StaticFindObject("/Script/Engine.StaticMeshComponent")) local bad = 0
  for _, c in ipairs(l) do c = c.get and c:get() or c for i = 0, c:GetNumMaterials() - 1 do local m = c:GetMaterial(i) if not m:IsValid() or m:GetBaseMaterial():GetFName():ToString() == "M_MYWIDGE" then bad = bad + 1 end end end
  equal(bad, 0, "the house has its own materials back") end) shot("house_back")
-- walk along a row of houses: film
step(function() local l = homes[1]:K2_GetActorLocation() put(l.X + 420, l.Y - 900) zcore.input.hold = nil end) wait(.5)
step(function() local t = 0 local l = homes[1]:K2_GetActorLocation() walker = bus.on("frame", function(dt) t = t + dt if t < 5 then local s = FindFirstOf("EnhancedInputLocalPlayerSubsystem") s:InjectInputVectorForAction(pc().MoveAction, {X = 0, Y = .8, Z = 0}, {}, {}) end end) end) clip("walk_behind_houses", 5)
local built
step(function() walker.off() zcore.maps.build("carnevil", function() built = true end) end)
wait_for(function() return built end, 90, "the carnival") 
local big = {}
step(function() zcore.maps.enter() for _, p in ipairs(zcore.maps.defs.carnevil.props) do if p[1]:find("big_top") or p[1]:find("ferris_wheel") or p[1]:find("funhouse") or p[1] == "Tree" then big[p[1]] = big[p[1]] or p end end end) wait(1.5)
for _, n in ipairs({"big_top", "ferris_wheel", "funhouse", "Tree"}) do
  step(function() for k, p in pairs(big) do if k:find(n) then local a = zcore.maps.at(p[2], p[3]) put(a.X + (n == "Tree" and 190 or n == "big_top" and 950 or 420), a.Y) note(n, g.count()) end end end) wait(1.2) shot(n)
end
step(function() zcore.maps.clear() local e = {} for k, v in pairs(bus.errors) do e[#e+1] = k .. " x" .. v end equal(#e, 0, "no errors: " .. table.concat(e, " | ")) end)
