-- Run with --mode null --start town --timeout 300   (crates are only moved by a real landing, so it starts in town)
-- every weapon crate of Mount Kill-a-man-jaro: walked up to from its front side, from two steps away, until it opens
local maps, mine, walk = nil, {}, nil
step(function() zc_load({"frost"}) maps = zcore.maps maps.choose("frost") end)
wait_for(function() return bus.in_town and maps.live and maps.live.ready end, 90, "the map is built")
wait(1) step(function() deploy() end)
wait_for(function() return maps.on_map and maps.here() == "frost" end, 90, "the landing") wait(3)
step(function() god(true) zc_guns(false) zc_quiet(true) end)
step(function() local F = zcore.packs.loaded.frost.inside F.R.avalanche.due, F.R.plow.due, F.R.blizzard.due = zcore.bus.now + 999, zcore.bus.now + 999, zcore.bus.now + 999 end)
step(function()
  for _, c in ipairs(FindAllOf("WeaponCrate") or {}) do if c:IsValid() then
    local l = c:K2_GetActorLocation()
    for i, w in ipairs(maps.live.def.crates) do local a = maps.at(w[1], w[2]) if (a.X - l.X) ^ 2 + (a.Y - l.Y) ^ 2 < 60 ^ 2 then mine[i] = c end end
  end end
  local n = 0 for i in pairs(mine) do n = n + 1 end
  local o = {} for _, c in ipairs(FindAllOf("WeaponCrate") or {}) do if c:IsValid() and #o < 12 then local l = c:K2_GetActorLocation() local col, row = zcore.packs.loaded.frost.inside.sheet(l.X, l.Y) o[#o+1] = {c:GetFName():ToString(), math.floor(col) / 500, math.floor(row) / 500, math.floor(l.Z)} end end
  note("crates_found", o) local w = maps.at(maps.live.def.crates[1][1], maps.live.def.crates[1][2]) local l = player():K2_GetActorLocation() note("first_should_be", {math.floor(w.X), math.floor(w.Y), math.floor(l.X), math.floor(l.Y)})
  check(n == #maps.live.def.crates, "every crate stands where the plan says", n .. " of " .. #maps.live.def.crates)
end)
local list, open, shut = {}, 0, {}
for i = 1, 10 do
  step(function() if walk then CancelDelayedAction(walk) walk = nil end local c = mine[i] if not c then return end
    local l, s = c:K2_GetActorLocation(), c.TriggerSphere:K2_GetComponentLocation()
    local a, b = s.X - l.X, s.Y - l.Y local d = math.max(1, math.sqrt(a * a + b * b))
    player():K2_SetActorLocation({X = l.X + a / d * 260, Y = l.Y + b / d * 260, Z = 62}, false, {}, true)
    list[i] = {front = {math.floor(a / d * 10 + .5) / 10, math.floor(b / d * 10 + .5) / 10}, empty_before = c.IsEmpty}
    walk = LoopInGameThreadAfterFrames(1, function() local p = player():K2_GetActorLocation() player():AddMovementInput({X = l.X - p.X, Y = l.Y - p.Y, Z = 0}, 1, true) end) end)
  wait(4)
  step(function() local c = mine[i] if not c then return end local p, l = player():K2_GetActorLocation(), c:K2_GetActorLocation()
    list[i].left = math.floor(math.sqrt((p.X - l.X) ^ 2 + (p.Y - l.Y) ^ 2)) list[i].open = c.IsEmpty if c.IsEmpty then open = open + 1 else shut[#shut + 1] = i end end)
  if i == 1 or i == 8 then shot("crate_" .. i) end
end
step(function() if walk then CancelDelayedAction(walk) end note("crates", list) check(open == 10, "all of them open", {open = open, shut = shut}) note("errors", zcore.bus.errors) check(not next(zcore.bus.errors), "no errors", zcore.bus.errors) end)
