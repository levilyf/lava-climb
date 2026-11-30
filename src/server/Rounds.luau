-- ServerScriptService.Rounds
-- Server-owned round state: Intermission -> Starting -> InRound -> Ended.
-- Services are injected so round rules can be tested without Roblox.
local Rounds = {}

function Rounds.new(options)
	assert(options and options.Players and options.World, "Rounds needs Players and World")
	assert(options.Durations, "Rounds needs durations")

	local self = {
		Players = options.Players,
		World = options.World,
		durations = options.Durations,
		state = "Intermission",
		timeLeft = options.Durations.Intermission,
		roundNumber = 0,
		participants = {},
		participantOrder = {},
		alive = {},
		heights = {},
		boundPlayers = {},
		topPlayer = nil,
		winner = nil,
		resultReason = nil,
		running = false,
		publishedTime = nil,
		mutation = nil,
	}

	local function onStart(callback)
		if callback then
			return callback
		end
		return function() end
	end

	self.OnStart = onStart(options.OnStart)
	self.OnEnd = onStart(options.OnEnd)
	self.OnIntermission = onStart(options.OnIntermission)
	self.OnSpectate = onStart(options.OnSpectate)
	self.SetMutation = options.SetMutation or function()
		return
	end
	self.GetHeight = options.GetHeight or function()
		return 0
	end

	local function publishTime()
		local whole = math.max(0, math.ceil(self.timeLeft))
		if whole ~= self.publishedTime then
			self.publishedTime = whole
			self.World:SetAttribute("TimeLeft", whole)
		end
	end

	local function publishState()
		self.World:SetAttribute("State", self.state)
		self.World:SetAttribute("TimeLeft", math.max(0, math.ceil(self.timeLeft)))
		self.World:SetAttribute("Mutation", self.mutation or "Normal")
		self.World:SetAttribute("RoundNumber", self.roundNumber)
		self.World:SetAttribute("Winner", self.winner and self.winner.Name or "")
		self.World:SetAttribute("ResultText", self.World:GetAttribute("ResultText") or "")
	end

	local function setState(state)
		self.state = state
		self.timeLeft = self.durations[state]
		self.publishedTime = nil
		publishState()
		publishTime()
	end

	local function updateHeight(player)
		if not player then
			return
		end
		local userId = player.UserId
		local height = self.GetHeight(player)
		if type(height) == "number" and height > (self.heights[userId] or 0) then
			self.heights[userId] = height
		end
	end

	local function updateHeights()
		for index = 1, #self.participantOrder do
			updateHeight(self.participantOrder[index])
		end
	end

	local function countAlive()
		local count = 0
		for index = 1, #self.participantOrder do
			if self.alive[self.participantOrder[index].UserId] then
				count = count + 1
			end
		end
		return count
	end

	local function pickWinner()
		if self.topPlayer then
			return self.topPlayer
		end

		local bestPlayer = nil
		local bestHeight = -1
		for index = 1, #self.participantOrder do
			local player = self.participantOrder[index]
			if self.alive[player.UserId] then
				local height = self.heights[player.UserId] or 0
				if height > bestHeight then
					bestHeight = height
					bestPlayer = player
				end
			end
		end
		if bestPlayer then
			return bestPlayer
		end

		bestHeight = -1
		for index = 1, #self.participantOrder do
			local player = self.participantOrder[index]
			local height = self.heights[player.UserId] or 0
			if height > bestHeight then
				bestHeight = height
				bestPlayer = player
			end
		end
		return bestPlayer
	end

	local function resultText(winner, reason)
		if reason == "Top" and winner then
			return winner.Name .. " reached the top!"
		elseif reason == "Time" and winner then
			return "Time's up! " .. winner.Name .. " wins!"
		elseif reason == "Fallen" and winner then
			return winner.Name .. " had the highest height!"
		elseif winner then
			return winner.Name .. " wins!"
		end
		return "Round over"
	end

	function self:getState()
		return self.state
	end

	function self:setMutation(name)
		self.mutation = name
		self.World:SetAttribute("Mutation", name)
	end

	function self:_bindPlayer(player)
		if not player or self.boundPlayers[player.UserId] then
			return
		end
		self.boundPlayers[player.UserId] = true
		if self.state == "InRound" or self.state == "Ended" then
			self.OnSpectate(player, true)
		end
	end

	function self:_beginStarting()
		self.topPlayer = nil
		self.winner = nil
		self.resultReason = nil
		self.mutation = nil
		self.World:SetAttribute("Winner", "")
		self.World:SetAttribute("ResultText", "")
		setState("Starting")
	end

	function self:_beginRound()
		local currentPlayers = self.Players:GetPlayers()
		if #currentPlayers == 0 then
			self:_beginIntermission()
			return
		end

		self.mutation = nil
		self.participants = {}
		self.participantOrder = {}
		self.alive = {}
		self.heights = {}
		self.topPlayer = nil
		self.winner = nil
		self.resultReason = nil
		self.roundNumber = self.roundNumber + 1

		for index = 1, #currentPlayers do
			local player = currentPlayers[index]
			local userId = player.UserId
			self.participants[userId] = player
			table.insert(self.participantOrder, player)
			self.alive[userId] = true
			self.heights[userId] = 0
		end

		self.World:SetAttribute("RoundNumber", self.roundNumber)
		self.World:SetAttribute("Winner", "")
		self.World:SetAttribute("ResultText", "")
		setState("InRound")

		local ok, err = pcall(self.OnStart, self.participantOrder, self.roundNumber)
		if not ok then
			warn("[Rounds] Round start failed: " .. tostring(err))
			self:_endRound("Error")
			return
		end
		updateHeights()
	end

	function self:_endRound(reason)
		if self.state ~= "InRound" then
			return
		end

		updateHeights()
		self.winner = pickWinner()
		self.resultReason = reason
		local text = resultText(self.winner, reason)
		self.World:SetAttribute("Winner", self.winner and self.winner.Name or "")
		self.World:SetAttribute("ResultText", text)
		setState("Ended")

		local heights = {}
		for userId, height in pairs(self.heights) do
			heights[userId] = height
		end
		local alive = {}
		for index = 1, #self.participantOrder do
			local player = self.participantOrder[index]
			alive[player.UserId] = self.alive[player.UserId] == true
		end
		local participants = {}
		for index = 1, #self.participantOrder do
			participants[index] = self.participantOrder[index]
		end
		local result = {
			Winner = self.winner,
			Reason = reason,
			Heights = heights,
			Alive = alive,
			Participants = participants,
		}
		self.OnEnd(result)
	end

	function self:_beginIntermission()
		self.participants = {}
		self.participantOrder = {}
		self.alive = {}
		self.heights = {}
		self.topPlayer = nil
		self.winner = nil
		self.resultReason = nil
		self.mutation = nil
		self.World:SetAttribute("Winner", "")
		self.World:SetAttribute("ResultText", "")
		setState("Intermission")
		self.OnIntermission()
	end

	function self:_checkRoundEnd()
		if self.state ~= "InRound" then
			return
		end

		local participantCount = #self.participantOrder
		local aliveCount = countAlive()
		if (participantCount >= 2 and aliveCount <= 1) or (participantCount == 1 and aliveCount == 0) then
			local reason = "Last player"
			if participantCount == 1 then
				reason = "Fallen"
			end
			self:_endRound(reason)
		end
	end

	function self:playerDied(player)
		if not player or not self.participants[player.UserId] then
			return
		end
		updateHeight(player)
		self.alive[player.UserId] = false
		self:_checkRoundEnd()
	end

	function self:removePlayer(player)
		if not player then
			return
		end
		if self.participants[player.UserId] then
			updateHeight(player)
			self.alive[player.UserId] = false
		end
		self.boundPlayers[player.UserId] = nil
		self:_checkRoundEnd()
	end

	function self:reachTop(player)
		if not player or not self.participants[player.UserId] then
			return
		end
		if self.state ~= "InRound" or not self.alive[player.UserId] then
			return
		end
		self.topPlayer = player
		self:_endRound("Top")
	end

	function self:start()
		if self.running then
			return
		end
		self.running = true

		self.Players.PlayerAdded:Connect(function(player)
			self:_bindPlayer(player)
		end)
		self.Players.PlayerRemoving:Connect(function(player)
			self:removePlayer(player)
		end)
		local currentPlayers = self.Players:GetPlayers()
		for index = 1, #currentPlayers do
			self:_bindPlayer(currentPlayers[index])
		end

		publishState()
		publishTime()

		task.spawn(function()
			while true do
				local currentState = self.state
				self.timeLeft = self.durations[currentState]
				publishTime()
				local lastTick = tick()

				while self.state == currentState and self.timeLeft > 0 do
					task.wait(0.1)
					local now = tick()
					local delta = math.min(now - lastTick, 0.5)
					lastTick = now
					self.timeLeft = self.timeLeft - delta
					if currentState == "InRound" then
						updateHeights()
					end
					publishTime()
				end

				if self.state == currentState then
					if currentState == "Intermission" then
						self:_beginStarting()
					elseif currentState == "Starting" then
						self:_beginRound()
					elseif currentState == "InRound" then
						self:_endRound("Time")
					elseif currentState == "Ended" then
						self:_beginIntermission()
					end
				end
			end
		end)
	end

	return self
end

return Rounds
