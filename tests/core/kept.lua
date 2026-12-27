-- The originals of our creatures must outlive a change of level.   --mode null --start mission
local d, addr
local function look(when)
  local m = d.parts[1]
  local o = m.original
  local ok = o and o:IsValid()
  note(when, ok and (o:GetFullName():sub(1, 110) .. "  rooted " .. tostring(o:HasAnyInternalFlags(0x40000000)) .. " " .. tostring(o:GetAddress() == addr)) or "gone")
  return ok and o:GetFullName():find("zcore_keep_") ~= nil
end
step(function() zc_load({"example"}) end)
wait_for(function() return bus.in_mission end, 8, "mission")
wait_for(function() return zcore.creatures.waiting() == 0 end, 60, "ready ahead of time")
step(function() d = zcore.assets.creature(zcore.zombies.types.gentleman_spider.creature) addr = d.parts[1].original:GetAddress() check(look("in the mission"), "there it is") end)
for i = 1, 3 do
  step(function() god(false) player().CurrentHealth = 0 player():SR_Die() end)
  wait_for(function() return bus.in_town end, 60, "home") wait(2)
  step(function() ExecuteInGameThread(function() end) check(look("town " .. i), "still there in town") local m = d.parts[1] note("mat", m.original:GetMaterial(0):GetFullName():sub(1, 100)) end)
  step(function() deploy() end)
  wait_for(function() return bus.in_mission end, 45, "mission again") wait(2)
  step(function() check(look("mission " .. i), "still there in the mission") equal(d.parts[1].original:GetAddress(), addr, "the very same one") end)
end
