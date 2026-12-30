-- All the jobs, person by person. How to write one: top of zcore/missions.lua.
local zcore, pack = ...
local M, bus, fx, ui, maps = zcore.missions, zcore.bus, zcore.fx, zcore.ui, zcore.maps
local UEHelpers = require("UEHelpers")
local GS = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local rnd, max, min = math.random, math.max, math.min
local function art(name) return pack.art("map/jobs_" .. name) end
local function face(name) return pack.art("faces/" .. name .. ".png") end
local function before(at) return {X = at.X - 125, Y = at.Y + 20, Z = at.Z} end -- on the camera's side of the player, or nobody sees it
local function job(id, d) return M.define("jobs_" .. id, d) end
-- a few extra barrels around the landing spot, so nobody has to search for them
local function barrels(n) return function(job)
  for _ = 1, n do
    local q = M.spot{min = 450, max = 1300, clear = 60}
    local a = maps.place("ExplosiveBarrel", q, rnd() * 360)
    job:own({remove = function() if a:IsValid() then a:K2_DestroyActor() end end, stays = true})
  end
end end

---------------------------------------------------------------- Gus Griddle: barbecue at any price
job("gus1", {name = "Light the Grill", giver = "gus", stars = 1, reward = 900, lend = "Flamethrower",
  text = "Neighbor! My grill is cold and my lighter is empty. Set ten zombies on fire near my yard, I will do the rest. I left you a flamethrower. Do not ask.",
  goal = {kind = "kill", style = "burn", n = 10}, thanks = "Medium rare. Beautiful."})
job("gus2", {name = "Propane Run", giver = "gus", stars = 2, reward = 1800, needs = "jobs_gus1",
  text = "My propane and my sausages are in a little red wagon somewhere out there. Pull it to my place. If something bites you, you will drop the rope. Pick it up again. The sausages forgive.",
  goal = {kind = "carry", what = "the propane", model = art("propane"), slow = .72, horde = 2, every = 7}, thanks = "You smell like victory and sausage."})
job("gus3", {name = "Shake and Bake", giver = "gus", stars = 2, reward = 2500, needs = "jobs_gus2",
  text = "New recipe! You need one red barrel and as many guests as you can invite. Let them come close, then shoot the barrel. Serves twelve.",
  goal = {kind = "kill", weapon = "barrel", n = 12, track = "Barrel kills"}, on_start = barrels(4), thanks = "Crispy on the outside, gone on the inside."})
job("gus4", {name = "Nobody Touches the Ribs", giver = "gus", stars = 3, reward = 4000, needs = "jobs_gus3",
  text = "The ribs need two more minutes and those things can smell them. Stand by my grill and keep them off. Two minutes. Not one minute fifty.",
  goal = {kind = "protect", n = 120, what = "the grill", part = "Grill_STATIC", hp = 70, reach = 190, share = .55, horde = 3, every = 9, near = {400, 900}, fx = "sparks", lost = "They ate the ribs. RAW."}, thanks = "Perfect. You get the small one."})
job("gus5", {name = "WANTED: Sir Loin", giver = "gus", wanted = true, icon = face("want_loin"), stars = 4, reward = 7500, needs = "jobs_gus4", lend = "Flamethrower",
  text = "He was the better cook. Now he is a big undead steak with a chef's hat. Bring him down, but the last hit must be fire. Anything else would be an insult to the kitchen.",
  goal = {kind = "target", zombie = "jobs_loin", name = "Sir Loin", title = "WANTED: well done", after = 20, style = "burn", friends = 4, wrong = "He was not burned! He gets up again.", text = "Finish Sir Loin with fire"}, thanks = "Rest in peas."})

---------------------------------------------------------------- Bunker Bob: they are listening
job("bob1", {name = "Escape Route Drill", giver = "bob", stars = 1, reward = 1000,
  text = "This is a drill. I put up six flags. Run to them, one after the other, 20 seconds each. If you are too slow, we start over, because THEY will not wait either.",
  goal = {kind = "reach", n = 6, time = 20}, thanks = "Acceptable. Burn this note."})
job("bob2", {name = "The Gnomes Are Listening", giver = "bob", stars = 1, reward = 1200, needs = "jobs_bob1",
  text = "Have you ever seen a garden gnome blink? I have. There are microphones in their hats. Smash eight of them. Walk into them hard, like you mean it.",
  goal = {kind = "collect", n = 8, part = "LawnGnome", what = "garden gnomes", track = "Smash the gnomes", show = 2, near = {450, 1500}, fx = "dust", sound = "Cryogun/Shatter_Meta", scale = 1.15,
    say = {"Crunch!", "It blinked!", "Bug removed!", "Tell your boss!", "No more secrets!"}}, thanks = "Now they are deaf. The flamingos are next."})
job("bob3", {name = "Doomsday Shopping", giver = "bob", stars = 2, reward = 1800, needs = "jobs_bob1",
  text = "My shopping list: weapons, weapons, weapons, weapons and toilet paper. Open five weapon crates in one trip. Forget the toilet paper, it is too late for that.",
  goal = {kind = "crates", n = 5, once = true}, thanks = "Shelf 14 is full. Finally."})
