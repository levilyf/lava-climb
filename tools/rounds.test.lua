local ok, Rounds = pcall(dofile, "src/server/Rounds.luau")
assert(ok and type(Rounds) == "table", "Rounds module must exist")

local function signal()
	local handlers = {}
	return {
		Connect = function(_, handler)
			table.insert(handlers, handler)
			return { Disconnect = function() end }
		end,
		Fire = function(...)
			for index = 1, #handlers do
				handlers[index](...)
			end
		end,
	}
end

local function makePlayer(id, name)
	return {
		UserId = id,
		Name = name,
		CharacterAdded = signal(),
	}
end

local function makeHarness(playerList, heights)
	local playerAdded = signal()
	local playerRemoving = signal()
	local players = {
		PlayerAdded = playerAdded,
		PlayerRemoving = playerRemoving,
		GetPlayers = function()
			local copy = {}
			for index = 1, #playerList do
				copy[index] = playerList[index]
			end
			return copy
		end,
	}
	local world = {
		attributes = {},
		SetAttribute = function(self, key, value)
			self.attributes[key] = value
		end,
		GetAttribute = function(self, key)
			return self.attributes[key]
		end,
	}
	local started = {}
	local ended = {}
	local spectated = {}
	local rounds = Rounds.new({
		Players = players,
		World = world,
		Durations = { Intermission = 15, Starting = 3, InRound = 150, Ended = 8 },
		OnStart = function(participants, roundNumber)
			started[#started + 1] = { participants = participants, roundNumber = roundNumber }
		end,
		OnEnd = function(result)
			ended[#ended + 1] = result
		end,
		OnIntermission = function() end,
		OnSpectate = function(player, enabled)
			spectated[player.UserId] = enabled
		end,
		GetHeight = function(player)
			return heights[player.UserId] or 0
		end,
	})
	return rounds, world, started, ended, spectated, players
end

-- A round starts with current players and publishes server-owned state.
do
	local first = makePlayer(1, "Rudra")
	local rounds, world, started = makeHarness({ first }, { [1] = 5 })
	rounds:_beginRound()
	assert(rounds:getState() == "InRound", "round must enter InRound")
	assert(#started[1].participants == 1, "current player must join round")
	assert(world:GetAttribute("State") == "InRound", "State attribute must publish")
	assert(world:GetAttribute("RoundNumber") == 1, "round number must publish")
	assert(world:GetAttribute("Mutation") == "Normal", "mutation must publish")
end

-- A player joining during a round spectates and cannot win it.
do
	local first = makePlayer(1, "Rudra")
	local rounds, _, _, _, spectated = makeHarness({ first }, { [1] = 5 })
	rounds:_beginRound()
	local late = makePlayer(2, "Late")
	rounds:_bindPlayer(late)
	assert(spectated[2] == true, "late player must spectate")
	rounds:reachTop(late)
	assert(rounds:getState() == "InRound", "spectator cannot win")
end

-- When two players started and one dies, round ends. Highest height wins.
do
	local first = makePlayer(1, "Rudra")
	local second = makePlayer(2, "Friend")
	local rounds, _, _, ended = makeHarness({ first, second }, { [1] = 8, [2] = 12 })
	rounds:_beginRound()
	rounds:playerDied(first)
	assert(rounds:getState() == "Ended", "one alive player must end round")
	assert(ended[1].Winner == second, "highest height must win")
	assert(ended[1].Reason == "Last player", "end reason must publish")
end

-- First player touching top wins immediately.
do
	local first = makePlayer(1, "Rudra")
	local rounds, world, _, ended = makeHarness({ first }, { [1] = 60 })
	rounds:_beginRound()
	rounds:reachTop(first)
	assert(rounds:getState() == "Ended", "top must end round")
	assert(ended[1].Winner == first, "top player must win")
	assert(ended[1].Reason == "Top", "top reason must publish")
	assert(world:GetAttribute("Winner") == "Rudra", "winner name must publish")
	assert(#ended[1].Participants == 1, "participants list must publish")
	assert(ended[1].Alive[1] == true, "alive map must publish")
end

-- Dead player reports not alive, so rewards count no survive bonus.
do
	local first = makePlayer(1, "Rudra")
	local second = makePlayer(2, "Friend")
	local rounds, _, _, ended = makeHarness({ first, second }, { [1] = 8, [2] = 12 })
	rounds:_beginRound()
	rounds:playerDied(first)
	assert(ended[1].Alive[1] == false, "dead player must not be alive")
	assert(ended[1].Alive[2] == true, "survivor must be alive")
end

-- Solo death ends round instead of waiting for timeout.
do
	local first = makePlayer(1, "Rudra")
	local rounds, _, _, ended = makeHarness({ first }, { [1] = 20 })
	rounds:_beginRound()
	rounds:playerDied(first)
	assert(rounds:getState() == "Ended", "solo death must end round")
	assert(ended[1].Winner == first, "solo highest height must win")
end

-- Intermission clears winner and returns to waiting state.
do
	local first = makePlayer(1, "Rudra")
	local rounds, world = makeHarness({ first }, { [1] = 60 })
	rounds:_beginRound()
	rounds:reachTop(first)
	rounds:_beginIntermission()
	assert(rounds:getState() == "Intermission", "ended must return to intermission")
	assert(world:GetAttribute("Winner") == "", "winner must clear")
end

print("Round state tests passed")
