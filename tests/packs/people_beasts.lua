-- Pack "people", our own creatures: every kind gets other colours and small things, they sit on the right part, leave the body in time (or it could not be used again), and nothing breaks on any map.
--   python tools/ztest.py run tests/packs/people_beasts.lua --mode null --start town --timeout 900
local PACKS = {"example", "carnival", "frost", "graves", "beach", "area52", "freaks", "people"}
local MAPS = {"old", "carnevil", "frost", "graves", "beach", "area52"}
local OF = {old = {"slime", "gentleman_spider", "freaks_baby", "freaks_couch", "freaks_gnome", "freaks_gnome2", "freaks_grill", "freaks_mailbox", "freaks_mower", "freaks_paperboy", "freaks_vacuum"},
  carnevil = {"carnival_car", "carnival_dog", "carnival_mime", "carnival_sad", "carnival_stilts", "carnival_strongman", "carnival_tiny"}, frost = {"frost_boney", "frost_ginger", "frost_penguin", "frost_skier", "frost_snowman"},
  graves = {"graves_bog", "graves_bones", "graves_coffin", "graves_ghost", "graves_hand", "graves_scarecrow"}, beach = {"beach_crab", "beach_floatie", "beach_guard", "beach_surfer", "beach_tourist"},
  area52 = {"area52_cactus", "area52_cow", "area52_coyote", "area52_grey", "area52_hazmat", "area52_jockey"}}
