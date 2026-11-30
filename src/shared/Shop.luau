-- ReplicatedStorage.Shared.Shop
-- Pure cosmetic catalog and inventory rules. No Roblox APIs, so it is testable in Termux.
local Shop = {}

Shop.Catalog = {
	{ Id = "frost_trail", Name = "Frost Trail", Kind = "trail", Price = 150, Rarity = "Common", R = 120, G = 220, B = 255 },
	{ Id = "rose_trail", Name = "Rose Trail", Kind = "trail", Price = 400, Rarity = "Uncommon", R = 255, G = 120, B = 180 },
	{ Id = "sky_trail", Name = "Sky Trail", Kind = "trail", Price = 900, Rarity = "Rare", R = 90, G = 190, B = 255 },
	{ Id = "flame_trail", Name = "Flame Trail", Kind = "trail", Price = 2000, Rarity = "Epic", R = 255, G = 140, B = 40 },
	{ Id = "rainbow_trail", Name = "Rainbow Trail", Kind = "trail", Price = 5000, Rarity = "Legendary", R = 255, G = 220, B = 60 },
	{ Id = "ice_sparkles", Name = "Ice Sparkles", Kind = "sparkle", Price = 400, Rarity = "Uncommon", R = 190, G = 240, B = 255 },
	{ Id = "star_sparkles", Name = "Star Sparkles", Kind = "sparkle", Price = 2000, Rarity = "Epic", R = 255, G = 240, B = 120 },
	{ Id = "gold_tag", Name = "Gold Name Tag", Kind = "tag", Price = 900, Rarity = "Rare", R = 255, G = 200, B = 60 },
	{ Id = "crown_tag", Name = "Crown Title", Kind = "tag", Price = 5000, Rarity = "Legendary", R = 255, G = 90, B = 220 },
	{ Id = "shadow_aura", Name = "Shadow Aura", Kind = "aura", Price = 2000, Rarity = "Epic", R = 160, G = 90, B = 255 },
}

function Shop.get(id)
	for index = 1, #Shop.Catalog do
		if Shop.Catalog[index].Id == id then
			return Shop.Catalog[index]
		end
	end
	return nil
end

function Shop.kinds()
	local kinds = {}
	for index = 1, #Shop.Catalog do
		local kind = Shop.Catalog[index].Kind
		local found = false
		for kindIndex = 1, #kinds do
			if kinds[kindIndex] == kind then
				found = true
			end
		end
		if not found then
			kinds[#kinds + 1] = kind
		end
	end
	return kinds
end

function Shop.sanitize(data)
	local inventory = { Owned = {}, Equipped = {} }
	if type(data) ~= "table" then
		return inventory
	end

	local owned = data.Owned
	if type(owned) == "table" then
		for index = 1, #Shop.Catalog do
			local item = Shop.Catalog[index]
			if owned[item.Id] == true then
				inventory.Owned[item.Id] = true
			end
		end
	end

	local equipped = data.Equipped
	if type(equipped) == "table" then
		for index = 1, #Shop.Catalog do
			local item = Shop.Catalog[index]
			if equipped[item.Kind] == item.Id and inventory.Owned[item.Id] == true then
				inventory.Equipped[item.Kind] = item.Id
			end
		end
	end

	return inventory
end

function Shop.buy(inventory, coins, id)
	local item = Shop.get(id)
	if not item then
		return false, inventory, coins, "Item not found."
	end
	if inventory.Owned[id] == true then
		return false, inventory, coins, "Already owned."
	end
	if coins < item.Price then
		return false, inventory, coins, "Not enough coins."
	end

	local nextCoins = coins - item.Price
	local nextOwned = {}
	for ownedId in pairs(inventory.Owned) do
		nextOwned[ownedId] = true
	end
	nextOwned[id] = true

	local nextEquipped = {}
	for kind, equippedId in pairs(inventory.Equipped) do
		nextEquipped[kind] = equippedId
	end

	return true, { Owned = nextOwned, Equipped = nextEquipped }, nextCoins, "Bought " .. item.Name
end

function Shop.equip(inventory, id)
	local item = Shop.get(id)
	if not item then
		return false, inventory, "Item not found."
	end
	if inventory.Owned[id] ~= true then
		return false, inventory, "You do not own that."
	end

	local nextEquipped = {}
	for kind, equippedId in pairs(inventory.Equipped) do
		nextEquipped[kind] = equippedId
	end
	nextEquipped[item.Kind] = id

	return true, { Owned = inventory.Owned, Equipped = nextEquipped }, "Equipped " .. item.Name
end

function Shop.unequip(inventory, kind)
	local nextEquipped = {}
	for equippedKind, equippedId in pairs(inventory.Equipped) do
		if equippedKind ~= kind then
			nextEquipped[equippedKind] = equippedId
		end
	end
	return true, { Owned = inventory.Owned, Equipped = nextEquipped }, "Unequipped " .. kind
end

return Shop
