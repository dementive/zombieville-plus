-- ZBridge: lets a local tool (zmod/tools/lab.py) run Lua inside a TEST copy of the game.
-- LAB USE ONLY. It executes whatever is placed in its inbox, so it is never installed
-- into the real game folder.
--
-- Protocol: the tool renames a finished file to <inbox>/cmd.lua whose first line is
-- "--id:<id>". The bridge deletes it, runs it on the game thread, and writes
-- <outbox>/<id>.json (via a rename, so a reader never sees half a file).

local cfg = require("bridge_config") -- generated per lab: { inbox=, outbox=, poll_ms= }
local UEHelpers = require("UEHelpers")

local function log(s) print("[ZBridge] " .. s .. "\n") end

---------------------------------------------------------------- JSON output
local function jstr(s)
    return '"' .. s:gsub('[%c\\"]', function(c)
        if c == '"' then return '\\"' elseif c == "\\" then return "\\\\"
        elseif c == "\n" then return "\\n" elseif c == "\r" then return "\\r"
        elseif c == "\t" then return "\\t" end
        return string.format("\\u%04x", c:byte())
    end) .. '"'
end

-- Turn a UE value into something readable without ever throwing.
local function show(v)
    local t = type(v)
    if t ~= "userdata" then return v end
    local okT, ut = pcall(function() return v:type() end)
    ut = okT and tostring(ut) or "userdata"
    if ut == "FName" or ut == "FString" or ut == "FText" then
        local ok, s = pcall(function() return v:ToString() end)
        return ok and s or ("<" .. ut .. ">")
    elseif ut == "TArray" then
        local ok, n = pcall(function() return #v end)
        return "<TArray n=" .. (ok and tostring(n) or "?") .. ">"
    end
    local okV, valid = pcall(function() return v:IsValid() end)
    if okV and not valid then return "<invalid " .. ut .. ">" end
    local okN, name = pcall(function() return v:GetFullName() end)
    return okN and name or ("<" .. ut .. ">")
end

local function encode(v, depth)
    depth = depth or 0
    v = show(v)
    local t = type(v)
    if t == "nil" then return "null" end
    if t == "boolean" then return tostring(v) end
    if t == "number" then
        if v ~= v or v == math.huge or v == -math.huge then return jstr(tostring(v)) end
        return math.type(v) == "integer" and tostring(v) or string.format("%.10g", v)
    end
    if t == "string" then return jstr(v) end
    if t ~= "table" or depth > 6 then return jstr(tostring(v)) end
    local out, n = {}, #v
    local count = 0
    for _ in pairs(v) do count = count + 1 end
    if n > 0 and n == count then
        for i = 1, n do out[i] = encode(v[i], depth + 1) end
        return "[" .. table.concat(out, ",") .. "]"
    end
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    for _, k in ipairs(keys) do
        out[#out + 1] = jstr(tostring(k)) .. ":" .. encode(v[k], depth + 1)
    end
    return "{" .. table.concat(out, ",") .. "}"
end

local function write_atomic(path, text)
    local tmp = path .. ".tmp"
    local f, err = io.open(tmp, "wb")
    if not f then log("cannot write " .. tmp .. ": " .. tostring(err)) return false end
    f:write(text) f:close()
    os.remove(path)
    return os.rename(tmp, path)
end

---------------------------------------------------------------- helpers for commands
local env = setmetatable({}, { __index = _G }) -- persists between commands
env.UEHelpers, env.show = UEHelpers, show

function env.player() return UEHelpers.GetPlayer() end
function env.pc() return UEHelpers.GetPlayerController() end

function env.map()
    local w = UEHelpers.GetWorld()
    return w:IsValid() and w:GetFullName() or "<no world>"
end

-- props(obj [, pattern]): every reflected property and its value, tagged by owning class.
-- By default it stops at native engine classes, so you see only what the game added.
function env.props(obj, pattern, include_engine)
    local out, cls = {}, obj:GetClass()
    while cls:IsValid() do
        local cname = cls:GetFName():ToString()
        if not include_engine and cls:GetFullName():find("/Script/", 1, true) then break end
        cls:ForEachProperty(function(p)
            local name = p:GetFName():ToString()
            if not pattern or name:lower():find(pattern:lower()) then
                local okT, ptype = pcall(function() return p:GetClass():GetFName():ToString() end)
                local ok, val = pcall(function() return show(obj[name]) end)
                if not ok then val = "<unreadable>" end
                out[cname .. "." .. name] = { type = okT and ptype or "?", value = val }
            end
        end)
        cls = cls:GetSuperStruct()
    end
    return out
end

-- funcs(obj [, pattern]): names of functions the game's own classes add.
function env.funcs(obj, pattern, include_engine)
    local out, cls = {}, obj:GetClass()
    while cls:IsValid() do
        if not include_engine and cls:GetFullName():find("/Script/", 1, true) then break end
        cls:ForEachFunction(function(f)
            local name = f:GetFName():ToString()
            if not pattern or name:lower():find(pattern:lower()) then out[#out + 1] = name end
        end)
        cls = cls:GetSuperStruct()
    end
    table.sort(out)
    return out
end

-- count(shortClassName): how many live instances exist.
function env.count(name) local t = FindAllOf(name) return t and #t or 0 end

---------------------------------------------------------------- main loop
local cmd_path = cfg.inbox .. "/cmd.lua"
local ticks = 0
local last_cmd = os.clock()

local function run(src)
    local id = src:match("^%-%-id:([%w_%-]+)") or "noid"
    local printed = {}
    env.print = function(...)
        local parts = table.pack(...)
        for i = 1, parts.n do parts[i] = tostring(show(parts[i])) end
        printed[#printed + 1] = table.concat(parts, "\t")
    end
    local t0 = os.clock()
    local res = { id = id }
    local fn, err = load(src, "=" .. id, "t", env)
    if not fn then
        res.ok, res.error = false, "syntax: " .. tostring(err)
    else
        local ok, val = xpcall(fn, function(e) return debug.traceback(tostring(e), 2) end)
        res.ok = ok
        if ok then res.result = val else res.error = val end
    end
    res.ms = math.floor((os.clock() - t0) * 1000)
    res.output = table.concat(printed, "\n")
    local okE, text = pcall(encode, res)
    if not okE then text = encode({ id = id, ok = false, error = "encode: " .. tostring(text) }) end
    write_atomic(cfg.outbox .. "/" .. id .. ".json", text)
end

local function tick()
    ticks = ticks + 1
    if cfg.max_fps and ticks % 50 == 5 then -- the game resets its own cap on some map loads
        pcall(function()
            StaticFindObject("/Script/Engine.Default__KismetSystemLibrary"):ExecuteConsoleCommand(
                UEHelpers.GetPlayerController(), "t.MaxFPS " .. (env.lab_fps or cfg.max_fps), nil)
        end)
    end
    -- Nobody has asked for anything in a while: close the game instead of hanging around.
    if cfg.idle_s and os.clock() - last_cmd > cfg.idle_s then
        log("idle for " .. cfg.idle_s .. "s, closing")
        last_cmd = math.huge
        StaticFindObject("/Script/Engine.Default__KismetSystemLibrary"):QuitGame(UEHelpers.GetPlayer(), UEHelpers.GetPlayerController(), 0, false)
        return
    end
    if ticks % 10 == 1 then
        local ok, m = pcall(env.map)
        write_atomic(cfg.outbox .. "/heartbeat.json", encode({ ticks = ticks, time = os.time(), map = ok and m or "?" }))
    end
    local f = io.open(cmd_path, "rb")
    if not f then return end
    local src = f:read("a") f:close()
    os.remove(cmd_path)
    run(src)
    last_cmd = os.clock()
end

-- An error must never stop the loop, or the lab goes deaf until it is restarted.
local last_err
LoopInGameThreadWithDelay(cfg.poll_ms or 100, function()
    local ok, err = pcall(tick)
    if not ok and tostring(err) ~= last_err then
        last_err = tostring(err)
        log("loop error: " .. last_err)
    end
end)

log("ready, inbox " .. cfg.inbox)