job("bob4", {name = "Radio Silence", giver = "bob", stars = 2, reward = 1800, needs = "jobs_bob2",
  text = "They track gunshots. For one whole minute: no shooting, no swinging, no grenades. Just run and think quiet thoughts.",
  goal = {kind = "survive", n = 60, quiet = true}, thanks = "I did not hear a thing. Well done."})
job("bob5", {name = "Lights for the Bunker", giver = "bob", stars = 4, reward = 6000, needs = {"jobs_bob3", "jobs_bob4"},
  text = "My generator sits in the middle of nowhere. Pull it to the pickup point. It is running, it is loud, and yes, everybody will come to look at it.",
  goal = {kind = "carry", what = "the generator", model = art("generator"), slow = .62, horde = 3, every = 5, to = {2000, 3200}}, thanks = "Light! I can see all my cans of beans."})
job("bob6", {name = "The Long Haul", giver = "bob", stars = 3, reward = 5000, needs = "jobs_bob4",
  text = "Anybody can survive two minutes. I want to know if you can survive eight. In one trip. Bring snacks.",
  goal = {kind = "survive", n = 480}, thanks = "Eight minutes. I have been down here for eleven years."})
job("bob7", {name = "The Big One", giver = "bob", stars = 5, reward = 15000, needs = "jobs_bob6",
  text = "I have been telling everybody about the Big One. Nobody listens. Go out there until you see twelve skulls. Then come back and tell them I was right.",
  goal = {kind = "level", n = 12, rise = 4}, thanks = "I KNEW IT. I KNEW IT!"})
job("bob8", {name = "They Hear Everything", giver = "bob", stars = 4, reward = 9000, needs = "jobs_bob5", mods = {"lights_out"},
  text = "I built a dish that hears everything. Tonight we listen back. The dish needs two and a half minutes, and all the power of the town. So it will be dark. Very dark.",
  goal = {kind = "protect", n = 150, what = "the dish", model = art("dish"), hp = 90, reach = 200, share = .6, horde = 4, every = 8, fx = "zap", lost = "They got the dish! We are deaf!"}, thanks = "I heard them. They talk about snacks, mostly."})

---------------------------------------------------------------- Rex Montage: the show must go on
job("rex1", {name = "Take One", giver = "rex", stars = 1, reward = 1000,
  text = "Darling! I need energy! Eight kills, bang bang bang, never more than two and a half seconds in between. If you pause, I fall asleep. CAMERA!",
  goal = {kind = "kill", n = 8, streak = 2.5, once = true, track = "Keep killing!"}, thanks = "I cried. I actually cried."})
job("rex2", {name = "Bigger Explosion!", giver = "rex", stars = 2, reward = 2500, needs = "jobs_rex1", lend = "GrenadeLauncher",
  text = "The last explosion was cute. I do not do cute. Five zombies in ONE bang. I left you a grenade launcher and a signed photo of me.",
  goal = {kind = "kill", n = 5, within = 1, style = "explode", once = true, track = "Kills in one explosion", text = "Blow up 5 zombies in one single explosion"}, thanks = "THAT is a Tuesday matinee."})
job("rex3", {name = "Her Good Side", giver = "rex", stars = 2, reward = 3000, needs = "jobs_rex1",
  text = "Zombina Monroe is back from the dead and she needs new photos. Get close and take her picture. She bites photographers, that is how you know she is a star.",
  goal = {kind = "photo", bring = "jobs_diva", of = function(_, rec) return rec and rec.type == "jobs_diva" end, name = "Zombina Monroe", what = "Zombina Monroe", caption = "Zombina, 1926 to forever", after = 12, dist = 560, text = "Take a photo of Zombina Monroe from up close (F)"}, thanks = "Look at those cheekbones! I mean it, look, they are outside."})
job("rex4", {name = "No Stunt Double", giver = "rex", stars = 3, reward = 6000, needs = "jobs_rex2",
  text = "Forty kills without a scratch, in one trip. My insurance says one scratch and we start over. My insurance is a very nervous man.",
  goal = {kind = "kill", n = 40, unhurt = true, once = true, track = "Kills without a scratch"}, thanks = "Your hair did not even move."})
-- walk away from an explosion without looking
local function letterbox(on)
  local b = pack.box
  if on and not (b and b[1].ok()) then
    b = {ui.box(nil, {w = 3000, h = 130, y = -130, anchor = "top", color = {0, 0, 0, 1}, radius = 0, z = 60}), ui.box(nil, {w = 3000, h = 130, y = 130, anchor = "bottom", color = {0, 0, 0, 1}, radius = 0, z = 60})}
    pack.box = b
    ui.tween(b[1], {y = 0}, .12) ui.tween(b[2], {y = 0}, .12)
  elseif not on and b then for _, p in ipairs(b) do if p.ok() then p.remove() end end pack.box = nil end
