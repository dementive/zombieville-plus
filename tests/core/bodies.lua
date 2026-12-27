-- Bodies of our creatures are used again: the second round looks like the first, whatever killed the first.   --mode hidden --start mission
local IDS = {"gentleman_spider", "slime", "freaks_couch", "freaks_vacuum", "freaks_mailbox", "freaks_baby"}
local STYLES = {"burn", "freeze", "explode", "normal", "energy", "axe"}
local C, first, slow = nil, {}, 0
step(function() zc_load({"example", "freaks"}) C = zcore.creatures end)
wait_for(function() return bus.in_mission end, 8, "mission")
wait_for(function() return C.waiting() == 0 end, 60, "everything is ready ahead of time")
local function round(n)
  step(function() zc_quiet(true) zc_guns(false) god(true) zombies.natural = false
    local worst = 0
    for i, id in ipairs(IDS) do local t = os.clock() zombies.spawn(id, zc_ahead(340 + 40 * (i % 2), -500 + 170 * i)) worst = math.max(worst, os.clock() - t) end
    note("slowest spawn in ms, round " .. n, string.format("%.1f", worst * 1000)) end)
  wait(2.2) shot("round" .. n)
  step(function()
    equal(#C.live, #IDS, "round " .. n .. ": all of them stand there")
    for _, h in ipairs(C.live) do
      local id = h.path:match("[^/]+$") local ok, seen = true, 0
      for _, c in ipairs(h.parts) do ok = ok and c:IsValid() and c:GetOwner():IsValid() if ok and c:IsVisible() then seen = seen + 1 end end
      first[id] = first[id] or seen
      check(ok and seen == first[id], id .. ": every part is there and visible", seen .. " of " .. #h.parts)
      check(h.root.RelativeRotation.Yaw == 0 and h.root.RelativeRotation.Pitch == 0, id .. ": stands straight")
    end
  end)
  step(function() for i, r in ipairs({table.unpack(zombies.live)}) do zombies.kill(r, STYLES[(i + n) % #STYLES + 1]) end end)
  wait(6.5) step(function() equal(#C.live, 0, "all gone") end)
end
for n = 1, 4 do round(n) end
step(function() local e = 0 for k in pairs(bus.errors) do e = e + 1 note("error", k) end equal(e, 0, "no errors") end)
