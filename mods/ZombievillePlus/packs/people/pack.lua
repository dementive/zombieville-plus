-- people: every zombie looks like somebody who used to live here. Clothes, skin and hair are a repainted texture of the game's own zombie; hats, hair-dos, glasses
-- and bags are small models that hang on its bones. Only looks: hit box, health, speed and money are never touched.
--   How it stays cheap: every picture and every thing is made ONCE, a little at a time while the player is in town, and then handed from zombie to zombie. A zombie gets a
--   picture and at most two things when it spawns; after that nothing runs until it dies. As each thing exists once, no two zombies ever wear the same hat.
--   pack.people: wearers (address -> person), kinds, loaded(), dress(z), undress(z)
local zcore, pack = ...
local B, H, A, Z = zcore.bus, require("zcore.hooks"), zcore.assets, zcore.zombies
local UEHelpers = require("UEHelpers")
local KMath = StaticFindObject("/Script/Engine.Default__KismetMathLibrary")
local PMC = StaticFindObject("/Script/ProceduralMeshComponent.ProceduralMeshComponent")
local IDENT = {Rotation = {X=0,Y=0,Z=0,W=1}, Translation = {X=0,Y=0,Z=0}, Scale3D = {X=1,Y=1,Z=1}}
local rnd, floor, sin, cos = math.random, math.floor, math.sin, math.cos
local MAIN = FName("MainColor")
pack.title = "Somebody's Neighbors"
pack.about = "Every zombie is its own person. Some even dressed up."

---------------------------------------------------------------- who there is
local D = assert(loadfile(pack.path .. "/who.lua"))()
local OUTFITS, THINGS, HAIR, BONE, CHANCE, STAYS = D.outfits, D.things, D.hair, D.bone, D.chance, D.stays
local KIND = {[0] = "Basic", "Fast", "Slow", "Boomer", "Spitter"}
local JOB = .34                                         -- how often a matching set
local BUILD, BEAST_BUILD = .06, .045                    -- up to this much bigger or smaller
local THING = .7                                        -- how often one of our own creatures has something small on it

local M = {wearers = {}, kinds = {}, beasts = {}, groups = {}, on = true, spent = 0, dressed = 0, slowest = 0}
pack.people = M
local holder, queue, flying, clock = nil, {}, {}, 0

---------------------------------------------------------------- loading, a little at a time
local krl = StaticFindObject("/Script/Engine.Default__KismetRenderingLibrary")
local function picture(name) local t = krl:ImportFileAsTexture2D(UEHelpers.GetPlayer(), pack.art(name)) return t:IsValid() and t or error("no picture " .. name) end
local function part()
  local c = holder:AddComponentByClass(PMC, true, IDENT, false)
  c:SetCollisionEnabled(0)
  return c