end
job("rex5", {name = "Cool Guys Don't Look", giver = "rex", stars = 3, reward = 4500, needs = "jobs_rex2", lend = "GrenadeLauncher",
  text = "Rule number one in my movies: the hero never looks at the explosion. Blow somebody up behind your back while you walk away. Three takes. Do NOT turn around.",
  goal = {kind = "custom", n = 3, track = "Explosions behind you", text = "Blow up zombies behind your back while you walk away from them, 3 times",
    kill = function(job, _, k)
      local d, p = job.data, UEHelpers.GetPlayer()
      if k.style ~= "explode" or k.dist < 180 or k.dist > 1500 or bus.now < (d.next or 0) then return end
      local l, v, yaw = M.my_pos(), p:GetVelocity(), math.rad(p:K2_GetActorRotation().Yaw)
      local x, y = (k.pos.X - l.X) / k.dist, (k.pos.Y - l.Y) / k.dist
      local speed = math.sqrt(v.X * v.X + v.Y * v.Y)
      if speed < 150 or math.cos(yaw) * x + math.sin(yaw) * y > -.35 or (v.X * x + v.Y * y) / speed > -.3 then return end
      d.next = bus.now + 2
      letterbox(true)
      local was = GS:GetGlobalTimeDilation(p)
      if was > .9 then GS:SetGlobalTimeDilation(p, .3) end
      bus.after(.45, function() letterbox(false) if was > .9 and p:IsValid() and math.abs(GS:GetGlobalTimeDilation(p) - .3) < .01 then GS:SetGlobalTimeDilation(p, 1) end end) -- always back to 1: whoever wants it faster sets it again
      M.sound("Applause/Applause_Meta")
      job:add(1)
    end, stop = function() bus.after(.5, function() letterbox(false) end) end}, thanks = "So cool that the film froze."})
job("rex6", {name = "Quiet on the Set", giver = "rex", stars = 4, reward = 8000, needs = {"jobs_rex3", "jobs_rex5"},
  text = "We shoot the big love scene tonight. Extras keep walking into the picture and eating the crew. Two minutes. Guard my camera. And my chair. It says REX on it.",
  goal = {kind = "protect", n = 120, what = "the film set", model = art("camera"), hp = 85, reach = 215, share = .6, horde = 4, every = 8, fx = "sparks", lost = "They ate the camera! In 4K!"}, thanks = "Cut! Print! Buy yourself something black."})
job("rex7", {name = "The Sequel", giver = "rex", stars = 5, reward = 14000, needs = "jobs_rex6",
  text = "The sequel is like the first one, but more. One hundred kills in two and a half minutes. More! Louder! Same ending!",
  goal = {kind = "kill", n = 100, within = 150, once = true, track = "Kills in 2:30"}, thanks = "Coming this summer: you."})

---------------------------------------------------------------- Granny Mabel and her 14 cats
job("mabel1", {name = "Here, Kitty Kitty", giver = "mabel", stars = 1, reward = 1000,
  text = "Dear, have you seen my cats? I had fourteen this morning. Three of them went out to look at the big men who walk funny. They will follow you if you are nice.",
  goal = pack.cats.goal(3, 1), thanks = "Did you wipe their paws, dear?"})
job("mabel2", {name = "More Kitties", giver = "mabel", stars = 2, reward = 2000, needs = "jobs_mabel1",
  text = "I counted again. Five more are missing. I think Meatball is the leader. He has been planning this for years.",
  goal = pack.cats.goal(5, 4), thanks = "Meatball, you are grounded."})
job("mabel3", {name = "The Last Six", giver = "mabel", stars = 3, reward = 5000, needs = "jobs_mabel2",
  text = "Only six more, dear. Two of them are called Kevin. All in one trip, please, or the first ones get bored and leave again.",
  goal = pack.cats.goal(6, 9), thanks = "All fourteen! Now, where did I put the dog?"})
job("mabel4", {name = "In My Day We Had Bats", giver = "mabel", stars = 1, reward = 1200, lend = "BaseballBat",
  text = "You young people and your noisy guns. In my day we had one bat for the whole street, and we shared. Show me fifteen, dear. Swing from the hips.",
  goal = {kind = "kill", n = 15, weapon = "melee"}, thanks = "Your grandfather would be proud. He was number nine."})
job("mabel5", {name = "Do Not Open the Fridge", giver = "mabel", stars = 3, reward = 4500, needs = "jobs_mabel2",
  text = "They want my fridge. There is a casserole in it from 1987. If they eat it, they will only get stronger. Two minutes, dear, until my nephew comes with the chain.",
  goal = {kind = "protect", n = 120, what = "the fridge", model = art("fridge"), hp = 75, reach = 190, share = .65, horde = 3, every = 8, fx = "slime", lost = "They opened it. God help us."}, thanks = "It moved again. Good."})
