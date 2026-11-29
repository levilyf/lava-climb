-- ServerScriptService.Tower
-- Builds and destroys code-generated towers. No manually placed map parts.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local TowerLayout = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TowerLayout"))

local Tower = {}
local currentMap = nil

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
	return part
end

local function playerFromHit(hit)
	local character = hit:FindFirstAncestorOfClass("Model")
	return character and Players:GetPlayerFromCharacter(character) or nil
end

local function bindStage(part, stageIndex)
	part.Touched:Connect(function(hit)
		local player = playerFromHit(hit)
		if not player then
			return
		end
		local stats = player:FindFirstChild("leaderstats")
		local stage = stats and stats:FindFirstChild("Stage")
		if stage and stage.Value < stageIndex then
			stage.Value = stageIndex
		end
	end)
end

function Tower.destroy()
	if currentMap then
		currentMap:Destroy()
		currentMap = nil
	end
end

function Tower.buildLobby()
	Tower.destroy()
	currentMap = Instance.new("Folder")
	currentMap.Name = "Map"

	local base = makePart(
		"SpawnLocation",
		"Lobby",
		Vector3.new(32, 2, 32),
		Vector3.new(0, 0, 0),
		Color3.fromRGB(65, 145, 225)
	)
	base.Neutral = true
	base.Duration = 0
	base.Parent = currentMap
	currentMap.Parent = Workspace

	return {
		Map = currentMap,
		SpawnCFrame = CFrame.new(0, 5, 0),
		Finish = nil,
		TopY = 0,
		Bounds = { MinX = -16, MaxX = 16, MinZ = -16, MaxZ = 16 },
	}
end

function Tower.build()
	Tower.destroy()
	currentMap = Instance.new("Folder")
	currentMap.Name = "Map"

	local seed = (os.time() + math.floor(tick() * 1000)) % 2147483646 + 1
	local random = Random.new(seed)
	local layout = TowerLayout.generate(random, LAYOUT_OPTIONS)
	TowerLayout.validate(layout, LAYOUT_OPTIONS)

	local minX = layout[1].x
	local maxX = layout[1].x
	local minZ = layout[1].z
	local maxZ = layout[1].z
	local finishPart = nil
	local spawnCFrame = CFrame.new(0, 5, 0)

	for index = 1, #layout do
		local node = layout[index]
		local position = Vector3.new(node.x, node.y, node.z)
		local size = Vector3.new(node.width, 1, node.depth)
		local color = Config.Tower.Colors[(index - 1) % #Config.Tower.Colors + 1]
		local part

		if node.kind == "base" then
			part = makePart("SpawnLocation", "Base", size, position, color)
			part.Parent = currentMap
			part.Neutral = true
			part.Duration = 0
			spawnCFrame = CFrame.new(position + Vector3.new(0, 4, 0))
		elseif node.kind == "safe" then
			part = makePart("Part", "Safe" .. index, size, position, Config.Tower.SafeColor)
			part.Parent = currentMap
			bindStage(part, index)
		elseif node.kind == "finish" then
			part = makePart("Part", "Finish", size, position, Config.Tower.FinishColor, Enum.Material.Neon)
			part.Parent = currentMap
			bindStage(part, index)
			finishPart = part

			local light = Instance.new("PointLight")
			light.Brightness = 2
			light.Range = 22
			light.Color = Config.Tower.FinishColor
			light.Parent = part
		else
			part = makePart("Part", "Platform" .. index, size, position, color)
			part.Parent = currentMap
			bindStage(part, index)
		end

		minX = math.min(minX, node.x)
		maxX = math.max(maxX, node.x)
		minZ = math.min(minZ, node.z)
		maxZ = math.max(maxZ, node.z)
	end

	currentMap.Parent = Workspace

	local currentPlayers = Players:GetPlayers()
	for index = 1, #currentPlayers do
		local player = currentPlayers[index]
		local stats = player:FindFirstChild("leaderstats")
		local stage = stats and stats:FindFirstChild("Stage")
		if stage then
			stage.Value = 0
		end
	end

	return {
		Map = currentMap,
		SpawnCFrame = spawnCFrame,
		Finish = finishPart,
		TopY = layout[#layout].y + 1,
		Bounds = { MinX = minX, MaxX = maxX, MinZ = minZ, MaxZ = maxZ },
		Layout = layout,
		Seed = seed,
	}
end

return Tower
