-- people/names.lua: who that was. "Gary, dentist". Dry, short (under 35 characters with the name), friendly: nothing about looks, where somebody is from, or illness.
-- by outfit: only said when the zombie really wears it. anyone: fits everybody.
local N = {}
N.names = {"Gary", "Linda", "Todd", "Marge", "Doug", "Brenda", "Carl", "Debbie", "Wayne", "Sheila", "Randy", "Donna", "Keith", "Peggy", "Earl", "Tammy", "Bruce", "Cheryl", "Dale", "Gloria", "Glenn", "Rhonda", "Vince", "Janet", "Lloyd",
  "Paula", "Norm", "Connie", "Stan", "Bonnie", "Ray", "Darlene", "Hank", "Yvonne", "Phil", "Lorraine", "Chuck", "Roxanne", "Barry", "Joyce", "Leon", "Wanda", "Duane", "Marcy", "Howard", "Trish", "Kurt", "Nadine", "Neil", "Gwen",
  "Ted", "Holly", "Russ", "Kathy", "Clyde", "Robin", "Marv", "Dot", "Rick", "Sandy", "Walt", "Patty", "Gene", "Tina", "Curtis", "Fran", "Lenny", "Dana", "Milt", "Becky", "Roger", "Jill", "Dwight", "Carol", "Ernie", "Stacy",
  "Floyd", "Sherry", "Dennis", "Kim", "Alvin", "Nancy", "Rudy", "Misty", "Craig", "Beth", "Otis", "Heather", "Jerry", "Lois", "Marcus", "Denise", "Pete", "Vicki", "Hugo", "Ingrid", "Terrence", "Maria", "Hector", "Rosa", "Luis", "Elena",
  "Andre", "Keisha", "Darnell", "Tanya", "Omar", "Priya", "Raj", "Mei", "Kenji", "Leila", "Sven", "Olga", "Boris", "Greta", "Miles", "Penny", "Oscar", "Hazel", "Felix", "Ruby", "Simon", "Iris", "Toby", "Mabel", "Ned", "Opal"}
N.granny = {"Ethel", "Mildred", "Agnes", "Doris", "Gladys", "Edna", "Bertha", "Myrtle", "Pearl", "Irma", "Beverly", "Muriel", "Hazel", "Mabel", "Opal", "Dot"}
N.jobs = {
  chef = {"line cook", "made a decent soup", "never shared the recipe", "burned the toast once", "sous chef", "salted everything twice", "made the good fries"},
  hivis = {"fixed that one pothole", "road crew", "held the slow sign", "on break since March", "two weeks from a pension", "forklift certified"},
  mail = {"delivered your mail", "mail carrier", "hated your dog", "lost one package. One.", "always bent the photos", "read your postcards"},
  hawaiian = {"finally on vacation", "had two days off left", "never found the beach", "tourist", "only came for the buffet", "sent one postcard"},
  granny = {"knitted you a scarf once", "won bingo twice", "made the good cookies", "always paid in coins", "kept candy in every pocket", "knew everyone's business"},
  biker = {"cried at weddings", "very careful driver", "rode a scooter to work", "had one more mile left", "always signaled"},
  team = {"never got off the bench", "number 13", "said it was just a sprain", "team captain", "third string", "one good season"},
  varsity = {"almost made the team", "peaked in high school", "still wore the jacket", "class of '94", "prom king runner-up"},
  scrubs = {"night shift", "nurse", "never got a lunch break", "told you to rest", "had the warm hands", "on hour 14"},
  suit = {"middle management", "regional manager", "loved a long meeting", "had a 9 o'clock", "sold you that insurance", "circled back", "assistant to the manager"},
  lumber = {"never cut down a tree", "owned one axe", "always brought firewood", "built that porch", "called it a cabin"},
  pyjamas = {"called in sick", "slept through all of it", "just getting the paper", "had one more hour of sleep", "five more minutes"},
}
N.anyone = {"owed me $20", "still has my casserole dish", "dentist", "had my ladder", "always waved first", "parked across two spots", "brought the potato salad", "replied to all", "still had your lawn mower", "had exact change", "mowed at 7 a.m.",
  "clapped when planes landed", "knew a shortcut", "won a ham once", "had a boat, never used it", "took the last donut", "good neighbor", "left the porch light on", "borrowed a drill in 2009", "double dipped", "was on a diet", "never used a coaster",
  "had a coupon for that", "told that fishing story", "paid the bill in pennies", "beat me at checkers", "fed every stray cat", "never missed a yard sale", "sang in the choir", "always split the check", "loved a good bargain", "piano teacher", "drove the school bus",
  "ran the bake sale", "kept the receipt", "called every Sunday", "did my taxes", "substitute teacher", "read the last page first", "collected spoons", "collected stamps", "taught me to parallel park", "had two umbrellas", "never lent me one",
  "honked at everyone", "said it looked like rain", "bowled a 212", "hummed in elevators", "had a time-share", "librarian", "shushed me once", "returned the cart", "never returned the cart", "gave out full-size candy", "gave out raisins", "gave out toothbrushes",
  "talked during movies", "saw that movie nine times", "hosted trivia night", "never got one right", "had a firm handshake", "great with kids", "bad with names", "good with plants", "owned nine cats", "had a really nice lawn", "used my parking spot",
  "always ten minutes early", "always ten minutes late", "just moved here", "was about to move", "just paid off the house", "had opinions on mulch", "loved that song", "requested that song again", "always had gum", "had a guy for that", "knew a guy",
  "sold me my first car", "notary public", "coached little league", "umpire", "called it out. It was in.", "never learned to whistle", "made great chili", "put raisins in it", "left a nice review", "wanted to see the manager", "was the manager",
  "liked your posts", "left the group chat", "had one voicemail", "never charged the phone", "locked the keys in the car", "worked at the bank", "worked from home", "read the fine print", "had library fines", "tipped well", "never tipped",
  "brought a book to parties", "left without a goodbye", "took an hour to leave", "fixed clocks", "always knew the time", "had the good snow shovel", "played the tuba", "practiced at night", "danced at every wedding", "caught the bouquet once"}
return N
