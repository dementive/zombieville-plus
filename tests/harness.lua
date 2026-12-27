-- Test language. ztest.py loads this automatically. A test file is read once and QUEUES steps, which then run
-- in order, so the game keeps running between them:
--   step(function() ... end)                        do something in the game
--   wait(seconds)
--   wait_for(function() return ... end, timeout, "what")   go on once it returns true; otherwise the test fails
--   shot("name")                                    screenshot into the report (skipped in null mode)
--   press("W", 1.5)                                 hold a key (list of keys = together); mouse_to, click, pad: see pad.lua
--   clip("name", seconds)                           film it: a 12-frame sheet for you and an .mp4 for the player
-- Inside a step:
--   check(cond, "what should be true" [, detail])   equal(got, want, name)    near(got, want, tol, name)
--   note("key", value)                              put any value in the report
-- Share values between steps with local variables declared at the top of the file. Steps queued from inside a
-- step run right after it. Never use coroutines: UE4SS cannot call the game from one.
T = {checks = {}, notes = {}, queue = {}, done = false, mode = T and T.mode}

local function add(ok, name, detail) T.checks[#T.checks+1] = {ok = ok and true or false, name = name, detail = detail ~= nil and tostring(show(detail)) or nil} return ok end
function check(cond, name, detail) return add(cond, name or "check", detail) end
function equal(got, want, name) got = show(got) return add(got == want, name or "equal", "got " .. tostring(got) .. ", want " .. tostring(want)) end
function near(got, want, tol, name) return add(type(got) == "number" and math.abs(got - want) <= tol, name or "near", "got " .. tostring(got) .. ", want " .. want .. " +/- " .. tol) end
function note(k, v) T.notes[k] = v end

-- Each queued item returns true when it is finished.
local function push(fn) if T.at then table.insert(T.queue, T.at, fn) T.at = T.at + 1 else T.queue[#T.queue+1] = fn end end
function step(fn) push(function() fn() return true end) end
function wait(s) local t push(function() t = t or os.clock() + s return os.clock() >= t end) end
function wait_for(fn, timeout, what)
  local t
  push(function()
    t = t or os.clock() + (timeout or 10)
    if fn() then return true end
    if os.clock() > t then
      add(false, "waited for " .. (what or "condition"), "not true after " .. (timeout or 10) .. "s")
      T.done = true
    end
  end)
end
function shot(name)
  local asked
  wait(0.4)
  push(function()
    if T.mode == "null" then return true end
    if not asked then asked, T.want_shot = true, name end
    return T.want_shot == nil
  end)
end

function clip(name, seconds) -- film the next few seconds: later steps wait until filming ends, so start the action first
  local asked
  push(function()
    if T.mode == "null" then return true end
    if not asked then asked, T.want_shot, T.clip_s = true, name, seconds or 4 end
    if T.want_shot == nil then T.clip_s = nil return true end
  end)
end

-- press("W", 1.5) or press({"LeftShift","W"}, .5): hold real keys in this game's window (needs --mode hidden)
function press(keys, hold)
  local asked
  push(function()
    if T.mode == "null" then return true end
    if not asked then asked, T.want_keys, T.hold = true, type(keys) == "table" and keys or {keys}, hold end
    return T.want_keys == nil
  end)
end

function T.start(body)
  body()
  T.loop = LoopInGameThreadWithDelay(30, function()
    if T.done then return end
    local item = table.remove(T.queue, 1)
    if not item then T.done = true return end
    T.at = 1
    local ok, r = xpcall(item, function(e) return debug.traceback(tostring(e), 2) end)
    if not ok then T.error, T.done = r, true
    elseif not r and not T.done then table.insert(T.queue, 1, item) end
    T.at = nil
  end)
end
function T.poll() return {want_keys = T.want_keys, hold = T.hold, mouse = T.mouse, done = T.done, want_shot = T.want_shot, clip_s = T.clip_s, left = #T.queue} end
function T.report() return {checks = T.checks, notes = T.notes, error = T.error} end
return "harness loaded"
