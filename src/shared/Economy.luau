-- ReplicatedStorage.Shared.Economy
-- Pure reward and saved-data rules. The server owns all values.
local Economy = {}

local function safeInteger(value)
	if type(value) ~= "number" or value ~= value then
		return 0
	end
	return math.max(0, math.floor(value))
end

function Economy.defaultData()
	return {
		Coins = 0,
		BestHeight = 0,
		Wins = 0,
		RoundsPlayed = 0,
	}
end

function Economy.sanitize(data)
	local clean = Economy.defaultData()
	if type(data) ~= "table" then
		return clean
	end
	clean.Coins = safeInteger(data.Coins)
	clean.BestHeight = safeInteger(data.BestHeight)
	clean.Wins = safeInteger(data.Wins)
	clean.RoundsPlayed = safeInteger(data.RoundsPlayed)
	-- Keep unknown fields so later milestones (shop, daily) do not wipe saved data.
	for key, value in pairs(data) do
		if clean[key] == nil then
			clean[key] = value
		end
	end
	return clean
end

function Economy.roundCoins(height, survived, won)
	local coins = math.floor(math.max(0, height or 0) / 4)
	if survived then
		coins = coins + 10
	end
	if won then
		coins = coins + 40
	end
	return coins
end

function Economy.applyRound(data, height, survived, won)
	local clean = Economy.sanitize(data)
	local safeHeight = math.max(0, height or 0)
	clean.Coins = clean.Coins + Economy.roundCoins(safeHeight, survived, won)
	clean.BestHeight = math.max(clean.BestHeight, math.floor(safeHeight))
	clean.Wins = clean.Wins + (won and 1 or 0)
	clean.RoundsPlayed = clean.RoundsPlayed + 1
	return clean
end

return Economy
