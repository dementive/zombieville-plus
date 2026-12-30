-- Ammo flavors: a bottle on the ground gives the gun in your hands a trick. Fire, ice and zap are the game's own; confetti is ours.
local P = ...
local zcore, G = P.zcore, P.guns
local bus, ui, fx, missions = zcore.bus, zcore.ui, zcore.fx, zcore.missions

local F = {}
P.flavors = F
F.order = {"fire", "ice", "zap", "confetti"}
F.list = {
  fire = {name = "HOT SAUCE", say = "Your gun sets things on fire.", color = ui.RED, trait = G.TRAIT.burning},
  ice = {name = "BRAIN FREEZE", say = "Your gun freezes things.", color = ui.BLUE, trait = G.TRAIT.freezing},
  zap = {name = "SPARE BATTERY", say = "Your gun shocks things.", color = ui.PURPLE, trait = G.TRAIT.shocking},
  confetti = {name = "PARTY POPPER", say = "Hits harder. Ends in confetti.", color = ui.ORANGE, trait = G.TRAIT.powerful},
}
local party = {}                               -- the guns with a party on them, by gun

local function slot_for(p)                     -- the gun in hand, or else the first one that is a gun
  local held = G.held(p)
  if G.gun(G.enum(p, held)) then return held end
  for i = 0, 3 do if G.gun(G.enum(p, i)) then return i end end
end
function F.give(p, id)
  local f = F.list[id]
  if not (f and p:IsValid()) or p.IsDead then return false end
  local slot = slot_for(p)
  if not slot then return false end
  G.retrait(p, slot, f.trait)
  if id == "confetti" then
    bus.after(.4, function() if p:IsValid() then local w = G.at(p, slot) if w then party[w:GetAddress()] = true end end end)
  end
  return true
end

bus.on("kill", function(k)
  if not next(party) or not (k.z and k.z:IsValid()) then return end
  for _, p in ipairs(G.players()) do
    local w = G.at(p, G.held(p))
    if w and party[w:GetAddress()] then
      local l = k.z:K2_GetActorLocation()
      fx.burst({X = l.X, Y = l.Y, Z = l.Z + 30}, {shape = {"confetti", "paper"}, colors = {{.95, .2, .3}, {.2, .65, .95}, {.35, .85, .3}, {.95, .7, .12}, {.7, .35, .95}},
        glow = 1.6, count = 24, clump = 4, up = 2.2, speed = {220, 520}, size = {18, 32}, life = {.8, 1.4}, gravity = 700})
      missions.sound("Grenade/GrenadeBounceMeta", l)
      return
    end
  end
end)
bus.on("mission", function() party = {} end)
bus.on("level", function() party = {} end)
