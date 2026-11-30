-- ServerScriptService.Main
-- Server-authoritative Slime Heist loop: bases, conveyor, buying, income, collecting, theft and defense.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")
local SocialService = game:GetService("SocialService")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(script.Parent.Data)
local MapBuilder = require(script.Parent.Tower)


local remotes = ReplicatedStorage:FindFirstChild("SlimeHeistRemotes") or Instance.new("Folder")
remotes.Name = "SlimeHeistRemotes"
remotes.Parent = ReplicatedStorage
local action = remotes:FindFirstChild("Action") or Instance.new("RemoteEvent")
action.Name = "Action"
action.Parent = remotes
local stateRemote = remotes:FindFirstChild("State") or Instance.new("RemoteFunction")
stateRemote.Name = "State"
stateRemote.Parent = remotes

local map = MapBuilder.build()
local bases, playerBase, slimeById = map.Bases, {}, {}
local runtimeSlimes = {}
local lastAction, bonkReady, lockReady, stealState = {}, {}, {}, {}
local rng = Random.new()
local function now() return os.time() end
local function dayNumber() return math.floor(now() / 86400) end

Lighting.Technology = Enum.Technology.Future
Lighting.ClockTime = Config.LIGHTING.CLOCK_TIME
Lighting.Brightness = Config.LIGHTING.BRIGHTNESS
local atmosphere = Instance.new("Atmosphere")
atmosphere.Density = Config.LIGHTING.ATMOSPHERE_DENSITY
atmosphere.Parent = Lighting
local bloom = Instance.new("BloomEffect")
bloom.Intensity = Config.LIGHTING.BLOOM_INTENSITY
bloom.Parent = Lighting
local correction = Instance.new("ColorCorrectionEffect")
correction.Saturation = Config.LIGHTING.SATURATION
correction.Parent = Lighting
local rays = Instance.new("SunRaysEffect")
rays.Intensity = Config.LIGHTING.SUN_RAYS_INTENSITY
rays.Parent = Lighting

local function makeValue(parent, className, name, value)
    local item = Instance.new(className)
    item.Name = name
    item.Value = value
    item.Parent = parent
    return item
end

local function statsFor(player, profile)
    local folder = player:FindFirstChild("leaderstats") or Instance.new("Folder")
    folder.Name = "leaderstats"
    folder.Parent = player
    local cash = folder:FindFirstChild("Cash") or makeValue(folder, "IntValue", "Cash", 0)
    local gems = folder:FindFirstChild("Gems") or makeValue(folder, "IntValue", "Gems", 0)
    cash.Value, gems.Value = profile.Cash, profile.Gems
    if player:GetAttribute("IncomePerSecond") == nil then player:SetAttribute("IncomePerSecond", 0) end
    player:SetAttribute("Rebirths", profile.Rebirths)
end

local function updateStats(player)
    local profile = Data.get(player)
    local stats = player:FindFirstChild("leaderstats")
    if profile and stats then
        stats.Cash.Value, stats.Gems.Value = profile.Cash, profile.Gems
        player:SetAttribute("Rebirths", profile.Rebirths)
    end
end

local function baseFor(player) return playerBase[player] end
local function freePad(base, profile)
    for _, pad in ipairs(base.Pads:GetChildren()) do
        local index = pad:GetAttribute("PadIndex")
        if index <= profile.Pads and not pad:GetAttribute("Occupied") then return pad end
    end
    return nil
end

local function rarityFor()
    -- Conveyor odds are shared by the server, so combine active players' luck fairly.
    local players = Players:GetPlayers()
    local luckLevel, rebirthLevel = 0, 0
    local count = 0
    for _, player in ipairs(players) do
        local profile = Data.get(player)
        if profile then
            count += 1
            luckLevel += math.max(0, profile.BeltLuck or 0)
            rebirthLevel += math.max(0, profile.Rebirths or 0) * Config.REBIRTH.ODDS_SHIFT_PER_REBIRTH / Config.BELT_LUCK.ODDS_PER_LEVEL
            if profile.Passes and profile.Passes.LuckyBelt then luckLevel += 3.2 end
            if profile.Boosts and (profile.Boosts.LuckUntil or 0) > now() then luckLevel += 5 end
        end
    end
    local averageLuck = count > 0 and luckLevel / count or 0
    local averageRebirthShift = count > 0 and (rebirthLevel / count) * Config.BELT_LUCK.ODDS_PER_LEVEL or 0
    local shift = averageLuck * Config.BELT_LUCK.ODDS_PER_LEVEL + averageRebirthShift
    local weights, total = {}, 0
    for i, rarity in ipairs(Config.RARITIES) do
        local weight = rarity.Weight
        if i >= 3 then weight *= (1 + shift * (i - 2)) else weight *= math.max(0.2, 1 - shift * 0.35) end
        weights[i] = weight
        total += weight
    end
    local roll, cursor = rng:NextNumber(0, total), 0
    for i, rarity in ipairs(Config.RARITIES) do
        cursor += weights[i]
        if roll <= cursor then return rarity, i end
    end
    return Config.RARITIES[1], 1
end

