-- ServerScriptService.Main
-- Milestone 1: random tower, rising lava, death restart, and base respawn.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local TowerLayout = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TowerLayout"))

local LAYOUT_OPTIONS = {
	levels = Config.Tower.Levels,
	minVertical = Config.Tower.MinVertical,
	maxVertical = Config.Tower.MaxVertical,
	minGap = Config.Tower.MinGap,
	maxGap = Config.Tower.MaxGap,
	platformSize = Config.Tower.PlatformSize,
	safeSize = Config.Tower.SafeSize,
	safeEvery = Config.Tower.SafeEvery,
	baseSize = Config.Tower.BaseSize,
	finishSize = Config.Tower.FinishSize,
}

local currentMap = nil
local spawnCFrame = CFrame.new(0, 4, 0)
local roundNumber = 0
local roundToken = 0
local restarting = false
local buildRound = nil
local scheduleRestart = nil

Workspace:SetAttribute("TowerStatus", "Starting")
Workspace:SetAttribute("TowerError", nil)
warn("[TowerDebug] Server Main reached boot")
Workspace.FallenPartsDestroyHeight = Config.Round.FallHeight

local function getStage(player)
	local stats = player:FindFirstChild("leaderstats")
	return stats and stats:FindFirstChild("Stage")
end

local function resetStages()
	for _, player in Players:GetPlayers() do
		local stage = getStage(player)
		if stage then
			stage.Value = 0
		end
	end
end

local function teleportCharacter(character)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if root then
		root.CFrame = spawnCFrame
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end
end

local function teleportPlayers()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if character and humanoid and humanoid.Health > 0 then
			teleportCharacter(character)
		end
	end
end

local function onCharacter(player, character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	teleportCharacter(character)
	if humanoid then
		humanoid.Died:Connect(function()
			scheduleRestart()
		end)
	end
end

local function onPlayerAdded(player)
	if not player:FindFirstChild("leaderstats") then
		local stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		local stage = Instance.new("IntValue")
		stage.Name = "Stage"
		stage.Value = 0
		stage.Parent = stats
		stats.Parent = player
	end

	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		onCharacter(player, player.Character)
	end
end

local function makePart(className, name, size, position, color, material)
	local part = Instance.new(className)
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Position = position
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = currentMap
	return part
end

local function bindStage(part, stageIndex)
	part.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if not player then
			return
		end
		local stage = getStage(player)
		if stage and stage.Value < stageIndex then
			stage.Value = stageIndex
		end
	end)
end

local function makeSeed()
	return (os.time() + math.floor(tick() * 1000)) % 2147483646 + 1
end

local function startLava(lava, token, targetY)
	task.spawn(function()
		local lavaY = Config.Lava.StartY
		local elapsed = 0
		local lastTick = tick()

		while token == roundToken and lava.Parent do
			local now = tick()
			local delta = math.min(now - lastTick, 0.25)
			lastTick = now
			elapsed += delta

			local rampSteps = math.floor(elapsed / Config.Lava.RampInterval)
			local speed = Config.Lava.Speed * (Config.Lava.Ramp ^ rampSteps)
			local progress = math.clamp((lavaY - Config.Lava.StartY) / (targetY - Config.Lava.StartY), 0, 1)
			if progress >= Config.Lava.SlowAt then
				speed *= Config.Lava.SlowFactor
			end

			lavaY += speed * delta
			lava.Position = Vector3.new(lava.Position.X, lavaY, lava.Position.Z)
			if lavaY >= targetY then
				break
			end
			task.wait(0.1)
		end
	end)
end

