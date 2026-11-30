-- ReplicatedStorage.Shared.Config
-- All tunable game values live here. IDs remain zero until created in Creator Hub.
local Config = {}

Config.GAME_NAME = "Slime Heist"
Config.DEBUG = false
Config.SCHEMA_VERSION = 3
Config.MAX_PLAYERS = 8
Config.AUTOSAVE_SECONDS = 60
Config.DATASTORE_NAME = "SlimeHeist_Profile_v1"
Config.SESSION_LOCK_SECONDS = 180
Config.DATASTORE_RETRIES = 4
Config.RETRY_BASE_SECONDS = 1
Config.RECEIPT_HISTORY = 100

Config.WORLD = {
    BASE_COUNT = 8,
    BASE_RADIUS = 118,
    BASE_SIZE = 54,
    BELT_LENGTH = 150,
    BELT_WIDTH = 18,
    BELT_SPEED = 12,
    SLIME_SPAWN_SECONDS = 4,
    SLIME_LIFETIME_SECONDS = 45,
    MAX_BELT_SLIMES = 18,
    SPAWN_Y = 5,
    STREAMING_ENABLED = true,
}

Config.PALETTE = {
    MINT = Color3.fromRGB(123, 224, 195),
    BUBBLEGUM = Color3.fromRGB(255, 143, 177),
    LEMON = Color3.fromRGB(255, 226, 122),
    SKY = Color3.fromRGB(142, 201, 255),
    GRAPE = Color3.fromRGB(167, 139, 250),
    DARK = Color3.fromRGB(43, 45, 66),
    WHITE = Color3.fromRGB(255, 255, 255),
}

Config.LIGHTING = {
    CLOCK_TIME = 16.5,
    BRIGHTNESS = 2,
    ATMOSPHERE_DENSITY = 0.25,
    BLOOM_INTENSITY = 0.4,
    SATURATION = 0.15,
    SUN_RAYS_INTENSITY = 0.08,
}

Config.RARITIES = {
    { Name = "Common", Weight = 55, Cost = 50, Income = 1, Color = Color3.fromRGB(190, 235, 220) },
    { Name = "Uncommon", Weight = 25, Cost = 400, Income = 6, Color = Color3.fromRGB(123, 224, 195) },
    { Name = "Rare", Weight = 12, Cost = 3000, Income = 35, Color = Color3.fromRGB(142, 201, 255) },
    { Name = "Epic", Weight = 6, Cost = 25000, Income = 220, Color = Color3.fromRGB(167, 139, 250) },
    { Name = "Legendary", Weight = 1.8, Cost = 250000, Income = 1800, Color = Color3.fromRGB(255, 226, 122) },
    { Name = "Mythic", Weight = 0.2, Cost = 3000000, Income = 20000, Color = Color3.fromRGB(255, 143, 177) },
}

Config.MUTATIONS = {
    { Name = "Golden", Chance = 6, Multiplier = 2, Color = Color3.fromRGB(255, 205, 75) },
    { Name = "Diamond", Chance = 1.5, Multiplier = 5, Color = Color3.fromRGB(130, 235, 255) },
    { Name = "Rainbow", Chance = 0.3, Multiplier = 15, Color = Color3.fromRGB(255, 120, 220) },
    { Name = "Normal", Chance = 92.2, Multiplier = 1, Color = Color3.fromRGB(255, 255, 255) },
}

Config.PADS = { START = 6, MAX = 18, EXTRA_PASS = 6, UPGRADE_BASE_COST = 500, COST_MULTIPLIER = 1.8 }
Config.BELT_LUCK = { MAX = 10, BASE_COST = 1000, COST_MULTIPLIER = 2.1, ODDS_PER_LEVEL = 0.025 }
Config.STEAL = {
    PROMPT_HOLD_SECONDS = 2,
    ESCAPE_SECONDS = 25,
    PROTECTION_SECONDS = 300,
    BONK_COOLDOWN = 3,
    BONK_RANGE = 12,
    BONK_KNOCKBACK = 65,
    BASE_LOCK_SECONDS = 45,
    BASE_LOCK_COOLDOWN = 120,
    MIN_RARITY_INDEX = 3,
}
Config.REBIRTH = { REQUIRED_CASH = 1000000, MAX = 10, INCOME_BONUS = 0.25, ODDS_SHIFT_PER_REBIRTH = 0.002 }
Config.SOCIAL = { INCOME_PER_FRIEND = 0.10, MAX_FRIEND_BONUS = 0.50 }
Config.OFFLINE = { MAX_SECONDS = 7200, RATE = 0.5 }
Config.TUTORIAL = { DURATION = 60, FREE_SLIME = "Common" }