job("mabel6", {name = "Birthday for Mr. Whiskers", giver = "mabel", stars = 4, reward = 7000, needs = {"jobs_mabel3", "jobs_mabel5"},
  text = "Mr. Whiskers turns nineteen. The cake is in the wagon, three floors, real candles. Please be careful. If they bite you more than three times, the cake is ruined and so is his day.",
  goal = {kind = "carry", what = "the cake", model = art("cake"), slow = .7, horde = 3, every = 6, to = {1800, 2800}, firm = true,
    on_grab = function(job) job.data.hits = 0 end,
    text = "Pull the cake to the party without being bitten more than 3 times"},
  on_event = function(job, event)
    if event ~= "hurt" or not job.data.held then return end
    if bus.now < (job.data.safe or 0) then return end
    job.data.safe = bus.now + 1
    job.data.hits = (job.data.hits or 0) + 1
    if job.data.hits > 3 then job:again("The cake is on the street now.", 6) else fx.burst(job.data.cart.pos, {shape = "splat", color = {.95, .7, .75}, count = 6, up = 2, lift = 60}) job:say(({"The cake wobbles!", "One floor is gone!", "Only the candles hold it!"})[job.data.hits], 2.5) end
  end, thanks = "He only eats the box. But he loved it."})

---------------------------------------------------------------- Professor Quibble: science!
job("quibble1", {name = "Brain Food", giver = "quibble", stars = 1, reward = 1500,
  text = "I require ten brains. Fresh, please. Not every zombie has one, I am as surprised as you are. Pick up what falls out.",
  goal = {kind = "collect", n = 10, drop = .45, model = art("brain"), what = "brains", track = "Collect brains", scale = 1.2, spin = 60, bob = 7, up = 14, fx = "gore", say = {"Squish!", "Still warm!", "A small one.", "It winked!"}, sound = "Zombie/HeadPop3", text = "Collect 10 brains from dead zombies"}, thanks = "Excellent. This one was a lawyer."})
job("quibble2", {name = "Ice Ice Zombie", giver = "quibble", stars = 2, reward = 1800, needs = "jobs_quibble1", lend = "Cryogun",
  text = "Hypothesis: a frozen zombie is a polite zombie. Freeze fifteen and we will know. I left you my cryogun. Do not lick it. Again.",
  goal = {kind = "kill", n = 15, style = "freeze"}, thanks = "They were very polite. And very flat."})
job("quibble3", {name = "Experiment 7: Party Zombies", giver = "quibble", stars = 2, reward = 2500, needs = "jobs_quibble1",
  text = "I may have dropped a crate of party glue and crepe paper into the water supply. They are full of candy now. Pop ten of them. For science. And candy.",
  goal = {kind = "kill", n = 10, type = "jobs_pinata", what = "party zombies", track = "Pop party zombies"},
  on_start = function() zcore.zombies.types.jobs_pinata.chance = .5 end, on_stop = function() zcore.zombies.types.jobs_pinata.chance = 0 end, thanks = "Side effects: happiness."})
job("quibble4", {name = "One Small Step", giver = "quibble", stars = 2, reward = 3000, needs = "jobs_quibble2", mods = {"low_gravity"},
  text = "I turned gravity down. Just a little, just for our street. Launch thirty of them and write down how high they go. If you float away, that is also data.",
  goal = {kind = "kill", n = 30, track = "Launch zombies"}, thanks = "One of them is still up there."})
job("quibble5", {name = "The Growth Serum", giver = "quibble", stars = 4, reward = 7000, needs = "jobs_quibble3",
  text = "Good news: the growth serum works. Bad news: I spilled it. Now and then one of them gets rather large. Please take down six before they reach the shops.",
  goal = {kind = "kill", n = 6, type = "jobs_giant", what = "giants", track = "Take down giants"},
  on_tick = function(job, dt)
    job.data.t = (job.data.t or 8) - dt
    if job.data.t > 0 then return end
    job.data.t = 3
    local n = 0
    for _, r in ipairs(zcore.zombies.live) do if r.type == "jobs_giant" and not r.dead then n = n + 1 end end
    if n >= 2 then return end
    local q = M.spot{min = 600, max = 950, clear = 80}
    if zcore.zombies.spawn("jobs_giant", {X = q.X, Y = q.Y, Z = q.Z + 100}) then job.data.t = 14 zcore.camera.shake(.8, .4) M.sound("Zombie/ZombieLungeLowPitch_meta", q) end
  end, thanks = "Next time I will use a smaller spoon."})
job("quibble6", {name = "Shocking Results", giver = "quibble", stars = 3, reward = 4500, needs = "jobs_quibble4", lend = "ArcRifle",
  text = "The human body conducts electricity. The dead body conducts it better, there is less complaining. Forty of them, please, with my arc rifle.",
  goal = {kind = "kill", n = 40, style = "energy"}, thanks = "The lights in town are brighter now. Coincidence?"})

---------------------------------------------------------------- Sheriff Tumbleweed: WANTED
job("pete", {name = "WANTED: Stinky Pete", giver = "sheriff", wanted = true, icon = face("want_pete"), stars = 2, reward = 2500,
  text = "Stole a cowboy hat in May. Has not washed since April. Do not stand where he has been, it slows you down. Follow your nose, then shoot what is in front of it.",
  goal = {kind = "target", zombie = "jobs_pete", name = "Stinky Pete", title = "WANTED: for smelling", after = 15, lost = "He popped by himself! Again"}, thanks = "The town can open its windows again."})
