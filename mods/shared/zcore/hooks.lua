-- zcore.hooks: listen to game functions. Many listeners share one real hook.
--   hooks.on("/Script/Exodus.ZombieCharacter:Spawn", before [, after])
-- before/after get (self, arg1, arg2, ...) as UE4SS wrappers: read with arg:get(), change (in `before`) with arg:set(v).
-- Blueprint classes that are not loaded yet are hooked as soon as they are. Proven useful functions: docs/GAME.md.
local H = {}
local B = require("zcore.bus")
local all, waiting = {}, {}

local function try(path)
  local e = all[path]
  local f = StaticFindObject(path)
  if not (f and f:IsValid()) then return false end
  if e.address == f:GetAddress() then return true end
  local function call(which)
    return function(...)
      for i = 1, #e do local h = e[i] if h[which] and not h.dead then B.guard(h, path:match("[^:]+$"), h[which], ...) end end
    end
  end
  local ok, a, b = pcall(RegisterHook, path, call("before"), call("after"))
  if not ok then B.log("cannot hook " .. path .. ": " .. tostring(a)) return true end
  e.pre, e.post = a, b
  e.address = f:GetAddress()
  return true
end
function H.on(path, before, after)
  local e = all[path]
  if not e then e = {} all[path] = e end
  local h = {before = before, after = after, owner = B.owner or "core"}
  h.off = function() h.dead = true end
  e[#e+1] = h
  if not try(path) then waiting[path] = true end
  return h
end
function H.clear()
  for path, e in pairs(all) do
    for i = 1, #e do e[i].dead = true end
    if e.pre and StaticFindObject(path):IsValid() then pcall(UnregisterHook, path, e.pre, e.post) end
  end
  all, waiting = {}, {}
end
-- Blueprint classes can be unloaded and loaded again with the level; look again whenever that may have happened.
B.on("level", function() for path in pairs(all) do if not path:find("^/Script/") and not try(path) then waiting[path] = true end end end, "hooks")
local t = 0
B.on("tick", function(dt)
  t = t + dt
  if t < .5 or not next(waiting) then return end
  t = 0
  for path in pairs(waiting) do if try(path) then waiting[path] = nil end end
end, "hooks")
return H
