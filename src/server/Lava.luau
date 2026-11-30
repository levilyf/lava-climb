-- ServerScriptService.Lava
-- Rising lava. Server owns damage; clients cannot change its position or speed.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Lava = {}

local function playerFromHit(hit)
	local character = hit:FindFirstAncestorOfClass("Model")
	return character and Players:GetPlayerFromCharacter(character) or nil
end

function Lava.create(parent, bounds)
	local width = bounds.MaxX - bounds.MinX + 100
	local depth = bounds.MaxZ - bounds.MinZ + 100
	local lava = Instance.new("Part")
	lava.Name = "Lava"
	lava.Anchored = true
	lava.CanCollide = false
	lava.Transparency = 0.08
	lava.Size = Vector3.new(width, 2, depth)
	lava.Position = Vector3.new(
		(bounds.MinX + bounds.MaxX) / 2,
		Config.Lava.StartY,
		(bounds.MinZ + bounds.MaxZ) / 2
	)
	lava.Color = Color3.fromRGB(255, 75, 20)
	lava.Material = Enum.Material.Neon
	lava.Parent = parent

	lava.Touched:Connect(function(hit)
		local player = playerFromHit(hit)
		local character = player and player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			humanoid.Health = 0
		end
	end)

	return lava
end

function Lava.start(lava, targetY, isActive, speedMultiplier)
	task.spawn(function()
		local lavaY = Config.Lava.StartY
		local elapsed = 0
		local lastTick = tick()
		local multiplier = speedMultiplier or 1

		while isActive() and lava.Parent do
			local now = tick()
			local delta = math.min(now - lastTick, 0.25)
			lastTick = now
			elapsed = elapsed + delta

			local rampSteps = math.floor(elapsed / Config.Lava.RampInterval)
			local speed = Config.Lava.Speed * (Config.Lava.Ramp ^ rampSteps) * multiplier
			local totalHeight = math.max(1, targetY - Config.Lava.StartY)
			local progress = math.clamp((lavaY - Config.Lava.StartY) / totalHeight, 0, 1)
			if progress >= Config.Lava.SlowAt then
				speed = speed * Config.Lava.SlowFactor
			end

			lavaY = lavaY + speed * delta
			lava.Position = Vector3.new(lava.Position.X, lavaY, lava.Position.Z)
			if lavaY >= targetY then
				break
			end
			task.wait(0.1)
		end
	end)
end

return Lava
