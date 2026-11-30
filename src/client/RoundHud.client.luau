-- StarterPlayerScripts.RoundHud
-- Mobile-first Slime Heist HUD and touch controls.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("SlimeHeistRemotes")
local action = remotes:WaitForChild("Action")
local stateRemote = remotes:WaitForChild("State")
local gui = Instance.new("ScreenGui")
gui.Name = "SlimeHeistHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.DisplayOrder = 20
gui.Parent = player:WaitForChild("PlayerGui")

local scale = Instance.new("UIScale")
scale.Scale = math.clamp(workspace.CurrentCamera.ViewportSize.X / 430, 0.82, 1.12)
scale.Parent = gui

local function corner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 14)
    c.Parent = parent
end

local function label(parent, text, size, position, color, fontSize)
    local item = Instance.new("TextLabel")
    item.BackgroundTransparency = 1
    item.Size = size
    item.Position = position
    item.Text = text
    item.TextColor3 = color or Color3.fromRGB(43, 45, 66)
    item.Font = Enum.Font.FredokaOne
    item.TextSize = fontSize or 18
    item.TextScaled = false
    item.TextXAlignment = Enum.TextXAlignment.Left
    item.Parent = parent
    return item
end

local function button(parent, text, size, position, color)
    local item = Instance.new("TextButton")
    item.Size = size
    item.Position = position
    item.BackgroundColor3 = color
    item.BorderSizePixel = 0
    item.Text = text
    item.TextColor3 = Color3.fromRGB(43, 45, 66)
    item.Font = Enum.Font.FredokaOne
    item.TextSize = 17
    item.AutoButtonColor = true
    item.Parent = parent
    corner(item, 13)
    item.Activated:Connect(function()
        TweenService:Create(item, TweenInfo.new(0.08), {Size = size - UDim2.fromOffset(4, 3)}):Play()
        task.delay(0.09, function()
            if item.Parent then TweenService:Create(item, TweenInfo.new(0.12), {Size = size}):Play() end
        end)
    end)
    return item
end

local top = Instance.new("Frame")
top.Size = UDim2.new(1, -20, 0, 78)
top.Position = UDim2.fromOffset(10, 8)
top.BackgroundColor3 = Color3.fromRGB(43, 45, 66)
top.BackgroundTransparency = 0.05
top.BorderSizePixel = 0
top.Parent = gui
corner(top, 18)

local cash = label(top, "💵 0", UDim2.new(0.48, -8, 0, 30), UDim2.fromOffset(14, 8), Color3.fromRGB(255, 226, 122), 22)
local gems = label(top, "◆ 0", UDim2.new(0.48, -8, 0, 25), UDim2.fromOffset(14, 43), Color3.fromRGB(142, 201, 255), 17)
local income = label(top, "+0 / sec", UDim2.new(0.48, -8, 0, 28), UDim2.new(0.52, 0, 0, 12), Color3.fromRGB(123, 224, 195), 18)
local rebirth = label(top, "Rebirth 0 / 1M", UDim2.new(0.48, -8, 0, 24), UDim2.new(0.52, 0, 0, 43), Color3.fromRGB(255, 255, 255), 15)

local menu = Instance.new("Frame")
menu.BackgroundTransparency = 1
menu.Size = UDim2.new(1, -20, 0, 54)
menu.Position = UDim2.new(0, 10, 1, -64)
menu.Parent = gui

local dailyButton, dailyBadge, questButton
local buttons = {
    {"SHOP", Color3.fromRGB(255, 143, 177), "Shop"},
    {"DAILY", Color3.fromRGB(255, 226, 122), "Daily"},
    {"QUESTS", Color3.fromRGB(142, 201, 255), "Quests"},
    {"DEX", Color3.fromRGB(167, 139, 250), "Dex"},
}
local panels = {}
local function openPanel(name, titleText, bodyText)
    local panel = panels[name]
    if panel then panel.Visible = not panel.Visible return end
    panel = Instance.new("Frame")
    panel.Name = name
    panel.AnchorPoint = Vector2.new(0.5, 0.5)
    panel.Position = UDim2.fromScale(0.5, 0.5)
    panel.Size = UDim2.new(0.9, 0, 0.58, 0)
    panel.BackgroundColor3 = Color3.fromRGB(43, 45, 66)
    panel.BorderSizePixel = 0
    panel.Parent = gui
    corner(panel, 20)
    local title = label(panel, titleText, UDim2.new(1, -70, 0, 40), UDim2.fromOffset(16, 12), Color3.fromRGB(255, 226, 122), 24)
    local close = button(panel, "✕", UDim2.fromOffset(42, 38), UDim2.new(1, -54, 0, 10), Color3.fromRGB(255, 143, 177))
    close.Activated:Connect(function() panel.Visible = false end)
    local body = label(panel, bodyText, UDim2.new(1, -32, 1, -112), UDim2.fromOffset(16, 60), Color3.fromRGB(255, 255, 255), 17)
    body.TextWrapped = true
    body.TextYAlignment = Enum.TextYAlignment.Top
    panels[name] = panel
    return panel