local function mutationFor()
    local roll = rng:NextNumber(0, 100)
    local cursor = 0
    for _, mutation in ipairs(Config.MUTATIONS) do
        cursor += mutation.Chance
        if roll <= cursor then return mutation end
    end
    return Config.MUTATIONS[#Config.MUTATIONS]
end

local function makeSlime(parent, rarity, mutation)
    local model = Instance.new("Model")
    model.Name = "Slime"
    local body = Instance.new("Part")
    body.Name = "Body"
    body.Shape = Enum.PartType.Ball
    body.Size = Vector3.new(4, 3.2, 4)
    body.Anchored = true
    body.CanCollide = false
    body.Material = mutation.Name == "Diamond" and Enum.Material.Glass or (mutation.Name == "Golden" and Enum.Material.Neon or Enum.Material.SmoothPlastic)
    body.Color = mutation.Name == "Normal" and rarity.Color or mutation.Color
    body.Transparency = 0.08
    body.Parent = model
    model.PrimaryPart = body
    for _, eyeX in ipairs({-0.65, 0.65}) do
        local eye = Instance.new("Part")
        eye.Name = "Eye"
        eye.Shape = Enum.PartType.Ball
        eye.Size = Vector3.new(0.42, 0.5, 0.2)
        eye.Color = Config.PALETTE.DARK
        eye.Material = Enum.Material.SmoothPlastic
        eye.Anchored = false
        eye.CanCollide = false
        eye.CFrame = body.CFrame * CFrame.new(eyeX, 0.35, -1.88)
        eye.Parent = model
        local weld = Instance.new("WeldConstraint")
        weld.Part0, weld.Part1 = body, eye
        weld.Parent = body
    end
    local light = Instance.new("PointLight")
    light.Color = body.Color
    light.Range = rarity.Name == "Common" and 5 or 10
    light.Brightness = rarity.Name == "Mythic" and 2.5 or 0.7
    light.Parent = body
    if rarity.Name == "Legendary" or rarity.Name == "Mythic" then
        local beam = Instance.new("Part")
        beam.Name = "RarityBeam"
        beam.Anchored = false
        beam.CanCollide = false
        beam.Material = Enum.Material.Neon
        beam.Color = body.Color
        beam.Transparency = 0.55
        beam.Size = Vector3.new(0.5, 26, 0.5)
        beam.Parent = model
        beam.CFrame = body.CFrame * CFrame.new(0, 13, 0)
        local beamWeld = Instance.new("WeldConstraint")
        beamWeld.Part0, beamWeld.Part1 = body, beam
        beamWeld.Parent = body
    end
    model.Parent = parent
    if mutation.Name == "Rainbow" then
        task.spawn(function()
            while model.Parent and body.Parent do
                body.Color = Color3.fromHSV((os.clock() % 5) / 5, 0.78, 1)
                task.wait(0.12)
            end
        end)
    end
    model:SetAttribute("Rarity", rarity.Name)
    model:SetAttribute("Mutation", mutation.Name)
    model:SetAttribute("Income", rarity.Income * mutation.Multiplier)
    return model
end

local function formatNumber(n)
    local suffixes = {"", "K", "M", "B", "T", "Qa"}
    local value, index = n, 1
    while value >= 1000 and index < #suffixes do value, index = value / 1000, index + 1 end
    if index == 1 then return tostring(math.floor(value)) end
    return string.format("%.1f%s", value, suffixes[index])
end

local function recalcIncome(player)
    local profile = Data.get(player)
    if not profile then return end
    profile.Passes = type(profile.Passes) == "table" and profile.Passes or {}
    local total = 0
    for _, slime in pairs(runtimeSlimes[player] or {}) do
        if slime.State == "Placed" then total += slime.Income or 0 end
    end
    local friends = 0
    for _, other in ipairs(Players:GetPlayers()) do
        if other ~= player then
            local ok, isFriend = pcall(function() return player:IsFriendsWith(other.UserId) end)
            if ok and isFriend then friends += 1 end
        end
    end
    local socialBonus = math.min(Config.SOCIAL.MAX_FRIEND_BONUS, friends * Config.SOCIAL.INCOME_PER_FRIEND)
    local multiplier = 1 + profile.Rebirths * Config.REBIRTH.INCOME_BONUS
    if profile.Passes.DoubleCash then multiplier *= 2 end
    if profile.Passes.VIP then multiplier *= 1.15 end
    if profile.Boosts and (profile.Boosts.DoubleCashUntil or 0) > now() then multiplier *= 2 end
    player:SetAttribute("IncomePerSecond", math.floor(total * multiplier * (1 + socialBonus)))
end

local function moveSlime(model, target, seconds)
    if not model or not model.PrimaryPart then return end
    local body = model.PrimaryPart
    local targetCF = CFrame.new(target + Vector3.new(0, 2.3, 0))
    local tween = TweenService:Create(body, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {CFrame = targetCF})
    tween:Play()
    tween.Completed:Wait()
end

local function attachStealPrompt(model, slimeId)
    local slimeData = slimeById[slimeId]
    local rarityIndex = 1
    for i, rarity in ipairs(Config.RARITIES) do if slimeData and rarity.Name == slimeData.Rarity then rarityIndex = i end end
    if rarityIndex < Config.STEAL.MIN_RARITY_INDEX then return end
    local prompt = Instance.new("ProximityPrompt")
    prompt.Name = "StealPrompt"
    prompt.ActionText = "Steal"
    prompt.ObjectText = model:GetAttribute("Rarity") .. " Slime"
    prompt.HoldDuration = Config.STEAL.PROMPT_HOLD_SECONDS
    prompt.MaxActivationDistance = 10
    prompt.RequiresLineOfSight = false
    prompt.Parent = model.PrimaryPart
    prompt.Triggered:Connect(function(thief)
        local slime = slimeById[slimeId]
        if not slime or slime.Owner == thief or slime.State ~= "Placed" or not model.PrimaryPart then return end
        local thiefRoot = thief.Character and thief.Character:FindFirstChild("HumanoidRootPart")
        if not thiefRoot or (thiefRoot.Position - model.PrimaryPart.Position).Magnitude > 10 then return end
        local owner, ownerBase = slime.Owner, baseFor(slime.Owner)
        local profile = Data.get(thief)
        local ownerProfile = Data.get(owner)
        if not profile or not ownerProfile or not ownerBase then return end
        if now() - (ownerProfile.Stats.FirstJoin or now()) < Config.STEAL.PROTECTION_SECONDS then return end
        if ownerBase.LockedUntil > now() then return end
        local rarityIndex = 1
        for i, rarity in ipairs(Config.RARITIES) do if rarity.Name == slime.Rarity then rarityIndex = i end end
        if rarityIndex < Config.STEAL.MIN_RARITY_INDEX then return end
        if stealState[thief] then return end
        local thiefBase = baseFor(thief)
        if not thiefBase then return end
        slime.State = "Carried"
        slimeById[slimeId] = slime
        thiefRoot = thief.Character and thief.Character:FindFirstChild("HumanoidRootPart")
        if not thiefRoot then slime.State = "Placed" return end
        model.Parent = workspace
        model:PivotTo(thiefRoot.CFrame * CFrame.new(0, 4, -3))
        local weld = Instance.new("WeldConstraint")
        weld.Part0, weld.Part1 = thiefRoot, model.PrimaryPart
        weld.Parent = model.PrimaryPart
        stealState[thief] = { Slime = slime, Owner = owner, Started = now(), Weld = weld }
        recalcIncome(owner)
        task.delay(Config.STEAL.ESCAPE_SECONDS, function()
            local state = stealState[thief]
            if state and state.Slime.Id == slimeId then
                if state.Weld then state.Weld:Destroy() end
                model.Parent = ownerBase.Pads
                model:PivotTo(slime.Pad.CFrame * CFrame.new(0, 3, 0))
                slime.State = "Placed"
                stealState[thief] = nil
            end
        end)
    end)
end

local addCollectPile

local function placeOwnedSlime(player, slimeData, pad, sourcePosition)
    pad:SetAttribute("Occupied", true)
    pad.Transparency = 0.15
    local rarity
    for _, item in ipairs(Config.RARITIES) do if item.Name == slimeData.Rarity then rarity = item break end end
    local mutation
    for _, item in ipairs(Config.MUTATIONS) do if item.Name == slimeData.Mutation then mutation = item break end end
    rarity, mutation = rarity or Config.RARITIES[1], mutation or Config.MUTATIONS[#Config.MUTATIONS]
    local model = makeSlime(pad, rarity, mutation)
    local targetCFrame = pad.CFrame * CFrame.new(0, 3, 0)
    model:PivotTo(sourcePosition and CFrame.new(sourcePosition) or targetCFrame)
    local runtime = { Id = slimeData.Id, Owner = player, Model = model, Pad = pad, Rarity = slimeData.Rarity, Mutation = slimeData.Mutation, Income = slimeData.Income, State = sourcePosition and "Moving" or "Placed" }
    runtimeSlimes[player] = runtimeSlimes[player] or {}
    runtimeSlimes[player][slimeData.Id] = runtime
    slimeById[slimeData.Id] = runtime
    if sourcePosition then
        local travel = TweenService:Create(model.PrimaryPart, TweenInfo.new(1.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {CFrame = targetCFrame})
        travel.Completed:Connect(function()
            if model.Parent then runtime.State = "Placed" attachStealPrompt(model, slimeData.Id) end
        end)
        travel:Play()
    else
        attachStealPrompt(model, slimeData.Id)
    end
    local bob = TweenService:Create(model.PrimaryPart, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Size = Vector3.new(4.2, 2.8, 4.2)})
    bob:Play()
    if addCollectPile then addCollectPile(player, runtime) end
    recalcIncome(player)
end

local function buyBeltSlime(player, model, rarity, mutation)
    local profile, base = Data.get(player), baseFor(player)
    if not profile or not base or model:GetAttribute("Sold") or not model.PrimaryPart then return end
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not root or (root.Position - model.PrimaryPart.Position).Magnitude > 12 then return end
    local pad = freePad(base, profile)
    if not pad or profile.Cash < rarity.Cost then return end
    profile.Cash -= rarity.Cost
    profile.Stats.TotalCashEarned += 0
    model:SetAttribute("Sold", true)
    local slimeId = HttpService:GenerateGUID(false)
    local slimeData = { Id = slimeId, Rarity = rarity.Name, Mutation = mutation.Name, Income = rarity.Income * mutation.Multiplier }
    profile.Slimes[slimeId] = { Id = slimeId, Rarity = rarity.Name, Mutation = mutation.Name, Income = rarity.Income * mutation.Multiplier }
    profile.Slimedex[rarity.Name .. ":" .. mutation.Name] = true
    if profile.Tutorial and profile.Tutorial.Step == 2 then profile.Tutorial.Step = 3 end
    placeOwnedSlime(player, slimeData, pad, model.PrimaryPart.Position)
    model:Destroy()
    updateStats(player)
end

local function spawnBeltSlime()
    local rarity = rarityFor()
    local mutation = mutationFor()
    local model = makeSlime(map.Belt, rarity, mutation)
    model:PivotTo(map.Spawn.CFrame * CFrame.new(0, 2, 0))
    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Buy $" .. formatNumber(rarity.Cost)
    prompt.ObjectText = mutation.Name == "Normal" and rarity.Name .. " Slime" or mutation.Name .. " " .. rarity.Name
    prompt.HoldDuration = 0.35
    prompt.MaxActivationDistance = 11
    prompt.RequiresLineOfSight = false
    prompt.Parent = model.PrimaryPart
    prompt.Triggered:Connect(function(player) buyBeltSlime(player, model, rarity, mutation) end)
    task.spawn(function()
        local start = os.clock()
        while model.Parent and os.clock() - start < Config.WORLD.SLIME_LIFETIME_SECONDS do
            local body = model.PrimaryPart
            if not body or model:GetAttribute("Sold") then return end
            local progress = math.clamp((os.clock() - start) / Config.WORLD.SLIME_LIFETIME_SECONDS, 0, 1)
            local x = map.Spawn.Position.X + (map.Exit.Position.X - map.Spawn.Position.X) * progress
            model:PivotTo(CFrame.new(x, 4 + math.abs(math.sin(os.clock() * 4)) * 0.8, 0))
            task.wait(0.08)
        end
        if model.Parent then model:Destroy() end
    end)
end

local function assignBase(player)
    for _, base in ipairs(bases) do
        if not base.Owner then
            base.Owner = player
            playerBase[player] = base
            base.Model:SetAttribute("OwnerUserId", player.UserId)
            return base
        end
    end
    return nil
end

addCollectPile = function(player, slimeData)
    local pad = slimeData.Pad
    if not pad then return end
    local pile = Instance.new("Part")
    pile.Name = "CashPile"
    pile.Shape = Enum.PartType.Cylinder
    pile.Size = Vector3.new(2.5, 0.4, 2.5)
    pile.CFrame = pad.CFrame * CFrame.new(0, 1, 0)
    pile.Anchored = true
    pile.CanCollide = false
    pile.Material = Enum.Material.Neon
    pile.Color = Config.PALETTE.LEMON
    pile.Parent = pad
    pile:SetAttribute("Amount", 0)
    local label = Instance.new("BillboardGui")
    label.Size = UDim2.fromOffset(130, 44)
    label.StudsOffset = Vector3.new(0, 2.5, 0)
    label.AlwaysOnTop = true
    label.Parent = pile
    local text = Instance.new("TextLabel")
    text.Size = UDim2.fromScale(1, 1)
    text.BackgroundTransparency = 1
    text.Font = Enum.Font.FredokaOne
    text.TextScaled = true
    text.TextColor3 = Config.PALETTE.DARK
    text.Text = "$0"
    text.Parent = label
    pile.Touched:Connect(function(hit)
        local character = hit:FindFirstAncestorOfClass("Model")
        local collector = character and Players:GetPlayerFromCharacter(character)
        if collector ~= player then return end
        local amount = pile:GetAttribute("Amount") or 0
        if amount <= 0 then return end
        local profile = Data.get(player)
        if not profile then return end
        profile.Cash += amount
        profile.Stats.TotalCashEarned += amount
        if profile.Tutorial and profile.Tutorial.Step == 1 then profile.Tutorial.Step = 2 end
        local today = dayNumber()
        if profile.Stats.DailyCashDay ~= today then profile.Stats.DailyCashDay, profile.Stats.DailyCashEarned = today, 0 end
        profile.Stats.DailyCashEarned += amount
        pile:SetAttribute("Amount", 0)
        text.Text = "$0"
        updateStats(player)
    end)
    slimeData.Pile = pile
    slimeData.PileText = text
end

local function createBonk(player)
    local tool = Instance.new("Tool")
    tool.Name = "Bonk"
    tool.RequiresHandle = true
    tool.CanBeDropped = false
    local handle = Instance.new("Part")
    handle.Name = "Handle"
    handle.Size = Vector3.new(1, 3, 1)
    handle.Color = Config.PALETTE.BUBBLEGUM
    handle.Material = Enum.Material.SmoothPlastic
    handle.Parent = tool
    tool.Activated:Connect(function()
        if (bonkReady[player] or 0) > os.clock() then return end
        bonkReady[player] = os.clock() + Config.STEAL.BONK_COOLDOWN
        for thief, state in pairs(stealState) do
            if state.Owner == player then
                local a = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                local b = thief.Character and thief.Character:FindFirstChild("HumanoidRootPart")
                if a and b and (a.Position - b.Position).Magnitude <= Config.STEAL.BONK_RANGE then
                    if state.Weld then state.Weld:Destroy() end
                    local slime = state.Slime
                    local ownerBase = baseFor(player)
                    if ownerBase and slime.Model then
                        slime.Model.Parent = ownerBase.Pads
                        slime.Model:PivotTo(slime.Pad.CFrame * CFrame.new(0, 3, 0))
                    end
                    slime.State = "Placed"
                    stealState[thief] = nil
                    recalcIncome(player)
                    b.AssemblyLinearVelocity = (b.Position - a.Position).Unit * Config.STEAL.BONK_KNOCKBACK + Vector3.new(0, 25, 0)
                end
            end
        end
    end)
    local backpack = player:WaitForChild("Backpack")
    if backpack:FindFirstChild("Bonk") then tool:Destroy() return end
    tool.Parent = backpack
end

local function onPlayerAdded(player)
    local profile = Data.load(player)
    if not profile then
        player:Kick("Your data is busy or unavailable. Please rejoin in a moment.")
        return
    end
    profile.Passes = type(profile.Passes) == "table" and profile.Passes or {}
    profile.BeltLuck = math.clamp(math.floor(tonumber(profile.BeltLuck) or 0), 0, Config.BELT_LUCK.MAX)
    profile.Boosts = type(profile.Boosts) == "table" and profile.Boosts or {}
    profile.Cosmetics = type(profile.Cosmetics) == "table" and profile.Cosmetics or {}
    profile.StarterPack = type(profile.StarterPack) == "table" and profile.StarterPack or { Purchased = false, OfferStarted = 0 }
    profile.Daily = type(profile.Daily) == "table" and profile.Daily or { LastClaimDay = -1, Streak = 0, GraceUsed = false, SessionClaims = {}, QuestDay = -1, Quests = {} }
    profile.Tutorial = type(profile.Tutorial) == "table" and profile.Tutorial or { Complete = false, Step = 0 }
    profile.Slimes = type(profile.Slimes) == "table" and profile.Slimes or {}
    profile.Slimedex = type(profile.Slimedex) == "table" and profile.Slimedex or {}
    for passName, pass in pairs(Config.MONETIZATION.Passes) do
        if pass.Id > 0 then
            local ok, owned = pcall(function() return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.Id) end)
            if ok then profile.Passes[passName] = owned end
        end
    end
    if profile.Passes.ExtraPads then profile.Pads = math.min(Config.PADS.MAX, math.max(profile.Pads, Config.PADS.START + Config.PADS.EXTRA_PASS)) end
    local base = assignBase(player)
    if not base then player:Kick("This server is full.") return end
    for _, pad in ipairs(base.Pads:GetChildren()) do
        pad.Transparency = pad:GetAttribute("PadIndex") <= profile.Pads and 0 or 0.55
    end
    player.CharacterAdded:Connect(function(character)
        local root = character:WaitForChild("HumanoidRootPart", 10)
        if root then root.CFrame = base.Spawn.CFrame * CFrame.new(0, 4, 0) end
        createBonk(player)
    end)
    if player.Character then
        local root = player.Character:FindFirstChild("HumanoidRootPart")
        if root then root.CFrame = base.Spawn.CFrame * CFrame.new(0, 4, 0) end
        createBonk(player)
    end
    local lastSeen = profile.Stats.LastSeen or now()
    local offline = math.clamp(now() - lastSeen, 0, Config.OFFLINE.MAX_SECONDS)
    local offlineIncome = 0
    for _, slime in pairs(profile.Slimes) do offlineIncome += (slime.Income or 0) end
    local offlineMultiplier = 1 + (profile.Rebirths or 0) * Config.REBIRTH.INCOME_BONUS
    if profile.Passes.DoubleCash then offlineMultiplier *= 2 end
    if profile.Passes.VIP then offlineMultiplier *= 1.15 end
    local earned = math.floor(offlineIncome * offline * Config.OFFLINE.RATE * offlineMultiplier)
    if profile.Boosts.DoubleOfflineNext then earned *= 2 profile.Boosts.DoubleOfflineNext = false end
    profile.Cash += earned
    profile.Stats.LastSeen = now()
    updateStats(player)
    recalcIncome(player)
    player:SetAttribute("OfflineCash", earned)
    if type(profile.Tutorial) ~= "table" then profile.Tutorial = { Complete = false, Step = 0 } end
    if next(profile.Slimes) == nil and profile.Tutorial.Step == 0 then
        local freeId = HttpService:GenerateGUID(false)
        local freeData = { Id = freeId, Rarity = "Common", Mutation = "Normal", Income = 1 }
        profile.Slimes[freeId] = freeData
        profile.Tutorial.Step = 1
    end
    for _, savedSlime in pairs(profile.Slimes) do
        local pad = freePad(base, profile)
        if pad then placeOwnedSlime(player, savedSlime, pad) end
    end
    statsFor(player, profile)
    task.delay(Config.TUTORIAL.DURATION, function()
        if player.Parent and not profile.Tutorial.Complete then
            profile.Tutorial.Complete = true
        end
    end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(function(player)
    for thief, state in pairs(stealState) do
        if state.Owner == player then
            if state.Weld then state.Weld:Destroy() end
            stealState[thief] = nil
        end
    end
    local carrying = stealState[player]
    if carrying then
        if carrying.Weld then carrying.Weld:Destroy() end
        local ownerBase = baseFor(carrying.Owner)
        if ownerBase and carrying.Slime.Model and carrying.Slime.Pad then
            carrying.Slime.Model.Parent = ownerBase.Pads
            carrying.Slime.Model:PivotTo(carrying.Slime.Pad.CFrame * CFrame.new(0, 3, 0))
            carrying.Slime.State = "Placed"
        end
        stealState[player] = nil
    end
    for id, slime in pairs(runtimeSlimes[player] or {}) do
        slimeById[id] = nil
        if slime.Model then slime.Model:Destroy() end
        if slime.Pile then slime.Pile:Destroy() end
    end
    Data.unload(player)
    local base = baseFor(player)
    if base then base.Owner = nil base.Model:SetAttribute("OwnerUserId", nil) end
    playerBase[player] = nil
    runtimeSlimes[player] = nil
    stealState[player] = nil
end)
for _, player in ipairs(Players:GetPlayers()) do task.spawn(onPlayerAdded, player) end

stateRemote.OnServerInvoke = function(player)
    local profile = Data.get(player)
    if not profile then return nil end
    local slimeCount = 0
    for _ in pairs(profile.Slimes) do slimeCount += 1 end
    return { Cash = profile.Cash, Gems = profile.Gems, Income = player:GetAttribute("IncomePerSecond") or 0, Rebirths = profile.Rebirths, SlimeCount = slimeCount, Pads = profile.Pads, Tutorial = profile.Tutorial, OfflineCash = player:GetAttribute("OfflineCash") or 0, DailyClaimed = profile.Daily.LastClaimDay == dayNumber(), DailyStreak = profile.Daily.Streak }
end

local function rateLimited(player, key, interval)
    local stamp = os.clock()
    lastAction[player] = lastAction[player] or {}
    if (lastAction[player][key] or 0) > stamp then return false end
    lastAction[player][key] = stamp + interval
    return true
end

action.OnServerEvent:Connect(function(player, intent, payload)
    if type(intent) ~= "string" or #intent > 32 or not rateLimited(player, intent, 0.25) then return end
    local profile, base = Data.get(player), baseFor(player)
    if not profile or not base then return end
    if intent == "BaseLock" then
        if (lockReady[player] or 0) > now() then return end
        lockReady[player] = now() + Config.STEAL.BASE_LOCK_COOLDOWN
        base.LockedUntil = now() + Config.STEAL.BASE_LOCK_SECONDS
        base.LockDoor.Transparency = 0.05
        task.delay(Config.STEAL.BASE_LOCK_SECONDS, function()
            if base.LockedUntil <= now() then base.LockDoor.Transparency = 0.45 end
        end)
    elseif intent == "Rebirth" then
        if profile.Cash < Config.REBIRTH.REQUIRED_CASH or profile.Rebirths >= Config.REBIRTH.MAX then return end
        profile.Cash, profile.Slimes = 0, {}
        for id, slime in pairs(runtimeSlimes[player] or {}) do
            slimeById[id] = nil
            if slime.Model then slime.Model:Destroy() end
            if slime.Pile then slime.Pile:Destroy() end
        end
        runtimeSlimes[player] = {}
        profile.Rebirths += 1
        for _, pad in ipairs(base.Pads:GetChildren()) do
            pad:SetAttribute("Occupied", false)
            pad.Transparency = (pad:GetAttribute("PadIndex") <= profile.Pads) and 0 or 0.55
            for _, child in ipairs(pad:GetChildren()) do if child.Name == "Slime" or child.Name == "CashPile" then child:Destroy() end end
        end
        recalcIncome(player)
        updateStats(player)
    elseif intent == "UpgradeLuck" then
        local level = profile.BeltLuck or 0
        local cost = math.floor(Config.BELT_LUCK.BASE_COST * (Config.BELT_LUCK.COST_MULTIPLIER ^ level))
        if level < Config.BELT_LUCK.MAX and profile.Cash >= cost then
            profile.Cash -= cost
            profile.BeltLuck = level + 1
            updateStats(player)
        end
    elseif intent == "UpgradePads" then
        local target = math.min(Config.PADS.MAX, profile.Pads + 1)
        local cost = math.floor(Config.PADS.UPGRADE_BASE_COST * (Config.PADS.COST_MULTIPLIER ^ (profile.Pads - Config.PADS.START)))
        if target > profile.Pads and profile.Cash >= cost then
            profile.Cash -= cost
            profile.Pads = target
            local pad = base.Pads:FindFirstChild("Pad" .. target)
            if pad then pad.Transparency = 0 end
            updateStats(player)
        end
    elseif intent == "Invite" then
        pcall(function() SocialService:PromptGameInvite(player) end)
    elseif intent == "ClaimDaily" then
        local today = dayNumber()
        if profile.Daily.LastClaimDay == today then return end
        local rewardDay
        if profile.Daily.LastClaimDay == today - 1 then
            rewardDay = math.min(7, profile.Daily.Streak + 1)
        elseif profile.Daily.LastClaimDay == today - 2 and not profile.Daily.GraceUsed then
            rewardDay = math.min(7, profile.Daily.Streak + 1)
            profile.Daily.GraceUsed = true
        else
            rewardDay = 1
            profile.Daily.GraceUsed = false
        end
        local reward = Config.DAILY_REWARDS[rewardDay]
        if reward.Type == "Cash" then
            profile.Cash += reward.Amount
        elseif reward.Type == "Gems" then
            profile.Gems += reward.Amount
        elseif reward.Type == "LuckPotion" then
            profile.Boosts.LuckUntil = now() + (reward.Seconds or 600)
        elseif reward.Type == "RareEgg" or reward.Type == "EpicEgg" then
            local rarity = reward.Type == "RareEgg" and Config.RARITIES[3] or Config.RARITIES[4]
            local mutation = Config.MUTATIONS[#Config.MUTATIONS]
            local id = HttpService:GenerateGUID(false)
            local record = { Id = id, Rarity = rarity.Name, Mutation = mutation.Name, Income = rarity.Income }
            profile.Slimes[id] = record
            profile.Slimedex[rarity.Name .. ":" .. mutation.Name] = true
            local pad = freePad(base, profile)
            if pad then placeOwnedSlime(player, record, pad) end
        end
        profile.Daily.Streak = rewardDay == 7 and 0 or rewardDay
        if rewardDay == 7 then profile.Daily.GraceUsed = false end
        profile.Daily.LastClaimDay = today
        updateStats(player)
    end
end)

task.spawn(function()
    while true do
        task.wait(0.2)
        for thief, state in pairs(stealState) do
            local thiefBase = baseFor(thief)
            local root = thief.Character and thief.Character:FindFirstChild("HumanoidRootPart")
            if thiefBase and root and (root.Position - thiefBase.Spawn.Position).Magnitude <= 34 then
                local slime = state.Slime
                local oldOwner = state.Owner
                local oldProfile = Data.get(oldOwner)
                local newProfile = Data.get(thief)
                local newPad = freePad(thiefBase, newProfile)
                if oldProfile and newProfile and newPad then
                    if state.Weld then state.Weld:Destroy() end
                    if oldProfile.Slimes[slime.Id] then oldProfile.Slimes[slime.Id] = nil end
                    if runtimeSlimes[oldOwner] then runtimeSlimes[oldOwner][slime.Id] = nil end
                    if slime.Pad then
                        slime.Pad:SetAttribute("Occupied", false)
                        slime.Pad.Transparency = 0
                    end
                    newProfile.Slimes[slime.Id] = { Id = slime.Id, Rarity = slime.Rarity, Mutation = slime.Mutation, Income = slime.Income }
                    newPad:SetAttribute("Occupied", true)
                    newPad.Transparency = 0.15
                    slime.Owner, slime.Pad, slime.State = thief, newPad, "Placed"
                    slime.Model.Parent = newPad
                    slime.Model:PivotTo(newPad.CFrame * CFrame.new(0, 3, 0))
                    runtimeSlimes[thief] = runtimeSlimes[thief] or {}
                    runtimeSlimes[thief][slime.Id] = slime
                    if slime.Pile then slime.Pile:Destroy() end
                    addCollectPile(thief, slime)
                    recalcIncome(oldOwner)
                    recalcIncome(thief)
                    updateStats(oldOwner)
                    updateStats(thief)
                    stealState[thief] = nil
                else
                    if state.Weld then state.Weld:Destroy() end
                    local ownerBase = baseFor(state.Owner)
                    if ownerBase and slime.Model then
                        slime.Model.Parent = ownerBase.Pads
                        slime.Model:PivotTo(slime.Pad.CFrame * CFrame.new(0, 3, 0))
                    end
                    slime.State = "Placed"
                    stealState[thief] = nil
                end
            end
        end
    end
end)


local productById = {}
for key, product in pairs(Config.MONETIZATION.Products) do
    if product.Id and product.Id > 0 then productById[product.Id] = { Key = key, Config = product } end
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
    if not purchased then return end
    local profile = Data.get(player)
    if not profile then return end
    for passName, pass in pairs(Config.MONETIZATION.Passes) do
        if pass.Id == passId and passId > 0 then
            profile.Passes[passName] = true
            if passName == "ExtraPads" then
                profile.Pads = math.min(Config.PADS.MAX, math.max(profile.Pads, Config.PADS.START + Config.PADS.EXTRA_PASS))
                local base = baseFor(player)
                if base then
                    for i = Config.PADS.START + 1, profile.Pads do
                        local pad = base.Pads:FindFirstChild("Pad" .. i)
                        if pad then pad.Transparency = 0 end
                    end
                end
            end
            recalcIncome(player)
            updateStats(player)
        end
    end
end)

MarketplaceService.ProcessReceipt = function(receipt)
    local player = Players:GetPlayerByUserId(receipt.PlayerId)
    if not player then return Enum.ProductPurchaseDecision.NotProcessedYet end
    local profile = Data.get(player)
    if not profile then return Enum.ProductPurchaseDecision.NotProcessedYet end
    local purchaseId = tostring(receipt.PurchaseId)
    if Data.receiptSeen(profile, purchaseId) then
        return Data.save(player, false) and Enum.ProductPurchaseDecision.PurchaseGranted or Enum.ProductPurchaseDecision.NotProcessedYet
    end
    local product = productById[receipt.ProductId]
    if not product then
        warn("[Receipt] Unknown or unconfigured product id " .. tostring(receipt.ProductId))
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end
    local key, item = product.Key, product.Config
    if key == "Gems100" or key == "Gems550" or key == "Gems1200" or key == "Gems2600" then
        profile.Gems += item.Gems
    elseif key == "Cash30m" or key == "Cash2h" then
        local rate = player:GetAttribute("IncomePerSecond") or 0
        local seconds = key == "Cash30m" and 1800 or 7200
        profile.Cash += math.max(key == "Cash30m" and 5000 or 20000, rate * seconds)
    elseif key == "LuckPotion" then
        profile.Boosts.LuckUntil = math.max(now(), profile.Boosts.LuckUntil or 0) + (item.Duration or 900)
    elseif key == "DoubleOffline" then
        profile.Boosts.DoubleOfflineNext = true
    elseif key == "LockReset" then
        lockReady[player] = 0
    elseif key == "MysteryEgg" or key == "StarterPack" then
        if key == "StarterPack" and profile.StarterPack.Purchased then
            return Enum.ProductPurchaseDecision.PurchaseGranted
        end
        local rarity = Config.RARITIES[4]
        if key == "MysteryEgg" then rarity = select(1, rarityFor(player)) end
        local mutation = mutationFor()
        local id = HttpService:GenerateGUID(false)
        local record = { Id = id, Rarity = rarity.Name, Mutation = mutation.Name, Income = rarity.Income * mutation.Multiplier }
        profile.Slimes[id] = record
        profile.Slimedex[rarity.Name .. ":" .. mutation.Name] = true
        local base = baseFor(player)
        local pad = base and freePad(base, profile)
        if pad then placeOwnedSlime(player, record, pad) end
        if key == "StarterPack" then
            profile.StarterPack.Purchased = true
            profile.Boosts.DoubleCashUntil = now() + 1800
            profile.Cosmetics.starter_crown = true
        end
        recalcIncome(player)
    else
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end
    Data.recordReceipt(profile, purchaseId)
    updateStats(player)
    local saved = Data.save(player, false)
    if not saved then return Enum.ProductPurchaseDecision.NotProcessedYet end
    return Enum.ProductPurchaseDecision.PurchaseGranted
end

task.spawn(function()
    while true do
        task.wait(1)
        for player, base in pairs(playerBase) do
            local profile = Data.get(player)
            if profile then
                local income = player:GetAttribute("IncomePerSecond") or 0
                if income > 0 then
                    local baseIncome = 0
                    for _, slime in pairs(runtimeSlimes[player] or {}) do
                        if slime.State == "Placed" then baseIncome += math.max(0, slime.Income or 0) end
                    end
                    local incomeMultiplier = baseIncome > 0 and income / baseIncome or 1
                    for _, slime in pairs(runtimeSlimes[player] or {}) do
                        local earned = math.floor(math.max(0, slime.Income or 0) * incomeMultiplier)
                        if slime.State == "Placed" and profile.Passes.AutoCollect then
                            profile.Cash += earned
                            profile.Stats.TotalCashEarned += earned
                            local today = dayNumber()
                            if profile.Stats.DailyCashDay ~= today then profile.Stats.DailyCashDay, profile.Stats.DailyCashEarned = today, 0 end
                            profile.Stats.DailyCashEarned += earned
                        elseif slime.State == "Placed" and slime.Pile then
                            local amount = (slime.Pile:GetAttribute("Amount") or 0) + earned
                            slime.Pile:SetAttribute("Amount", amount)
                            if slime.PileText then slime.PileText.Text = "$" .. formatNumber(amount) end
                        end
                    end
                    if profile.Passes.AutoCollect then updateStats(player) end
                end
                if not profile._lastRecalc or os.clock() - profile._lastRecalc > 10 then
                    profile._lastRecalc = os.clock()
                    recalcIncome(player)
                end
            end
        end
    end
end)

task.spawn(function()
    while true do
        task.wait(Config.WORLD.SLIME_SPAWN_SECONDS)
        local active = 0
        for _, child in ipairs(map.Belt:GetChildren()) do
            if child:IsA("Model") and child.Name == "Slime" then active += 1 end
        end
        if active < Config.WORLD.MAX_BELT_SLIMES then spawnBeltSlime() end
    end
end)

task.spawn(function()
    while true do
        task.wait(Config.AUTOSAVE_SECONDS)
        for _, player in ipairs(Players:GetPlayers()) do Data.save(player, false) end
    end
end)

game:BindToClose(function()
    for _, player in ipairs(Players:GetPlayers()) do Data.unload(player) end
end)

print("[SlimeHeist] Server systems started")
