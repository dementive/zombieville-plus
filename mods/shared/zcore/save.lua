-- zcore.save: remembers settings and progress in a readable file, separate from the game's own save (never touched).
--   local mine = save.get("my_pack", {coins = 0, best = 0})   a table that starts with these defaults
--   mine.coins = 5   save.soon()                              written within a few seconds, and at mission end
-- Only strings, numbers, booleans and tables of those.
local S = {file = nil, data = nil, dirty = false}
local B = require("zcore.bus")

local function out(v, pad)
  local t = type(v)
  if t == "table" then
    local keys, l = {}, {}
    for k in pairs(v) do keys[#keys+1] = k end
    table.sort(keys, function(a, b) if type(a) == type(b) then return a < b end return type(a) == "number" end)
    for _, k in ipairs(keys) do l[#l+1] = pad .. "  [" .. (type(k) == "string" and string.format("%q", k) or tostring(k)) .. "] = " .. out(v[k], pad .. "  ") end
    return #l == 0 and "{}" or "{\n" .. table.concat(l, ",\n") .. "\n" .. pad .. "}"
  elseif t == "string" then return string.format("%q", v)
  elseif t == "number" then return (v ~= v or v == math.huge or v == -math.huge) and "0" or string.format(math.type(v) == "integer" and "%d" or "%.10g", v)
  elseif t == "boolean" then return tostring(v) end
  error("cannot save a " .. t)
end
-- open(path): choose the file (the main mod does this). A damaged file is kept aside as .bad and a fresh one started.
local function read(path)
  local f = io.open(path, "rb")
  if not f then return nil, false end
  local text = f:read("a") f:close()
  local fn = load(text, "=save", "t", {})
  local ok, d = pcall(fn or error)
  return ok and type(d) == "table" and d or nil, true
end
function S.open(path)
  S.file = path
  local d, there = read(path)
  if d then S.data = d return end
  if there then os.remove(path .. ".bad") os.rename(path, path .. ".bad") B.log("save file was damaged; kept as " .. path .. ".bad") end
  local spare = read(path .. ".new")                          -- the game may have died between writing the new file and naming it
  if spare then B.log("progress taken from " .. path .. ".new") end
  S.data = spare or {}
end
local function fill(t, d) for k, v in pairs(d) do if t[k] == nil then if type(v) == "table" then t[k] = fill({}, v) else t[k] = v end elseif type(v) == "table" and type(t[k]) == "table" then fill(t[k], v) end end return t end
function S.get(name, defaults)
  S.data = S.data or {}
  S.data[name] = fill(S.data[name] or {}, defaults or {})
  return S.data[name]
end
function S.soon() S.dirty = true end
function S.now()
  S.dirty = false
  if not (S.file and S.data) then return false end
  local text = "return " .. out(S.data, "") .. "\n"
  local f, e = io.open(S.file .. ".new", "wb")
  if not f then B.log("cannot save: " .. tostring(e)) return false end
  f:write(text) f:close()
  os.remove(S.file)
  return os.rename(S.file .. ".new", S.file) and true or false
end
local t = 0
B.on("tick", function(dt) t = t + dt if t > 3 then t = 0 if S.dirty then S.now() end end end, "save")
B.on("mission_end", function() if S.dirty then S.now() end end, "save")
B.on("stop", function() if S.dirty then S.now() end end, "save")
return S
