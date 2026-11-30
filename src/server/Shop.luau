-- ServerScriptService.Shop
-- Server-authoritative buy/equip. Clients only send intents.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = require(script.Parent:WaitForChild("Data"))
local Shop = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Shop"))

local ShopService = {}

local applied = {}

local function addEffect(player, object)
	local list = applied[player]
	if not list then
		list = {}
		applied[player] = list
	end
	list[#list + 1] = object
end

local function clearEffects(player)
	local list = applied[player]
	if not list then
		return
	end
	for index = 1, #list do
		list[index]:Destroy()
	end
	applied[player] = nil
end

local function addTrail(player, character, item)
	local root = character:WaitForChild("HumanoidRootPart", 5)
	if not root then
		return
	end
	local attachment0 = Instance.new("Attachment")
	attachment0.Position = Vector3.new(0, 1, 0)
	attachment0.Parent = root
	local attachment1 = Instance.new("Attachment")
	attachment1.Position = Vector3.new(0, -1, 0)
	attachment1.Parent = root

	local trail = Instance.new("Trail")
	trail.Attachment0 = attachment0
	trail.Attachment1 = attachment1
	trail.Lifetime = 0.5
	trail.MinLength = 0.1
	trail.LightEmission = 0.6
	local color = Color3.fromRGB(item.R, item.G, item.B)
	trail.Color = ColorSequence.new(color)
	trail.LifetimeColor = ColorSequence.new(color)
	trail.Parent = root

	addEffect(player, attachment0)
	addEffect(player, attachment1)
	addEffect(player, trail)
end

local function addSparkles(player, character, item)
	local root = character:WaitForChild("HumanoidRootPart", 5)
	if not root then
		return
	end
	local sparkles = Instance.new("Sparkles")
	sparkles.SparkleColor = Color3.fromRGB(item.R, item.G, item.B)
	sparkles.Parent = root
	addEffect(player, sparkles)
end

local function addTag(player, character, item)
	local head = character:WaitForChild("Head", 5)
	if not head then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "ShopTag"
	gui.Size = UDim2.fromOffset(180, 26)
	gui.StudsOffset = Vector3.new(0, 2.2, 0)
	gui.AlwaysOnTop = true
	gui.Parent = head

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = Color3.fromRGB(item.R, item.G, item.B)
	label.TextSize = 16
	label.Text = "★ " .. player.Name
	label.TextStrokeTransparency = 0.4
	label.Parent = gui

	addEffect(player, gui)
end

local function addAura(player, character, item)
	local root = character:WaitForChild("HumanoidRootPart", 5)
	if not root then
		return
	end
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(item.R, item.G, item.B)
	light.Brightness = 1.5
	light.Range = 12
	light.Parent = root

	local highlight = Instance.new("Highlight")
	highlight.FillColor = Color3.fromRGB(item.R, item.G, item.B)
	highlight.FillTransparency = 0.75
	highlight.OutlineColor = Color3.fromRGB(item.R, item.G, item.B)
	highlight.OutlineTransparency = 0.2
	highlight.Parent = character

	addEffect(player, light)
	addEffect(player, highlight)
end

local appliers = {
	trail = addTrail,
	sparkle = addSparkles,
	tag = addTag,
	aura = addAura,
}

function ShopService.apply(player)
	clearEffects(player)
	local data = Data.get(player)
	if not data or not data.Equipped then
		return
	end
	local character = player.Character
	if not character then
		return
	end
	for kind, id in pairs(data.Equipped) do
		local item = Shop.get(id)
		local applier = appliers[kind]
		if item and applier then
			applier(player, character, item)
			print("[Shop] Applied " .. item.Name .. " to " .. player.Name)
		end
	end
end

local function applyWhenReady(player)
	for _ = 1, 30 do
		if Data.get(player) then
			ShopService.apply(player)
			return
		end
		task.wait(0.5)
	end
end

local function inventoryOf(player)
	local data = Data.get(player)
	if not data then
		return Shop.sanitize(nil)
	end
	return { Owned = data.Owned or {}, Equipped = data.Equipped or {} }
end

local function handleBuy(player, id)
	local data = Data.get(player)
	if not data then
		return false, "Progress not loaded yet."
	end
	local item = Shop.get(id)
	if not item then
		return false, "Item not found."
	end

	local ok, inventory, coins, message = Shop.buy(inventoryOf(player), data.Coins, id)
	if not ok then
		return false, message
	end
	if not Data.spend(player, item.Price) then
		return false, "Not enough coins."
	end
	Data.setOwned(player, id)
	print("[Shop] " .. player.Name .. " bought " .. item.Name)
	return true, message
end

local function handleEquip(player, id)
	local item = Shop.get(id)
	if not item then
		return false, "Item not found."
	end
	local ok, inventory, message = Shop.equip(inventoryOf(player), id)
	if not ok then
		return false, message
	end
	Data.setEquipped(player, item.Kind, id)
	ShopService.apply(player)
	print("[Shop] " .. player.Name .. " equipped " .. item.Name)
	return true, message
end

local function handleUnequip(player, kind)
	local ok, inventory, message = Shop.unequip(inventoryOf(player), kind)
	if not ok then
		return false, message
	end
	Data.clearEquipped(player, kind)
	ShopService.apply(player)
	return true, message
end

function ShopService.start()
	local remote = ReplicatedStorage:FindFirstChild("ShopAction")
	if not remote then
		remote = Instance.new("RemoteFunction")
		remote.Name = "ShopAction"
		remote.Parent = ReplicatedStorage
	end

	remote.OnServerInvoke = function(player, action, id)
		if action == "buy" then
			return handleBuy(player, id)
		elseif action == "equip" then
			return handleEquip(player, id)
		elseif action == "unequip" then
			return handleUnequip(player, id)
		end
		return false, "Unknown action."
	end

	local stateRemote = ReplicatedStorage:FindFirstChild("ShopState")
	if not stateRemote then
		stateRemote = Instance.new("RemoteFunction")
		stateRemote.Name = "ShopState"
		stateRemote.Parent = ReplicatedStorage
	end

	stateRemote.OnServerInvoke = function(player)
		local data = Data.get(player)
		if not data then
			return { Owned = {}, Equipped = {}, Coins = 0 }
		end
		return {
			Owned = data.Owned or {},
			Equipped = data.Equipped or {},
			Coins = data.Coins,
		}
	end

	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function()
			task.wait(0.5)
			applyWhenReady(player)
		end)
		task.spawn(applyWhenReady, player)
	end)

	local currentPlayers = Players:GetPlayers()
	for index = 1, #currentPlayers do
		local player = currentPlayers[index]
		player.CharacterAdded:Connect(function()
			task.wait(0.5)
			applyWhenReady(player)
		end)
		task.spawn(applyWhenReady, player)
	end
end

return ShopService
