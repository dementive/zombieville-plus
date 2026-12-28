-- Pack "people": nobody twice, looks only (hit box, speed, health, money), every kind of death, pooled zombies get a new person, everything put back.
--   python tools/ztest.py run tests/packs/people.lua --mode null --start mission --timeout 300
local M, g
local MAIN = FName("MainColor")
local function up() local l = {} for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 1 or z.ZombieState == 2 then l[#l+1] = z end end return l end
local function facts(z) local c = z.CapsuleComponent return string.format("type %d: %.1f %.1f %.2f %.2f %.2f", z.ZombieType, c:GetScaledCapsuleRadius(), c:GetScaledCapsuleHalfHeight(), z:GetActorScale3D().X, z.MoneyRange.X, z.MoneyRange.Y) end
local function dead() local l = {} for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 3 then l[#l+1] = z end end return l end
local function worn() local n = 0 for _ in pairs(M.wearers) do n = n + 1 end return n end
local function key(p) local t = {} for _, e in ipairs(p.things) do t[#t+1] = e.name end return p.skin.name .. ":" .. table.concat(t, "+") end
local KINDS = {"Basic", "Fast", "Slow", "Boomer", "Spitter"}
local plain, pool_tex, size0, kinds = {}, {}, {}, {}
local function crowd(n) local l = player():K2_GetActorLocation() for i = 1, n do local z = free_zombie(g[KINDS[(i - 1) % 5 + 1] .. "Zombies"]) if z then z:Spawn({X = l.X + math.cos(i * 2.4) * (300 + i * 12), Y = l.Y + math.sin(i * 2.4) * (300 + i * 12), Z = l.Z}, player(), .1, 3, false) end end end
step(function() zc_load({}) end)
wait_for(function() return bus.in_mission end, 8, "the mission")
step(function() zc_quiet(true) zc_guns(false) god(true) g = UEHelpers.GetGameModeBase() end) wait(1)
step(function() for i, k in ipairs(KINDS) do local z = free_zombie(g[k .. "Zombies"]) pool_tex[i - 1] = z.myDMI:K2_GetTextureParameterValue(MAIN):GetAddress() size0[i - 1] = z.Mesh.RelativeScale3D.X end note("own mesh sizes", size0) crowd(25) end) wait(.5)
step(function() for _, z in ipairs(up()) do plain[facts(z)] = true end zc_quiet(true) end) wait(1)
step(function() local r = zc_load({"people"}) check(next(r.failed) == nil, "pack loads", next(r.failed) and select(2, next(r.failed))) M = r.loaded.people.people M.hurry = true end)
wait_for(function() return M.loaded() end, 240, "everything loaded")
local styles, looks, twice, hats, odd, before = {"normal", "burn", "explode", "axe", "freeze", "energy", "volley"}, {}, 0, 0, {}, {}
for round, style in ipairs(styles) do
  step(function() crowd(20) end) wait(2.6)
  step(function()
    local seen, on = {}, {}
    for a, p in pairs(M.wearers) do
      local k = key(p) if seen[k] then twice = twice + 1 end seen[k] = true looks[k] = true kinds[p.kind] = (kinds[p.kind] or 0) + 1
      for _, e in ipairs(p.things) do if on[e.name] then hats = hats + 1 end on[e.name] = true if not e.c:IsVisible() or not e.c:GetAttachParent():IsValid() or e.c:GetAttachSocketName():ToString() ~= e.bone then odd["invisible " .. e.name] = true end end
      local f = facts(p.z) if not plain[f] then odd[f] = true end
      if p.z.myDMI:K2_GetTextureParameterValue(MAIN):GetAddress() ~= p.skin.tex:GetAddress() then odd["wrong picture"] = true end
    end
    if round == 1 then check(worn() >= 15, "a crowd of people", worn()) end
    local st = {} for _, z in ipairs(up()) do st[z.ZombieState] = (st[z.ZombieState] or 0) + 1 end note(round .. " " .. style, string.format("%d people, %d climbing, %d up, dressed %d", worn(), st[1] or 0, st[2] or 0, M.dressed))
    for i, z in ipairs(up()) do zombies.kill(z, style) end
  end) wait(.2)
  step(function() if round <= 2 then local n, right = 0, 0 for _, c in ipairs(FindAllOf("SkelMeshEffect") or {}) do pcall(function() if c:GetClass():GetFName():ToString():find("Erupt") then return end if c.bHidden then return end for _, q in ipairs({"DMI1", "myDMI"}) do pcall(function() local m = c[q] if m and m:IsValid() then local t = m:K2_GetTextureParameterValue(MAIN) if t:IsValid() then n = n + 1 if t:GetAddress() ~= pool_tex[0] and t:GetAddress() ~= pool_tex[1] and t:GetAddress() ~= pool_tex[2] and t:GetAddress() ~= pool_tex[3] and t:GetAddress() ~= pool_tex[4] then right = right + 1 end end end end) end end) end note("corpses with their own clothes, " .. style, right .. " of " .. n) end end)
  wait_for(function() return #dead() == 0 end, 25, "bodies back in the pool") wait(.6)
  step(function() equal(worn(), 0, "all gave their things back after " .. style) end)
end
step(function()
  equal(twice, 0, "no two the same at the same time") equal(hats, 0, "no thing worn twice") local o = {} for k in pairs(odd) do o[#o+1] = k end equal(table.concat(o, ", "), "", "hit box, size and money as always, right pictures")
  local n = 0 for _ in pairs(looks) do n = n + 1 end note("different people so far", n) note("names said", M.said) for _, k in ipairs(KINDS) do check((kinds[k] or 0) > 10, k .. " dressed", kinds[k]) end note("ms per spawn, slowest", string.format("%.2f %.2f of %d", M.spent / M.dressed * 1000, M.slowest * 1000, M.dressed)) note("loading: pieces, slowest ms", #M.bites .. " " .. math.floor(M.slowest_bite * 1000) .. " " .. M.slow)
  zombies.define("people_t", {base = "Basic", chance = 0, health = 1}) crowd(6) own = zombies.spawn("people_t", zc_ahead(500), {level = 1})
end) wait(2)
step(function() local r = own note("own type", r and r.z.ZombieState) local p = r and M.wearers[r.z:GetAddress()] check(p and r.skin and r.skin:GetAddress() == p.skin.tex:GetAddress() and r.z.myDMI:K2_GetTextureParameterValue(MAIN):GetAddress() == p.skin.tex:GetAddress(), "an own type on the game's body gets clothes too")
  zcore.stop() local bad = 0 for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if pool_tex[z.ZombieType] and z.myDMI:IsValid() then local s = z.Mesh.RelativeScale3D.X if z.myDMI:K2_GetTextureParameterValue(MAIN):GetAddress() ~= pool_tex[z.ZombieType] or math.abs(s - size0[z.ZombieType]) > .001 then bad = bad + 1 end end end
  equal(bad, 0, "every zombie is the game's own again after stopping") local e = {} for k, c in pairs(bus.errors) do e[#e+1] = k .. " x" .. c end equal(table.concat(e, "\n"), "", "no errors") end)
