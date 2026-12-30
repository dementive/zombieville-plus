-- One camera for everyone: it looks at the middle of the players, backs away as they spread out, and at its furthest they cannot
-- spread more. It is player 1's camera with two things added after zcore.camera has done its own work: an offset and a longer arm.
local K = ...
local zcore = K.zcore
local rad, sin, cos, abs, max, min, exp, tan = math.rad, math.sin, math.cos, math.abs, math.max, math.min, math.exp, math.tan

local BASE, FOV, FAR, FLUNG = 2000, 35, 5200, 8000 -- zcore.camera's distance at zoom 1, its angle of view, the furthest we go: walking, thrown
local WIDE, DEEP = 1800, 1300                   -- most any two may be apart: across the screen, and up it (world units)
local AIR, CLEAR = 900, .55                     -- room left around them for zombies; the share of the screen clear of the corner blocks
local was, arm = {}, nil
-- The boss fights lean the camera their own way, in the "tick" that follows our frame, and set their own distance. Ours is set again after
-- them (their lean stays on top), and what is on the camera then is what we expect to find next frame.
local wrote, seen, after                        -- the arm we wrote to this frame; where the view was left; our turn after the others
local function last_word()
  local boom = wrote
  wrote = nil
  if not boom then return end
  boom.TargetArmLength = arm
  local o = boom.TargetOffset
  seen = {X = o.X, Y = o.Y}
end

local function spread(list, key)                -- lowest and highest in one screen direction
  local lo, hi
  for _, m in ipairs(list) do
    local v = m[key]
    if not lo or v < lo then lo = v end
    if not hi or v > hi then hi = v end
  end
  return lo, hi
end

-- Keep them inside the box: whoever walked outwards this frame is put back by what they walked too far. A ghost is held in the box
-- too, but does not count towards its size.
local function leash(all, living, ux, uy, rx, ry)
  local lo_u, hi_u = spread(living, "u")
  local lo_s, hi_s = spread(living, "s")
  if hi_u - lo_u > 2 * DEEP or hi_s - lo_s > 2 * WIDE then return end       -- that was a jump (a new map), not a walk
  for i, m in ipairs(all) do
    local prev = was[i]
    if prev then
      local mu = (m.l.X - prev.X) * ux + (m.l.Y - prev.Y) * uy              -- walked this frame, up and right
      local ms = (m.l.X - prev.X) * rx + (m.l.Y - prev.Y) * ry
      local du, ds = 0, 0
      if m.u - lo_u > DEEP and mu > 0 then du = -min(mu, m.u - lo_u - DEEP)
      elseif hi_u - m.u > DEEP and mu < 0 then du = min(-mu, hi_u - m.u - DEEP) end
      if m.s - lo_s > WIDE and ms > 0 then ds = -min(ms, m.s - lo_s - WIDE)
      elseif hi_s - m.s > WIDE and ms < 0 then ds = min(-ms, hi_s - m.s - WIDE) end
      if abs(du) > .01 or abs(ds) > .01 then
        m.l.X, m.l.Y = m.l.X + du * ux + ds * rx, m.l.Y + du * uy + ds * ry
        m.u, m.s = m.u + du, m.s + ds
        m.p:K2_SetActorLocation(m.l, true, {}, false)
      end
    end
  end
end

function K.camera(ps, dt)
  if not zcore.camera.on then return end
  local view = zcore.camera.get()
  local yaw, pitch = rad(view.yaw), rad(-view.pitch)
  local ux, uy, rx, ry = cos(yaw), sin(yaw), -sin(yaw), cos(yaw)           -- up and right on the screen
  local all, living = {}, {}
  for i, p in ipairs(ps) do
    local l = p:K2_GetActorLocation()
    local m = {p = p, l = {X = l.X, Y = l.Y, Z = l.Z}, u = l.X * ux + l.Y * uy, s = l.X * rx + l.Y * ry}
    all[i] = m
    if not p.IsAGhost then living[#living + 1] = m end
  end
  if #living == 0 then living = all end
  leash(all, living, ux, uy, rx, ry)
  for i, m in ipairs(all) do was[i] = m.l end
  local boom = ps[1].CameraBoom
  if zcore.camera.flying() or not boom:IsValid() then arm = nil return end
  local lo_u, hi_u = spread(living, "u")
  local lo_s, hi_s = spread(living, "s")
  local up, side = hi_u - lo_u, hi_s - lo_s
  local size = StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary"):GetViewportSize(ps[1])
  local kw = 2 * tan(rad(FOV / 2))                                          -- ground seen across, per unit of arm
  local kh = kw * (size.Y / max(1, size.X)) / max(.35, sin(pitch))          -- and up the screen
  local far = (side > WIDE * 1.1 or up > DEEP * 1.1) and FLUNG or FAR        -- something threw one further than anyone can walk
  local want = max(BASE * view.zoom, min(far, max((side + AIR) / kw, (up + AIR) / kh, side / (CLEAR * kw), up / (CLEAR * kh))))
  arm = arm and arm + (want - arm) * (1 - exp(-dt * 4)) or want
  boom.TargetArmLength = arm
  local cur = boom.TargetOffset                                             -- something being shown off moves the view: leave it then
  local theirs = seen and (abs(cur.X - seen.X) > .5 or abs(cur.Y - seen.Y) > .5) and abs(cur.X) + abs(cur.Y) > .5
  if not theirs then
    local mu, ms = (lo_u + hi_u) / 2, (lo_s + hi_s) / 2                     -- the middle of them, seen from player 1
    boom.TargetOffset = {X = mu * ux + ms * rx - all[1].l.X, Y = mu * uy + ms * ry - all[1].l.Y, Z = 0}
    after = after or zcore.bus.on("tick", last_word, "couch")               -- added now, so that it comes after every pack's
    wrote = boom
  end
end
zcore.bus.on("level", function() was, arm, wrote, seen = {}, nil, nil, nil end)
