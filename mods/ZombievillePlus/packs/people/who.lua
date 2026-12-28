-- people/who.lua: only tables. Which clothes, hats and small things there are, who may have them, and what belongs together.
local D = {}
-- outfits: the picture (art/<kind>_<name>.png), and what belongs to it when the zombie comes "from work" (about one in three)
D.outfits = {
  Basic = {
    chef = {head = {"chefhat"}, face = {"moustache"}}, hivis = {head = {"hardhat"}, face = {"moustache"}}, mail = {head = {"mailcap"}, body = {"schoolbag"}, face = {"glasses"}},
    hawaiian = {head = {"sunhat", "visor"}, face = {"shades"}, body = {"camera", "fanny"}}, granny = {head = {"bun", "curlers"}, face = {"roundspecs"}}, biker = {head = {"bandana"}, face = {"moustache", "shades", "eyepatch"}},
    team = {head = {"sweatband", "headphones"}, body = {"fanny"}}, varsity = {head = {"capback"}, body = {"backpack", "schoolbag"}}, scrubs = {head = {"nursecap"}, face = {"roundspecs"}}, suit = {head = {"propeller"}, face = {"glasses"}},
    lumber = {head = {"beanie", "cap"}, face = {"moustache"}}, pyjamas = {head = {"showercap"}},
  },
  Fast = {
    jogger = {head = {"sweatband", "headphones", "visor"}, body = {"fanny"}}, skater = {head = {"capback", "beanie", "headphones"}, body = {"backpack"}}, pizza = {head = {"cap", "visor"}, face = {"moustache"}, body = {"fanny"}},
    scout = {head = {"cap", "bandana"}, body = {"backpack"}}, soccer = {head = {"sweatband", "mohawk"}}, waiter = {head = {"chefhat"}, face = {"moustache", "glasses"}}, punk = {head = {"mohawk"}, face = {"shades", "eyepatch"}},
    nerd = {head = {"propeller"}, face = {"glasses", "roundspecs"}, body = {"schoolbag", "backpack"}},
  },
  Slow = {
    boss = {head = {"party"}, face = {"glasses"}}, trucker = {head = {"cap", "capback"}, face = {"shades"}}, coach = {head = {"visor", "sweatband", "cap"}, face = {"shades"}}, butcher = {head = {"chefhat"}}, fisher = {head = {"beanie"}, body = {"bigpack"}},
    mechanic = {head = {"capback", "bandana", "hardhat"}, face = {"glasses"}}, uncle = {head = {"party", "cap"}, face = {"roundspecs"}, body = {"badge"}},
  },
  Boomer = {
    bbq = {face = {"shades", "moustache"}, body = {"bigfanny"}}, wrestler = {face = {"moustache"}, body = {"medal"}}, sailor = {face = {"moustache"}, body = {"bigpack"}}, bowler = {face = {"glasses"}, body = {"medal"}},
    patient = {face = {"roundspecs"}, body = {"badge"}}, fan = {face = {"shades"}, body = {"bigfanny"}}, love = {face = {"roundspecs"}, body = {"badge"}},
  },
  Spitter = {
    professor = {face = {"roundspecs"}, body = {"schoolbag"}}, golfer = {face = {"shades"}, body = {"badge"}}, gent = {head = {"feather"}, face = {"roundspecs"}, body = {"bowtie"}}, cardigan = {face = {"glasses"}, body = {"bowtie"}},
    gambler = {head = {"ticket"}, face = {"shades"}}, angler = {head = {"feather"}, body = {"schoolbag"}}, tropic = {head = {"daisy"}, face = {"shades"}},
  },
}
-- everything a body can wear. What is missing here showed hair through it, or skin in some pose (docs/agents/people.md)
local HATS = {"cowboy", "showercap", "sunhat", "cap", "capback", "beanie", "hardhat", "chefhat", "mohawk", "bun", "curlers", "afro", "headphones", "propeller", "visor", "sweatband", "nursecap", "mailcap", "bandana", "pigtails"}
D.things = {
  Basic = {head = HATS, face = {"glasses", "roundspecs", "shades", "moustache", "clownnose", "eyepatch"}, body = {"backpack", "schoolbag", "fanny", "camera"}},
  Fast = {head = {"cap", "capback", "beanie", "hardhat", "chefhat", "mohawk", "afro", "headphones", "propeller", "visor", "sweatband", "nursecap", "mailcap", "bandana", "pigtails", "cowboy", "showercap", "sunhat", "party", "cone"},
    face = {"glasses", "roundspecs", "shades", "moustache", "clownnose", "eyepatch"}, body = {"backpack", "schoolbag", "fanny"}},
  Slow = {head = {"cap", "capback", "beanie", "hardhat", "chefhat", "mohawk", "bun", "curlers", "afro", "propeller", "visor", "sweatband", "nursecap", "mailcap", "bandana", "pigtails", "party"}, face = {"glasses", "roundspecs", "shades", "clownnose"}, body = {"badge", "bigpack"}},
  Boomer = {head = {}, face = {"glasses", "roundspecs", "shades", "moustache", "clownnose"}, body = {"badge", "medal", "bigpack", "bigfanny"}},
  Spitter = {head = {"feather", "daisy", "ticket"}, face = {"glasses", "roundspecs", "shades", "eyepatch"}, body = {"bowtie", "schoolbag", "badge"}},
}
-- how often: something on the head, in the face, on the body (when it is not a matching set)
D.chance = {Basic = {.66, .34, .24}, Fast = {.66, .34, .24}, Slow = {.66, .34, .28}, Boomer = {0, .58, .52}, Spitter = {.42, .50, .42}}
-- a whole head of hair only goes with the same hair underneath
local GREY, BROWN = {granny = true, suit = true, hawaiian = true, coach = true, fisher = true, uncle = true}, {hivis = true, scrubs = true, mail = true, jogger = true, nerd = true, mechanic = true}
D.hair = {bun = GREY, curlers = GREY, afro = BROWN, pigtails = BROWN}
D.bone = {head = "Head", face = "Head", body = "UpperChest", fanny = "Hips", bigfanny = "Hips", feather = "joint4", daisy = "joint4", ticket = "joint4"}     -- joint4: the old gentleman's hat

---------------------------------------------------------------- our own creatures: four more looks each (art/b_<name>_1..4.png), and one small thing out of these (art/b_<name>_<thing>.lua)
D.beasts = {
  example = {map = false, slime = "", gentleman_spider = "spider"},
  freaks = {map = false, freaks_baby = "", freaks_couch = "", freaks_gnome = "", freaks_gnome2 = "", freaks_grill = "", freaks_mailbox = "", freaks_mower = "", freaks_paperboy = "", freaks_vacuum = ""},
  area52 = {map = "area52", area52_cactus = "", area52_cow = "", area52_coyote = "", area52_grey = "", area52_hazmat = "", area52_jockey = ""},
  beach = {map = "beach", beach_crab = "", beach_floatie = "", beach_guard = "", beach_surfer = "", beach_tourist = ""},
  carnival = {map = "carnevil", carnival_car = "", carnival_dog = "", carnival_mime = "", carnival_sad = "", carnival_stilts = "", carnival_strongman = "", carnival_tiny = ""},
  frost = {map = "frost", frost_boney = "", frost_ginger = "", frost_penguin = "", frost_skier = "", frost_snowman = ""},
  graves = {map = "graves", graves_bog = "", graves_bones = "", graves_coffin = "", graves_ghost = "", graves_hand = "", graves_scarecrow = ""},
}
D.stays = {plaster = true, patch = true, badge = true, star = true}      -- sticks to the skin and goes down with it; everything else flies off
return D
