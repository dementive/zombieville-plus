-- The daily special: put together from the date, the same all day, and a little better paid every day in a row.
local zcore, pack = ...
local M = zcore.missions
local function art(name) return pack.art("map/jobs_" .. name) end
local PLATES = { -- each: function(roll) -> name, text, goal, reward, extra
  function(r) local k = r(3) return ({"Fast Food Friday", "Heavy Lunch", "Bubbling Soup"})[k], ({"The kitchen is out of fast ones.", "The kitchen wants the big ones today.", "Something is bubbling out there. Pop it."})[k], {kind = "kill", n = ({30, 14, 10})[k], type = ({"Fast", "Slow", "Boomer"})[k]}, 3000 end,
  function(r) local k = r(5) return ({"Roast of the Day", "Frozen Dinner", "Sliced Thin", "Something Popped", "Electric Eel"})[k], "Today's special is all about how you make it. Please follow the recipe.",
    {kind = "kill", n = ({20, 18, 25, 18, 20})[k], style = ({"burn", "freeze", "axe", "explode", "energy"})[k]}, 3200, {lend = ({"Flamethrower", "Cryogun", "FireAxe", "GrenadeLauncher", "ArcRifle"})[k]} end,
  function(r) local k = r(4) return ({"Clean Plate", "Shaken, Not Bitten"})[r(2)], "No scratches, no stains, no excuses. The guest at table six is watching.", {kind = "kill", n = 18 + 4 * k, unhurt = true, once = true}, 3000 + 400 * k end,
  function(r) local k = r(3) return "Sixty Second Buffet", "All you can kill in one minute. The plates are small, so hurry.", {kind = "kill", n = 24 + 6 * k, within = 60, once = true}, 3000 + 500 * k end,
  function(r) local k = r(3) return "Home Delivery", "Hot food, cold streets. Pull it there before it gets up and walks by itself.", {kind = "carry", what = ({"the cake", "the propane", "the generator"})[k], model = art(({"cake", "propane", "generator"})[k]), slow = .7, horde = 3, every = 6}, 3500 end,
  function(r) local k = r(3) return "Dinner Is Guarded", "Two minutes. Nobody eats before the bell rings.", {kind = "protect", n = 120, what = ({"the grill", "the fridge", "the film set"})[k], part = k == 1 and "Grill_STATIC" or nil, model = k > 1 and art(({"", "fridge", "camera"})[k]) or nil, hp = 80, reach = 200, share = .6, horde = 3, every = 8}, 4000 end,
  function(r) local n = 5 + r(4) return "Running Sushi", "The food is on the move. Run to the flags and do not fall into the soup.", {kind = "reach", n = n, time = 17}, 2000 + 200 * n end,
  function(r) local k = r(2) return "Cutlery Only", "Knives and forks, please. This is a decent restaurant.", {kind = "survive", n = 90 + 60 * k, only = "melee"}, 2600 + 900 * k, {lend = ({"Katana", "FireAxe"})[k]} end,
  function(r) local k = r(5) local w = ({{"jobs_pete", "Stinky Pete"}, {"jobs_tim", "Tiny Tim"}, {"jobs_mayor", "Mayor McBite"}, {"jobs_ghost", "The Ghost"}, {"jobs_loin", "Sir Loin"}})[k]
    return "Chef's Surprise", "Somebody with a name and a bad temper is on the menu today. Bon appetit.", {kind = "target", zombie = w[1], name = w[2], title = "Daily special", after = 15, flees = k == 2 or nil, friends = 3}, 4500 end,
  function(r) return "Free Refills", "Pick up the money. All of it. That is the whole job.", {kind = "earn", n = 3000 + 1000 * r(4)}, 3000 end,
  function(r) return "Dessert Trolley", "Ice cream for everybody! It melts, so do not wait for the bill.", {kind = "collect", n = 8 + r(4), model = art("cone"), what = "ice cream cones", show = 2, near = {500, 1400}, scale = 1.5, spin = 70, bob = 9, up = 10, keep = 22, fx = "hearts"}, 2800 end,
}
local SPICE = {"big_head", "low_gravity", "lights_out", "tiny", "boom_town", "speed_freak", "fast_food", "slippery", "disco", "floor_lava", "roulette"}
M.daily(function(_, roll)
  local name, text, goal, reward, more = PLATES[roll(#PLATES)](roll)
  local d = more or {}
  local spice = roll(3) > 1 and SPICE[roll(#SPICE)] or nil
  if spice == "fast_food" and goal.type and goal.type ~= "Fast" then spice = nil end   -- only fast ones come: nobody could ever serve this
  if spice then d.mods = {spice} text = text .. " Served with: " .. M.mods[spice].name .. "." reward = reward + 500 end
  d.name, d.text, d.goal, d.stars, d.giver, d.thanks = "Daily: " .. name, text .. " Come back every day in a row and the pay goes up.", goal, 3, "gus", "See you tomorrow!"
  d.reward = function() local s = M.saved().daily return math.floor(reward * (1 + .2 * math.min(5, s.last == M.today(-1) and s.streak or 0)) + .5) end
  return d
end)