buildRound = function()
	roundNumber += 1
	roundToken += 1
	local token = roundToken

	if currentMap then
		currentMap:Destroy()
	end
	currentMap = Instance.new("Folder")
	currentMap.Name = "Map"
	currentMap.Parent = Workspace

	local seed = makeSeed()
	local random = Random.new(seed)
	local layout = TowerLayout.generate(random, LAYOUT_OPTIONS)
	TowerLayout.validate(layout, LAYOUT_OPTIONS)
	warn(`[TowerDebug] Layout generated with {#layout} platforms`)

	local minX = layout[1].x
	local maxX = layout[1].x
	local minZ = layout[1].z
	local maxZ = layout[1].z
	local finishPart = nil
	local roundFinished = false

	for index, node in layout do
		local position = Vector3.new(node.x, node.y, node.z)
		local size = Vector3.new(node.width, 1, node.depth)
		local color = Config.Tower.Colors[(index - 1) % #Config.Tower.Colors + 1]
		local part

		if node.kind == "base" then
			part = makePart("SpawnLocation", "Base", size, position, color)
			part.Neutral = true
			part.Duration = 0
			spawnCFrame = CFrame.new(position + Vector3.new(0, 4, 0))
		elseif node.kind == "safe" then
			part = makePart("Part", "Safe" .. index, size, position, Config.Tower.SafeColor)
			bindStage(part, index)
		elseif node.kind == "finish" then
			part = makePart("Part", "Finish", size, position, Config.Tower.FinishColor, Enum.Material.Neon)
			bindStage(part, index)
			finishPart = part

			local light = Instance.new("PointLight")
			light.Brightness = 2
			light.Range = 22
			light.Color = Config.Tower.FinishColor
			light.Parent = part
		else
			part = makePart("Part", "Platform" .. index, size, position, color)
			bindStage(part, index)
		end

		minX = math.min(minX, node.x)
		maxX = math.max(maxX, node.x)
		minZ = math.min(minZ, node.z)
		maxZ = math.max(maxZ, node.z)
	end

	local lava = makePart(
		"Part",
		"Lava",
		Vector3.new(maxX - minX + 100, 2, maxZ - minZ + 100),
		Vector3.new((minX + maxX) / 2, Config.Lava.StartY, (minZ + maxZ) / 2),
		Color3.fromRGB(255, 75, 20),
		Enum.Material.Neon
	)
	lava.CanCollide = false
	lava.Transparency = 0.08
	lava.Touched:Connect(function(hit)
		local character = hit.Parent
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local player = humanoid and Players:GetPlayerFromCharacter(character)
		if player and humanoid.Health > 0 then
			humanoid.Health = 0
		end
	end)

	if finishPart then
		finishPart.Touched:Connect(function(hit)
			local player = Players:GetPlayerFromCharacter(hit.Parent)
			if player and not roundFinished then
				roundFinished = true
				print(`[Tower] {player.Name} reached the top`)
				scheduleRestart()
			end
		end)
	end

	local targetY = layout[#layout].y + 1
	warn(`[TowerDebug] Map parts created: {#currentMap:GetChildren()}`)
	startLava(lava, token, targetY)

	Workspace:SetAttribute("TowerRound", roundNumber)
	Workspace:SetAttribute("TowerSeed", seed)
	Workspace:SetAttribute("TowerTopHeight", layout[#layout].y)
	Workspace:SetAttribute("TowerStatus", "Running")
	Workspace:SetAttribute("TowerError", nil)
	warn(`[TowerDebug] Round {roundNumber} is running`)
	resetStages()
	teleportPlayers()

	print(`[Tower] Round {roundNumber} started | seed {seed} | top {layout[#layout].y}`)
end

scheduleRestart = function()
	if restarting then
		return
	end
	restarting = true
	print("[Tower] Round ending; new tower starts shortly")
	task.delay(Config.Round.RestartDelay, function()
		buildRound()
		restarting = false
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end

local ok, err = pcall(buildRound)
if not ok then

	local message = tostring(err)
	Workspace:SetAttribute("TowerStatus", "Error")
	Workspace:SetAttribute("TowerError", message)
	warn(`[Tower] Startup failed: {message}`)

	if currentMap then
		currentMap:Destroy()
	end
	currentMap = Instance.new("Folder")
	currentMap.Name = "Map"
	currentMap.Parent = Workspace
	local base = Instance.new("SpawnLocation")
	base.Name = "SafeFallbackSpawn"
	base.Anchored = true
	base.Neutral = true
	base.Duration = 0
	base.Size = Vector3.new(32, 2, 32)
	base.Position = Vector3.new(0, 0, 0)
	base.Color = Color3.fromRGB(80, 180, 255)
	base.Parent = currentMap
	spawnCFrame = CFrame.new(0, 5, 0)
	teleportPlayers()
end
