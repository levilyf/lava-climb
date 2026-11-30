-- ServerScriptService.Data
-- Session-locked UpdateAsync profiles, schema migration and temporary Studio fallback.
local DSS=game:GetService("DataStoreService")
local Http=game:GetService("HttpService")
local Run=game:GetService("RunService")
local Config=require(game:GetService("ReplicatedStorage").Shared.Config)
local Data={}
local Store=DSS:GetDataStore(Config.DATASTORE_NAME)
local Profiles,Mock={},{}
local MockMode=false
local function defaults()
 return {
  SchemaVersion=Config.SCHEMA_VERSION,Cash=0,Gems=0,Slimes={},Slimedex={},Cosmetics={},Passes={},Receipts={},
  Zone=1,ZoneUnlocks={[1]=true},PickaxeLevel=0,Pads=Config.SLIMES.START_PADS,Rebirths=0,
  Daily={Day=-1,Streak=0,GraceUsed=false,Claimed=false,SessionClaims={},SessionGiftDay=-1,SessionPlaySeconds=0,Quests={},QuestDay=-1,QuestChestClaimed=false},
  Stats={TotalCash=0,DailyCash=0,DailyDay=-1,PlaySeconds=0,LastSeen=os.time(),FirstJoin=os.time(),SumoWins=0,EggsSmashed=0},
  Tutorial={Complete=false,Step=0},Boosts={LuckUntil=0,DoubleOffline=false,GuardShield=false},
  StarterPack={Purchased=false,OfferStart=0},Lock=nil,
 }
end
local function migrate(raw)
 local d=defaults()
 if type(raw)~="table" then return d end
 d.Lock=raw.Lock
 for k,v in pairs(raw) do if k~="Lock" and k~="SchemaVersion" then d[k]=v end end
 d.SchemaVersion=Config.SCHEMA_VERSION
 d.Cash=math.max(0,math.floor(tonumber(d.Cash) or 0)); d.Gems=math.max(0,math.floor(tonumber(d.Gems) or 0))
 d.Zone=math.clamp(math.floor(tonumber(d.Zone) or 1),1,#Config.ZONES)
 d.PickaxeLevel=math.clamp(math.floor(tonumber(d.PickaxeLevel) or 0),0,Config.PICKAXE.MAX_LEVEL)
 d.Pads=math.clamp(math.floor(tonumber(d.Pads) or Config.SLIMES.START_PADS),Config.SLIMES.START_PADS,Config.SLIMES.MAX_PADS)
 d.Rebirths=math.clamp(math.floor(tonumber(d.Rebirths) or 0),0,Config.REBIRTH.MAX)
 local fresh=defaults()
 for _,key in ipairs({"Slimes","Slimedex","Cosmetics","Passes","Receipts","ZoneUnlocks","Daily","Stats","Tutorial","Boosts","StarterPack"}) do
  if type(d[key])~="table" then d[key]=fresh[key] end
 end
 for _,section in ipairs({"Daily","Stats","Tutorial","Boosts","StarterPack"}) do
  for k,v in pairs(fresh[section]) do if d[section][k]==nil then d[section][k]=v end end
 end
 d.ZoneUnlocks[1]=true
 return d
end
local function retry(fn)
 local last
 for attempt=1,Config.DATASTORE_RETRIES do
  local ok,result=pcall(fn)
  if ok then return true,result end
  last=result
  if attempt<Config.DATASTORE_RETRIES then task.wait(Config.RETRY_BASE_SECONDS*2^(attempt-1)) end
 end
 return false,last
end
local function key(userId) return "player_"..tostring(userId) end
function Data.Load(player)
 local sessionId=game.JobId..":"..Http:GenerateGUID(false)
 if MockMode then
  local profile=migrate(Mock[player.UserId]); profile.Lock={Id=sessionId,Expires=os.time()+Config.SESSION_LOCK_SECONDS}
  Mock[player.UserId]=profile; Profiles[player]={Data=profile,SessionId=sessionId,Mock=true}; return profile
 end
 local ok,result=retry(function()
  return Store:UpdateAsync(key(player.UserId),function(old)
   old=migrate(old)
   local lock=old.Lock
   if lock and lock.Expires and lock.Expires>os.time() and lock.Id~=sessionId then return nil end
   old.Lock={Id=sessionId,Expires=os.time()+Config.SESSION_LOCK_SECONDS}
   return old
  end)
 end)
 if not ok and Run:IsStudio() then
  MockMode=true
  local profile=migrate(Mock[player.UserId]); profile.Lock={Id=sessionId,Expires=os.time()+Config.SESSION_LOCK_SECONDS}
  Mock[player.UserId]=profile; Profiles[player]={Data=profile,SessionId=sessionId,Mock=true}
  warn("[Data] Studio DataStore unavailable; using temporary in-memory data.")
  return profile
 end
 if not ok or type(result)~="table" then warn("[Data] Profile unavailable/locked for "..player.Name); return nil end
 Profiles[player]={Data=migrate(result),SessionId=sessionId,Mock=false}
 return Profiles[player].Data
end
function Data.Get(player) local e=Profiles[player]; return e and e.Data or nil end
function Data.Save(player,release)
 local e=Profiles[player]; if not e then return false end
 local p=e.Data; p.Stats.LastSeen=os.time()
 if e.Mock then Mock[player.UserId]=p; if release then Profiles[player]=nil end; return true end
 local snapshot=table.clone(p)
 if release then snapshot.Lock=nil else snapshot.Lock={Id=e.SessionId,Expires=os.time()+Config.SESSION_LOCK_SECONDS} end
 local ok,result=retry(function()
  return Store:UpdateAsync(key(player.UserId),function(old)
   if type(old)~="table" or type(old.Lock)~="table" or old.Lock.Id~=e.SessionId then return nil end
   return snapshot
  end)
 end)
 if not ok or result==nil then warn("[Data] Save failed for "..player.Name..": "..tostring(result)); return false end
 if release then Profiles[player]=nil end
 return true
end
function Data.Unload(player) return Data.Save(player,true) end
function Data.HasReceipt(p,id) for _,v in ipairs(p.Receipts) do if v==id then return true end end return false end
function Data.RecordReceipt(p,id)
 if Data.HasReceipt(p,id) then return end
 table.insert(p.Receipts,id)
 while #p.Receipts>Config.RECEIPT_HISTORY do table.remove(p.Receipts,1) end
end
function Data.Profiles() return Profiles end
return Data
