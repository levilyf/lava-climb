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

	-- Volcanic basecamp palette: obsidian, ember orange, and cool cyan.
	local obsidian = Color3.fromRGB(24, 29, 43)
	local slate = Color3.fromRGB(43, 52, 70)
	local steel = Color3.fromRGB(75, 91, 116)
	local ember = Color3.fromRGB(255, 104, 45)
	local gold = Color3.fromRGB(255, 190, 75)
	local cyan = Color3.fromRGB(65, 220, 255)
	local pale = Color3.fromRGB(225, 240, 250)

	local function part(name, size, position, color, material, shape, collide)
		local object = makePart("Part", name, size, position, color, material)
		if shape then
			object.Shape = shape
		end
		object.CanCollide = collide ~= false
		object.Parent = currentMap
		return object
	end

	local function sign(name, text, position, accent)
		local board = part(name, Vector3.new(13, 6, 0.8), position, obsidian, Enum.Material.Slate)
		local stroke = Instance.new("SelectionBox")
		stroke.Adornee = board
		stroke.Color3 = accent
		stroke.LineThickness = 0.04
		stroke.Parent = board

		local surface = Instance.new("SurfaceGui")
		surface.Face = Enum.NormalId.Front
		surface.CanvasSize = Vector2.new(600, 260)
		surface.Parent = board

		local title = Instance.new("TextLabel")
		title.Size = UDim2.fromScale(1, 1)
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.GothamBlack
		title.Text = text
		title.TextColor3 = accent
		title.TextScaled = true
		title.Parent = surface
		local padding = Instance.new("UIPadding")
		padding.PaddingLeft = UDim.new(0, 18)
		padding.PaddingRight = UDim.new(0, 18)
		padding.Parent = title
	end

	-- Main island and layered circular arrival plaza.
	part("HubIsland", Vector3.new(112, 4, 112), Vector3.new(0, -2, 0), obsidian, Enum.Material.Basalt)
	part("PlazaFloor", Vector3.new(82, 1, 82), Vector3.new(0, 0.5, 0), slate, Enum.Material.Slate)
	part("PlazaInset", Vector3.new(54, 0.35, 54), Vector3.new(0, 1.15, 0), obsidian, Enum.Material.Metal)

	local spawn = makePart(
		"SpawnLocation",
		"LobbySpawn",
		Vector3.new(18, 1, 18),
		Vector3.new(0, 1.9, 0),
		cyan,
		Enum.Material.Neon
	)
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Transparency = 0.18
	spawn.Parent = currentMap

	-- Four glowing guide lanes point players toward the hub features.
	for index = 0, 3 do
		local angle = math.rad(index * 90)
		local x = math.sin(angle) * 28
		local z = math.cos(angle) * 28
		local lane = part("GuideLane" .. index, Vector3.new(2, 0.18, 22), Vector3.new(x, 1.28, z), cyan, Enum.Material.Neon, nil, false)
		lane.CFrame = CFrame.new(x, 1.28, z) * CFrame.Angles(0, angle, 0)
	end

	-- The central climb gate gives the lobby a recognisable focal point.
	part("GateLeft", Vector3.new(4, 19, 4), Vector3.new(-10, 10, -25), steel, Enum.Material.Metal)
	part("GateRight", Vector3.new(4, 19, 4), Vector3.new(10, 10, -25), steel, Enum.Material.Metal)
	part("GateTop", Vector3.new(24, 4, 4), Vector3.new(0, 19.5, -25), obsidian, Enum.Material.Metal)
	part("GateGlow", Vector3.new(13, 0.7, 0.7), Vector3.new(0, 18, -22.7), ember, Enum.Material.Neon, nil, false)
	part("GateThreshold", Vector3.new(17, 0.5, 5), Vector3.new(0, 1.4, -25), gold, Enum.Material.Neon, nil, false)

	-- Short volcanic rock formations around the plaza.
	for index = 0, 7 do
		local angle = math.rad(index * 45)
		local x = math.cos(angle) * 45
		local z = math.sin(angle) * 45
		local height = 7 + (index % 3) * 2
		local rock = part("ObsidianPillar" .. index, Vector3.new(5, height, 5), Vector3.new(x, height / 2, z), obsidian, Enum.Material.Basalt)
		rock.CFrame *= CFrame.Angles(0, angle, math.rad((index % 2 == 0) and 4 or -4))
		part("PillarCap" .. index, Vector3.new(5.5, 0.55, 5.5), Vector3.new(x, height + 0.25, z), ember, Enum.Material.Neon, nil, false)
	end

	-- Lava moat outside the safe plaza, purely decorative and non-collidable.
	for index = 0, 3 do
		local offset = if index % 2 == 0 then Vector3.new(0, -0.2, (if index == 0 then -54 else 54)) else Vector3.new((if index == 1 then 54 else -54), -0.2, 0)
		local size = if index % 2 == 0 then Vector3.new(112, 1.2, 5) else Vector3.new(5, 1.2, 112)
		part("LavaMoat" .. index, size, offset, ember, Enum.Material.Neon, nil, false)
	end

	-- Destination signs are visual landmarks; actual shop/daily/leaderboard actions come later.
	sign("PlaySign", "CLIMB\nTHE TOWER", Vector3.new(0, 8, -39), gold)
	currentMap.PlaySign.CFrame *= CFrame.Angles(0, math.rad(180), 0)
	sign("ShopSign", "TRAIL\nSHOP", Vector3.new(39, 6, 0), cyan)
	sign("DailySign", "DAILY\nREWARD", Vector3.new(-39, 6, 0), gold)
	sign("LeaderboardSign", "TOP\nCLIMBERS", Vector3.new(0, 6, 39), ember)
	-- Face the side signs toward the centre of the plaza.
	currentMap.ShopSign.CFrame *= CFrame.Angles(0, math.rad(90), 0)
	currentMap.DailySign.CFrame *= CFrame.Angles(0, math.rad(-90), 0)
	currentMap.LeaderboardSign.CFrame *= CFrame.Angles(0, math.rad(180), 0)

	-- Compact lighting keeps the hub readable on low-end phones.
	for index = 0, 3 do
		local x = if index == 0 then -30 elseif index == 1 then 30 else 0
		local z = if index == 2 then -30 elseif index == 3 then 30 else 0
		local lamp = part("HubLamp" .. index, Vector3.new(1.2, 7, 1.2), Vector3.new(x, 4, z), steel, Enum.Material.Metal)
		local glow = Instance.new("PointLight")
		glow.Color = if index % 2 == 0 then cyan else gold
		glow.Brightness = 1.1
		glow.Range = 18
		glow.Parent = lamp
		part("LampGlow" .. index, Vector3.new(2.2, 0.35, 2.2), Vector3.new(x, 7.7, z), glow.Color, Enum.Material.Neon, nil, false)
	end

	currentMap.Parent = Workspace

	return {
		Map = currentMap,
		SpawnCFrame = CFrame.new(0, 5, 0),
		Finish = nil,
		TopY = 0,
		Bounds = { MinX = -56, MaxX = 56, MinZ = -56, MaxZ = 56 },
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
