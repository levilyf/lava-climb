-- ReplicatedStorage.Shared.Config
-- Central tuning for every game system.
local Config = {}
Config.GAME_NAME = "Slime Smash"
Config.DEBUG = false
Config.SCHEMA_VERSION = 1
Config.MAX_PLAYERS = 8
Config.AUTOSAVE_SECONDS = 60
Config.DATASTORE_NAME = "SlimeSmash_Profile_v1"
Config.SESSION_LOCK_SECONDS = 180
Config.DATASTORE_RETRIES = 4
Config.RETRY_BASE_SECONDS = 1
Config.RECEIPT_HISTORY = 100

Config.TUNING={UTC_DAY_SECONDS=86400,MUTATION_LUCK_MULTIPLIER=1.5,PASS_LUCK_ODDS_MULTIPLIER=1.08,POTION_RARITY_ODDS_MULTIPLIER=1.15,SLIME_VISUAL_SCALE=0.8,RIDE_VISUAL_SCALE=0.75,PLAYER_SPAWN_DELAY=0.25}
Config.PALETTE = {
 MINT=Color3.fromRGB(123,224,195), PINK=Color3.fromRGB(255,143,177),
 LEMON=Color3.fromRGB(255,226,122), SKY=Color3.fromRGB(142,201,255),
 GRAPE=Color3.fromRGB(167,139,250), DARK=Color3.fromRGB(43,45,66),
 WHITE=Color3.fromRGB(255,255,255), MEADOW=Color3.fromRGB(139,220,151),
 CRYSTAL=Color3.fromRGB(105,203,235), FROST=Color3.fromRGB(164,222,255),
 VOLCANO=Color3.fromRGB(255,132,105), CLOUD=Color3.fromRGB(204,185,255),
}
Config.LIGHTING={CLOCK_TIME=16.5,BRIGHTNESS=2,ATMOSPHERE_DENSITY=0.25,BLOOM_INTENSITY=0.4,SATURATION=0.15,SUN_RAYS_INTENSITY=0.08}
Config.WORLD={
 BASE_COUNT=8,BASE_RADIUS=78,BASE_SIZE=Vector3.new(42,3,34),ZONE_RADIUS=44,
 EGG_RESPAWN_SECONDS=8,EGG_SMASHES_PER_SECOND=4,EGG_MAX_DISTANCE=22,
 PICKAXE_SWING_COOLDOWN=0.25,CASH_TICK_SECONDS=1,SLIME_PAD_SPACING=7,
 MAX_PERSONAL_EGGS=1,STREAMING_ENABLED=true,GUARD_TOUCH_RANGE=5,COLLECT_DISTANCE=12,GUARD_STEP_INTERVAL=0.2,DEFAULT_WALK_SPEED=16,DEFAULT_JUMP_POWER=50,FALL_RESET_Y=-40,SUMO_FALL_Y=-30,MEGA_EGG_HIT_RANGE=24,MEGA_EGG_SIZE=18,MEGA_EGG_HEIGHT=13,
 GUARD_CHASE_SPEED_MULTIPLIER=1.1,WILD_ESCAPE_SECONDS=40,GUARD_EGG_RESPAWN_SECONDS=30,
}
Config.ZONES={
 {Id=1,Name="Meadow",UnlockCost=0,EggName="Meadow Egg",EggHP=20,Odds={Common=70,Uncommon=25,Rare=5},Color=Color3.fromRGB(139,220,151),Accent=Color3.fromRGB(255,226,122),Position=Vector3.new(0,8,0)},
 {Id=2,Name="Crystal Cave",UnlockCost=5000,EggName="Crystal Egg",EggHP=150,Odds={Common=30,Uncommon=40,Rare=25,Epic=5},Color=Color3.fromRGB(105,203,235),Accent=Color3.fromRGB(167,139,250),Position=Vector3.new(0,35,-116)},
 {Id=3,Name="Frost Peak",UnlockCost=60000,EggName="Frost Egg",EggHP=1000,Odds={Uncommon=30,Rare=45,Epic=22,Legendary=3},Color=Color3.fromRGB(164,222,255),Accent=Color3.fromRGB(255,255,255),Position=Vector3.new(0,65,-232)},
 {Id=4,Name="Candy Volcano",UnlockCost=750000,EggName="Volcano Egg",EggHP=7500,Odds={Rare=40,Epic=45,Legendary=14,Mythic=1},Color=Color3.fromRGB(255,132,105),Accent=Color3.fromRGB(255,226,122),Position=Vector3.new(0,100,-348)},
 {Id=5,Name="Cloud Kingdom",UnlockCost=10000000,EggName="Cloud Egg",EggHP=60000,Odds={Epic=55,Legendary=40,Mythic=5},Color=Color3.fromRGB(204,185,255),Accent=Color3.fromRGB(255,255,255),Position=Vector3.new(0,140,-464)},
}
Config.RARITIES={
 {Name="Common",Income=1,Color=Color3.fromRGB(190,235,220)},
 {Name="Uncommon",Income=6,Color=Color3.fromRGB(123,224,195)},
 {Name="Rare",Income=35,Color=Color3.fromRGB(142,201,255)},
 {Name="Epic",Income=220,Color=Color3.fromRGB(167,139,250)},
 {Name="Legendary",Income=1800,Color=Color3.fromRGB(255,226,122)},
 {Name="Mythic",Income=20000,Color=Color3.fromRGB(255,143,177)},
}
Config.MUTATIONS={
 {Name="Normal",Chance=92.2,Multiplier=1,Color=Color3.fromRGB(255,255,255)},
 {Name="Golden",Chance=6,Multiplier=2,Color=Color3.fromRGB(255,205,75)},
 {Name="Diamond",Chance=1.5,Multiplier=5,Color=Color3.fromRGB(130,235,255)},
 {Name="Rainbow",Chance=0.3,Multiplier=15,Color=Color3.fromRGB(255,120,220)},
}
Config.PICKAXE={START_POWER=1,MAX_LEVEL=100,UPGRADE_BASE_COST=25,UPGRADE_COST_MULTIPLIER=1.35,DAMAGE_PER_LEVEL=1,SWING_INTERVAL=0.25,TUTORIAL_EGG_HP=5}
Config.SLIMES={START_PADS=6,MAX_PADS=18,PAD_UPGRADE_BASE_COST=250,PAD_UPGRADE_MULTIPLIER=1.7,MAX_PER_PLAYER=100,OFFLINE_MAX_SECONDS=7200,OFFLINE_RATE=0.5,RIDE_BASE_SPEED=16,RIDE_MAX_SPEED=30,RIDE_JUMP_BASE=50,RIDE_JUMP_MAX=80,FRIEND_INCOME_PER=0.1,FRIEND_INCOME_MAX=0.5}
Config.REBIRTH={REQUIRED_CASH=1000000,MAX=10,INCOME_BONUS=0.25}
Config.GUARDS={COUNT_PER_ZONE=1,SPEED_MULTIPLIER=1.1,ESCAPE_SECONDS=40,TOUCH_RANGE=5,NEST_BONUS_CASH={500,2500,10000,50000,250000}}
Config.SUMO={INTERVAL_SECONDS=1200,SIGNUP_SECONDS=60,ROUND_SECONDS=120,MIN_PLAYERS=4,MAX_PLAYERS=8,BOT_FILL=true,PLATFORM_START_RADIUS=34,PLATFORM_END_RADIUS=12,SHRINK_INTERVAL=5,SHRINK_STEP=2,BUMP_CHECK_INTERVAL=1,BUMP_IMPULSE=42,SHRINK_RATE=0.18,ARENA_SIZE=70,BASE_WALK_SPEED=16,BASE_JUMP_POWER=50,WIN_GEMS=50,WIN_CASH=5000,PARTICIPATION_GEMS=5,PARTICIPATION_CASH=500}
Config.MEGA_EGG={INTERVAL_SECONDS=3600,BASE_HP=5000,HP_PER_PLAYER=2500,MIN_CONTRIBUTION=10,TOP_REWARD_RARITY_INDEX=4,PARTICIPATION_RARITY_INDEX=3}
Config.RETENTION={
 DAILY_RESET_UTC=true,STREAK_GRACE_DAYS=1,SESSION_GIFT_MINUTES={2,5,10,15,20,30,45,60},DAILY_QUEST_COUNT=3,QUEST_ALL_GEMS=50,
 QUESTS={
  {Id="smash_50",Name="Smash 50 eggs",Type="Smash",Target=50,Gems=10},
  {Id="nest_1",Name="Beat a guarded nest",Type="Nest",Target=1,Gems=20},
  {Id="sumo_1",Name="Win Slime Sumo",Type="SumoWin",Target=1,Gems=25},
  {Id="play_15",Name="Play for 15 minutes",Type="PlaySeconds",Target=900,Gems=10},
  {Id="zone_1",Name="Reach a new zone",Type="NewZone",Target=1,Gems=15},
 },
 DAILY_REWARDS={
  {Type="Cash",Amount=250},{Type="LuckPotion",Amount=600},{Type="Gems",Amount=10},
  {Type="Cash",Amount=2500},{Type="RareSlime",Amount=1},{Type="Gems",Amount=30},{Type="EpicSlime",Amount=1},
 },
}
Config.EVENTS={
 {Id="golden_rush",Name="Golden Rush",Duration=180,Interval=1800,StartDate="2026-01-01",EndDate="2027-12-31"},
 {Id="egg_frenzy",Name="Egg Frenzy",Duration=180,Interval=1800,StartDate="2026-01-01",EndDate="2027-12-31"},
 {Id="lucky_hour",Name="Lucky Hour",Duration=180,Interval=1800,StartDate="2026-01-01",EndDate="2027-12-31"},
 {Id="gem_rain",Name="Gem Rain",Duration=180,Interval=1800,StartDate="2026-01-01",EndDate="2027-12-31"},
 {Id="rainbow_weekend",Name="Rainbow Weekend",Duration=86400,Interval=604800,StartDate="2026-01-01",EndDate="2027-12-31"},
 {Id="frozen_winter",Name="Frozen",Duration=86400,Interval=86400,StartDate="2026-12-15",EndDate="2027-01-05"},
}
Config.ZONE_OF_DAY={MULTIPLIER=2,ROTATION_DAYS=7}
Config.MONETIZATION={
 Passes={DoubleCash={Price=299,Id=0},AutoSmash={Price=199,Id=0},VIP={Price=399,Id=0},ExtraPads={Price=249,Id=0},LuckyEggs={Price=199,Id=0}},
 Products={
  Gems100={Price=49,Id=0,Gems=100},Gems550={Price=249,Id=0,Gems=550},Gems1200={Price=499,Id=0,Gems=1200},Gems2600={Price=999,Id=0,Gems=2600},
  Cash30m={Price=49,Id=0,Seconds=1800},Cash2h={Price=149,Id=0,Seconds=7200},EggLuckPotion={Price=39,Id=0,Seconds=900},
  DoubleOffline={Price=49,Id=0},GuardShield={Price=19,Id=0},GoldenEgg={Price=79,Id=0},StarterPack={Price=99,Id=0},WeeklyBundle={Price=0,Id=0},
 },
 PROMPT_COOLDOWN_SECONDS=600,STARTER_OFFER_SECONDS=600,STARTER_EXPIRY_SECONDS=172800,CASH_PACK_MIN=1000,
}
Config.COSMETICS={HATS=12,PICKAXE_SKINS=6,SMASH_EFFECTS=6,BASE_THEMES=4,DAILY_DEALS_COUNT=4,DAILY_DEAL_RESET_SECONDS=86400}
Config.SLIMEDEX_REWARDS={{Percent=10,Gems=25},{Percent=25,Gems=75},{Percent=50,Gems=200},{Percent=100,Gems=1000}}
Config.SOUNDS={Music="",Smash="",Crack="",HatchCommon="",HatchUncommon="",HatchRare="",HatchEpic="",HatchLegendary="",HatchMythic="",Collect="",Sumo="",Event="",UiClick=""}
Config.UI={FONT=Enum.Font.FredokaOne,SMASH_HOLD_INTERVAL=0.25,BUTTON_HEIGHT=64,SAFE_MARGIN=16,CAMERA_SHAKE=0.15,LOW_GRAPHICS_PARTICLE_SCALE=0.35}
return Config
