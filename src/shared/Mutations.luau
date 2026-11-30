-- ReplicatedStorage.Shared.Mutations
-- Pure mutation list and picker. Effects live in server/Mutations.luau.
local Mutations = {}

Mutations.List = {
	{ Name = "Low Gravity", Desc = "Gravity is lighter. Jump higher." },
	{ Name = "Fast Lava", Desc = "Lava rises much faster." },
	{ Name = "Speed Boost", Desc = "Everyone moves faster." },
	{ Name = "Darkness", Desc = "Dark world. Carry your own light." },
}

function Mutations.get(name)
	for index = 1, #Mutations.List do
		if Mutations.List[index].Name == name then
			return Mutations.List[index]
		end
	end
	return nil
end

function Mutations.pick(random, count)
	local names = {}
	for index = 1, #Mutations.List do
		names[index] = Mutations.List[index].Name
	end

	local picked = {}
	local total = #names
	if count > total then
		count = total
	end
	for index = 1, count do
		local slot = random:NextInteger(index, total)
		local swap = names[index]
		names[index] = names[slot]
		names[slot] = swap
		picked[index] = names[index]
	end
	return picked
end

return Mutations
