-- zcore.settings: the mod's own settings screen. In the game: Esc, then "Zombieville Plus" (or F10 anywhere).
--   settings.add("juice", {key = "blood", label = "Blood", kind = "slider", min = 0, max = 2, step = .25, default = 1,
--                          detail = "One funny line.", format = function(v) return v * 100 .. "%" end, changed = function(v) ... end})
--   settings.add("juice", {key = "hats", label = "Falling hats", kind = "switch", default = true, detail = "..."})
--   settings.add("juice", {key = "voice", label = "Announcer", kind = "choice", default = "loud", choices = {{"loud", "Loud"}, {"off", "Off"}}})
--        The first name is a group (use your pack's name). A second add with the same key replaces the first.
--        changed(v) is called right away with the saved value, and again whenever the player changes it.
--   settings.get("juice", "blood")          the value now            settings.set("juice", "blood", 2)
--   settings.page("juice", {label = "Juice"})   the heading of your group (otherwise the pack's name)
--   {camera_left} inside a detail text turns into the key that control is on.
-- Everything is kept in zcore.save by itself.
local M = {groups = {}}
local B = require("zcore.bus")
local UEHelpers = require("UEHelpers")
local function store(g) local s = require("zcore.save").get("settings", {}) s[g] = s[g] or {} return s[g] end
local function group(g)
  local p = M.groups[g]
  if not p then p = {id = g, label = g:gsub("_", " "):gsub("^%l", string.upper), list = {}, order = 50} M.groups[g] = p end
  return p
end
function M.page(g, o) local p = group(g) for k, v in pairs(o) do p[k] = v end return p end
function M.add(g, o)
  assert(o.key and o.label and (o.kind == "switch" or o.kind == "slider" or o.kind == "choice"), "settings.add(group, {key=, label=, kind = switch | slider | choice, ...})")
  if o.kind == "choice" then for i, c in ipairs(o.choices) do if type(c) ~= "table" then o.choices[i] = {c, tostring(c)} end end end
  if o.default == nil then if o.kind == "switch" then o.default = false elseif o.kind == "slider" then o.default = o.min or 0 else o.default = o.choices[1][1] end end
  o.owner = B.owner or "core"
  local p = group(g)
  local at = #p.list + 1
  for i, e in ipairs(p.list) do if e.key == o.key then at = i end end
  p.list[at] = o
  if o.changed then B.guard(o, "setting " .. g .. "." .. o.key, o.changed, M.get(g, o.key)) end
  return o
end
local function find(g, k) for _, e in ipairs(M.groups[g] and M.groups[g].list or {}) do if e.key == k then return e end end end
function M.get(g, k)
  local e = find(g, k)
  if e and e.read then return e.read() end
  local v = store(g)[k]
  if v == nil or e and type(v) ~= type(e.default) then return e and e.default end
  return v
end
function M.set(g, k, v)
  local e = find(g, k)
  if e and e.kind == "slider" then v = math.max(e.min or 0, math.min(e.max or 1, v)) end
  if e and e.write then e.write(v) else store(g)[k] = v require("zcore.save").soon() end
  if e and e.changed then B.guard(e, "setting " .. g .. "." .. k, e.changed, v) end
end

---------------------------------------------------------------- the screen
local function filled(t) return t and (t:gsub("{([%w_]+)}", function(id) local I = require("zcore.input") return I.actions[id] and I.name(I.keys(id)[1]) or id end)) end
local function row(g, e)
  local v = M.get(g, e.key)
  local r = {label = e.label, detail = filled(e.detail)}
  if e.kind == "switch" then
    r.on = v and true or false
    r.pick = function() M.set(g, e.key, not v) end
    r.turn = r.pick
  elseif e.kind == "slider" then
    local a, b, step = e.min or 0, e.max or 1, e.step or ((e.max or 1) - (e.min or 0)) / 10
    r.value, r.note = (v - a) / (b - a), (e.format and tostring(e.format(v)) or tostring(math.floor(v * 100 + .5) / 100)):gsub("%.0%f[^%d]", "")
    r.note = r.note:gsub("^%-0$", "0")
    r.turn = function(_, _, d, to)
      local n = to and a + to * (b - a) or v + (d or 1) * step
      M.set(g, e.key, math.max(a, math.min(b, math.floor((n - a) / step + .5) * step + a)))
    end
  else
    local i, n = nil, #e.choices
    for k, c in ipairs(e.choices) do if c[1] == v then i = k end end
    r.note, r.arrows = i and e.choices[i][2] or tostring(v), true
    r.turn = function(_, _, d) M.set(g, e.key, e.choices[i and ((i - 1 + (d or 1)) % n + 1) or 1][1]) end
  end
  return r
end
local function sorted(only)
  local l = {}
  for g, p in pairs(M.groups) do if #p.list > 0 and only(g) then l[#l+1] = p end end
  table.sort(l, function(a, b) if a.order ~= b.order then return a.order < b.order end return a.label < b.label end)
  return l
end
local function camera() local l = {} for _, e in ipairs(M.groups.camera and M.groups.camera.list or {}) do l[#l+1] = row("camera", e) end return l end
local function extras()
  local l = {}
  for _, p in ipairs(sorted(function(g) return g ~= "camera" end)) do
    l[#l+1] = {head = true, label = p.label}
    for _, e in ipairs(p.list) do l[#l+1] = row(p.id, e) end
  end
  return l
end

local function wait_for_key(a, menu)                          -- "press the new key"
  local ui, I = require("zcore.ui"), require("zcore.input")
  local U = ui
  local g = U.group({w = 900, h = 260, anchor = "center", z = 95})
  U.box(g, {w = 900, h = 260, radius = 40, color = {.026, .031, .040, .98}, edge = {.88, .88, .88}, line = 7})
  U.text(g, "", {x = 450, y = 50, size = 34, font = "regular", align = "center"}).fit(a.label, 820)
  local t = U.text(g, I.device() == "gamepad" and "Press the new button. Start keeps the old one." or "Press the new key. Esc keeps the old one.", {x = 450, y = 140, size = 24, font = "regular", align = "center", color = {.6, .65, .72}, outline = 0})
  local h h = I.grab(function(k)
    if k == "Escape" or k == "Gamepad_Special_Right" then h.off() g.remove() U.sound("back") return end
    local other, why = I.rebind(a.id, k)
    if why then U.sound("fail") t.fit(why .. ". Try another one.", 820) t.color(U.RED) return end
    U.sound("confirm") h.off() g.remove() menu.refresh()
    if other then menu.say(other.label .. " moved to " .. (#I.keys(other.id) > 0 and I.name(I.keys(other.id)[1]) or "nothing"), {.95, .75, .2}) end
  end)
  h.all = true
end
local function keys()
  local I, l = require("zcore.input"), {}
  local a = {}
  for _, x in pairs(I.actions) do if x.label and not x.hidden and x.id ~= "use_stand" then a[#a+1] = x end end
  table.sort(a, function(x, y) if x.owner ~= y.owner then return x.owner == "core" or y.owner ~= "core" and x.owner < y.owner end return x.label < y.label end)
  for _, x in ipairs(a) do
    local names, rest, pad = {}, {}, I.device() == "gamepad"         -- the keys or the buttons, whichever is in use now
    for _, k in ipairs(I.keys(x.id)) do local l = (k:find("^Gamepad") ~= nil) == pad and names or rest l[#l+1] = I.name(k) end
    if #names == 0 then names = rest end
    if #names == 0 then names[1] = I.name(nil) end
    l[#l+1] = {label = x.label, note = table.concat(names, ", "), action = "Change", pick = function(_, menu) wait_for_key(x, menu) end,
      alt = function(_, menu) I.rebind(x.id, nil) menu.say("Back to " .. I.name(I.keys(x.id)[1]), {.95, .75, .2}) end, alt_action = "Reset"}
  end
  return l
end
local function packs()
  local P, l = require("zcore.packs"), {}
  local off = require("zcore.save").get("packs_off", {})
  local names, seen = {}, {}
  for _, t in ipairs({P.loaded, P.failed, off}) do for n in pairs(t) do if not seen[n] then seen[n] = true names[#names+1] = n end end end
  table.sort(names)
  for _, n in ipairs(names) do
    local p = P.loaded[n] or {}
    l[#l+1] = {label = p.title or n:gsub("_", " "):gsub("^%l", string.upper), on = not off[n], detail = P.failed[n] and "Broken, sorry. It is switched off by itself." or p.about or nil,
      pick = function(_, menu) off[n] = not off[n] or nil require("zcore.save").soon() menu.say("Counts from the next time you start the game", {.95, .75, .2}) end}
  end
  if #l == 0 then l[1] = {label = "No packs. Just you and the zombies.", off = true} end
  return l
end
function M.open(o)
  local ui = require("zcore.ui")
  if ui.open_menu then return end
  o = o or {}
  local lines = {"Changes work at once", "Changes work at once", require("zcore.input").device() == "gamepad" and "Pick a control, then press its new button. X puts the old one back." or "Pick a control, then press its new key. R puts the old key back.", "What is in the bag"}
  local m
  m = ui.menu{title = "ZOMBIEVILLE PLUS", text = lines[o.tab or 1], pause = true, w = 1120, rows = 6, tab = o.tab, money = false,
    tabs = {{label = "Camera", items = camera}, {label = "Extras", items = extras}, {label = "Keys", items = keys}, {label = "Packs", items = packs}},
    tabbed = function(x) x.line_is(lines[x.tab]) end,
    close = function() require("zcore.save").now() if o.close then o.close() end end}
  return m
end

---------------------------------------------------------------- how to get there: a button on the game's pause screen, or F10
local GS = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local screen, button, label, text0, looking, was, opening
-- The game's own rows are HorizontalBox > SizeBox > Button > TextBlock; ours is built the same way with their looks.
local function add_button(s)
  local function new(class) return StaticConstructObject(StaticFindObject("/Script/UMG." .. class), s.WidgetTree) end
  local b0, t0 = s.Button_Options, s.Text_Options
  local size0 = b0:GetParent()
  local row0, last = size0:GetParent(), s.Button_ExitToTitle:GetParent():GetParent()
  local box = s.ButtonBox
  local row, size, b, t = new("HorizontalBox"), new("SizeBox"), new("Button"), new("TextBlock")
  b:SetStyle(b0.WidgetStyle) b:SetColorAndOpacity(b0.ColorAndOpacity) b:SetBackgroundColor(b0.BackgroundColor)
  t:SetFont(t0.Font) t:SetColorAndOpacity(t0.ColorAndOpacity) t:SetText(FText("Zombieville Plus")) t:SetJustification(1)
  if size0.bOverride_WidthOverride then size:SetWidthOverride(size0.WidthOverride) end
  if size0.bOverride_HeightOverride then size:SetHeightOverride(size0.HeightOverride) end
  local function like(slot, from)
    slot:SetPadding(from.Padding) slot:SetHorizontalAlignment(from.HorizontalAlignment) slot:SetVerticalAlignment(from.VerticalAlignment)
    if from.Size then slot:SetSize(from.Size) end
  end
  local ts = b:AddChild(t) ts:SetPadding(t0.Slot.Padding) ts:SetHorizontalAlignment(t0.Slot.HorizontalAlignment) ts:SetVerticalAlignment(t0.Slot.VerticalAlignment)
  local bs = size:AddChild(b) bs:SetPadding(b0.Slot.Padding) bs:SetHorizontalAlignment(b0.Slot.HorizontalAlignment) bs:SetVerticalAlignment(b0.Slot.VerticalAlignment)
  like(row:AddChildToHorizontalBox(size), size0.Slot)
  like(box:AddChildToVerticalBox(row), row0.Slot)
  box:RemoveChild(last) like(box:AddChildToVerticalBox(last), row0.Slot)   -- "Exit to Title" stays the last one
  for _, w in ipairs({box, s.FRAME_Left}) do local z = w.Slot:GetSize() w.Slot:SetSize({X = z.X, Y = z.Y + 68}) end
  local order = {s.Button_ReturnToGame, b0, b, s.Button_ExitToTitle}      -- the way up and down with a gamepad
  for i = 1, 4 do
    if order[i - 1] then order[i]:SetNavigationRuleExplicit(2, order[i - 1]) end
    if order[i + 1] then order[i]:SetNavigationRuleExplicit(3, order[i + 1]) end
  end
  button, label, text0, M.pause_button = b, t, t0, b
end
local function pause_step(dt)
  local I = require("zcore.input")
  if opening then
    opening = opening - dt
    if opening <= 0 then opening = nil M.open() end
    return
  end
  if button then
    if not (button:IsValid() and screen:IsValid() and screen:IsActivated()) then button, screen, M.pause_button = nil, nil, nil return end
    local hot, down = button:IsHovered() or button:HasKeyboardFocus(), button:IsPressed()
    label:SetColorAndOpacity({SpecifiedColor = hot and {R = 1, G = 1, B = 1, A = 1} or {R = .411, G = .411, B = .411, A = 1}, ColorUseRule = 0})
    if was and not down and hot then
      was = false
      require("zcore.ui").sound("confirm")
      local s = screen
      button, screen = nil, nil
      s["BndEvt__WBP_PauseScreen_Button_ReturnToGame_K2Node_ComponentBoundEvent_4_OnButtonClickedEvent__DelegateSignature"](s)
      opening = .25
      return
    end
    was = down
    return
  end
  if require("zcore.ui").open_menu then looking = nil return end
  if I.pressed("Escape") or I.pressed("Gamepad_Special_Right") then looking = 1.5 end
  if looking then
    looking = looking - dt
    if B.frame % 5 == 0 then
      local s = FindFirstOf("WBP_PauseScreen_C")
      if s and s:IsValid() and s:IsActivated() and s:IsInViewport() then
        looking, screen, was = nil, s, false
        add_button(s)
      end
    end
    if looking and looking <= 0 then looking = nil end
  end
end
B.on("frame", pause_step, "settings")
B.on("level", function() screen, button, M.pause_button, looking, opening = nil, nil, nil, nil, nil end, "settings")
require("zcore.input").action("settings", "F10", "Zombieville Plus settings", function() M.open() end)
return M
