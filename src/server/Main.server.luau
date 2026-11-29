-- ServerScriptService.Main
-- STARTER GAME: a code-generated obby. Replace or extend this for a real game.
-- Everything (map, lava, checkpoints, leaderboard) is built by this script, no Studio needed.
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

local STAGES = 10 -- number of jumps after the start platform
local STEP = 14 -- studs between platform centers (platform is 10 wide, so a 4 stud gap)

local map = Instance.new("Folder")
map.Name = "Map"
map.Parent = Workspace

local function makePart(className, name, size, position, color, material)
	local part = Instance.new(className)
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Position = position
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Parent = map
	return part
end

local function getHumanoid(hit)
	return hit.Parent and hit.Parent:FindFirstChildOfClass("Humanoid")
end

-- Lava floor under the whole course
local length = STAGES * STEP
local lava = makePart(
	"Part",
	"Lava",
	Vector3.new(200, 2, length + 200),
	Vector3.new(0, -12, length / 2),
	Color3.fromRGB(255, 80, 20),
	Enum.Material.Neon
)
lava.Touched:Connect(function(hit)
	local humanoid = getHumanoid(hit)
	if humanoid then
		humanoid.Health = 0
	end
end)

-- Stage 0 is a real SpawnLocation. The rest are plain platforms that act as checkpoints.
local checkpoints = {}
for i = 0, STAGES do
	local position = Vector3.new(math.sin(i * 1.7) * 4, 0, i * STEP)
	local color = Color3.fromHSV(i / (STAGES + 1), 0.6, 1)
	local part
	if i == 0 then
		part = makePart("SpawnLocation", "Stage0", Vector3.new(14, 1, 14), position, color)
		part.Duration = 0
	else
		part = makePart("Part", "Stage" .. i, Vector3.new(10, 1, 10), position, color)
	end
	checkpoints[i] = part

	part.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		local stats = player and player:FindFirstChild("leaderstats")
		local stage = stats and stats:FindFirstChild("Stage")
		if stage and stage.Value < i then
			stage.Value = i
			if i == STAGES then
				print(player.Name .. " finished the obby!")
			end
		end
	end)
end

local function sendToCheckpoint(player, character)
	local stage = player.leaderstats.Stage.Value
	local root = character:WaitForChild("HumanoidRootPart")
	root.CFrame = CFrame.new(checkpoints[stage].Position + Vector3.new(0, 4, 0))
end

local function onPlayerAdded(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local stage = Instance.new("IntValue")
	stage.Name = "Stage"
	stage.Value = 0
	stage.Parent = stats
	stats.Parent = player

	player.CharacterAdded:Connect(function(character)
		sendToCheckpoint(player, character)
	end)
	if player.Character then
		sendToCheckpoint(player, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end
