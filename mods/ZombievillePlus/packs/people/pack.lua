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
-- outfits: the picture, and what belongs to it when the zombie comes "from work" (about one in three)
local OUTFITS = {
  Basic = {
    chef = {head = {"chefhat"}, face = {"moustache"}}, hivis = {head = {"hardhat", "cone"}, face = {"moustache"}}, mail = {head = {"mailcap"}, body = {"schoolbag"}, face = {"glasses"}},
    hawaiian = {head = {"sunhat", "visor"}, face = {"shades"}, body = {"camera", "fanny"}}, granny = {head = {"bun", "curlers"}, face = {"roundspecs"}}, biker = {head = {"bandana"}, face = {"moustache", "shades", "eyepatch"}},
    team = {head = {"sweatband", "headphones"}, body = {"fanny"}}, varsity = {head = {"capback"}, body = {"backpack", "schoolbag"}}, scrubs = {head = {"nursecap"}, face = {"roundspecs"}}, suit = {head = {"party"}, face = {"glasses"}},
    lumber = {head = {"beanie", "cap"}, face = {"moustache"}}, pyjamas = {head = {"showercap"}},
  },
}
local THINGS = {
  Basic = {head = {"cap", "capback", "beanie", "hardhat", "cowboy", "chefhat", "party", "mohawk", "bun", "curlers", "afro", "headphones", "propeller", "visor", "sweatband", "nursecap", "mailcap", "showercap", "sunhat", "cone", "bandana", "pigtails"},
           face = {"glasses", "roundspecs", "shades", "moustache", "clownnose", "eyepatch"}, body = {"backpack", "schoolbag", "fanny", "camera"}},
}
-- a whole head of hair only goes with the same hair underneath
local GREY, BROWN = {granny = true, suit = true, hawaiian = true}, {hivis = true, scrubs = true, mail = true}
local HAIR = {bun = GREY, curlers = GREY, afro = BROWN, pigtails = BROWN}
local BONE = {head = "Head", face = "Head", body = "UpperChest", fanny = "Hips"}
local KIND = {[0] = "Basic", "Fast", "Slow", "Boomer", "Spitter"}
local JOB, HEAD, FACE, BODY = .34, .66, .34, .24        -- how often: a matching set; else something on the head, in the face, on the body
local BUILD = .06                                       -- up to this much bigger or smaller

local M = {wearers = {}, kinds = {}, on = true, spent = 0, dressed = 0, slowest = 0}
pack.people = M
local holder, keeper, queue, flying, clock = nil, nil, {}, {}, 0

---------------------------------------------------------------- loading, a little at a time
local function part()
  local c = holder:AddComponentByClass(PMC, true, IDENT, false)
  c:SetCollisionEnabled(0)
  return c
