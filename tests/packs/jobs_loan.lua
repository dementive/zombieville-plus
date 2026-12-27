-- A borrowed weapon lies next to the landing spot and can be picked up like any other. Run with --mode hidden --start mission --timeout 120
local M
local function has(name) local r = false player().EquippedWeapons:ForEach(function(_, w) w = w:get() if w:IsValid() and w:GetClass():GetFName():ToString():lower():find(name:lower()) then r = true end end) return r end
step(function() zc_load({"jobs"}) M = zcore.missions end)
wait_for(function() return M.started end, 12, "the mission")
step(function() zc_quiet(true) god(true) M.take("jobs_gus1") end)
wait(1.5)
step(function()
  local w, r = nil, 1200
  for _, x in ipairs(FindAllOf("BP_WeaponPickup_C") or {}) do local d = x:IsValid() and M.dist(x:K2_GetActorLocation(), M.my_pos()) or 1e9 if d < r then w, r = x, d end end
  check(w and w:IsValid(), "the weapon lies there") check(not has("flame"), "not in the hands yet")
  local q = w:K2_GetActorLocation() note("distance", M.dist(q, M.my_pos())) player():K2_SetActorLocation({X = q.X - 40, Y = q.Y, Z = 66}, false, {}, true)
end)
wait(1) shot("prompt")
press("Two", 1.2) wait(.6) shot("after")
step(function() check(has("flame"), "holding a slot key picks it up") local t = {} player().EquippedWeapons:ForEach(function(_, w) w = w:get() t[#t+1] = w:IsValid() and w:GetClass():GetFName():ToString() or "-" end) note("slots", table.concat(t, " ")) end)
