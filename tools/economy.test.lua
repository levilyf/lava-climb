local ok, Economy = pcall(dofile, "src/shared/Economy.luau")
assert(ok and type(Economy) == "table", "Economy module must exist")

assert(Economy.roundCoins(20, false, false) == 5, "height reward must be floor(height / 4)")
assert(Economy.roundCoins(20, true, false) == 15, "survived bonus must be 10")
assert(Economy.roundCoins(20, true, true) == 55, "win bonus must be 40")
assert(Economy.roundCoins(0, true, true) == 50, "base bonuses must work at zero height")
assert(Economy.roundCoins(-10, false, false) == 0, "negative height must not reduce rewards")

local data = Economy.defaultData()
assert(data.Coins == 0 and data.BestHeight == 0 and data.Wins == 0 and data.RoundsPlayed == 0, "defaults must be zero")

local updated = Economy.applyRound(data, 25, true, true)
data = updated
assert(data.Coins == 56, "round coins must be added")
assert(data.BestHeight == 25, "best height must be updated")
assert(data.Wins == 1, "win must be counted")
assert(data.RoundsPlayed == 1, "round must be counted")

data = Economy.applyRound(data, 10, false, false)
assert(data.Coins == 58, "coins must accumulate")
assert(data.BestHeight == 25, "best height must not decrease")
assert(data.Wins == 1, "loss must not add a win")
assert(data.RoundsPlayed == 2, "rounds must accumulate")

local sanitized = Economy.sanitize({ Coins = 12.7, BestHeight = "bad", Wins = true, Owned = { hat = true } })
assert(sanitized.Coins == 12, "coins must be an integer")
assert(sanitized.BestHeight == 0, "invalid numbers must become zero")
assert(sanitized.Wins == 0, "invalid booleans must become zero")
assert(sanitized.Owned ~= nil, "future fields must survive sanitizing")

print("Economy tests passed")