job("tim", {name = "WANTED: Tiny Tim", giver = "sheriff", wanted = true, icon = face("want_tim"), stars = 3, reward = 3500, needs = "jobs_pete",
  text = "Two feet tall, runs like the devil, and he has the cash box of the whole police department. He will not attack you. He will just leave. Cut him off.",
  goal = {kind = "target", zombie = "jobs_tim", name = "Tiny Tim", title = "WANTED: for running away", after = 12, flees = true}, thanks = "Got the money? Good. Got the change too?"})
job("twins", {name = "WANTED: Bill and Phil", giver = "sheriff", wanted = true, icon = face("want_twins"), stars = 3, reward = 4500, needs = "jobs_pete",
  text = "The twins do everything together. Get one, and you have ten seconds to get the other. Too slow, and the first one gets up again, because Phil is waiting.",
  goal = {kind = "jobs_gang", n = 2, once = true, together = 10, title = "Bill and Phil", track = "Finish both twins", list = {{zombie = "jobs_twin", name = "Bill"}, {zombie = "jobs_twin", name = "Phil"}}, text = "Finish both twins within 10 seconds of each other"}, thanks = "Together for ever. Finally."})
job("mayor", {name = "WANTED: Mayor McBite", giver = "sheriff", wanted = true, icon = face("want_mayor"), stars = 3, reward = 6000, needs = "jobs_twins",
  text = "He lost his pulse but not the election. Wears a top hat, gives speeches, and every speech brings more voters. End his term.",
  goal = {kind = "target", zombie = "jobs_mayor", name = "Mayor McBite", title = "WANTED: for politics", after = 18, friends = 3}, thanks = "I voted for him, you know. Twice. He asked me to."})
job("ghost", {name = "WANTED: The Ghost of Maple Street", giver = "sheriff", wanted = true, icon = face("want_ghost"), stars = 4, reward = 8000, needs = "jobs_tim", mods = {"lights_out"},
  text = "Only comes out in the dark. Shoot at it and it is suddenly behind you. I do not believe in ghosts, that is why I am sending you.",
  goal = {kind = "target", zombie = "jobs_ghost", name = "The Ghost", title = "WANTED: for haunting", after = 25}, thanks = "I still do not believe in it."})
job("bertha", {name = "WANTED: Big Bertha", giver = "sheriff", wanted = true, icon = face("want_bertha"), stars = 4, reward = 9000, needs = "jobs_mayor",
  text = "She ate a gas station. When she goes, she goes with a bang you can hear in Canada. Finish her, then run. Or run first. No, finish her first.",
  goal = {kind = "target", zombie = "jobs_bertha", name = "Big Bertha", title = "WANTED: do not hug", after = 20, lost = "She hugged you! Try again"}, thanks = "That was the gas station. All of it."})
job("gang", {name = "WANTED: The Whole Gang", giver = "sheriff", wanted = true, icon = face("want_gang"), stars = 5, reward = 50000, needs = {"jobs_pete", "jobs_tim", "jobs_twins", "jobs_mayor", "jobs_ghost", "jobs_bertha", "jobs_gus5"},
  text = "They broke out. All of them. At the same time. They have hats and they are angry. I am an old man and I am going to lock this door now. Fifty thousand. Good luck, partner.",
  goal = {kind = "jobs_gang", n = 7, once = true, after = 20, title = "THE WHOLE GANG", track = "Finish the whole gang", list = {{zombie = "jobs_pete", name = "Stinky Pete"}, {zombie = "jobs_twin", name = "Bill"}, {zombie = "jobs_twin", name = "Phil"},
    {zombie = "jobs_mayor", name = "Mayor McBite"}, {zombie = "jobs_ghost", name = "The Ghost"}, {zombie = "jobs_loin", name = "Sir Loin"}, {zombie = "jobs_bertha", name = "Big Bertha"}}, text = "Finish seven wanted zombies in one mission"}, thanks = "You can have my badge. It is a sticker, but still."})

---------------------------------------------------------------- Coach Kiki: move!
job("kiki1", {name = "Cardio Day", giver = "kiki", stars = 1, reward = 800,
  text = "You sit in that helicopter all day! Run fifteen hundred meters. I do not care where. I do not care who chases you. Actually, let them chase you. It helps.",
  goal = {kind = "run", n = 1500}, thanks = "Drink water!"})
job("kiki2", {name = "Never Stop Moving", giver = "kiki", stars = 2, reward = 1500, needs = "jobs_kiki1",
  text = "Ninety seconds. No breaks, no standing, no looking at the view. If your feet stop, the clock starts again. Go go go!",
  goal = {kind = "survive", n = 90, moving = 1}, thanks = "I saw you slow down. I see everything."})
job("kiki3", {name = "Personal Space", giver = "kiki", stars = 1, reward = 1200, needs = "jobs_kiki1",
  text = "You always shoot from far away. Are you shy? Fifteen of them, so close that you can smell what they had for lunch.",
  goal = {kind = "kill", n = 15, close = 230, track = "Kills up close"}, thanks = "It was Dave. They had Dave for lunch."})
