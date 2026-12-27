-- Named controls: who owns a key, changing keys, back to the old ones. Works without a keyboard: --mode null --start town
local input, bus2, a, b
local function keys(id) return table.concat(input.keys(id), " ") end
local function errors() local n = 0 for k in pairs(bus.errors) do if k:find("belongs to") then n = n + 1 end end return n end
step(function() zc_load({}) input = zcore.input
  for id in pairs(input.actions) do input.rebind(id, nil) end
  a = input.action("t_one", {"K", "Gamepad_DPad_Up"}, "One", function() end) b = input.action("t_two", {"J", "Gamepad_DPad_Left"}, "Two", function() end)
  equal(errors(), 0, "no quarrel at first")
  input.rebind("t_one", "H") equal(keys("t_one"), "H Gamepad_DPad_Up", "a new key leaves the gamepad button alone")
  input.rebind("t_one", "Gamepad_DPad_Right") equal(keys("t_one"), "H Gamepad_DPad_Right", "a new button leaves the key alone")
  local other = input.rebind("t_one", "J") equal(other and other.id, "t_two", "taking a key tells whose it was") equal(keys("t_two"), "H Gamepad_DPad_Left", "the other control gets the old key") equal(keys("t_one"), "J Gamepad_DPad_Right", "and this one the new key")
  input.rebind("t_two", nil) equal(keys("t_two"), "J Gamepad_DPad_Left", "back to its own key") equal(keys("t_one"), "K Gamepad_DPad_Up", "who had taken it goes back too")
  local no, why = input.rebind("t_one", "W") check(no == nil and why, "a key of the game is refused", why)
  -- two packs want the same key
  input.action("t_three", {"K", "Gamepad_DPad_Down"}, "Three", function() end, true) equal(keys("t_three"), "K Gamepad_DPad_Down", "sharing on purpose is allowed") input.actions.t_three.off() equal(errors(), 0, "and no error")
  input.action("t_four", {"K", "N"}, "Four", function() end) equal(keys("t_four"), "N", "a taken key stays with the first control") equal(errors(), 1, "and it is reported")
  input.action("t_five", {"K"}, "Five", function() end) equal(keys("t_five"), "", "a control can end up without a key") equal(input.name(input.keys("t_five")[1]), "no key", "which has a name")
  input.rebind("t_five", "B") equal(keys("t_five"), "B", "and can get one") input.rebind("t_five", nil)
  local n = errors() input.rebind("t_one", "U") input.action("t_six", {"U"}, "Six", function() end) equal(keys("t_six"), "", "a key the player gave away is not taken back") equal(errors(), n, "that is nobody's mistake")
  local m = require("zcore.settings").open() m.set_tab(3) check(#m.items > 8, "the Keys page shows them all", #m.items) m.close()
  for _, id in ipairs({"t_one", "t_two", "t_four", "t_five", "t_six"}) do input.rebind(id, nil) input.actions[id].off() end
end)
