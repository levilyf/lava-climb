-- ServerScriptService.Main
-- Boots round flow, player handling, tower generation, and rising lava.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Mutations = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mutations"))
local Data = require(script.Parent:WaitForChild("Data"))
local Lava = require(script.Parent:WaitForChild("Lava"))
local MutationEffects = require(script.Parent:WaitForChild("MutationEffects"))
local RoundsModule = require(script.Parent:WaitForChild("Rounds"))
local ShopService = require(script.Parent:WaitForChild("Shop"))
local Tower = require(script.Parent:WaitForChild("Tower"))

local rounds = nil
local currentTower = nil
local currentLava = nil
local movementDefaults = {}
local wantsSpectate = {}

local function ensureStats(player)
	if not player:FindFirstChild("leaderstats") then
		local stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		local function addValue(name)
			local object = Instance.new("IntValue")
			object.Name = name
			object.Value = 0
			object.Parent = stats
		end
		addValue("Stage")
		addValue("Coins")
		addValue("BestHeight")
		addValue("Wins")
		addValue("RoundsPlayed")
		stats.Parent = player
	end
end

local function getHumanoid(player)
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid") or nil
end

local function captureMovement(player, humanoid)
	local userId = player.UserId
	if not movementDefaults[userId] then
		movementDefaults[userId] = {
			WalkSpeed = humanoid.WalkSpeed,
			UseJumpPower = humanoid.UseJumpPower,
			JumpPower = humanoid.JumpPower,
			JumpHeight = humanoid.JumpHeight,
		}
	end
end

local function teleport(character, cframe)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if root then
		root.CFrame = cframe
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end
end

local function spectatorPosition(player)
	local offset = (player.UserId % 5 - 2) * 3
	return currentTower.SpawnCFrame + Vector3.new(offset, 0, offset)
end

local function setSpectating(player, enabled, moveToTower)
	wantsSpectate[player.UserId] = enabled
	player:SetAttribute("IsSpectating", enabled)

	local humanoid = getHumanoid(player)
	if not humanoid then
		return
	end

	local defaults = movementDefaults[player.UserId]
	if enabled then
		humanoid.WalkSpeed = 0
		humanoid.UseJumpPower = true
		humanoid.JumpPower = 0
	elseif defaults then
		humanoid.WalkSpeed = defaults.WalkSpeed
		humanoid.UseJumpPower = defaults.UseJumpPower
		if defaults.UseJumpPower then
			humanoid.JumpPower = defaults.JumpPower
		else
			humanoid.JumpHeight = defaults.JumpHeight
		end
	end

	if enabled and moveToTower and currentTower and player.Character then
		teleport(player.Character, spectatorPosition(player))
	end
end

local function onCharacter(player, character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end
	captureMovement(player, humanoid)
	setSpectating(player, wantsSpectate[player.UserId] == true, false)
	if wantsSpectate[player.UserId] and currentTower then
		teleport(character, spectatorPosition(player))
	end

	humanoid.Died:Connect(function()
		if rounds then
			rounds:playerDied(player)
		end
	end)
end

local function onPlayerAdded(player)
	ensureStats(player)
	wantsSpectate[player.UserId] = false
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		onCharacter(player, player.Character)
	end
end

local function playerFromHit(hit)
	local character = hit:FindFirstAncestorOfClass("Model")
	return character and Players:GetPlayerFromCharacter(character) or nil
end

local function beginRound(participants, roundNumber)
	currentTower = Tower.build()
	currentLava = Lava.create(currentTower.Map, currentTower.Bounds)

	local picked = Mutations.pick(Random.new(), 1)
	local mutationName = picked[1] or "Normal"
	rounds:setMutation(mutationName)

	currentTower.Finish.Touched:Connect(function(hit)
		local player = playerFromHit(hit)
		if player then
			rounds:reachTop(player)
		end
	end)

	Lava.start(currentLava, currentTower.TopY, function()
		return rounds:getState() == "InRound"
	end, MutationEffects.lavaMultiplierFor(mutationName))

	for index = 1, #participants do
		local player = participants[index]
		setSpectating(player, false, false)
		if player.Character then
			teleport(player.Character, currentTower.SpawnCFrame + Vector3.new((index - 2) * 2, 0, 0))
		end
	end

	MutationEffects.apply(mutationName)

	print("[Rounds] Round " .. roundNumber .. " started")
end

local function endRound(result)
	local winnerName = result.Winner and result.Winner.Name or "nobody"
	print("[Rounds] Round ended: " .. winnerName .. " (" .. result.Reason .. ")")

	MutationEffects.cleanup()

	local participants = result.Participants or {}
	for index = 1, #participants do
		local player = participants[index]
		if player.Parent == Players then
			local height = result.Heights[player.UserId] or 0
			local survived = result.Alive[player.UserId] == true
			local won = result.Winner == player and result.Reason ~= "Fallen"
			Data.applyRound(player, height, survived, won)
		end
	end

	local currentPlayers = Players:GetPlayers()
	for index = 1, #currentPlayers do
		setSpectating(currentPlayers[index], true, false)
	end
end

local function beginIntermission()
	currentLava = nil
	currentTower = Tower.buildLobby()

	local currentPlayers = Players:GetPlayers()
	for index = 1, #currentPlayers do
		local player = currentPlayers[index]
		setSpectating(player, false, false)
		if player.Character then
			teleport(player.Character, currentTower.SpawnCFrame)
		end
	end
end

rounds = RoundsModule.new({
	Players = Players,
	World = Workspace,
	Durations = {
		Intermission = Config.Round.IntermissionDuration,
		Starting = Config.Round.StartingDuration,
		InRound = Config.Round.RoundDuration,
		Ended = Config.Round.EndedDuration,
	},
	OnStart = beginRound,
	OnEnd = endRound,
	OnIntermission = beginIntermission,
	OnSpectate = setSpectating,
	GetHeight = function(player)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root then
			return 0
		end
		local baseY = currentTower and currentTower.SpawnCFrame.Position.Y or 0
		return math.max(0, root.Position.Y - baseY)
	end,
})

Players.PlayerAdded:Connect(onPlayerAdded)
local existingPlayers = Players:GetPlayers()
for index = 1, #existingPlayers do
	onPlayerAdded(existingPlayers[index])
end

beginIntermission()
Data.start()
ShopService.start()
rounds:start()