Config.DAILY_REWARDS = {
    { Type = "Cash", Amount = 250 },
    { Type = "LuckPotion", Seconds = 600 },
    { Type = "Gems", Amount = 10 },
    { Type = "Cash", Amount = 2500 },
    { Type = "RareEgg", Amount = 1 },
    { Type = "Gems", Amount = 30 },
    { Type = "EpicEgg", Amount = 1 },
}
Config.DAILY_GRACE_DAYS = 1
Config.SESSION_GIFTS = {
    { Minutes = 2, Type = "Cash", Amount = 100 },
    { Minutes = 5, Type = "Cash", Amount = 250 },
    { Minutes = 10, Type = "Gems", Amount = 5 },
    { Minutes = 15, Type = "Cash", Amount = 750 },
    { Minutes = 20, Type = "LuckPotion", Seconds = 300 },
    { Minutes = 30, Type = "Gems", Amount = 15 },
    { Minutes = 45, Type = "Cash", Amount = 2500 },
    { Minutes = 60, Type = "Gems", Amount = 30 },
}
Config.QUEST_CHEST_GEMS = 50
Config.QUEST_POOL = {
    { Id = "buy_five", Type = "BuySlimes", Target = 5, RewardGems = 10 },
    { Id = "collect_cash", Type = "CollectCash", Target = 5000, RewardGems = 10 },
    { Id = "steal_one", Type = "StealSlime", Target = 1, RewardGems = 15 },
    { Id = "defend_one", Type = "DefendSteal", Target = 1, RewardGems = 15 },
    { Id = "play_fifteen", Type = "PlaySeconds", Target = 900, RewardGems = 10 },
    { Id = "own_rare", Type = "OwnRarePlus", Target = 1, RewardGems = 10 },
}

Config.EVENTS = {
    { Id = "golden_rush", Name = "Golden Rush", Duration = 180, Weight = 1, StartDate = "2026-01-01", EndDate = "2027-12-31" },
    { Id = "belt_frenzy", Name = "Belt Frenzy", Duration = 180, Weight = 1, StartDate = "2026-01-01", EndDate = "2027-12-31" },
    { Id = "lucky_hour", Name = "Lucky Hour", Duration = 180, Weight = 1, StartDate = "2026-01-01", EndDate = "2027-12-31" },
    { Id = "gem_rain", Name = "Gem Rain", Duration = 180, Weight = 1, StartDate = "2026-01-01", EndDate = "2027-12-31" },
    { Id = "rainbow_weekend", Name = "Rainbow Weekend", Duration = 180, Weight = 1, StartDate = "2026-01-01", EndDate = "2027-12-31" },
    { Id = "frozen_winter", Name = "Frozen", Duration = 180, Weight = 1, StartDate = "2026-12-15", EndDate = "2027-01-05" },
}
Config.MONETIZATION = {
    Passes = {
        DoubleCash = { Price = 299, Id = 0 },
        AutoCollect = { Price = 149, Id = 0 },
        VIP = { Price = 399, Id = 0 },
        ExtraPads = { Price = 249, Id = 0 },
        LuckyBelt = { Price = 199, Id = 0 },
    },
    Products = {
        Gems100 = { Price = 49, Id = 0, Gems = 100 },
        Gems550 = { Price = 249, Id = 0, Gems = 550 },
        Gems1200 = { Price = 499, Id = 0, Gems = 1200 },
        Gems2600 = { Price = 999, Id = 0, Gems = 2600 },
        Cash30m = { Price = 49, Id = 0 },
        Cash2h = { Price = 149, Id = 0 },
        LuckPotion = { Price = 39, Id = 0, Duration = 900 },
        DoubleOffline = { Price = 49, Id = 0 },
        LockReset = { Price = 19, Id = 0 },
        MysteryEgg = { Price = 79, Id = 0 },
        StarterPack = { Price = 99, Id = 0 },
        WeeklyBundle = { Price = 0, Id = 0 },
    },
    PROMPT_COOLDOWN_SECONDS = 600,
    STARTER_PACK_OFFER_SECONDS = 600,
    STARTER_PACK_EXPIRY_SECONDS = 172800,
}
Config.COSMETICS = { HATS = 12, BASE_THEMES = 4, TRAILS_AURAS = 6 }
Config.SLIMEDEX_REWARDS = {
    { Percent = 10, Gems = 25 },
    { Percent = 25, Gems = 75 },
    { Percent = 50, Gems = 200 },
    { Percent = 100, Gems = 1000 },
}
Config.SOUNDS = {
    Music = "",
    Buy = "",
    Collect = "",
    Rare = "",
    Epic = "",
    Legendary = "",
    Mythic = "",
    UiClick = "",
    Event = "",
}

return Config
