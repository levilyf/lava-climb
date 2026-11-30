-- StarterPlayerScripts.Shop
-- Mobile shop screen. Server owns prices, coins, and ownership.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shop = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Shop"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local actionRemote = ReplicatedStorage:WaitForChild("ShopAction")
local stateRemote = ReplicatedStorage:WaitForChild("ShopState")

local gui = Instance.new("ScreenGui")
gui.Name = "ShopGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10
gui.Parent = playerGui

local openButton = Instance.new("TextButton")
openButton.Name = "Open"
openButton.AnchorPoint = Vector2.new(0, 0)
openButton.Position = UDim2.new(0, 10, 0, 112)
openButton.Size = UDim2.fromOffset(96, 40)
openButton.BackgroundColor3 = Color3.fromRGB(40, 120, 220)
openButton.BorderSizePixel = 0
openButton.Font = Enum.Font.GothamBold
openButton.TextColor3 = Color3.fromRGB(255, 255, 255)
openButton.TextSize = 18
openButton.Text = "SHOP"
openButton.Parent = gui

local openCorner = Instance.new("UICorner")
openCorner.CornerRadius = UDim.new(0, 12)
openCorner.Parent = openButton

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.new(0.92, 0, 0.78, 0)
panel.BackgroundColor3 = Color3.fromRGB(18, 20, 30)
panel.BorderSizePixel = 0
panel.Visible = false
panel.Parent = gui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 16)
panelCorner.Parent = panel

local title = Instance.new("TextLabel")
title.Name = "Title"
title.Position = UDim2.new(0, 12, 0, 8)
title.Size = UDim2.new(1, -110, 0, 32)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextSize = 20
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "SHOP"
title.Parent = panel

local closeButton = Instance.new("TextButton")
closeButton.Name = "Close"
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.new(1, -10, 0, 8)
closeButton.Size = UDim2.fromOffset(76, 32)
closeButton.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
closeButton.BorderSizePixel = 0
closeButton.Font = Enum.Font.GothamBold
closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
closeButton.TextSize = 16
closeButton.Text = "CLOSE"
closeButton.Parent = panel

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 10)
closeCorner.Parent = closeButton

local coinLabel = Instance.new("TextLabel")
coinLabel.Name = "Coins"
coinLabel.Position = UDim2.new(0, 12, 0, 42)
coinLabel.Size = UDim2.new(1, -24, 0, 26)
coinLabel.BackgroundTransparency = 1
coinLabel.Font = Enum.Font.GothamBold
coinLabel.TextColor3 = Color3.fromRGB(255, 215, 90)
coinLabel.TextSize = 17
coinLabel.TextXAlignment = Enum.TextXAlignment.Left
coinLabel.Text = "Coins 0"
coinLabel.Parent = panel

local scroll = Instance.new("ScrollingFrame")
scroll.Name = "List"
scroll.Position = UDim2.new(0, 8, 0, 74)
scroll.Size = UDim2.new(1, -16, 1, -82)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.CanvasSize = UDim2.new()
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.ScrollBarThickness = 4
scroll.Parent = panel

local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 8)
layout.Parent = scroll

local state = { Owned = {}, Equipped = {}, Coins = 0 }
local rows = {}

local function setPanel(open)
	panel.Visible = open
	if open then
		TweenService:Create(panel, TweenInfo.new(0.2), { Size = UDim2.new(0.92, 0, 0.78, 0) }):Play()
	end
end

local function statusLabel(text, color)
	local notice = panel:FindFirstChild("Notice")
	if not notice then
		notice = Instance.new("TextLabel")
		notice.Name = "Notice"
		notice.AnchorPoint = Vector2.new(0.5, 1)
		notice.Position = UDim2.new(0.5, 0, 1, -8)
		notice.Size = UDim2.new(0.96, 0, 0, 30)
		notice.BackgroundTransparency = 1
		notice.Font = Enum.Font.GothamBold
		notice.TextSize = 15
		notice.TextWrapped = true
		notice.Parent = panel
	end
	notice.TextColor3 = color
	notice.Text = text
end

