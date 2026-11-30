-- ServerScriptService.Data
-- Loads and saves player progress in DataStore "LavaClimb_v1".
-- Never overwrites a save after a failed load.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Economy"))
local Shop = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Shop"))

local Data = {}
local store = DataStoreService:GetDataStore("LavaClimb_v1")
local cache = {}
local loaded = {}
local loading = {}
local saving = {}
local pending = {}
local blocked = {}

local function keyFor(player)
	return "player_" .. player.UserId
end

local function applyLeaderstats(player, data)
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		stats.Parent = player
	end

	if not stats:FindFirstChild("Stage") then
		local stage = Instance.new("IntValue")
		stage.Name = "Stage"
		stage.Value = 0
		stage.Parent = stats
	end

	local function setValue(name, value)
		local object = stats:FindFirstChild(name)
		if not object then
			object = Instance.new("IntValue")
			object.Name = name
			object.Parent = stats
		end
		object.Value = value
	end

	setValue("Coins", data.Coins)
	setValue("BestHeight", data.BestHeight)
	setValue("Wins", data.Wins)
	setValue("RoundsPlayed", data.RoundsPlayed)
end

local function refresh(player)
	local data = cache[player]
	if not data then
		return
	end
	applyLeaderstats(player, data)
end

local function tryLoad(player)
	local ok, stored = pcall(function()
		return store:GetAsync(keyFor(player))
	end)
	if not ok then
		return nil, stored
	end

	local data = Economy.sanitize(stored)
	local inventory = Shop.sanitize(data)
	data.Owned = inventory.Owned
	data.Equipped = inventory.Equipped

	cache[player] = data
	loaded[player] = true
	blocked[player] = nil
	player:SetAttribute("SaveBlocked", false)

	local queue = pending[player]
	if queue then
		for index = 1, #queue do
			local item = queue[index]
			Economy.applyRound(data, item.height, item.survived, item.won)
		end
		pending[player] = nil
	end

	refresh(player)
	print("[Data] Loaded " .. player.Name)
	return data
end

local function load(player)
	if loaded[player] or loading[player] then
		return
	end
	loading[player] = true

	for attempt = 1, 3 do
		local data, err = tryLoad(player)
		if data then
			loading[player] = nil
			return
		end
		warn("[Data] Load failed for " .. player.Name .. ": " .. tostring(err))
		if attempt < 3 then
			task.wait(2)
		end
	end

	loading[player] = nil
	blocked[player] = true
	player:SetAttribute("SaveBlocked", true)
	cache[player] = Economy.defaultData()
	refresh(player)
	warn("[Data] " .. player.Name .. " plays without saving; real save kept untouched")
end

function Data.applyRound(player, height, survived, won)
	local data = cache[player]
	if not data then
		local queue = pending[player]
		if not queue then
			queue = {}
			pending[player] = queue
		end
		table.insert(queue, { height = height, survived = survived, won = won })
		return
	end

	local before = data.Coins
	Economy.applyRound(data, height, survived, won)
	refresh(player)
	print("[Data] " .. player.Name .. " earned " .. (data.Coins - before) .. " coins")
end

function Data.get(player)
	return cache[player]
end

function Data.spend(player, amount)
	local data = cache[player]
	if not data or data.Coins < amount then
		return false
	end
	data.Coins = data.Coins - amount
	refresh(player)
	return true
end

function Data.setOwned(player, id)
	local data = cache[player]
	if not data then
		return
	end
	if not data.Owned then
		data.Owned = {}
	end
	data.Owned[id] = true
end

function Data.setEquipped(player, kind, id)
	local data = cache[player]
	if not data then
		return
	end
	if not data.Equipped then
		data.Equipped = {}
	end
	data.Equipped[kind] = id
end

function Data.clearEquipped(player, kind)
	local data = cache[player]
	if not data or not data.Equipped then
		return
	end
	data.Equipped[kind] = nil
end

local function save(player)
	if not loaded[player] or saving[player] or blocked[player] then
		return
	end
	saving[player] = true
	local data = cache[player]

	for attempt = 1, 3 do
		local ok, err = pcall(function()
			store:SetAsync(keyFor(player), data)
		end)
		if ok then
			saving[player] = nil
			print("[Data] Saved " .. player.Name)
			return
		end
		warn("[Data] Save failed for " .. player.Name .. ": " .. tostring(err))
		if attempt < 3 then
			task.wait(2)
		end
	end

	saving[player] = nil
	warn("[Data] Giving up save for " .. player.Name)
end

function Data.saveNow(player)
	save(player)
end

function Data.start()
	Players.PlayerAdded:Connect(load)
	Players.PlayerRemoving:Connect(function(player)
		save(player)
		cache[player] = nil
		loaded[player] = nil
		loading[player] = nil
		pending[player] = nil
		blocked[player] = nil
	end)

	local currentPlayers = Players:GetPlayers()
	for index = 1, #currentPlayers do
		load(currentPlayers[index])
	end

	task.spawn(function()
		while true do
			task.wait(120)
			local currentPlayers = Players:GetPlayers()
			for index = 1, #currentPlayers do
				save(currentPlayers[index])
			end
		end
	end)

	game:BindToClose(function()
		local currentPlayers = Players:GetPlayers()
		for index = 1, #currentPlayers do
			save(currentPlayers[index])
		end
	end)
end

return Data
