-- ServerScriptService.Data
-- Session-locked profiles. All currency and inventory mutations happen on the server.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Data = {}

local store = DataStoreService:GetDataStore(Config.DATASTORE_NAME)
local profiles = {}
local mockProfiles = {}
local MOCK_MODE = false

local function defaultProfile()
    return {
        SchemaVersion = Config.SCHEMA_VERSION,
        Cash = 0,
        Gems = 0,
        Slimes = {},
        Cosmetics = {},
        BaseTheme = "Mint",
        Pads = Config.PADS.START,
        BeltLuck = 0,
        Rebirths = 0,
        Slimedex = {},
        Passes = {},
        Potions = {},
        Boosts = {},
        Receipts = {},
        Daily = { LastClaimDay = -1, Streak = 0, GraceUsed = false, SessionClaims = {}, QuestDay = -1, Quests = {} },
        Stats = { TotalCashEarned = 0, DailyCashEarned = 0, DailyCashDay = -1, TotalPlaySeconds = 0, LastSeen = os.time(), FirstJoin = os.time() },
        Tutorial = { Complete = false, Step = 0 },
        StarterPack = { Purchased = false, OfferStarted = 0 },
        Lock = nil,
    }
end

local function migrate(raw)
    local data = defaultProfile()
    if type(raw) ~= "table" then return data end
    for key, value in pairs(raw) do
        if key ~= "Lock" and key ~= "SchemaVersion" then data[key] = value end
    end
    data.Lock = raw.Lock
    data.SchemaVersion = Config.SCHEMA_VERSION
    data.Cash = math.max(0, math.floor(tonumber(data.Cash) or 0))
    data.Gems = math.max(0, math.floor(tonumber(data.Gems) or 0))
    data.Pads = math.clamp(math.floor(tonumber(data.Pads) or Config.PADS.START), Config.PADS.START, Config.PADS.MAX)
    data.Rebirths = math.clamp(math.floor(tonumber(data.Rebirths) or 0), 0, Config.REBIRTH.MAX)
    data.Slimes = type(data.Slimes) == "table" and data.Slimes or {}
    data.Passes = type(data.Passes) == "table" and data.Passes or {}
    data.Potions = type(data.Potions) == "table" and data.Potions or {}
    data.Boosts = type(data.Boosts) == "table" and data.Boosts or {}
    data.Slimedex = type(data.Slimedex) == "table" and data.Slimedex or {}
    data.Receipts = type(data.Receipts) == "table" and data.Receipts or {}
    local defaults = defaultProfile()
    data.Daily = type(data.Daily) == "table" and data.Daily or {}
    data.Stats = type(data.Stats) == "table" and data.Stats or {}
    data.Tutorial = type(data.Tutorial) == "table" and data.Tutorial or {}
    data.StarterPack = type(data.StarterPack) == "table" and data.StarterPack or {}
    data.Cosmetics = type(data.Cosmetics) == "table" and data.Cosmetics or {}
    for key, value in pairs(defaults.Daily) do if data.Daily[key] == nil then data.Daily[key] = value end end
    for key, value in pairs(defaults.Stats) do if data.Stats[key] == nil then data.Stats[key] = value end end
    for key, value in pairs(defaults.Tutorial) do if data.Tutorial[key] == nil then data.Tutorial[key] = value end end
    for key, value in pairs(defaults.StarterPack) do if data.StarterPack[key] == nil then data.StarterPack[key] = value end end
    return data
end

local function keyFor(userId)
    return "u_" .. tostring(userId)
end

local function retry(operation)
    local lastError
    for attempt = 1, Config.DATASTORE_RETRIES do
        local ok, result = pcall(operation)
        if ok then return true, result end
        lastError = result
        if attempt < Config.DATASTORE_RETRIES then
            task.wait(Config.RETRY_BASE_SECONDS * (2 ^ (attempt - 1)))
        end
    end
    return false, lastError
end

function Data.load(player)
    local sessionId = game.JobId .. ":" .. HttpService:GenerateGUID(false)
    if MOCK_MODE then
        local data = migrate(mockProfiles[player.UserId])
        data.Lock = { Id = sessionId, Expires = os.time() + Config.SESSION_LOCK_SECONDS }
        mockProfiles[player.UserId] = data
        profiles[player] = { Data = data, SessionId = sessionId, Mock = true }
        return data
    end

    local ok, result = retry(function()
        return store:UpdateAsync(keyFor(player.UserId), function(old)
            old = migrate(old)
            local lock = old.Lock
            if lock and lock.Expires and lock.Expires > os.time() and lock.Id ~= sessionId then
                return nil
            end
            old.Lock = { Id = sessionId, Expires = os.time() + Config.SESSION_LOCK_SECONDS }
            return old
        end)
    end)
    if not ok and RunService:IsStudio() then
        MOCK_MODE = true
        local data = migrate(mockProfiles[player.UserId])
        data.Lock = { Id = sessionId, Expires = os.time() + Config.SESSION_LOCK_SECONDS }
        mockProfiles[player.UserId] = data
        profiles[player] = { Data = data, SessionId = sessionId, Mock = true }
        warn("[Profile] Studio API unavailable; using temporary in-memory data for this session")
        return data
    end
    if not ok or not result then
        warn("[Profile] Load failed or profile locked for " .. player.Name .. ": " .. tostring(result))
        return nil
    end
    profiles[player] = { Data = migrate(result), SessionId = sessionId, Mock = false }
    return profiles[player].Data
end

function Data.get(player)
    local entry = profiles[player]
    return entry and entry.Data or nil
end

function Data.mutate(player, callback)
    local data = Data.get(player)
    if not data or type(callback) ~= "function" then return false end
    callback(data)
    return true
end

function Data.save(player, release)
    local entry = profiles[player]
    if not entry then return false end
    local data = entry.Data
    data.Stats.LastSeen = os.time()
    if entry.Mock then
        mockProfiles[player.UserId] = data
        if release then profiles[player] = nil end
        return true
    end
    local snapshot = table.clone(data)
    snapshot.Lock = { Id = entry.SessionId, Expires = os.time() + Config.SESSION_LOCK_SECONDS }
    local ok, result = retry(function()
        return store:UpdateAsync(keyFor(player.UserId), function(old)
            if type(old) ~= "table" or type(old.Lock) ~= "table" or old.Lock.Id ~= entry.SessionId then
                return nil
            end
            if release then snapshot.Lock = nil else snapshot.Lock = { Id = entry.SessionId, Expires = os.time() + Config.SESSION_LOCK_SECONDS } end
            return snapshot
        end)
    end)
    if not ok or result == nil then
        warn("[Profile] Save failed for " .. player.Name .. ": " .. tostring(result))
        return false
    end
    if release then profiles[player] = nil end
    return true
end

function Data.unload(player)
    local saved = Data.save(player, true)
    if not saved then warn("[Profile] Session lock will expire naturally for " .. player.Name) end
end

function Data.receiptSeen(data, purchaseId)
    for _, id in ipairs(data.Receipts) do
        if id == purchaseId then return true end
    end
    return false
end

function Data.recordReceipt(data, purchaseId)
    table.insert(data.Receipts, purchaseId)
    while #data.Receipts > Config.RECEIPT_HISTORY do table.remove(data.Receipts, 1) end
end

function Data.mockEnabled()
    return MOCK_MODE
end

return Data