end

for i, info in ipairs(buttons) do
    local b = button(menu, info[1], UDim2.new(0.24, -4, 1, 0), UDim2.new((i - 1) * 0.25, 0, 0, 0), info[2])
    if info[3] == "Daily" then
        dailyButton = b
    elseif info[3] == "Quests" then
        questButton = b
        dailyBadge = Instance.new("Frame")
        dailyBadge.Name = "RedDot"
        dailyBadge.Size = UDim2.fromOffset(10, 10)
        dailyBadge.Position = UDim2.new(1, -8, 0, -3)
        dailyBadge.BackgroundColor3 = Color3.fromRGB(255, 70, 90)
        dailyBadge.BorderSizePixel = 0
        dailyBadge.Parent = b
        corner(dailyBadge, 10)
    end
    b.Activated:Connect(function()
        if info[3] == "Daily" then
            openPanel("Daily", "DAILY REWARD", "Claim your 7-day streak reward.\nA grace day protects one missed login each week.\n\nDay 1: Cash\nDay 2: Luck Potion\nDay 3: Gems\nDay 4: Cash\nDay 5: Rare Egg\nDay 6: Gems\nDay 7: Epic Egg")
            if not panels.Daily:FindFirstChild("ClaimReward") then
                local claim = button(panels.Daily, "CLAIM REWARD", UDim2.new(1, -32, 0, 48), UDim2.new(0, 16, 1, -60), Color3.fromRGB(123, 224, 195))
                claim.Name = "ClaimReward"
                TweenService:Create(claim, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Size = UDim2.new(1, -24, 0, 54)}):Play()
                claim.Activated:Connect(function() action:FireServer("ClaimDaily") claim.Text = "CLAIMED" claim.Active = false end)
            end
        elseif info[3] == "Shop" then
            openPanel("Shop", "SLIME SHOP", "Slimes appear on the centre conveyor every 4 seconds.\nTap a slime's prompt to buy it.\n\nCosmetics, game passes and Robux products are being connected after Creator Hub IDs are added.")
        elseif info[3] == "Quests" then
            openPanel("Quests", "DAILY QUESTS", "Daily quests reset at 00:00 UTC.\nBuy slimes, collect Cash, steal or defend, play, and own Rare+ slimes.\nQuest tracking and the chest reward are not active yet.")
        else
            openPanel("Dex", "SLIMEDEX", "Discover every slime and mutation.\nNormal, Golden, Diamond and Rainbow variants are recorded when you buy a slime.\nCollection rewards unlock at 10%, 25%, 50% and 100%.")
        end
    end)
end

