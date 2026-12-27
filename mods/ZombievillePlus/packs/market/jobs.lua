-- Six notes on the JOBS board, from Rigor Morty himself. Each one shows up when you own what it needs.
local zcore, pack, M = ...
local missions = zcore.missions
local S = M.S
if not missions then return end
local function own(id) return function() return M.level(id) > 0 end end
local function owned() local n = 0 for _, l in pairs(S.gadget) do if l > 0 then n = n + 1 end end return n end

-- goals: gadget kills (of one gadget, or of any), gadgets set off, nights with the Golden Ticket
missions.kind("market_kills", {label = function() return "Gadget kills" end, kill_by = function(job, g, src) if not g.gadget or g.gadget == src then job:add(1) end end})
missions.kind("market_uses", {label = function() return "Gadgets tested" end, used = function(job, _, id) job.data[id] = (job.data[id] or 0) + 1 job:add(1) end})
missions.kind("market_nights", {label = function() return "Nights in a row" end, night = function(job, _, n) job:set(n) end})
local function tell(event, ...)
  local l = {}
  for _, job in pairs(missions.run) do if job.kind and job.kind[event] and job.live and not job.over then l[#l+1] = job end end
  for _, job in ipairs(l) do zcore.bus.guard(job, event, job.kind[event], job, job.goal, ...) end
end
zcore.bus.on("gadget_kill", function(src) tell("kill_by", src) end)
zcore.bus.on("gadget_used", function(id) tell("used", id) end)
zcore.bus.on("market_night", function(n) tell("night", n) end)

missions.person("rigor", {name = "Rigor Morty", icon = M.icon("dealer"), color = {.55, .72, .35}})
missions.define("market_field_test", {name = "Field Test", giver = "rigor", stars = 2, reward = 3000, needs = function() return owned() > 0 end,
  text = "My lawyer says I need to test this stuff. My lawyer is a raccoon, but he has a point. Set off some gadgets. Write down what explodes.",
  goal = {kind = "market_uses", n = 8, text = "Set off 8 gadgets", track = "Gadgets tested"},
  thanks = "Nobody died? I mean, nobody who counts? Great. I will put a sticker on the box."})
missions.define("market_moo", {name = "Beef With Everybody", giver = "rigor", stars = 3, reward = 6000, needs = own("cow"),
  text = "The cows want exercise. They only know one exercise. It goes down.",
  goal = {kind = "market_kills", gadget = "cow", n = 20, text = "Flatten 20 zombies with the Cattle Call", track = "Flattened by cows"},
  thanks = "Did you see her face? No regrets. None. That cow is a legend."})
missions.define("market_drop", {name = "Drop the Beat", giver = "rigor", stars = 3, reward = 6000, needs = own("boombox"),
  text = "A record company wants to know if this song is a killer. They mean it as a figure of speech. I do not.",
  goal = {kind = "market_kills", gadget = "boombox", n = 20, text = "Kill 20 zombies with the boombox", track = "Danced to death"},
  thanks = "Twenty fans, zero survivors. That is what we call a hit."})
missions.define("market_lawn", {name = "Lawn Order", giver = "rigor", stars = 3, reward = 7500, needs = own("mower"),
  text = "The neighborhood association sent a letter. The lawn is too high, and it keeps groaning. Take care of it, all in one mission.",
  goal = {kind = "market_kills", gadget = "mower", n = 15, once = true, text = "Mow down 15 zombies in one mission", track = "Mowed"},
  thanks = "Smell that? Fresh cut everything."})
missions.define("market_demo", {name = "Customer Satisfaction", giver = "rigor", stars = 4, reward = 12000, repeatable = true, needs = function() return owned() > 1 end,
  text = "I need a demo for the investors. They like big numbers. They also like brains, so do not stand too close to them.",
  goal = {kind = "market_kills", n = 60, once = true, text = "60 gadget kills in one mission", track = "Gadget kills"},
  thanks = "Five stars. One of them wrote: it was on fire, would buy again."})
missions.define("market_nights_job", {name = "Night Shift", giver = "rigor", stars = 5, reward = 15000, needs = function() return S.nights > 0 end,
  text = "I sold you a Golden Ticket and you came home after breakfast. Come on. Stay for three nights. Bring a pillow.",
  goal = {kind = "market_nights", n = 3, once = true, text = "Survive 3 nights with one Golden Ticket", track = "Nights in a row"},
  thanks = "Three nights! You look terrible. You look like me!"})