job("kiki4", {name = "Fists of Fury", giver = "kiki", stars = 3, reward = 3500, needs = "jobs_kiki2", lend = "Katana",
  text = "Three minutes with nothing but blades, bats and bad manners. One gunshot and we start over. Guns do not build character.",
  goal = {kind = "survive", n = 180, only = "melee"}, thanks = "THAT is a warm-up."})
job("kiki5", {name = "Float Like a Butterfly", giver = "kiki", stars = 3, reward = 3500, needs = "jobs_kiki3",
  text = "Two minutes without one scratch, at threat three or higher. Dance around them. Butterfly! Bee! Whatever, just do not get bitten.",
  goal = {kind = "survive", n = 120, unhurt = true, level = 3}, thanks = "Beautiful. My knees hurt just from watching."})
job("kiki6", {name = "The Marathon", giver = "kiki", stars = 2, reward = 4500, needs = "jobs_kiki2",
  text = "Ten kilometers. Not in one day, I am not a monster. But every step counts, on every trip, until you are done.",
  goal = {kind = "run", n = 10000, once = false}, thanks = "Here is your medal. It is a bottle cap."})
job("kiki7", {name = "Black Belt", giver = "kiki", stars = 5, reward = 20000, needs = {"jobs_kiki4", "jobs_kiki5"}, lend = "Katana",
  text = "The final exam. Five minutes, only melee, at threat seven or higher. My teacher did it. My teacher is also why we have a graveyard.",
  goal = {kind = "survive", n = 300, only = "melee", level = 7}, thanks = "I have nothing left to teach you. Except yoga."})

---------------------------------------------------------------- Penny Sprinkles: ice cream at the end of the world
job("penny1", {name = "Brain Freeze", giver = "penny", stars = 1, reward = 1200,
  text = "Hiii! My truck hit a bump and lost ALL the ice cream! Can you grab eight cones before they melt? You have about 25 seconds for each, it is, like, really warm out there.",
  goal = {kind = "collect", n = 8, model = art("cone"), what = "ice cream cones", track = "Save the ice cream", show = 2, near = {500, 1300}, scale = 1.5, spin = 70, bob = 9, up = 10, keep = 25, fx = "hearts", say = {"Vanilla!", "Strawberry!", "Extra sprinkles!", "Mostly clean!"},
    on_lost = function(_, t) ui.pop(t.pos, "Melted...", {color = ui.GREY}) fx.burst(t.pos, {shape = "splat", color = {.95, .65, .72}, count = 8, up = 1}) end}, thanks = "OMG you are the best! One lick was gone, was that you?"})
job("penny2", {name = "Save the Ice Cream Truck", giver = "penny", stars = 3, reward = 4500, needs = "jobs_penny1",
  text = "They found the truck! They do not even LIKE ice cream, they just like the song! Keep them away for two minutes until I find my keys. They are in my other jacket. Or in a zombie.",
  goal = {kind = "protect", n = 120, what = "the truck", model = art("truck"), hp = 110, reach = 265, share = .65, horde = 4, every = 8, near = {550, 1200}, yaw = 200, fx = "hearts", lost = "The truck is gone! Even the sprinkles!"}, thanks = "Free cones for life! So, like, two more weeks!"})
job("penny3", {name = "Rush Hour", giver = "penny", stars = 5, reward = 16000, needs = "jobs_penny2", mods = {"double_trouble"},
  text = "It is a hot day, everybody is out, and everybody brought a friend. Three minutes. I will turn the music down but I can not turn it OFF, it is stuck.",
  goal = {kind = "protect", n = 180, what = "the truck", model = art("truck"), hp = 160, reach = 265, share = .65, horde = 4, every = 7, near = {550, 1200}, yaw = 200, fx = "hearts", lost = "The truck is gone! Even the sprinkles!"}, thanks = "Best shift EVER. I quit."})

---------------------------------------------------------------- Baron Cashmore: money is boring, except when it is a lot
job("cash1", {name = "Pocket Money", giver = "cashmore", stars = 1, reward = 1500,
  text = "I wish to know how poor people earn money. Collect three thousand dollars in one trip while I watch through my golden telescope.",
  goal = {kind = "earn", n = 3000}, thanks = "Fascinating. And you do this every day?"})
job("cash2", {name = "A Modest Fortune", giver = "cashmore", stars = 3, reward = 7500, needs = "jobs_cash1",
  text = "Three thousand was adorable. I spend that on napkins. Now show me fifteen thousand in one trip. Then we can talk like equals. Almost equals.",
  goal = {kind = "earn", n = 15000}, thanks = "I framed one of your dollars. It smells."})
job("cash3", {name = "Filthy Rich", giver = "cashmore", stars = 5, reward = 30000, needs = "jobs_cash2",
  text = "Forty thousand. In one trip. My father did it, my grandfather did it, and neither of them was ever seen again. If you succeed, I shall double it, more or less.",
  goal = {kind = "earn", n = 40000}, thanks = "Welcome to the club. There is no club. It is just me."})
