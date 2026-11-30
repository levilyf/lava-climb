local ok, Mutations = pcall(dofile, "src/shared/Mutations.luau")
assert(ok and type(Mutations) == "table", "Mutations module must exist")
assert(#Mutations.List >= 4, "need at least 4 mutations")

for index = 1, #Mutations.List do
	local item = Mutations.List[index]
	assert(type(item.Name) == "string" and item.Name ~= "", "mutation needs a name")
	assert(type(item.Desc) == "string" and item.Desc ~= "", "mutation needs a desc")
	assert(Mutations.get(item.Name) == item, "get must find mutation")
end
assert(Mutations.get("Nope") == nil, "get must miss unknown mutation")

-- Fake Random: deterministic, only NextInteger needed by Mutations.pick.
local function makeRandom(seed)
	local state = seed
	return {
		NextInteger = function(_, low, high)
			state = (state * 1103515245 + 12345) % 2147483648
			local span = high - low + 1
			return low + (state % span)
		end,
	}
end

-- Pick returns unique names, correct count, and stays inside the list.
for seed = 1, 50 do
	local picked = Mutations.pick(makeRandom(seed), 2)
	assert(#picked == 2, "must pick requested count")
	assert(picked[1] ~= picked[2], "picks must be unique")
	for index = 1, #picked do
		assert(Mutations.get(picked[index]) ~= nil, "picked name must exist")
	end
end

-- Count above list size clamps to list size.
local all = Mutations.pick(makeRandom(7), #Mutations.List + 5)
assert(#all == #Mutations.List, "count must clamp")

print("Mutation tests passed")