local function refresh()
	for index = 1, #rows do
		rows[index]:Destroy()
	end
	rows = {}

	coinLabel.Text = "Coins " .. state.Coins

	for index = 1, #Shop.Catalog do
		local item = Shop.Catalog[index]
		local owned = state.Owned[item.Id] == true
		local equipped = state.Equipped[item.Kind] == item.Id

		local row = Instance.new("Frame")
		row.Name = item.Id
		row.LayoutOrder = index
		row.Size = UDim2.new(1, -4, 0, 64)
		row.BackgroundColor3 = equipped and Color3.fromRGB(35, 95, 60) or Color3.fromRGB(35, 38, 55)
		row.BorderSizePixel = 0
		row.Parent = scroll
		rows[#rows + 1] = row

		local rowCorner = Instance.new("UICorner")
		rowCorner.CornerRadius = UDim.new(0, 12)
		rowCorner.Parent = row

		local nameLabel = Instance.new("TextLabel")
		nameLabel.Position = UDim2.new(0, 12, 0, 4)
		nameLabel.Size = UDim2.new(1, -140, 0, 24)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Font = Enum.Font.GothamBold
		nameLabel.TextColor3 = Color3.fromRGB(item.R, item.G, item.B)
		nameLabel.TextSize = 16
		nameLabel.TextXAlignment = Enum.TextXAlignment.Left
		nameLabel.Text = item.Name
		nameLabel.Parent = row

		local infoLabel = Instance.new("TextLabel")
		infoLabel.Position = UDim2.new(0, 12, 0, 30)
		infoLabel.Size = UDim2.new(1, -140, 0, 22)
		infoLabel.BackgroundTransparency = 1
		infoLabel.Font = Enum.Font.Gotham
		infoLabel.TextColor3 = Color3.fromRGB(190, 190, 205)
		infoLabel.TextSize = 13
		infoLabel.TextXAlignment = Enum.TextXAlignment.Left
		infoLabel.Text = item.Rarity .. " • " .. item.Kind
		infoLabel.Parent = row

		local action = Instance.new("TextButton")
		action.AnchorPoint = Vector2.new(1, 0.5)
		action.Position = UDim2.new(1, -10, 0.5, 0)
		action.Size = UDim2.fromOffset(112, 40)
		action.BorderSizePixel = 0
		action.Font = Enum.Font.GothamBold
		action.TextSize = 15
		action.TextColor3 = Color3.fromRGB(255, 255, 255)
		action.Parent = row

		local actionCorner = Instance.new("UICorner")
		actionCorner.CornerRadius = UDim.new(0, 10)
		actionCorner.Parent = action

		if equipped then
			action.Text = "UNEQUIP"
			action.BackgroundColor3 = Color3.fromRGB(150, 60, 60)
			action.Activated:Connect(function()
				local ok, message = actionRemote:InvokeServer("unequip", item.Kind)
				statusLabel(message, ok and Color3.fromRGB(140, 255, 150) or Color3.fromRGB(255, 130, 130))
				state = stateRemote:InvokeServer()
				refresh()
			end)
		elseif owned then
			action.Text = "EQUIP"
			action.BackgroundColor3 = Color3.fromRGB(50, 140, 90)
			action.Activated:Connect(function()
				local ok, message = actionRemote:InvokeServer("equip", item.Id)
				statusLabel(message, ok and Color3.fromRGB(140, 255, 150) or Color3.fromRGB(255, 130, 130))
				state = stateRemote:InvokeServer()
				refresh()
			end)
		else
			action.Text = item.Price .. " coins"
			action.BackgroundColor3 = Color3.fromRGB(45, 100, 200)
			action.Activated:Connect(function()
				local ok, message = actionRemote:InvokeServer("buy", item.Id)
				statusLabel(message, ok and Color3.fromRGB(140, 255, 150) or Color3.fromRGB(255, 130, 130))
				state = stateRemote:InvokeServer()
				refresh()
			end)
		end
	end
end

openButton.Activated:Connect(function()
	state = stateRemote:InvokeServer()
	refresh()
	setPanel(true)
end)

closeButton.Activated:Connect(function()
	setPanel(false)
end)
