-- Money: everything any player earns is paid to all of them, and each has their own wallet.
-- Player 1's wallet is the game's own. The others' are kept in the mod's save (p2, p3, p4).
local K = ...
local zcore = K.zcore

local earned                                    -- the game's count of everything ever earned: it grows exactly when money comes in
local function wallets()
  local w = K.save.wallets
  if not w then
    w = {p2 = K.save.wallet}                    -- the one wallet there was, when it was two players only
    K.save.wallets, K.save.wallet = w, nil
  end
  return w
end
function K.wallet(i) return wallets()["p" .. (i or 2)] or 0 end
function K.set_wallet(i, n) wallets()["p" .. i] = n zcore.save.soon() end

local function screen_of(i)
  local pcs = K.all()
  local pc = pcs[i]
  if not (pc and pc:IsValid()) then return end
  local s = pc.FullScreenCanvas
  return s:IsValid() and s or nil, pc
end
local function pay(n)
  for i = 2, K.count do
    if wallets()["p" .. i] then
      K.set_wallet(i, K.wallet(i) + n)
      local screen, pc = screen_of(i)
      if screen then pc:UpdateMoneyDisplay(K.wallet(i), false, n) end          -- counts up, with the "+ $" beside it
    end
  end
end

function K.money_frame()
  local g = K.instance()
  if not g then return end
  local w = wallets()
  for i = 2, K.count do
    if not w["p" .. i] then K.set_wallet(i, g.Money) end      -- the first time, they get as much as player 1 has
  end
  local total = g.TotalMoneyEarned
  if earned and total > earned then pay(total - earned) end
  earned = total
  for i = 2, K.count do
    local screen = screen_of(i)
    if screen and screen.TargetMoneyDisplay ~= w["p" .. i] then screen.TargetMoneyDisplay = w["p" .. i] end   -- the game writes player 1's here at times
  end
end

-- the mod's own payouts (jobs, bosses, treasure) do not go through that count
zcore.money.couch_add = zcore.money.couch_add or zcore.money.add
function zcore.money.add(n, why)
  if K.on then pay(math.floor(n)) end
  return zcore.money.couch_add(n, why)
end
function K.money_reset() earned = nil end     -- another save was loaded for a while: its count of earnings is its own
zcore.bus.on("level", K.money_reset)
