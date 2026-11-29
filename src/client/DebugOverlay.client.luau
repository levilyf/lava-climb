-- StarterPlayerScripts.DebugOverlay
-- Small "DBG" button in the top-right corner. Tap it to open a panel with:
--   * the build stamp (so you know which version you are playing)
--   * client errors/warnings and server errors/warnings (from ErrorRelay)
-- Take a screenshot of the panel and send it to the agent.
local Players = game:GetService("Players")
local LogService = game:GetService("LogService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
if not Config.Debug then
	return
end
local BuildInfo = require(Shared:WaitForChild("BuildInfo"))

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "DebugOverlay"
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local toggle = Instance.new("TextButton")
toggle.Name = "Toggle"
toggle.Size = UDim2.fromOffset(78, 28)
toggle.Position = UDim2.new(1, -86, 0, 6)
toggle.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
toggle.BackgroundTransparency = 0.25
toggle.TextColor3 = Color3.fromRGB(255, 255, 255)
toggle.Font = Enum.Font.Code
toggle.TextSize = 14
toggle.Text = "DBG 0"
toggle.Parent = gui

local panel = Instance.new("ScrollingFrame")
panel.Name = "Panel"
panel.Size = UDim2.new(1, -20, 0.45, 0)
panel.Position = UDim2.fromOffset(10, 40)
panel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
panel.BackgroundTransparency = 0.3
panel.BorderSizePixel = 0
panel.CanvasSize = UDim2.new()
panel.AutomaticCanvasSize = Enum.AutomaticSize.Y
panel.ScrollBarThickness = 4
panel.Visible = false
panel.Parent = gui

local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = panel

local labels = {}
local errorCount = 0
local order = 0

local function addLine(text, color)
	order += 1
	local label = Instance.new("TextLabel")
	label.LayoutOrder = order
	label.Size = UDim2.new(1, -8, 0, 0)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.BackgroundTransparency = 1
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.Font = Enum.Font.Code
	label.TextSize = 13
	label.TextColor3 = color
	label.Text = text
	label.Parent = panel
	table.insert(labels, label)
	if #labels > 40 then
		table.remove(labels, 1):Destroy()
	end
end

local RED = Color3.fromRGB(255, 120, 120)
local YELLOW = Color3.fromRGB(255, 220, 120)
local WHITE = Color3.fromRGB(230, 230, 230)

addLine(`{Config.GameName} | build {BuildInfo.Stamp}`, WHITE)

local statusColor = {
	InRound = Color3.fromRGB(130, 255, 150),
	Intermission = Color3.fromRGB(130, 255, 150),
	Starting = YELLOW,
	Ended = YELLOW,
	Error = RED,
}

local function showStatus()
	local state = workspace:GetAttribute("State")
	local roundNumber = workspace:GetAttribute("RoundNumber") or 0
	local timeLeft = workspace:GetAttribute("TimeLeft") or 0
	if player:GetAttribute("SaveBlocked") then
		addLine("[Data] Save blocked: DataStore unreachable", RED)
	end
	if not state then
		addLine("[Rounds] Waiting for server state", YELLOW)
		return
	end
	addLine(`[Rounds] {state} | round {roundNumber} | {timeLeft}s`, statusColor[state] or YELLOW)
end

showStatus()
workspace:GetAttributeChangedSignal("State"):Connect(showStatus)
workspace:GetAttributeChangedSignal("TimeLeft"):Connect(showStatus)
workspace:GetAttributeChangedSignal("RoundNumber"):Connect(showStatus)

local function record(text, isError)
	if isError then
		errorCount += 1
		toggle.Text = `DBG {errorCount}`
	end
	addLine(text, if isError then RED else YELLOW)
end

LogService.MessageOut:Connect(function(message, messageType)
	if messageType == Enum.MessageType.MessageError then
		record("[CLIENT ERROR] " .. message, true)
	elseif messageType == Enum.MessageType.MessageWarning then
		record("[CLIENT WARN] " .. message, false)
	end
end)

task.spawn(function()
	local remote = ReplicatedStorage:WaitForChild("DebugLog", 15)
	if remote then
		remote.OnClientEvent:Connect(function(text, isError)
			record(text, isError)
		end)
	end
end)

toggle.Activated:Connect(function()
	panel.Visible = not panel.Visible
end)
