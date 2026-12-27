-- Granny Mabel's cats: creatures from creaturekit that are nobody's enemy. They sit around, meow, and follow whoever finds them.
local zcore, pack = ...
local M, bus, fx, A, C = zcore.missions, zcore.bus, zcore.fx, zcore.assets, zcore.creatures
local UEHelpers = require("UEHelpers")
local PMC = StaticFindObject("/Script/ProceduralMeshComponent.ProceduralMeshComponent")
local IDENT = {Rotation = {X=0,Y=0,Z=0,W=1}, Translation = {X=0,Y=0,Z=0}, Scale3D = {X=1,Y=1,Z=1}}
local rnd, floor, sqrt, min, max = math.random, math.floor, math.sqrt, math.min, math.max
local cats, trail = {}, {}
local K = {cats = cats}

function K.make(path, at, yaw, scale)
  local d = A.creature(path)
  local a = UEHelpers.GetWorld():SpawnActor(StaticFindObject("/Script/Engine.StaticMeshActor"), at, {Pitch = 0, Yaw = yaw or 0, Roll = 0})
  a.StaticMeshComponent:SetMobility(2)
  local root = a:AddComponentByClass(PMC, true, IDENT, false)
  root:K2_AttachToComponent(a.StaticMeshComponent, FName("None"), 2, 2, 2, false)
  local t = {actor = a, root = root, d = d, base = 0, scale = scale or 1, parts = {}, now = {}, phase = rnd(), nudge = 0, pos = {X = at.X, Y = at.Y, Z = at.Z}, yaw = yaw or 0, anim = "sit", wait = 2 + rnd() * 5, speed = 0}
  t.mat = A.material(a, A.texture(d.png))
  for i, p in ipairs(d.parts) do local c = A.build(a, p, t.mat) c:K2_AttachToComponent(root, FName("None"), 2, 2, 2, false) t.parts[i] = c end
  for i = 1, #d.parts * 10 do t.now[i] = d.pose[i] end
  function t.ok() return not t.gone and a:IsValid() end
  function t.remove() if t.gone then return end t.gone = true if a:IsValid() then a:K2_DestroyActor() end end
  function t.draw() end
  cats[#cats+1] = t
  return t
end
local function sample(d, a, phase, out)
  local x = phase * (a.loop and a.n or a.n - 1)
  local i = floor(x)
  local f, w = x - i, #d.parts * 10
  local k0, k1 = a.loop and i % a.n or min(i, a.n - 1), a.loop and (i + 1) % a.n or min(i + 1, a.n - 1)
  local p, q, src = (a.first + k0) * w, (a.first + k1) * w, d.pose
  for o = 0, w - 10, 10 do
    local s = src[p+o+4]*src[q+o+4] + src[p+o+5]*src[q+o+5] + src[p+o+6]*src[q+o+6] + src[p+o+7]*src[q+o+7] < 0 and -1 or 1
    for c = 1, 10 do local u, v = src[p+o+c], src[q+o+c] if c > 3 and c < 8 then v = v * s end out[o+c] = u + (v - u) * f end
  end
end
local function set(t, anim) if t.anim ~= anim then t.from = {} for i = 1, #t.now do t.from[i] = t.now[i] end t.blend, t.anim, t.phase = 0, anim, 0 end end
local function step(dt)
  if #cats == 0 then return end
  local p = UEHelpers.GetPlayer()
  if not p:IsValid() then return end
  local l = M.my_pos()
  local last = trail[1]
  if not last or M.dist(last, l) > 25 then table.insert(trail, 1, {X = l.X, Y = l.Y}) trail[80] = nil end
  local n = 0
  for i = #cats, 1, -1 do
    local t = cats[i]
    if not t.ok() then table.remove(cats, i)
    else
      if t.follows then                                                  -- walks in the player's footsteps, one behind the other
        n = n + 1
        local goal, far = trail[min(#trail, 2 + n * 3)], nil
        far = goal and M.dist(goal, t.pos) or 0
        local want = far > 40 and min(760, 160 + far * 3) or 0
        t.speed = t.speed + (want - t.speed) * min(1, dt * 7)
        if t.speed > 15 and far > 2 then
          local k = min(1, t.speed * dt / far)
          t.pos.X, t.pos.Y = t.pos.X + (goal.X - t.pos.X) * k, t.pos.Y + (goal.Y - t.pos.Y) * k
          local yaw = math.deg(math.atan(goal.Y - t.pos.Y, goal.X - t.pos.X))
          t.yaw = t.yaw + ((yaw - t.yaw + 180) % 360 - 180) * min(1, dt * 9)
          t.feel = (t.feel or 0) - dt
          if t.feel < 0 then t.feel = .12 t.Z = M.ground(t.pos.X, t.pos.Y) or t.Z end
          t.pos.Z = t.pos.Z + ((t.Z or t.pos.Z) - t.pos.Z) * min(1, dt * 14)
          set(t, "walk")
        elseif t.anim == "walk" then set(t, "idle") end
        if far > 1600 then t.pos.X, t.pos.Y, t.pos.Z = l.X - 60, l.Y, M.ground(l.X - 60, l.Y) or t.pos.Z end
      end
      if t.anim ~= "walk" then
        t.wait = t.wait - dt
        if t.wait < 0 then
          t.wait = 5 + rnd() * 6
          if t.anim ~= "meow" and M.dist(t.pos, l) < 1500 then set(t, "meow") fx.burst({X = t.pos.X, Y = t.pos.Y, Z = t.pos.Z + 60}, {shape = "note", colors = {{1, .85, .4}, {1, .6, .7}}, glow = 2, count = 2, up = 3, speed = {40, 80}, gravity = -40, life = {.9, 1.3}, size = {16, 24}}) end
        end
      end
      local a = t.d.anims[t.anim]
      t.phase = t.phase + dt * (t.anim == "walk" and max(60, t.speed) / (t.d.stride * t.scale) * .55 or 1 / a.secs)
      if a.loop then t.phase = t.phase % 1 elseif t.phase >= 1 then t.phase = 1 set(t, t.follows and "idle" or "sit") a = t.d.anims[t.anim] end
      if M.dist(t.pos, l) < 2600 then
        sample(t.d, a, t.phase, t.now)
        if t.blend then
          t.blend = t.blend + dt / .18
          if t.blend >= 1 then t.blend = nil else
            for o = 0, #t.d.parts * 10 - 10, 10 do
              local s = t.from[o+4]*t.now[o+4] + t.from[o+5]*t.now[o+5] + t.from[o+6]*t.now[o+6] + t.from[o+7]*t.now[o+7] < 0 and -1 or 1
              for c = 1, 10 do local v = t.now[o+c] if c > 3 and c < 8 then v = v * s end t.now[o+c] = t.from[o+c] + (v - t.from[o+c]) * t.blend end
            end
          end
        end
        t.actor:K2_SetActorLocationAndRotation(t.pos, {Pitch = 0, Yaw = t.yaw, Roll = 0}, false, {}, true)
        C.show(t)
      end
    end
  end
end
bus.on("tick", step, "jobs cats")
local function away() for _, t in ipairs(cats) do t.remove() end for i = #cats, 1, -1 do cats[i] = nil end trail = {} end
bus.on("mission", away, "jobs cats") bus.on("town", away, "jobs cats") bus.on("stop", away, "jobs cats")
bus.on("level", function() for i = #cats, 1, -1 do cats[i] = nil end trail = {} end, "jobs cats")

local NAMES = {"Mr. Whiskers", "Princess", "Killer", "Meatball", "Sir Naps", "Biscuit", "Trouble", "Colonel Fluff", "Pickles", "Noodle", "Tax Fraud", "Duchess", "Kevin", "Also Kevin"}
local COATS = {"creatures/jobs_cat", "creatures/jobs_cat_grey", "creatures/jobs_cat_black"}
-- a ready goal: find n cats, starting with name number `from`
function K.goal(n, from)
  return {kind = "collect", n = n, once = true, what = "lost cats", track = "Find the cats", near = {700, 1900}, pick = 105, fx = "hearts", sound = "Interface/Interface_Confirm_Meta",
    make = function(_, at) return K.make(pack.art(COATS[rnd(3)]), at, rnd() * 360, .95 + rnd() * .15) end,
    on_pick = function(job, t, k)
      t.follows, t.wait = true, .1
      t.stays = true
      zcore.ui.pop({X = t.pos.X, Y = t.pos.Y, Z = t.pos.Z + 40}, "Found " .. (NAMES[(from + k - 1) % #NAMES + 1]) .. "!", {color = zcore.ui.GOLD})
      return true
    end}
end
return K