job("cash4", {name = "Property Damage", giver = "cashmore", stars = 2, reward = 2500, needs = "jobs_cash1",
  text = "I bought this whole neighborhood and I am bored of it. Blow up fifteen barrels. Make it loud, I am old. The insurance man is also a zombie, so nobody will ask.",
  goal = {kind = "barrels", n = 15}, on_start = barrels(5), thanks = "Splendid. I shall buy it again tomorrow."})

---------------------------------------------------------------- Captain Peg: 90 miles from the sea
job("peg1", {name = "X Marks the Lawn", giver = "peg", stars = 1, reward = 1800,
  text = "Arr! I buried me treasure, then somebody built a suburb on it. No map, only me nose. Walk around, I will shout warm or cold. When it is hot, stand still and dig.",
  goal = {kind = "hunt", n = 1, what = "the treasure", dig = 3, on_found = function(job, at) local t = job:own(M.thing{model = art("chest"), at = before(at), yaw = 180, scale = 1.1}) t.stays = true end}, thanks = "Arr! There be me spare keys!"})
job("peg2", {name = "More Holes", giver = "peg", stars = 2, reward = 4000, needs = "jobs_peg1",
  text = "There be three more chests. Or two and a dead parrot. I was not sober at the time. Dig them all up!",
  goal = {kind = "hunt", n = 3, what = "three more chests", dig = 3, on_found = function(job, at) local t = job:own(M.thing{model = art("chest"), at = before(at), yaw = 180, scale = 1.1}) t.stays = true end}, thanks = "Two chests and a parrot. Called it."})
job("peg3", {name = "The Admiral's Chest", giver = "peg", stars = 4, reward = 9000, needs = "jobs_peg2",
  text = "The last chest belongs to Admiral Phlegm. He spat on me boots in 1998 and he spits still. Dig it up, and when he comes for it, send him to the bottom.",
  steps = {{kind = "hunt", n = 1, what = "the Admiral's chest", dig = 4, near = {700, 1500}, say_done = "You found it!", on_found = function(_, at) local t = M.thing{model = art("chest"), at = before(at), yaw = 180, scale = 1.3} t.stays = true end},
    {kind = "target", zombie = "jobs_admiral", name = "Admiral Phlegm", title = "He wants it back", after = 4, friends = 5, say = "Something wet is coming..."}}, thanks = "To the bottom with him! Well, to the lawn."})

---------------------------------------------------------------- Raven: it is always night inside
job("raven1", {name = "Ode to Darkness", giver = "raven", stars = 2, reward = 3500, mods = {"lights_out"},
  text = "The sun is a lie. The moon is a rumor. Tonight I turn off all the lights and you walk through my poem for four minutes. Do not scream, it does not rhyme.",
  goal = {kind = "survive", n = 240, track = "Walk in the dark"}, thanks = "You screamed. It rhymed, though."})
job("raven2", {name = "A Drop of Red", giver = "raven", stars = 3, reward = 5000, needs = "jobs_raven1", mods = {"vampire"},
  text = "I bit you. You did not notice. For the next trip you will be hungry all the time, and only they can feed you. Fifty of them. It will pass. Probably.",
  goal = {kind = "kill", n = 50, track = "Feed"}, thanks = "Your skin looks great. So pale."})
job("raven3", {name = "Bad Poets", giver = "raven", stars = 2, reward = 2500, needs = "jobs_raven1",
  text = "The ones who spit are failed poets. I know the type, I dated one. Silence twelve of them. It is literary criticism.",
  goal = {kind = "kill", n = 12, type = "Spitter", level = 2}, thanks = "Roses are dead. Violets are too."})

---------------------------------------------------------------- Foreman Frank: this has to go
job("frank1", {name = "Heavy Load", giver = "frank", stars = 2, reward = 2200,
  text = "The big ones keep walking through my fences. A fence is 40 bucks. Remove a dozen brutes and we are even, and by even I mean I pay you.",
  goal = {kind = "kill", n = 12, type = "Slow"}, thanks = "Fence number 212 is still standing!"})
job("frank2", {name = "Demolition Permit", giver = "frank", stars = 2, reward = 3000, needs = "jobs_frank1", lend = "RPG",
  text = "Got the permit! It says explosives only, and it only counts today. Twenty zombies, one trip. I left you the paperwork. It is a rocket launcher.",
  goal = {kind = "kill", n = 20, weapon = "explosive", once = true, track = "Explosive kills"}, thanks = "Clean site. Well. Flat site."})
job("frank3", {name = "Site Inspection", giver = "frank", stars = 4, reward = 8000, needs = "jobs_frank2",
  text = "Three oversized individuals are blocking my site. You know, the ones that glow. Tell them to move. If they do not listen, move them.",
  goal = {kind = "kill", n = 3, boss = true, track = "Remove bosses"}, thanks = "Signed, stamped, squashed."})

---------------------------------------------------------------- Bonkers, and jobs for places that other packs bring
job("bonkers1", {name = "Swollen Heads", giver = "bonkers", stars = 1, reward = 1500, mods = {"big_head"},
  text = "Honk! I told them they were funny and it went to their heads. Pop forty. It is not mean, it is slapstick.",
  goal = {kind = "kill", n = 40, track = "Pop big heads"}, thanks = "Honk honk! That is clown for thank you."})
