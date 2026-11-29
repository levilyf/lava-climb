-- ReplicatedStorage.Shared.TowerLayout
-- Pure tower layout math. Kept free of Roblox APIs so it can be tested in Termux.
local TowerLayout = {}

local DIRECTIONS = {
	{ x = 1, z = 0 },
	{ x = -1, z = 0 },
	{ x = 0, z = 1 },
	{ x = 0, z = -1 },
}

local function opposite(a, b)
	return a.x == -b.x and a.z == -b.z
end

function TowerLayout.generate(random, options)
	local randomType = type(random)
	assert(randomType == "table" or randomType == "userdata", "random must be a Random instance")
	assert(options.levels >= 1, "levels must be at least 1")
	assert(options.minVertical <= options.maxVertical, "invalid vertical range")
	assert(options.minGap <= options.maxGap, "invalid gap range")

	local layout = {
		{
			x = 0,
			y = 0,
			z = 0,
			width = options.baseSize,
			depth = options.baseSize,
			kind = "base",
		},
	}
	local previousDirection = nil

	for level = 1, options.levels do
		local isFinish = level == options.levels
		local isSafe = not isFinish and options.safeEvery > 0 and level % options.safeEvery == 0
		local size = options.platformSize
		local kind = "platform"
		if isSafe then
			size = options.safeSize
			kind = "safe"
		elseif isFinish then
			size = options.finishSize
			kind = "finish"
		end

		local candidates = {}
		for index = 1, #DIRECTIONS do
			local direction = DIRECTIONS[index]
			if not previousDirection or not opposite(direction, previousDirection) then
				table.insert(candidates, direction)
			end
		end

		local direction = candidates[random:NextInteger(1, #candidates)]
		local vertical = random:NextInteger(options.minVertical, options.maxVertical)
		local gap = random:NextInteger(options.minGap, options.maxGap)
		local previous = layout[#layout]
		local offset = previous.width / 2 + gap + size / 2

		table.insert(layout, {
			x = previous.x + direction.x * offset,
			y = previous.y + vertical,
			z = previous.z + direction.z * offset,
			width = size,
			depth = size,
			kind = kind,
		})
		previousDirection = direction
	end

	return layout
end

function TowerLayout.validate(layout, options)
	assert(#layout == options.levels + 1, "wrong platform count")
	assert(layout[1].kind == "base", "missing base")
	assert(layout[#layout].kind == "finish", "missing finish")

	for index = 2, #layout do
		local previous = layout[index - 1]
		local current = layout[index]
		local vertical = current.y - previous.y
		local dx = math.abs(current.x - previous.x)
		local dz = math.abs(current.z - previous.z)
		local edgeGap

		if dx > 0 then
			edgeGap = dx - previous.width / 2 - current.width / 2
		elseif dz > 0 then
			edgeGap = dz - previous.depth / 2 - current.depth / 2
		else
			error("platforms must move on one axis")
		end

		assert(vertical >= options.minVertical and vertical <= options.maxVertical, "vertical step out of range")
		assert(edgeGap >= options.minGap and edgeGap <= options.maxGap, "horizontal edge gap out of range")
	end

	return true
end

return TowerLayout
