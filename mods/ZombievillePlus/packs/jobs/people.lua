-- The people who pin notes to the board. Faces: photographed in the game with a SceneCapture2D, the characters are the game's own.
local zcore, pack = ...
local M = zcore.missions
local function who(id, name, title) M.person(id, {name = name, title = title, icon = pack.art("faces/" .. id .. ".png")}) end
who("gus", "Gus Griddle", "BBQ champion, self-declared")
who("bob", "Bunker Bob", "Not telling you where he lives")
who("rex", "Rex Montage", "Movie director")
who("mabel", "Granny Mabel", "Owner of 14 cats")
who("quibble", "Professor Quibble", "Doctor of several things")
who("sheriff", "Sheriff Tumbleweed", "The law, what is left of it")
who("kiki", "Coach Kiki", "Do you even lift")
who("penny", "Penny Sprinkles", "Ice cream truck driver")
who("cashmore", "Baron Cashmore", "Rich, bored")
who("peg", "Captain Peg", "Pirate. The sea is 90 miles away")
who("raven", "Raven", "Poet of the night")
who("frank", "Foreman Frank", "Removes buildings")
who("bonkers", "Bonkers", "Clown, licensed")
who("nick", "Nick", "Seasonal worker")