job("bonkers2", {name = "Tough Crowd", giver = "bonkers", stars = 3, reward = 6000, map = "carnevil",
  text = "The carnival is open again and nobody is laughing. Sixty customers want their money back. Give them something else. The show must go on. Honk.",
  goal = {kind = "kill", n = 60, once = true, track = "Entertain the crowd"}, thanks = "They were rolling in the aisles. In pieces."})
job("bonkers3", {name = "Lost and Found", giver = "bonkers", stars = 2, reward = 3000, map = "carnevil",
  text = "Somebody left ice cream all over my carnival. I slipped on it four times. I only planned three. Clean up ten cones before the clowns find them.",
  goal = {kind = "collect", n = 10, model = art("cone"), what = "ice cream cones", show = 3, near = {400, 1600}, scale = 1.5, spin = 70, bob = 9, up = 10, keep = 35, fx = "hearts"}, thanks = "I ate the evidence."})
job("nick1", {name = "Naughty List", giver = "nick", stars = 3, reward = 6000, map = "frost",
  text = "I checked it twice. Fifty of them were naughty and also dead. Bring me peace on earth, or at least some quiet. Ho ho ho.",
  goal = {kind = "kill", n = 50, once = true, track = "Naughty list"}, thanks = "You moved up to the nice list. Page two."})
job("nick2", {name = "Special Delivery", giver = "nick", stars = 3, reward = 5000, map = "frost",
  text = "Eight presents fell off the sleigh. One is for me, it rattles. Get them back before they are gnawed on.",
  goal = {kind = "collect", n = 8, model = art("box"), what = "presents", show = 2, near = {500, 1700}, scale = 1.2, up = 2, say = {"It rattles!", "It moved!", "Socks again."}}, thanks = "It was a rattle. I am 400 years old."})
job("raven4", {name = "Family Reunion", giver = "raven", stars = 3, reward = 6500, map = "graves",
  text = "My whole family is buried there. They got up. Stay with them for six minutes and be polite. Uncle Mort bites, but only people.",
  goal = {kind = "survive", n = 360, track = "Family reunion"}, thanks = "They asked when you will get married."})
job("peg4", {name = "Finally, Sand!", giver = "peg", stars = 3, reward = 6000, map = "beach",
  text = "A beach! A real one! I buried two chests there in me youth and forgot both. Dig, dig, dig! And bring me a shell.",
  goal = {kind = "hunt", n = 2, what = "two chests in the sand", dig = 3, near = {700, 2000}, on_found = function(job, at) local t = job:own(M.thing{model = art("chest"), at = before(at), yaw = 180, scale = 1.1}) t.stays = true end}, thanks = "Arr. The shell was the treasure all along. No it was not."})
job("quibble7", {name = "It Came From the Parking Lot", giver = "quibble", stars = 4, reward = 9000, map = "area52", mods = {"low_gravity"},
  text = "Area 52. One better than the other one. Their gravity machine is leaking. Go in, float a bit, remove sixty of the staff, touch nothing green.",
  goal = {kind = "kill", n = 60, once = true, track = "Remove the staff"}, thanks = "You touched something green. I can tell. You glow."})

---------------------------------------------------------------- again and again
job("pest", {name = "Pest Control", giver = "sheriff", stars = 1, reward = 1000, repeatable = true, needs = {done = 2},
  text = "A hundred less is a hundred less. I pay by the hundred. You can do this one as often as you like, they will not run out.",
  goal = {kind = "kill", n = 100}, thanks = "Next hundred, please."})
job("parcel", {name = "Same Day Delivery", giver = "frank", stars = 2, reward = 1600, repeatable = true, needs = {done = 4},
  text = "A parcel needs to go across town. There are holes in the box, and it hums. Do not listen to it. Pull, do not look back, collect your money.",
  goal = {kind = "carry", what = "the parcel", model = art("propane"), slow = .8, horde = 2, every = 6, to = {1600, 3000}}, thanks = "Delivered. The box said thank you."})
job("race", {name = "Street Race", giver = "kiki", stars = 2, reward = 1800, repeatable = true, needs = "jobs_bob1",
  text = "Eight flags, 15 seconds each. New route every time. The record is held by a man who was on fire.",
  goal = {kind = "reach", n = 8, time = 15}, thanks = "Not bad. Try it on fire next time."})
job("month", {name = "Employee of the Month", giver = "cashmore", stars = 3, reward = 6000, needs = {done = 3},
  text = "I like people who work, it means I do not have to. Finish twelve different jobs from this board and your photo goes on my wall. Next to the fish.",
  goal = {kind = "jobs", n = 12}, thanks = "The fish is jealous."})
job("year", {name = "Employee of the Year", giver = "cashmore", stars = 5, reward = 40000, needs = "jobs_month",
  text = "Forty jobs. Nobody has ever done forty jobs. The last one stopped at thirty nine. We do not talk about her.",
  goal = {kind = "jobs", n = 40}, thanks = "Here is your prize. The fish has moved out."})
