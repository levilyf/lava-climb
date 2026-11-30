local ok, Shop = pcall(dofile, "src/shared/Shop.luau")
assert(ok and type(Shop) == "table", "Shop module must exist")
assert(#Shop.Catalog == 10, "shop must have 10 items")

local seen = {}
for index = 1, #Shop.Catalog do
	local item = Shop.Catalog[index]
	assert(type(item.Id) == "string" and item.Id ~= "", "item needs id")
	assert(type(item.Name) == "string" and item.Name ~= "", "item needs name")
	assert(type(item.Kind) == "string" and item.Kind ~= "", "item needs kind")
	assert(type(item.Price) == "number" and item.Price > 0, "item needs price")
	assert(item.Price % 50 == 0, "prices must be friendly")
	assert(seen[item.Id] == nil, "ids must be unique")
	seen[item.Id] = true
	assert(Shop.get(item.Id) == item, "get must find item")
end
assert(Shop.get("nope") == nil, "get must miss unknown id")

local kinds = Shop.kinds()
assert(#kinds >= 3, "need at least 3 kinds")

-- Sanitize drops unknown ids and unequips not-owned items.
local inventory = Shop.sanitize({
	Owned = { frost_trail = true, fake_item = true },
	Equipped = { trail = "frost_trail", aura = "shadow_aura" },
})
assert(inventory.Owned.frost_trail == true, "owned must survive")
assert(inventory.Owned.fake_item == nil, "unknown owned must drop")
assert(inventory.Equipped.trail == "frost_trail", "owned equipped must survive")
assert(inventory.Equipped.aura == nil, "not owned equipped must drop")

-- Buy with enough coins succeeds, cost deducted, item owned.
local bought, inv2, coins2, message = Shop.buy(inventory, 1000, "rose_trail")
assert(bought, "buy must succeed: " .. tostring(message))
assert(coins2 == 600, "coins must be deducted")
assert(inv2.Owned.rose_trail == true, "bought item must be owned")
assert(inventory.Owned.rose_trail == nil, "original inventory must not change")

-- Buy without enough coins fails.
local denied, inv3, coins3 = Shop.buy(inventory, 10, "rose_trail")
assert(not denied, "buy must fail without coins")
assert(coins3 == 10, "coins must stay")
assert(inv3.Owned.rose_trail == nil, "no ownership on failed buy")

-- Buy same item twice fails.
local again = Shop.buy(inv2, 5000, "rose_trail")
assert(not again, "cannot buy twice")

-- Equip requires ownership.
local equipped, inv4, equipMessage = Shop.equip(inventory, "flame_trail")
assert(not equipped, "cannot equip unowned: " .. tostring(equipMessage))

-- Equip owned item, then another of same kind replaces it.
local eq1, inv5 = Shop.equip(inv2, "frost_trail")
assert(eq1 and inv5.Equipped.trail == "frost_trail", "equip owned item")
local eq2, inv6 = Shop.equip(inv5, "rose_trail")
assert(eq2 and inv6.Equipped.trail == "rose_trail", "same kind replaces")
assert(inv6.Owned.frost_trail == true, "old item stays owned")

-- Unequip clears that kind only.
local un, inv7 = Shop.unequip(inv6, "trail")
assert(un and inv7.Equipped.trail == nil, "unequip clears kind")
assert(inv7.Owned.rose_trail == true, "unequip keeps ownership")

print("Shop tests passed")
