-- ServerScriptService.Tower
-- Procedural Slime Heist map. No external models or toolbox assets.
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Tower = {}

local function makePart(parent, name, size, cf, color, material, shape)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.CFrame = cf
    part.Anchored = true
    part.Material = material or Enum.Material.SmoothPlastic
    part.Color = color
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    if shape then part.Shape = shape end
    part.Parent = parent
    return part
end

function Tower.build()
    local old = workspace:FindFirstChild("SlimeHeistWorld")
    if old then old:Destroy() end
    local world = Instance.new("Folder")
    world.Name = "SlimeHeistWorld"
    world.Parent = workspace

    local palette = Config.PALETTE
    local floor = makePart(world, "FloatingCandyIsland", Vector3.new(340, 8, 340), CFrame.new(0, -5, 0), palette.DARK, Enum.Material.SmoothPlastic)
    floor.Shape = Enum.PartType.Cylinder
    floor.CFrame *= CFrame.Angles(0, 0, math.rad(90))

    local belt = Instance.new("Folder")
    belt.Name = "Conveyor"
    belt.Parent = world
    makePart(belt, "BeltBed", Vector3.new(Config.WORLD.BELT_LENGTH, 2, Config.WORLD.BELT_WIDTH), CFrame.new(0, 1, 0), Color3.fromRGB(65, 67, 88), Enum.Material.Metal)
    for x = -70, 70, 10 do
        makePart(belt, "BeltStripe", Vector3.new(5, 0.15, Config.WORLD.BELT_WIDTH - 2), CFrame.new(x, 2.08, 0), palette.MINT, Enum.Material.Neon)
    end
    makePart(belt, "BeltRailL", Vector3.new(Config.WORLD.BELT_LENGTH, 2, 1), CFrame.new(0, 2.2, -Config.WORLD.BELT_WIDTH / 2), palette.BUBBLEGUM, Enum.Material.Neon)
    makePart(belt, "BeltRailR", Vector3.new(Config.WORLD.BELT_LENGTH, 2, 1), CFrame.new(0, 2.2, Config.WORLD.BELT_WIDTH / 2), palette.BUBBLEGUM, Enum.Material.Neon)

    local bases = {}
    for index = 1, Config.WORLD.BASE_COUNT do
        local angle = (index - 1) * math.pi * 2 / Config.WORLD.BASE_COUNT
        local x, z = math.cos(angle) * Config.WORLD.BASE_RADIUS, math.sin(angle) * Config.WORLD.BASE_RADIUS
        local model = Instance.new("Model")
        model.Name = "Base" .. index
        model.Parent = world
        local platform = makePart(model, "Platform", Vector3.new(Config.WORLD.BASE_SIZE, 3, Config.WORLD.BASE_SIZE), CFrame.new(x, 0, z), palette.MINT, Enum.Material.SmoothPlastic)
        platform.Shape = Enum.PartType.Cylinder
        platform.CFrame *= CFrame.Angles(0, 0, math.rad(90))
        local trim = makePart(model, "Trim", Vector3.new(Config.WORLD.BASE_SIZE + 2, 0.5, Config.WORLD.BASE_SIZE + 2), CFrame.new(x, -1.7, z), palette.SKY, Enum.Material.Neon)
        trim.Shape = Enum.PartType.Cylinder
        trim.CFrame *= CFrame.Angles(0, 0, math.rad(90))
        local spawn = makePart(model, "PlayerSpawn", Vector3.new(8, 1, 8), CFrame.new(x, 2.2, z), palette.LEMON, Enum.Material.Neon)
        spawn.Transparency = 0.25
        local pads = Instance.new("Folder")
        pads.Name = "Pads"
        pads.Parent = model
        for padIndex = 1, Config.PADS.MAX do
            local row = math.floor((padIndex - 1) / 3)
            local col = (padIndex - 1) % 3
            local padX = x + (col - 1) * 13
            local padZ = z + (row - 2.5) * 8
            local pad = makePart(pads, "Pad" .. padIndex, Vector3.new(10, 1, 8), CFrame.new(padX, 2, padZ), palette.WHITE, Enum.Material.SmoothPlastic)
            pad:SetAttribute("PadIndex", padIndex)
            pad:SetAttribute("Occupied", false)
            pad.Transparency = padIndex <= Config.PADS.START and 0 or 0.55
            pad.CanTouch = false
        end
        local lockDoor = makePart(model, "LockDoor", Vector3.new(2, 10, 38), CFrame.new(x, 5, z - 26), palette.GRAPE, Enum.Material.Neon)
        lockDoor.Transparency = 0.45
        lockDoor.CanCollide = false
        local podium = makePart(model, "ShowcasePodium", Vector3.new(8, 2, 8), CFrame.new(x + 19, 2, z), palette.LEMON, Enum.Material.Neon, Enum.PartType.Cylinder)
        bases[index] = { Model = model, Owner = nil, Spawn = spawn, Pads = pads, LockDoor = lockDoor, Showcase = podium, X = x, Z = z, LockedUntil = 0 }
    end

    local spawnPoint = makePart(world, "SlimeSpawn", Vector3.new(3, 1, 3), CFrame.new(-Config.WORLD.BELT_LENGTH / 2 + 5, 3, 0), palette.LEMON, Enum.Material.Neon)
    spawnPoint.Transparency = 1
    local guide = Instance.new("BillboardGui")
    guide.Name = "TutorialArrow"
    guide.Size = UDim2.fromOffset(150, 54)
    guide.StudsOffset = Vector3.new(0, 6, 0)
    guide.AlwaysOnTop = true
    guide.Parent = spawnPoint
    local guideText = Instance.new("TextLabel")
    guideText.Size = UDim2.fromScale(1, 1)
    guideText.BackgroundTransparency = 1
    guideText.Font = Enum.Font.FredokaOne
    guideText.Text = "BUY A SLIME  ↓"
    guideText.TextColor3 = palette.LEMON
    guideText.TextStrokeTransparency = 0.25
    guideText.TextScaled = true
    guideText.Parent = guide
    local endPoint = makePart(world, "SlimeExit", Vector3.new(3, 1, 3), CFrame.new(Config.WORLD.BELT_LENGTH / 2 - 5, 3, 0), palette.LEMON, Enum.Material.Neon)
    endPoint.Transparency = 1
    return { World = world, Bases = bases, Belt = belt, Spawn = spawnPoint, Exit = endPoint }
end

return Tower
