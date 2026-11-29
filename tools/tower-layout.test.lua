local ok, TowerLayout = pcall(dofile, "src/shared/TowerLayout.luau")
assert(ok and type(TowerLayout) == "table", "TowerLayout module must exist")

local function fakeRandom(seed)
	local state = seed % 2147483647
	return {
		NextInteger = function(_, min, max)
			state = (state * 1664525 + 1013904223) % 2147483647
			return min + (state % (max - min + 1))
		end,
	}
end

local options = {
	levels = 60,
	minVertical = 4,
	maxVertical = 5,
	minGap = 3,
	maxGap = 7,
	platformSize = 8,
	safeSize = 10,
	safeEvery = 10,
	baseSize = 14,
	finishSize = 12,
}

local layout = TowerLayout.generate(fakeRandom(12345), options)
assert(#layout == options.levels + 1, "layout must contain base plus every level")
assert(layout[1].kind == "base", "first platform must be base")
assert(layout[#layout].kind == "finish", "last platform must be finish")

local repeatLayout = TowerLayout.generate(fakeRandom(12345), options)
for index = 1, #layout do
	local node = layout[index]
	local repeated = repeatLayout[index]
	assert(node.x == repeated.x and node.y == repeated.y and node.z == repeated.z, "same seed must make same layout")
end

for index = 2, #layout do
	local previous = layout[index - 1]
	local current = layout[index]
	local vertical = current.y - previous.y
	local dx = math.abs(current.x - previous.x)
	local dz = math.abs(current.z - previous.z)
	local halfX = previous.width / 2 + current.width / 2
	local halfZ = previous.depth / 2 + current.depth / 2
	local edgeGap
	if dx > 0 then
		edgeGap = dx - halfX
	else
		edgeGap = dz - halfZ
	end

	assert(vertical >= options.minVertical and vertical <= options.maxVertical, "vertical step out of range")
	assert(edgeGap >= options.minGap and edgeGap <= options.maxGap, "horizontal edge gap out of range")
	assert(dx > 0 or dz > 0, "platforms must move on one axis")
end

for seed = 1, 100 do
	TowerLayout.validate(TowerLayout.generate(fakeRandom(seed), options), options)
end

print("Tower layout tests passed")