local lock = button(gui, "🔒 LOCK", UDim2.fromOffset(104, 42), UDim2.new(1, -114, 0, 98), Color3.fromRGB(167, 139, 250))
lock.Activated:Connect(function() action:FireServer("BaseLock") end)
local rebirthButton = button(gui, "REBIRTH", UDim2.fromOffset(104, 42), UDim2.new(1, -114, 0, 146), Color3.fromRGB(255, 226, 122))
rebirthButton.Activated:Connect(function() action:FireServer("Rebirth") end)
local padsButton = button(gui, "+ PAD", UDim2.fromOffset(104, 42), UDim2.new(1, -114, 0, 194), Color3.fromRGB(123, 224, 195))
padsButton.Activated:Connect(function() action:FireServer("UpgradePads") end)
local invite = button(gui, "INVITE", UDim2.fromOffset(104, 42), UDim2.new(1, -114, 0, 242), Color3.fromRGB(142, 201, 255))
invite.Activated:Connect(function() action:FireServer("Invite") end)
local luckButton = button(gui, "LUCK +", UDim2.fromOffset(104, 42), UDim2.new(1, -114, 0, 290), Color3.fromRGB(255, 143, 177))
luckButton.Activated:Connect(function() action:FireServer("UpgradeLuck") end)
local boardButton = button(gui, "BOARDS", UDim2.fromOffset(104, 42), UDim2.new(1, -114, 0, 338), Color3.fromRGB(142, 201, 255))
boardButton.Activated:Connect(function() openPanel("Boards", "LEADERBOARDS", "Daily Cash Earned and All-time Rebirths will appear here. Board rewards and live rankings are not active in this build.") end)
local settingsButton = button(gui, "SETTINGS", UDim2.fromOffset(104, 42), UDim2.new(1, -114, 0, 386), Color3.fromRGB(167, 139, 250))
settingsButton.Activated:Connect(function()
    local panel = openPanel("Settings", "SETTINGS", "Choose the performance and audio settings for this device.")
    if not panel:FindFirstChild("LowGraphics") then
        local low = button(panel, "LOW GRAPHICS: OFF", UDim2.new(1, -32, 0, 44), UDim2.fromOffset(16, 112), Color3.fromRGB(123, 224, 195))
        low.Name = "LowGraphics"
        local enabled = false
        low.Activated:Connect(function()
            enabled = not enabled
            low.Text = enabled and "LOW GRAPHICS: ON" or "LOW GRAPHICS: OFF"
            game:GetService("Lighting").GlobalShadows = not enabled
            game:GetService("Lighting").Brightness = enabled and 1.3 or 2
        end)
        local music = button(panel, "MUSIC: ON", UDim2.new(1, -32, 0, 44), UDim2.fromOffset(16, 164), Color3.fromRGB(142, 201, 255))
        music.Activated:Connect(function() music.Text = music.Text == "MUSIC: ON" and "MUSIC: OFF" or "MUSIC: ON" end)
        local sfx = button(panel, "SFX: ON", UDim2.new(1, -32, 0, 44), UDim2.fromOffset(16, 216), Color3.fromRGB(255, 143, 177))
        sfx.Activated:Connect(function() sfx.Text = sfx.Text == "SFX: ON" and "SFX: OFF" or "SFX: ON" end)
    end
end)

local tutorial = label(gui, "WELCOME! Buy a slime from the conveyor →", UDim2.new(0.7, 0, 0, 42), UDim2.new(0, 12, 0, 96), Color3.fromRGB(43, 45, 66), 17)
tutorial.BackgroundColor3 = Color3.fromRGB(255, 226, 122)
tutorial.BackgroundTransparency = 0
tutorial.TextWrapped = true
corner(tutorial, 12)

local dailyAutoShown = false
local function compactNumber(value)
    local suffix = {"", "K", "M", "B", "T", "Qa"}
    local index = 1
    while value >= 1000 and index < #suffix do value /= 1000 index += 1 end
    if index == 1 then return tostring(math.floor(value)) end
    return string.format("%.1f%s", value, suffix[index])
end
local function refresh()
    local ok, state = pcall(function() return stateRemote:InvokeServer() end)
    if not ok or type(state) ~= "table" then return end
    cash.Text = "💵 " .. compactNumber(state.Cash or 0)
    gems.Text = "◆ " .. compactNumber(state.Gems or 0)
    income.Text = "+" .. compactNumber(state.Income or 0) .. " / sec"
    rebirth.Text = "Rebirth " .. tostring(state.Rebirths or 0) .. " / 1M"
    if state.OfflineCash and state.OfflineCash > 0 and not panels.Offline then
        openPanel("Offline", "WELCOME BACK!", "Your slimes earned $" .. tostring(state.OfflineCash) .. " while you were away.")
    end
    if state.Tutorial then
        if state.Tutorial.Complete then
            tutorial.Visible = false
        elseif state.Tutorial.Step == 1 then
            tutorial.Text = "STEP 1: Walk onto your slime's Cash pile to collect!"
        elseif state.Tutorial.Step == 2 then
            tutorial.Text = "STEP 2: Buy your second slime from the conveyor!"
        elseif state.Tutorial.Step >= 3 then
            tutorial.Text = "STEP 3: Open DAILY QUESTS to see your tasks!"
            if not dailyAutoShown then dailyAutoShown = true questButton:Activate() end
        end
    end
    if dailyBadge then dailyBadge.Visible = not state.DailyClaimed end
    local claimButton = panels.Daily and panels.Daily:FindFirstChild("ClaimReward")
    if claimButton and state.DailyClaimed then claimButton.Text = "CLAIMED" claimButton.Active = false end
end

task.spawn(function()
    while gui.Parent do
        refresh()
        task.wait(3)
    end
end)

local stats = player:WaitForChild("leaderstats", 20)
if stats then
    for _, stat in ipairs({"Cash", "Gems"}) do
        local value = stats:FindFirstChild(stat)
        if value then value:GetPropertyChangedSignal("Value"):Connect(refresh) end
    end
end

