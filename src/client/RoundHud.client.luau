-- StarterPlayerScripts.RoundHud
-- Mobile-first round timer, mutation, and result banners.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Mutations = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mutations"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local gui = Instance.new("ScreenGui")
gui.Name = "RoundHud"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local label = Instance.new("TextLabel")
label.Name = "RoundInfo"
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.new(0.5, 0, 0, 12)
label.Size = UDim2.new(0.82, 0, 0, 56)
label.BackgroundColor3 = Color3.fromRGB(20, 24, 38)
label.BackgroundTransparency = 0.15
label.BorderSizePixel = 0
label.Font = Enum.Font.GothamBold
label.TextColor3 = Color3.fromRGB(255, 255, 255)
label.TextScaled = true
label.TextWrapped = true
label.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = label

local constraint = Instance.new("UITextSizeConstraint")
constraint.MinTextSize = 14
constraint.MaxTextSize = 24
constraint.Parent = label

local coinLabel = Instance.new("TextLabel")
coinLabel.Name = "Coins"
coinLabel.AnchorPoint = Vector2.new(0, 0)
coinLabel.Position = UDim2.new(0, 10, 0, 74)
coinLabel.Size = UDim2.new(0, 116, 0, 32)
coinLabel.BackgroundColor3 = Color3.fromRGB(20, 24, 38)
coinLabel.BackgroundTransparency = 0.15
coinLabel.BorderSizePixel = 0
coinLabel.Font = Enum.Font.GothamBold
coinLabel.TextColor3 = Color3.fromRGB(255, 215, 90)
coinLabel.Text = "Coins 0"
coinLabel.TextSize = 18
coinLabel.Parent = gui

local coinCorner = Instance.new("UICorner")
coinCorner.CornerRadius = UDim.new(0, 12)
coinCorner.Parent = coinLabel

local banner = Instance.new("TextLabel")
banner.Name = "MutationBanner"
banner.AnchorPoint = Vector2.new(0.5, 0.5)
banner.Position = UDim2.new(0.5, 0, 0.42, 0)
banner.Size = UDim2.new(0.86, 0, 0, 92)
banner.BackgroundColor3 = Color3.fromRGB(120, 50, 200)
banner.BackgroundTransparency = 1
banner.BorderSizePixel = 0
banner.Font = Enum.Font.GothamBold
banner.TextColor3 = Color3.fromRGB(255, 255, 255)
banner.TextScaled = true
banner.TextWrapped = true
banner.TextTransparency = 1
banner.Text = ""
banner.Parent = gui

local bannerCorner = Instance.new("UICorner")
bannerCorner.CornerRadius = UDim.new(0, 14)
bannerCorner.Parent = banner

local bannerConstraint = Instance.new("UITextSizeConstraint")
bannerConstraint.MinTextSize = 16
bannerConstraint.MaxTextSize = 34
bannerConstraint.Parent = banner

local function updateRound()
	local state = Workspace:GetAttribute("State") or "Intermission"
	local timeLeft = Workspace:GetAttribute("TimeLeft") or 0
	local roundNumber = Workspace:GetAttribute("RoundNumber") or 0
	local mutation = Workspace:GetAttribute("Mutation") or "Normal"
	local result = Workspace:GetAttribute("ResultText") or ""

	if state == "Ended" then
		label.Text = `{result}\nNext round in {timeLeft}s`
	elseif state == "Intermission" then
		label.Text = `Next tower in {timeLeft}s`
	elseif state == "Starting" then
		label.Text = `Round {roundNumber} starts in {timeLeft}s`
	else
		label.Text = `Round {roundNumber}  •  {mutation}\nLava rising: {timeLeft}s`
	end
end

local coinBound = false

local function updateCoins()
	local stats = player:FindFirstChild("leaderstats")
	local coins = stats and stats:FindFirstChild("Coins")
	coinLabel.Text = "Coins " .. (coins and coins.Value or 0)
end

local function bindCoins()
	if coinBound then
		return
	end
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		return
	end
	local coins = stats:FindFirstChild("Coins")
	if not coins then
		return
	end
	coinBound = true
	coins:GetPropertyChangedSignal("Value"):Connect(updateCoins)
	updateCoins()
end

player.ChildAdded:Connect(function(child)
	if child.Name == "leaderstats" then
		child.ChildAdded:Connect(bindCoins)
		bindCoins()
	end
end)

local stats = player:FindFirstChild("leaderstats")
if stats then
	stats.ChildAdded:Connect(bindCoins)
end

for _, attribute in { "State", "TimeLeft", "RoundNumber", "Mutation", "ResultText" } do
	Workspace:GetAttributeChangedSignal(attribute):Connect(updateRound)
end

local function showBanner(mutation)
	if mutation == "Normal" or mutation == "" then
		return
	end
	local info = Mutations.get(mutation)
	if not info then
		return
	end
	banner.Text = "MUTATION\n" .. info.Name .. "\n" .. info.Desc
	banner.BackgroundTransparency = 0.1
	banner.TextTransparency = 0
	banner.Position = UDim2.new(0.5, 0, 0.42, 30)

	TweenService:Create(banner, TweenInfo.new(0.35, Enum.EasingStyle.Back), {
		Position = UDim2.new(0.5, 0, 0.42, 0),
	}):Play()

	task.delay(3, function()
		TweenService:Create(banner, TweenInfo.new(0.4), {
			BackgroundTransparency = 1,
			TextTransparency = 1,
		}):Play()
	end)
end

Workspace:GetAttributeChangedSignal("Mutation"):Connect(function()
	showBanner(Workspace:GetAttribute("Mutation") or "Normal")
end)

bindCoins()
updateRound()
showBanner(Workspace:GetAttribute("Mutation") or "Normal")
