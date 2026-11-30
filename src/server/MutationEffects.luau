-- ServerScriptService.MutationEffects
-- Applies one round mutation. Cleanup restores every default.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local MutationEffects = {}

local cleanups = {}
local connections = {}
local originalSpeeds = {}
local lights = {}

local function clearConnections()
	for index = 1, #connections do
		connections[index]:Disconnect()
	end
	connections = {}
end

local function humanoidOf(player)
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid") or nil
end

local function applyLowGravity()
	local previous = Workspace.Gravity
	Workspace.Gravity = Config.Mutation.LowGravity
	return function()
		Workspace.Gravity = previous
	end
end

local function applySpeedBoost()
	local function boost(player)
		local humanoid = humanoidOf(player)
		if not humanoid then
			return
		end
		if originalSpeeds[player.UserId] == nil then
			originalSpeeds[player.UserId] = humanoid.WalkSpeed
		end
		humanoid.WalkSpeed = Config.Mutation.SpeedBoostWalkSpeed
	end

	local currentPlayers = Players:GetPlayers()
	for index = 1, #currentPlayers do
		local player = currentPlayers[index]
		boost(player)
		connections[#connections + 1] = player.CharacterAdded:Connect(function()
			boost(player)
		end)
	end

	connections[#connections + 1] = Players.PlayerAdded:Connect(function(player)
		boost(player)
		connections[#connections + 1] = player.CharacterAdded:Connect(function()
			boost(player)
		end)
	end)

	return function()
		clearConnections()
		local players = Players:GetPlayers()
		for index = 1, #players do
			local player = players[index]
			local humanoid = humanoidOf(player)
			local original = originalSpeeds[player.UserId]
			if humanoid and original then
				humanoid.WalkSpeed = original
			end
		end
		originalSpeeds = {}
	end
end

local function applyDarkness()
	local previousClock = Lighting.ClockTime
	Lighting.ClockTime = Config.Mutation.DarkClockTime

	local function giveLight(player)
		local character = player.Character
		if not character then
			return
		end
		local root = character:WaitForChild("HumanoidRootPart", 5)
		if not root or root:FindFirstChild("MutationLight") then
			return
		end
		local light = Instance.new("PointLight")
		light.Name = "MutationLight"
		light.Brightness = 2
		light.Range = 35
		light.Color = Color3.fromRGB(255, 240, 200)
		light.Parent = root
		lights[#lights + 1] = light
	end

	local currentPlayers = Players:GetPlayers()
	for index = 1, #currentPlayers do
		local player = currentPlayers[index]
		giveLight(player)
		connections[#connections + 1] = player.CharacterAdded:Connect(function()
			giveLight(player)
		end)
	end

	connections[#connections + 1] = Players.PlayerAdded:Connect(function(player)
		giveLight(player)
		connections[#connections + 1] = player.CharacterAdded:Connect(function()
			giveLight(player)
		end)
	end)

	return function()
		clearConnections()
		Lighting.ClockTime = previousClock
		for index = 1, #lights do
			lights[index]:Destroy()
		end
		lights = {}
	end
end

local handlers = {
	["Low Gravity"] = applyLowGravity,
	["Fast Lava"] = function()
		return function()
		end
	end,
	["Speed Boost"] = applySpeedBoost,
	["Darkness"] = applyDarkness,
}

function MutationEffects.lavaMultiplierFor(name)
	if name == "Fast Lava" then
		return Config.Mutation.FastLavaMultiplier
	end
	return 1
end

function MutationEffects.apply(name)
	local handler = handlers[name]
	if not handler then
		return
	end
	local cleanup = handler()
	if cleanup then
		cleanups[#cleanups + 1] = cleanup
	end
	print("[Mutations] Applied " .. name)
end

function MutationEffects.cleanup()
	for index = 1, #cleanups do
		cleanups[index]()
	end
	cleanups = {}
	print("[Mutations] Cleanup done")
end

return MutationEffects