local MAIN = FName("MainColor")
local STYLES = {"normal", "burn", "explode", "axe", "freeze", "energy", "volley"}
local M, C
local function errors() local e = {} for k, c in pairs(bus.errors) do e[#e+1] = k .. " x" .. c end return table.concat(e, "\n") end
local function worn()                                   -- what is still marked as worn although nobody alive wears it
  local n, alive = 0, {} for h, rec in pairs(M.dressed_beasts) do if rec.z.ZombieState == 0 then n = n + 1 elseif not h.people.dead then alive[h.people.look] = (alive[h.people.look] or 0) + 1 end end
  for _, K in pairs(M.beasts) do for _, e in ipairs(K.things) do if e.by and not M.dressed_beasts[e.by] then n = n + 1 end end for _, l in ipairs(K.looks) do n = n + math.abs(l.used - (alive[l] or 0)) * 100 end end return n end
local function stuck() local bad = 0 for _, c in ipairs(FindAllOf("ProceduralMeshComponent") or {}) do if c:IsValid() then local p = c:GetAttachParent() if p:IsValid() and p:IsA(StaticFindObject("/Script/ProceduralMeshComponent.ProceduralMeshComponent")) and not p:IsVisible() and c:IsVisible() then bad = bad + 1 end end end return bad end
step(function() local l = zc_load(PACKS) for p, e in pairs(l.failed) do note("FAILED " .. p, e) end check(next(l.failed) == nil, "all packs load") M, C = l.loaded.people.people, zcore.creatures end)
wait_for(function() return bus.in_town end, 15, "town")
local t0
step(function() t0 = os.clock() end)
wait_for(function() return M.loaded() end, 240, "everything loaded in town")
step(function() note("slowest piece", M.slow) note("loaded in town after seconds", string.format("%.0f", os.clock() - t0)) local s = 0 for _, t in ipairs(M.bites) do s = s + t end table.sort(M.bites) note("loading: pieces, seconds of work, slowest ms", string.format("%d %.2f %.0f %.0f %.0f", #M.bites, s, M.bites[#M.bites] * 1000, M.bites[#M.bites - 1] * 1000, M.bites[#M.bites - 8] * 1000)) end)
for _, id in ipairs(MAPS) do
  step(function() zcore.maps.choose(id ~= "old" and id or nil) end) wait_for(function() return id == "old" or zcore.maps.live and zcore.maps.live.ready and zcore.maps.live.def.id == id end, 90, "map " .. id)
  step(function() deploy() end)
  wait_for(function() return bus.in_mission end, 45, "mission on " .. id) wait(2)
  step(function() god(true) zc_guns(false) zc_quiet(true) M.bites = {} end)
  wait_for(function() return M.loaded() end, 120, "natives loaded on " .. id)
  local colours, things, bad, dressed = {}, {}, {}, 0
  for round, style in ipairs(STYLES) do
    step(function()
      for i, n in ipairs(OF[id]) do for k = 1, #OF[id] > 8 and 2 or 3 do zombies.spawn(n, zc_ahead(420 + 45 * i, (k - 2) * 160), {level = 1}) end end
    end) wait(1.6)
    step(function()
      local seen = {}
      for h, rec in pairs(M.dressed_beasts) do
        dressed = dressed + 1
        local p, t = h.people, rec.type
        colours[t], things[t] = colours[t] or {}, things[t] or {}
        colours[t][p.look.i] = true
        local key = t .. p.look.i .. (p.thing and p.thing.name or "")
        if not p.dead and seen[key] then bad["two the same: " .. t] = true end if not p.dead then seen[key] = true end
        if p.look.tex and h.mat:K2_GetTextureParameterValue(MAIN):GetAddress() ~= p.look.tex:GetAddress() then bad["wrong picture " .. t] = true end
        local e = p.thing
        if e then things[t][e.name] = true
          if not e.c:IsVisible() and (e.on or h.parts[e.part]:IsVisible() and not rec.data.thin) then bad["invisible " .. key] = true end      -- hidden is right only while its part is hidden or the ghost is thin
          if e.c:GetAttachParent():GetAddress() ~= h.parts[e.part]:GetAddress() then bad["on the wrong part " .. key] = true end
          local a, b = e.c:K2_GetComponentToWorld(), h.parts[e.part]:K2_GetComponentToWorld()
          if math.abs(a.Translation.X - b.Translation.X) + math.abs(a.Translation.Y - b.Translation.Y) + math.abs(a.Translation.Z - b.Translation.Z) > .5 then bad["left behind " .. key] = true end end
      end
      local l = {} for _, r in ipairs(zombies.live) do l[#l+1] = r end for _, r in ipairs(l) do if not r.dead then pcall(zombies.kill, r, style) end end
    end) wait(1.2)
    step(function() if stuck() > 0 then bad["seen on a hidden body after " .. style] = true end zc_quiet(true) end) wait(.8)
  end
  wait(5)
  step(function()
    local few, l = {}, {} for _, n in ipairs(OF[id]) do local a, b = 0, 0 for _ in pairs(colours[n] or {}) do a = a + 1 end for _ in pairs(things[n] or {}) do b = b + 1 end l[#l+1] = n .. " " .. a .. "/" .. b if a < 4 or b < 2 then few[#few+1] = n .. " " .. a .. "/" .. b end end
    note(id .. ": colours / things seen", table.concat(l, ", ")) note(id .. ": dressed", dressed) equal(table.concat(few, ", "), "", id .. ": every kind in many looks")
    local b = {} for k in pairs(bad) do b[#b+1] = k end equal(table.concat(b, "; "), "", id .. ": right picture, right part, nothing left visible") equal(worn(), 0, id .. ": everything was given back")
    if #M.bites > 0 then table.sort(M.bites) note(id .. ": loading during the mission, slowest ms", #M.bites .. " " .. math.floor(M.bites[#M.bites] * 1000)) end
    zc_quiet(false) god(false) player().CurrentHealth = 0 player():SR_Die() end)
  wait_for(function() return bus.in_town end, 60, "home from " .. id) wait(2)
end
step(function() note("ms per creature, slowest, how many", string.format("%.2f %.2f %d", M.spent_beasts / M.count_beasts * 1000, M.slowest_beast * 1000, M.count_beasts)) equal(errors(), "", "no errors") end)
