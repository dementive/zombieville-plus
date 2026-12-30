-- What the players hold: put a gun in a slot, give it one of the game's own traits, know which one is in their hands.
-- Nothing here touches the loadout in the save: the game hands that back by itself after every mission.
local P = ...
local zcore = P.zcore
local G = {EMPTY = 0, BAT = 4, MEDKIT = 39}
P.guns = G
G.TRAIT = {powerful = 5, protective = 6, freezing = 9, burning = 10, shocking = 11}
local inhand = {}                              -- by character: the slot they hold

zcore.hooks.on("/Script/Exodus.PlayerCharacter:Multicast_ReadyWeapon", nil, function(self, slot) inhand[self:get():GetAddress()] = slot:get() end)
zcore.bus.on("level", function() inhand = {} end)

function G.players()                           -- those still on their feet
  local out = {}
  for _, p in ipairs(zcore.danger.players()) do if not p.IsDead then out[#out+1] = p end end
  return out
end
function G.held(p) return inhand[p:GetAddress()] or 0 end
function G.at(p, slot)                         -- slot 0..3
  local w = p.EquippedWeapons[slot + 1]
  if w and w:IsValid() then return w end
end
function G.enum(p, slot) local w = G.at(p, slot) return w and w.MyEnum or G.EMPTY end
function G.gun(enum) return enum ~= G.EMPTY and enum ~= G.MEDKIT end

function G.set(p, slot, enum, ammo, max, trait, rarity)
  local had = G.held(p)
  p:SR_SpawnWeaponBP(enum, slot, rarity or 0, ammo, max, trait or 0)
  if had == slot then p:SR_ReadyWeapon(slot) end
end
function G.retrait(p, slot, trait)             -- the same gun, the same bullets, a new trick
  local w = G.at(p, slot)
  if not w then return end
  G.set(p, slot, w.MyEnum, w.CurrentAmmo, w.MaxAmmo, trait, w.RarityLevel)
end