end
local function load_kind(kind)
  local K, low = {skins = {}, head = {}, face = {}, body = {}, frames = {}, pairs = {}}, kind:lower()
  M.kinds[kind] = K
  local ok, p = pcall(dofile, pack.art(low .. "_pairs.lua"))
  if ok then K.pairs = p end
  local names = {}
  for n in pairs(OUTFITS[kind]) do names[#names+1] = n end
  table.sort(names)
  local steps = {}
  for i, n in ipairs(names) do steps[#steps+1] = {function()
    local t = A.texture(pack.art(low .. "_" .. n .. ".png")) or error("no picture " .. n)
    keeper:SetMaterial(M.slots, A.material(holder, t)) M.slots = M.slots + 1       -- the engine throws away pictures that nobody wears
    K.skins[#K.skins+1] = {name = n, tex = t, job = OUTFITS[kind][n], used = 0, last = -rnd()}
  end} end
  local mats = {}
  local function sheet(i)                                -- the picture for 16 things
    if not mats[i] then mats[i] = A.material(holder, A.texture(pack.art(low .. "_things" .. i .. ".png"))) keeper:SetMaterial(M.slots, mats[i]) M.slots = M.slots + 1 end
    return mats[i]
  end
  for _, where in ipairs({"head", "face", "body"}) do for _, n in ipairs(THINGS[kind][where]) do
    local raw, m
    steps[#steps+1] = {
      function() raw = (loadfile(pack.art(low .. "_" .. n .. ".lua")) or error("no model " .. n))() end,
      function() sheet(raw.sheet) end,
      function()
        m = {v = {}, n = {}, uv = {}, t = raw.t, sheet = raw.sheet}
        local x, y, h = 0, 0, 0
        for i, q in ipairs(raw.v) do m.v[i] = {X = q[1], Y = q[2], Z = q[3]} x, y, h = x + q[1], y + q[2], h + q[3] end
        for i, q in ipairs(raw.n) do m.n[i] = {X = q[1], Y = q[2], Z = q[3]} end
        for i, q in ipairs(raw.uv) do m.uv[i] = {X = q[1], Y = q[2]} end
        m.mid = {x / #raw.v, y / #raw.v, h / #raw.v} raw = nil
      end,
      function()
        local c = part()
        c:CreateMeshSection_LinearColor(0, m.v, m.t, m.n, m.uv, {}, {}, {}, {}, {}, false, false)
        c:SetMaterial(0, sheet(m.sheet)) c:SetVisibility(false, false)
        local e = {name = n, c = c, where = where, bone = BONE[n] or BONE[where], last = -rnd(), mid = m.mid} m = nil
        K[where][#K[where]+1] = e K[where][n] = e
      end}
  end end
  -- pictures and things take turns, so that even the first minute is a mix
  local list = {}
  for i = #steps, #names + 2, -1 do do local j = rnd(#names + 1, i) steps[i], steps[j] = steps[j], steps[i] end end
  local a, b = 1, #names + 1
  while a <= #names or b <= #steps do
    if a <= #names then list[#list+1] = steps[a] a = a + 1 end
    for _ = 1, 3 do if b <= #steps then list[#list+1] = steps[b] b = b + 1 end end
  end
  for _, s in ipairs(list) do for _, f in ipairs(s) do queue[#queue+1] = f end end
end
local function prepare()
  if holder and holder:IsValid() then return end
  holder = UEHelpers.GetWorld():SpawnActor(StaticFindObject("/Script/Engine.CameraActor"), {X=0,Y=0,Z=-9000}, {Pitch=0,Yaw=0,Roll=0})
  M.slots, queue, M.kinds = 0, {}, {}
  keeper = part() keeper:SetVisibility(false, false)
  for _, k in ipairs({"Basic", "Fast", "Slow", "Boomer", "Spitter"}) do if OUTFITS[k] then load_kind(k) end end
end
function M.loaded() return holder ~= nil and #queue == 0 end
local function work()                                   -- one small bite
  local f = table.remove(queue, 1)
  if not f then return end
  local t = os.clock()
  B.guard(nil, "people loading", f)
  t = os.clock() - t
  M.bites = M.bites or {} M.bites[#M.bites+1] = t
  if t > (M.slowest_bite or 0) then M.slowest_bite, M.slow = t, #M.bites .. ": line " .. debug.getinfo(f, "S").linedefined end
end

---------------------------------------------------------------- choosing somebody
local function free(list, names, ok)                    -- a thing nobody wears now, rather one that was not seen for a while
  local fit = {}
  for _, e in ipairs(names or list) do
    if names then e = list[e] end
    if e and not e.by and not e.flying and (not ok or ok(e)) then fit[#fit+1] = e end
  end
  if #fit == 0 then return nil end
  table.sort(fit, function(a, b) return a.last < b.last end)
  return fit[rnd(math.max(1, floor(#fit * .6 + .5)))]
end
local function choose(K)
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
    p.job = head and s.name or nil
  else
    head = rnd() < HEAD and free(K.head, nil, suits) or nil
    local bad = head and K.pairs[head.name] or {}
    face = not (alone and head) and rnd() < FACE and free(K.face, nil, function(e) return not bad[e.name] end) or nil
    body = not (head and face) and not (alone and (head or face)) and rnd() < BODY and free(K.body) or nil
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
    z.Mesh:SetRelativeScale3D({X = 1, Y = 1, Z = 1})
  end
end
local originals = {}                                     -- the game's own picture of each kind, asked once
function M.dress(z, a)
  a = a or z:GetAddress()
  local kind = KIND[z.ZombieType]
  local K = kind and M.kinds[kind]
  if not K or #K.skins == 0 then return end
  local p = choose(K)
  if not p then return end
  local old = originals[kind]
  if not (old and old:IsValid()) then old = z.myDMI:K2_GetTextureParameterValue(MAIN) originals[kind] = old end
  p.old, p.z, p.kind, p.address = old, z, kind, a
  clock = clock + 1
  p.skin.used, p.skin.last = p.skin.used + 1, clock
  M.wearers[a] = p
  z.myDMI:SetTextureParameterValue(MAIN, p.skin.tex)
  local mesh, s = z.Mesh, p.size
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
  local a = z:GetAddress()
  M.undress(z, a)
  if M.on and holder and holder:IsValid() and not Z.record(z) and not z.IsMiniBoss then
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
B.on("kill", function(rec)
  if not rec.vanilla then return end
  local z = rec.z
  local a = z:GetAddress()
  local p = M.wearers[a]
  if not p or p.dead then return end
  p.dead = true
  p.skin.used = p.skin.used - 1                         -- the body lies there for a while: somebody new may wear this already
  local q = z:K2_GetActorLocation()
  local ground = q.Z - z.CapsuleComponent:GetScaledCapsuleHalfHeight()
  say(p, q)
  for _, e in ipairs(p.things) do if zcore.fx.amount > 0 then throw(e, ground) else park(e) end end
end)

B.on("ready", function() B.guard(nil, "people prepare", prepare) end)
if B.ready then prepare() end
B.on("tick", function(dt)
  if #flying > 0 then fly(dt) end
  if #queue > 0 and (B.in_town and B.frame % 2 == 0 or B.frame % 8 == 0) then work() end
end)
local wait = 0
B.on("tick", function(dt)                                -- who went back to the pool gives everything back (three times a second)
  wait = wait + dt
  if wait < .33 then return end
  wait = 0
  for a, p in pairs(M.wearers) do if not p.z:IsValid() or p.z.ZombieState == 0 then M.undress(p.z, a) end end
end)
B.on("level", function() M.wearers, M.kinds, queue, flying, holder, keeper, originals = {}, {}, {}, {}, nil, nil, {} end)
B.on("stop", function()
  for a, p in pairs(M.wearers) do M.undress(p.z, a) end
  Z.look_of = nil
  if holder and holder:IsValid() then holder:K2_DestroyActor() end
end)