end
-- a group is what comes and goes together: everybody's clothes, or the natives of one map. Its keeper wears every picture, or the engine throws it away.
local function new_group() local G = {slots = 0, sheets = {}, things = {}, keeper = part()} G.keeper:SetVisibility(false, false) return G end
local function keep(G, mat) G.keeper:SetMaterial(G.slots, mat) G.slots = G.slots + 1 return mat end
local function sheet(G, name) G.sheets[name] = G.sheets[name] or keep(G, A.material(holder, picture(name))) return G.sheets[name] end   -- the picture for 16 things
local function thing(G, file, sheets, done, copies)     -- the four bites it takes to make one, and one more for every copy
  local raw, m
  local bites = {
    function() raw = (loadfile(pack.art(file .. ".lua")) or error("no model " .. file))() end,
    function() sheet(G, sheets .. raw.sheet .. ".png") end,
    function()
      m = {v = {}, n = {}, uv = {}, t = raw.t, sheet = raw.sheet, part = raw.part}
      local x, y, h = 0, 0, 0
      for i, q in ipairs(raw.v) do m.v[i] = {X = q[1], Y = q[2], Z = q[3]} x, y, h = x + q[1], y + q[2], h + q[3] end
      for i, q in ipairs(raw.n) do m.n[i] = {X = q[1], Y = q[2], Z = q[3]} end
      for i, q in ipairs(raw.uv) do m.uv[i] = {X = q[1], Y = q[2]} end
      m.mid = {x / #raw.v, y / #raw.v, h / #raw.v} raw = nil
    end,
    function()
      local c = part()
      c:CreateMeshSection_LinearColor(0, m.v, m.t, m.n, m.uv, {}, {}, {}, {}, {}, false, false)
      c:SetMaterial(0, sheet(G, sheets .. m.sheet .. ".png")) c:SetVisibility(false, false)
      local e = {c = c, last = -rnd(), mid = m.mid, part = m.part}
      G.things[#G.things+1] = e
      done(e)
    end}
  for _ = 2, copies or 1 do bites[#bites+1] = bites[4] end
  return bites
end
local function line_up(G, skins, things)                -- pictures and things take turns, so that even the first minute is a mix
  for i = #things, 2, -1 do local j = rnd(i) things[i], things[j] = things[j], things[i] end
  local list, a, b = {}, 1, 1
  while a <= #skins or b <= #things do
    if a <= #skins then list[#list+1] = skins[a] a = a + 1 end
    for _ = 1, 3 do if b <= #things then list[#list+1] = things[b] b = b + 1 end end
  end
  for _, s in ipairs(list) do s.group = G end
  return list
end
local function load_kind(G, kind)
  local K, low = {skins = {}, head = {}, face = {}, body = {}, frames = {}, pairs = {}}, kind:lower()
  M.kinds[kind] = K
  local ok, p = pcall(dofile, pack.art(low .. "_pairs.lua"))
  if ok then K.pairs = p end
  local names, skins, things = {}, {}, {}
  for n in pairs(OUTFITS[kind]) do names[#names+1] = n end
  table.sort(names)
  for i, n in ipairs(names) do skins[i] = {function()
    local t = picture(low .. "_" .. n .. ".png")
    keep(G, A.material(holder, t))
    K.skins[#K.skins+1] = {name = n, tex = t, job = OUTFITS[kind][n], used = 0, last = -rnd()}
  end} end
  for _, where in ipairs({"head", "face", "body"}) do for _, n in ipairs(THINGS[kind][where]) do
    things[#things+1] = thing(G, low .. "_" .. n, low .. "_things", function(e)
      e.name, e.where, e.bone = n, where, BONE[n] or BONE[where]
      K[where][#K[where]+1] = e K[where][n] = e
    end)
  end end
  return line_up(G, skins, things)
end
local PARTS = {"bow", "flower", "star", "badge", "partyhat", "propeller", "duck", "umbrella", "mushroom", "snail", "cherry", "feather", "butterfly", "plaster", "patch"}
local COPIES = {frost_penguin = 3, graves_hand = 3, carnival_tiny = 3}      -- these come in groups: more of the same small things, on other colours
local function load_beasts(id)                          -- our own creatures of one pack
  local G, skins, things, names = new_group(), {}, {}, {}
  M.groups[id] = G
  for n in pairs(D.beasts[id]) do if n ~= "map" and Z.types[n] then names[#names+1] = n end end
  table.sort(names)
  local function file(n) local f = D.beasts[id][n] return "b_" .. (f ~= "" and f or n) .. "_" end
  for i = 1, 4 do for _, n in ipairs(names) do
    M.beasts[n] = M.beasts[n] or {looks = {{i = 0, used = 0, last = -rnd()}}, things = {}, worn = {}}      -- 0: as it always looked
    local K = M.beasts[n]
    skins[#skins+1] = {function()
      local t = picture(file(n) .. i .. ".png")
      keep(G, A.material(holder, t))
      K.looks[#K.looks+1] = {i = i, tex = t, used = 0, last = -rnd()}
    end}
  end end
  for _, n in ipairs(names) do for _, w in ipairs(PARTS) do
    local f = io.open(pack.art(file(n) .. w .. ".lua"), "r")
    if f then f:close() things[#things+1] = thing(G, file(n) .. w, "b_" .. id .. "_things", function(e) e.name = w table.insert(M.beasts[n].things, e) end, COPIES[n]) end
  end end
  return line_up(G, skins, things)
end
local function send(lists, front)                       -- into the queue, the lists taking turns
  local all, i, more = {}, 1, true
  while more do more = false for _, l in ipairs(lists) do if l[i] then more = true for _, f in ipairs(l[i]) do all[#all+1] = {f, l[i].group} end end end i = i + 1 end
  if front then for _, q in ipairs(queue) do all[#all+1] = q end queue = all else for _, q in ipairs(all) do queue[#queue+1] = q end end
end
local function map_people(map)
  if not (holder and holder:IsValid()) then return end
  for id, l in pairs(D.beasts) do if l.map == map.def.id and not M.groups[id] then send({load_beasts(id)}, true) end end
end
local function prepare()
  if holder and holder:IsValid() then return end
  holder = UEHelpers.GetWorld():SpawnActor(StaticFindObject("/Script/Engine.CameraActor"), {X=0,Y=0,Z=-9000}, {Pitch=0,Yaw=0,Roll=0})
  queue, M.kinds, M.beasts, M.groups = {}, {}, {}, {}
  local G, l = new_group(), {}
  for _, k in ipairs({"Basic", "Fast", "Slow", "Boomer", "Spitter"}) do l[#l+1] = load_kind(G, k) end
  send(l) send({load_beasts("freaks"), load_beasts("example")})
  local live = zcore.maps.live
  if live and live.ready then map_people(live) end
end
function M.loaded() return holder ~= nil and #queue == 0 end
local function work()                                   -- one small bite
  local q
  repeat q = table.remove(queue, 1) until not q or not q[2].gone       -- its map may be gone already
  if not q then return end
  local f = q[1]
  local t = os.clock()
  B.guard(nil, "people loading", f)
  t = os.clock() - t
  M.bites = M.bites or {} M.bites[#M.bites+1] = t
  if t > (M.slowest_bite or 0) then M.slowest_bite, M.slow = t, #M.bites .. ": line " .. debug.getinfo(f, "S").linedefined end
end

---------------------------------------------------------------- choosing somebody
local function taken(e)                                  -- every body has its own cap, but only one cap walks around
  if e.by or e.flying then return true end
  if e.where then for _, K in pairs(M.kinds) do local o = K[e.where][e.name] if o and o.by then return true end end end
end
local function free(list, names, ok)                    -- a thing nobody wears now, rather one that was not seen for a while
  local fit = {}
  for _, e in ipairs(names or list) do
    if names then e = list[e] end
    if e and not taken(e) and (not ok or ok(e)) then fit[#fit+1] = e end
  end
  if #fit == 0 then return nil end
  table.sort(fit, function(a, b) return a.last < b.last end)
  return fit[rnd(math.max(1, floor(#fit * .6 + .5)))]
end
local function choose(K, chance)
  local least, fit = math.huge, {}
  for _, s in ipairs(K.skins) do if s.used < least then least = s.used end end
  for _, s in ipairs(K.skins) do if s.used == least then fit[#fit+1] = s end end
  table.sort(fit, function(a, b) return a.last < b.last end)
  local s = fit[rnd(math.max(1, floor(#fit * .6 + .5)))]
  if not s then return nil end
  local p = {skin = s, things = {}, size = 1 + (rnd() * 2 - 1) * BUILD}
  local alone = 0 for _, q in pairs(M.wearers) do if not q.dead then alone = alone + 1 end end
  alone = alone > 16                                    -- a big crowd: one thing each, so that there is enough for everybody
  local job = rnd() < JOB
  local function suits(e) local h = HAIR[e.name] return not h or h[s.name] end
  local head, face, body
  if job then
    head = s.job.head and free(K.head, s.job.head)
    local bad = head and K.pairs[head.name] or {}
    local f, b = s.job.face, s.job.body
    if alone and head then f, b = nil, nil end
    if f and (not b or rnd() < .5) then face = free(K.face, f, function(e) return not bad[e.name] end) elseif b then body = free(K.body, b) end
    p.job = (head or not s.job.head and (face or body)) and s.name or nil
  else
    head = rnd() < chance[1] and free(K.head, nil, suits) or nil
    local bad = head and K.pairs[head.name] or {}
    face = not (alone and head) and rnd() < chance[2] and free(K.face, nil, function(e) return not bad[e.name] end) or nil
    body = not (head and face) and not (alone and (head or face)) and rnd() < chance[3] and free(K.body) or nil
  end
  if s.used > 0 and not (head or face or body) then     -- the same shirt is already walking around: this one needs something
    head = free(K.head, nil, suits) face = not head and free(K.face) or nil body = not head and not face and free(K.body) or nil
  end
  p.things = {head, face, body}
  local l = {} for _, e in pairs({head or false, face or false, body or false}) do if e then l[#l+1] = e end end
  p.things = l
  return p
end

---------------------------------------------------------------- putting it on and taking it off
local function frame(K, z, bone)                         -- where a thing sits, as seen from its bone: the same for every zombie of a kind
  local f = K.frames[bone]
  if f then return f end
  local b = A.rest_pose(z, bone)
  local p = b.Translation
  local t = KMath:MakeRelativeTransform({Rotation = {X=0,Y=0,Z=0,W=1}, Translation = {X=p.X,Y=p.Y,Z=p.Z}, Scale3D = {X=1,Y=1,Z=1}}, b)
  local q, l = t.Rotation, t.Translation
  f = {name = FName(bone), t = {Rotation = {X=q.X,Y=q.Y,Z=q.Z,W=q.W}, Translation = {X=l.X,Y=l.Y,Z=l.Z}, Scale3D = {X=1,Y=1,Z=1}}}
  K.frames[bone] = f
  return f
end
local function park(e)
  e.by, e.flying = nil, nil
  if e.c:IsValid() then e.c:SetVisibility(false, false) e.c:K2_DetachFromComponent(1, 1, 1, false) end
end
function M.undress(z, a)
  a = a or z:GetAddress()
  local p = M.wearers[a]
  if not p then return end
  M.wearers[a] = nil
  if not p.dead then p.skin.used = p.skin.used - 1 end
  for _, e in ipairs(p.things) do if e.by == a then park(e) end end
  if z:IsValid() then
    if p.old and p.old:IsValid() then z.myDMI:SetTextureParameterValue(MAIN, p.old) end
    local k = p.plain or 1
    z.Mesh:SetRelativeScale3D({X = k, Y = k, Z = k})
  end
end
local originals = {}                                     -- the game's own picture of each kind, asked once
function M.dress(z, a, rec)                             -- rec: one of our own types that uses the game's body (the one with the tinfoil hat): new clothes, but nothing near what it wears already
  a = a or z:GetAddress()
  local kind = KIND[z.ZombieType]
  local K = kind and M.kinds[kind]
  if not K or #K.skins == 0 then return end
  local p = choose(K, CHANCE[kind])
  if not p then return end
  if rec and rec.def.wear then for i = #p.things, 1, -1 do if p.things[i].where ~= "body" then table.remove(p.things, i) end end end
  if rec then rec.skin, p.own = p.skin.tex, true end    -- its corpse wears it too
  local old = originals[kind]
  if not (old and old:IsValid()) then old = z.myDMI:K2_GetTextureParameterValue(MAIN) originals[kind] = old end
  p.old, p.z, p.kind, p.address = old, z, kind, a
  clock = clock + 1
  p.skin.used, p.skin.last = p.skin.used + 1, clock
  M.wearers[a] = p
  z.myDMI:SetTextureParameterValue(MAIN, p.skin.tex)
  local mesh = z.Mesh
  p.plain = mesh.RelativeScale3D.X
  local s = p.size * p.plain
  mesh:SetRelativeScale3D({X = s, Y = s, Z = s})
  local through = mesh.bRenderCustomDepth
  for _, e in ipairs(p.things) do
    local f = frame(K, z, e.bone)
    e.by, e.last = a, clock
    e.c:K2_AttachToComponent(mesh, f.name, 2, 2, 2, false)
    e.c:K2_SetRelativeTransform(f.t, false, {}, false)
    if through ~= e.through then e.through = through e.c:SetRenderCustomDepth(through) if through then e.c:SetCustomDepthStencilValue(mesh.CustomDepthStencilValue) end end
    e.c:SetVisibility(true, false)
  end
  return p
end

---------------------------------------------------------------- hats fly off
local function mul(a, b) return {a[4]*b[1]+a[1]*b[4]+a[2]*b[3]-a[3]*b[2], a[4]*b[2]-a[1]*b[3]+a[2]*b[4]+a[3]*b[1], a[4]*b[3]+a[1]*b[2]-a[2]*b[1]+a[3]*b[4], a[4]*b[4]-a[1]*b[1]-a[2]*b[2]-a[3]*b[3]} end
local function turn(q, v)
  local x, y, z, w = q[1], q[2], q[3], q[4]
  local tx, ty, tz = 2 * (y * v[3] - z * v[2]), 2 * (z * v[1] - x * v[3]), 2 * (x * v[2] - y * v[1])
  return v[1] + w * tx + y * tz - z * ty, v[2] + w * ty + z * tx - x * tz, v[3] + w * tz + x * ty - y * tx
end
local function throw(e, ground)
  local c = e.c
  if not c:IsValid() then return end
  if e.on == false then return park(e) end                -- its part was not there to see
  local t = c:K2_GetComponentToWorld()
  local q, p, s = t.Rotation, t.Translation, t.Scale3D.X
  c:K2_DetachFromComponent(1, 1, 1, false)
  local r, a = {q.X, q.Y, q.Z, q.W}, rnd() * 6.283
  local x, y, z = turn(r, {e.mid[1] * s, e.mid[2] * s, e.mid[3] * s})
  local v = 90 + rnd() * 170
  e.by, e.flying = nil, {q = r, s = s, x = p.X + x, y = p.Y + y, z = p.Z + z, vx = cos(a) * v, vy = sin(a) * v, vz = 330 + rnd() * 230, ax = {-sin(a), cos(a), 0}, spin = (4 + rnd() * 6), t = 0, floor = ground + 14, turned = 0}
  flying[#flying+1] = e
end
local function fly(dt)
  for i = #flying, 1, -1 do
    local e = flying[i]
    local f = e.flying
    if not f or not e.c:IsValid() then table.remove(flying, i)
    else
      f.t = f.t + dt
      local s = f.t > 1.9 and math.max(.02, 1 - (f.t - 1.9) / .3) or 1
      if f.t > 2.2 then table.remove(flying, i) park(e)
      elseif not f.lies or s < 1 then
        if not f.lies then
          f.vz = f.vz - 1250 * dt
          f.x, f.y, f.z, f.turned = f.x + f.vx * dt, f.y + f.vy * dt, f.z + f.vz * dt, f.turned + f.spin * dt
          if f.z < f.floor then
            f.z = f.floor
            if f.vz > -170 then f.lies = true else f.vz, f.vx, f.vy, f.spin = -f.vz * .38, f.vx * .55, f.vy * .55, f.spin * .5 end
          end
        end
        local h = sin(f.turned / 2)
        local q = mul({f.ax[1] * h, f.ax[2] * h, 0, cos(f.turned / 2)}, f.q)
        local k = f.s * s
        local x, y, z = turn(q, {e.mid[1] * k, e.mid[2] * k, e.mid[3] * k})
        e.c:K2_SetWorldTransform({Rotation = {X = q[1], Y = q[2], Z = q[3], W = q[4]}, Translation = {X = f.x - x, Y = f.y - y, Z = f.z - z}, Scale3D = {X = k, Y = k, Z = k}}, false, {}, true)
      end
    end
  end
end

---------------------------------------------------------------- who that was
-- Now and then a kill says a name: about one in twelve, never two within eight seconds, never in a boss fight or while another message is on the screen.
-- Our own creatures say nothing: they never had a name.
local W = assert(loadfile(pack.path .. "/names.lua"))()
M.rare, M.gap, M.said = 1 / 12, 8, 0
local told, quiet = {}, 0
local function fresh(list, n)                            -- something that was not said in this mission
  for _ = 1, 12 do local s = list[rnd(#list)] if not told[s] and #s <= (n or 99) then return s end end
end
function M.who(p)                                        -- "Marge, line cook"
  local worn = p.skin.name
  local name = fresh(worn == "granny" and W.granny or W.names)
  if not name then return nil end
  local line = fresh((p.job or rnd() < .35) and W.jobs[worn] or W.anyone, 32 - #name)
  if not line then return nil end
  told[name], told[line] = true, true
  return name .. ", " .. line
end
local function say(p, q)
  if B.now < quiet or rnd() > M.rare or not zcore.settings.get("people", "names") then return end
  local ui, bosses = zcore.ui, zcore.bosses
  if bosses and bosses.current or ui.last_toast and ui.last_toast.ok() and not ui.last_toast.gone or ui.current_banner and ui.current_banner.ok() then return end
  local x, y = ui.screen(q)
  if not x or x < 250 or x > 1670 or y < 260 or y > 900 then return end   -- only where it can be read, away from the corners
  local text = M.who(p)
  if not text then return end
  quiet, M.said = B.now + M.gap, M.said + 1
  ui.pop(q, text, {size = 26, color = {.93, .90, .82}, seconds = 1.7, up = 110})
end
zcore.settings.page("people", {label = "Somebody's Neighbors"})
zcore.settings.add("people", {key = "names", label = "Names on kills", kind = "switch", default = true, detail = "Now and then you find out who that was. Try not to feel bad."})
B.on("mission", function() told, quiet = {}, B.now + 4 end)
---------------------------------------------------------------- listening to the game
H.on("/Script/Exodus.ZombieCharacter:Spawn", nil, function(self)
  local t = os.clock()
  local z = self:get()
  if Z.record(z) then return end                        -- one of ours: see "spawn" below
  local a = z:GetAddress()
  M.undress(z, a)
  if M.on and holder and holder:IsValid() and not z.IsMiniBoss then
    if M.dress(z, a) then
      t = os.clock() - t
      M.spent, M.dressed, M.slowest = M.spent + t, M.dressed + 1, math.max(M.slowest, t)
    end
  end
end)
-- the corpse, the head and the pieces wear the same clothes, and are as big as the zombie was (zcore.zombies asks this at the moment of a kill)
Z.look_of = function(z)
  local p = M.wearers[z:GetAddress()]
  return p and {skin = p.skin.tex, def = {scale = p.size}} or nil
end
local function dies(p, quietly)                         -- one of the game's own
  local z = p.z
  p.dead = true
  p.skin.used = p.skin.used - 1                         -- the body lies there for a while: somebody new may wear this already
  local q = z:K2_GetActorLocation()
  local ground = q.Z - z.CapsuleComponent:GetScaledCapsuleHalfHeight()
  for _, e in ipairs(p.things) do if zcore.fx.amount > 0 and not quietly then throw(e, ground) else park(e) end end
  return q
end

---------------------------------------------------------------- our own creatures: other colours, and something small that hangs on one of their parts
local function let_go(h, fly_off)                        -- the thing leaves the body
  local e = h.people.thing
  if not e or e.by ~= h then return end
  h.people.thing = nil
  if fly_off and not STAYS[e.name] and zcore.fx.amount > 0 and h.z:IsValid() then
    throw(e, h.z:K2_GetActorLocation().Z - h.z.CapsuleComponent:GetScaledCapsuleHalfHeight())
  else park(e) end
end
local function leaves(p) p.dead = true p.look.used, p.worn[p.key] = p.look.used - 1, p.worn[p.key] - 1 end
local function undress(h)                               -- the library calls this before it hides the body or puts it away for the next one
  local p = h.people
  if not p then return end
  let_go(h, h.dying)
  if not p.dead then leaves(p) end
  M.dressed_beasts[h] = nil
end
M.dressed_beasts = {}
function M.dress_beast(rec)
  local K, h = M.beasts[rec.type], rec.creature
  if not K or not h or h.people or rec.boss then return end
  local small, names = {{}}, {}                         -- nothing, or one of each small thing that nobody wears now
  for _, e in ipairs(K.things) do if not names[e.name] and not taken(e) then names[e.name] = true small[#small+1] = {e = e} end end
  local want, best, s, e = rnd() < THING, math.huge, nil, nil
  for _, l in ipairs(K.looks) do for _, t in ipairs(small) do       -- first: nobody alive looks like that. Then: a colour few wear, and one that was not seen for a while
    local cost = (K.worn[l.i .. (t.e and t.e.name or "")] or 0) * 1000 + l.used * 10 + ((t.e ~= nil) ~= want and 4 or 0)
      + 3 / (1 + clock - l.last) + (t.e and 2 / (1 + clock - t.e.last) or 0) + rnd() * 1.5
    if cost < best then best, s, e = cost, l, t.e end
  end end
  clock = clock + 1
  local key = s.i .. (e and e.name or "")
  s.used, s.last, K.worn[key] = s.used + 1, clock, (K.worn[key] or 0) + 1
  h.people, h.undress = {look = s, thing = e, key = key, worn = K.worn, rec = rec}, undress
  h.scale = h.scale * (1 + (rnd() * 2 - 1) * BEAST_BUILD)
  M.dressed_beasts[h] = rec
  if s.tex then h.mat:SetTextureParameterValue(MAIN, s.tex) end
  if e then
    e.by, e.last = h, clock
    e.c:K2_AttachToComponent(h.parts[e.part], FName("None"), 2, 2, 2, false)
    e.c:K2_SetRelativeTransform(IDENT, false, {}, false)
    local mesh = rec.z.Mesh
    local through = mesh.bRenderCustomDepth
    if through ~= e.through then e.through = through e.c:SetRenderCustomDepth(through) if through then e.c:SetCustomDepthStencilValue(mesh.CustomDepthStencilValue) end end
    e.on = true
    e.c:SetVisibility(true, false)
  end
end
B.on("spawn", function(rec)
  M.undress(rec.z, rec.address)                        -- the body was somebody else a moment ago, whatever it is now
  if not rec.creature then
    if M.on and not rec.skin and not rec.boss and not rec.z.IsMiniBoss and holder and holder:IsValid() then M.dress(rec.z, rec.address, rec) end
    return
  end
  if not (M.on and holder and holder:IsValid()) then return end
  local t = os.clock()
  M.dress_beast(rec)
  t = os.clock() - t
  M.spent_beasts, M.count_beasts, M.slowest_beast = (M.spent_beasts or 0) + t, (M.count_beasts or 0) + 1, math.max(M.slowest_beast or 0, t)
end)
B.on("kill", function(rec, style)
  if rec.creature then
    local h = rec.creature
    if not h.people or h.people.dead then return end
    leaves(h.people)
    local e = h.people.thing
    if e and (not STAYS[e.name] or style == "burn" or style == "energy" or style == "freeze") then let_go(h, true) end      -- a plaster does not burn, melt or freeze with the body
  else
    local p = M.wearers[rec.z:GetAddress()]
    if p and not p.dead then local q = dies(p) if rec.vanilla then say(p, q) end end
  end
end)
B.on("map_built", map_people)
function M.load(id) map_people({def = {id = id}}) end      -- the natives of a map without the map (tests, pictures)
B.on("map_gone", function(map)                          -- the natives of that map are not needed any more: their things and pictures go
  for id, l in pairs(D.beasts) do local G = M.groups[id] if G and l.map == map.def.id then
    for h, rec in pairs(M.dressed_beasts) do if D.beasts[id][rec.type] then if h.people.thing then let_go(h) end h.undress, M.dressed_beasts[h] = nil, nil end end
    G.gone, M.groups[id] = true, nil
    for _, e in ipairs(G.things) do e.by, e.flying = nil, nil if e.c:IsValid() then e.c:K2_DestroyComponent(e.c) end end
    if G.keeper:IsValid() then G.keeper:K2_DestroyComponent(G.keeper) end
    for n in pairs(l) do M.beasts[n] = nil end
    for i = #flying, 1, -1 do if not flying[i].flying then table.remove(flying, i) end end
  end end
end)

B.on("ready", function() B.guard(nil, "people prepare", prepare) end)
if B.ready then prepare() end
B.on("tick", function(dt)
  if #flying > 0 then fly(dt) end
  if #queue > 0 and (M.hurry or B.in_town and B.frame % 2 == 0 or B.frame % 8 == 0) then work() end
end)
local function follow(h, rec)                            -- a creature that hides one of its parts (a ghost that fades, a snowman without a head) hides what hangs there too
  local e = h.people and h.people.thing
  local c = e and e.by == h and h.parts[e.part]
  if not c or not c:IsValid() or not e.c:IsValid() then return end
  local on = c:IsVisible() and not rec.data.thin
  if on ~= e.on then e.on = on e.c:SetVisibility(on, false) end
end
local wait = 0
B.on("tick", function(dt)                                -- who went back to the pool gives everything back (three times a second)
  wait = wait + dt
  if wait < .33 then return end
  wait = 0
  for h, rec in pairs(M.dressed_beasts) do follow(h, rec) end
  for a, p in pairs(M.wearers) do
    local state = p.z:IsValid() and p.z.ZombieState or 0
    if state == 0 then M.undress(p.z, a)
    elseif state == 3 and not p.dead then                -- died without a shot: a Boomer that blew itself up, or one that was too far away and the game took it back
      local me = UEHelpers.GetPlayer()
      dies(p, not (me:IsValid() and p.z:GetDistanceTo(me) < 1500))
    end
  end
end)
B.on("level", function() M.wearers, M.kinds, M.beasts, M.groups, M.dressed_beasts, queue, flying, holder, originals = {}, {}, {}, {}, {}, {}, {}, nil, {} end)
B.on("stop", function()
  for a, p in pairs(M.wearers) do M.undress(p.z, a) end
  for h in pairs(M.dressed_beasts) do if h.mat:IsValid() and h.people.look.tex then h.mat:SetTextureParameterValue(MAIN, A.texture(h.d.png)) end h.undress = nil undress(h) end
  Z.look_of = nil
  if holder and holder:IsValid() then holder:K2_DestroyActor() end
end)
