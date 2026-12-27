-- The same as zcore.layout.solve, only fast: layout asks for the distance to the edge about a million times, and with curved outlines every answer
-- looked at every piece of every line (this map: 65 s of building, hitches of 1.6 s). Here the plan is cut into squares, and each square remembers which
-- pieces of line come near it. Works for any map: loadfile(...)()(zcore, def) before the map is built. Same numbers near an edge; far away only the sign counts.
local T, C, REACH = 500, 400, 330                                                -- one tile, one square, how far from an edge the numbers are exact (more than any `by`)
local floor, sqrt, min, max, abs, huge = math.floor, math.sqrt, math.min, math.max, math.abs, math.huge

return function(zcore, def)
  local list, by_name = {}, {}
  for i, s in ipairs(def.surfaces or {}) do
    local pieces, solids, polys = {}, {}, {}                                     -- pieces of street {ax, ay, bx, by, w}; shapes with a formula; closed outlines
    for _, l in ipairs(s.lines or {}) do
      local w, n = (l.width or 1.5) * T / 2, #l
      for k = 1, l.loop and n or n - 1 do local a, b = l[k], l[k % n + 1] pieces[#pieces+1] = {a[1] * T, a[2] * T, b[1] * T, b[2] * T, w} end
    end
    for _, a in ipairs(s.areas or {}) do
      if a.circle then
        local cx, cy, r = a.circle[1] * T, a.circle[2] * T, a.r * T
        solids[#solids+1] = function(x, y) return sqrt((x - cx) ^ 2 + (y - cy) ^ 2) - r end
      elseif a.poly then
        local p = {} for k, q in ipairs(a.poly) do p[k] = {q[1] * T, q[2] * T} end
        local e = {} for k = 1, #p do local q = p[k % #p + 1] if q[1] ~= p[k][1] or q[2] ~= p[k][2] then e[#e+1] = {p[k][1], p[k][2], q[1], q[2], 0} end end
        polys[#polys+1] = e
      else
        local x1, y1, x2, y2 = a[1] * T, a[2] * T, a[3] * T, a[4] * T
        local cx, cy, r = (x1 + x2) / 2, (y1 + y2) / 2, min((s.round or .15) * T, (x2 - x1) / 2, (y2 - y1) / 2)
        local hx, hy = (x2 - x1) / 2 - r, (y2 - y1) / 2 - r
        solids[#solids+1] = function(x, y) local qx, qy = abs(x - cx) - hx, abs(y - cy) - hy return sqrt(max(qx, 0) ^ 2 + max(qy, 0) ^ 2) + min(max(qx, qy), 0) - r end
      end
    end
    local function dist(p, x, y)
      local ax, ay = p[1], p[2]
      local dx, dy = p[3] - ax, p[4] - ay
      local k = dx * dx + dy * dy
      k = k > 0 and ((x - ax) * dx + (y - ay) * dy) / k or 0
      if k < 0 then k = 0 elseif k > 1 then k = 1 end
      local u, v = x - ax - dx * k, y - ay - dy * k
      return sqrt(u * u + v * v) - p[5]
    end
    local squares, far = {}, REACH + C * .7072 + 5
    local function square(kx, ky)                                                -- made when somebody asks for it
      local cx, cy = (kx + .5) * C + 3.137, (ky + .5) * C + 1.733              -- a little off, or the middle may sit exactly on a corner of the drawing
      local q = {cx = cx, cy = cy, all = huge}
      for _, p in ipairs(pieces) do if dist(p, cx, cy) < far then q[#q+1] = p end end
      for _, f in ipairs(solids) do local d = f(cx, cy) if d < far then if d < -far then q.all = -REACH else q.f = q.f or {} q.f[#q.f+1] = f end end end
      for _, e in ipairs(polys) do
        local near, inside = {}, false
        for _, p in ipairs(e) do
          if dist(p, cx, cy) < far then near[#near+1] = p end
          if (p[2] > cy) ~= (p[4] > cy) and cx < (p[3] - p[1]) * (cy - p[2]) / (p[4] - p[2]) + p[1] then inside = not inside end
        end
        if #near > 0 then q.e = q.e or {} near.inside = inside q.e[#q.e+1] = near elseif inside then q.all = -REACH end
      end
      return q
    end
    local base = s.around and by_name[s.around]
    if s.around and not base then error(def.id .. ": surface '" .. tostring(s.name) .. "' goes around '" .. s.around .. "', which must stand before it") end
    local by = (s.by or .4) * T
    assert(by < REACH - 60, "around: at most half a tile")
    local e = {spec = s, name = s.name or tostring(i), kerb = s.kerb and (s.kerb.width or 16) or 0}
    function e.own(x, y)
      local kx, ky = floor(x / C), floor(y / C)
      local row = squares[kx] if not row then row = {} squares[kx] = row end
      local q = row[ky] if not q then q = square(kx, ky) row[ky] = q end
      local d = q.all
      for k = 1, #q do local v = dist(q[k], x, y) if v < d then d = v end end
      if q.f then for _, f in ipairs(q.f) do local v = f(x, y) if v < d then d = v end end end
      if q.e then for _, near in ipairs(q.e) do
        local v, inside, cx, cy = huge, near.inside, q.cx, q.cy                 -- inside or not: as the middle of the square, turned over by every line crossed on the way from there
        for k = 1, #near do
          local p = near[k]
          local u = dist(p, x, y) if u < v then v = u end
          local ax, ay, bx, by_ = p[1], p[2], p[3], p[4]
          if ((x - cx) * (ay - cy) - (y - cy) * (ax - cx) > 0) ~= ((x - cx) * (by_ - cy) - (y - cy) * (bx - cx) > 0)
            and ((bx - ax) * (cy - ay) - (by_ - ay) * (cx - ax) > 0) ~= ((bx - ax) * (y - ay) - (by_ - ay) * (x - ax) > 0) then inside = not inside end
        end
        if inside then v = -v end
        if v < d then d = v end
      end end
      if base then local v = base.own(x, y) - by if v < d then d = v end end
      return d == huge and 1e6 or d
    end
    local above = {table.unpack(list)}
    function e.over(x, y) local d = -huge for k = 1, #above do local a = above[k] local v = a.kerb - a.own(x, y) if v > d then d = v end end return d end
    function e.cut(x, y) local d = e.own(x, y) if d > 60 then return d end return max(d, e.over(x, y)) end      -- outside is outside, whatever lies above
    list[#list+1], by_name[e.name] = e, e
  end
  def.solved = list
end
