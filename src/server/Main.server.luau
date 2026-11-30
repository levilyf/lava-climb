-- ServerScriptService.Main
-- Authoritative Slime Smash gameplay. There is no player-vs-player stealing.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local MarketplaceService=game:GetService("MarketplaceService")
local SocialService=game:GetService("SocialService")
local HttpService=game:GetService("HttpService")
local TweenService=game:GetService("TweenService")
-- Build the world before loading player data or any other gameplay dependency.
-- A DataStore/module failure must never leave players spawning into an empty place.
local Config=require(RS.Shared.Config)
local MapBuilder=require(script.Parent.MapBuilder)
local Map=MapBuilder.Build()
local Data=require(script.Parent.Data)
local RemoteFolder=RS:FindFirstChild("SlimeSmashRemotes") or Instance.new("Folder")
RemoteFolder.Name="SlimeSmashRemotes";RemoteFolder.Parent=RS
local Action=RemoteFolder:FindFirstChild("Action") or Instance.new("RemoteEvent");Action.Name="Action";Action.Parent=RemoteFolder
local State=RemoteFolder:FindFirstChild("State") or Instance.new("RemoteFunction");State.Name="State";State.Parent=RemoteFolder
local FX=RemoteFolder:FindFirstChild("FX") or Instance.new("RemoteEvent");FX.Name="FX";FX.Parent=RemoteFolder
local rng=Random.new()
local playerBase,eggByPlayer,runtimeSlimes={}, {}, {}
local rateLimits,friendBonus,rideModels={}, {}, {}
local sumoQueue,sumoActive={},false
local sumoSignupOpen=false
local sumoSignupEnds=0
local sumoNext=os.time()+Config.SUMO.INTERVAL_SECONDS
local eventName,eventEnds="",0
local megaEgg,megaHP,megaContrib=nil,0,{}
local products,passCache={},{}
local function day() return math.floor(os.time()/Config.TUNING.UTC_DAY_SECONDS) end
local function number(n)
 local s={"","K","M","B","T","Qa"};local i=1
 while n>=1000 and i<#s do n/=1000;i+=1 end
 return i==1 and tostring(math.floor(n)) or string.format("%.1f%s",n,i)
end
local function limited(p,key,interval)
 rateLimits[p]=rateLimits[p] or {};local now=os.clock()
 if now-(rateLimits[p][key] or 0)<interval then return false end
 rateLimits[p][key]=now;return true
end
local function profile(p) return Data.Get(p) end
local function root(p) local c=p.Character;return c and c:FindFirstChild("HumanoidRootPart") end
local function humanoid(p) local c=p.Character;return c and c:FindFirstChildOfClass("Humanoid") end
local function rarity(name) for _,r in ipairs(Config.RARITIES) do if r.Name==name then return r end end return Config.RARITIES[1] end
local function mutation(name) for _,m in ipairs(Config.MUTATIONS) do if m.Name==name then return m end end return Config.MUTATIONS[1] end
local function randomMutation(p,zoneId)
 local d=profile(p)
 local luck=d and d.Boosts.LuckUntil>os.time()
 local bonus=luck and Config.TUNING.MUTATION_LUCK_MULTIPLIER or 1
 local weekday=os.date("!*t").wday
 local zoneOfDay=((weekday+5)%7)%#Config.ZONES+1
 if (zoneId or (d and d.Zone))==zoneOfDay then bonus*=Config.ZONE_OF_DAY.MULTIPLIER end
 local roll=rng:NextNumber(0,100)
 if roll<=Config.MUTATIONS[4].Chance*bonus then return mutation("Rainbow") end
 if roll<=(Config.MUTATIONS[4].Chance+Config.MUTATIONS[3].Chance)*bonus then return mutation("Diamond") end
 if roll<=(Config.MUTATIONS[4].Chance+Config.MUTATIONS[3].Chance+Config.MUTATIONS[2].Chance)*bonus then return mutation("Golden") end
 return mutation("Normal")
end
local function randomRarity(p,zoneId,minIndex)
 local z=Config.ZONES[zoneId];local weights,total={},0
 local lucky=profile(p) and profile(p).Passes.LuckyEggs
 local boost=profile(p) and profile(p).Boosts.LuckUntil>os.time()
 for name,w in pairs(z.Odds) do
  local v=w
  local idx=1;for i,r in ipairs(Config.RARITIES) do if r.Name==name then idx=i end end
  if minIndex and idx<minIndex then v=0 end
  if idx>=3 and lucky then v*=Config.TUNING.PASS_LUCK_ODDS_MULTIPLIER end
  if idx>=3 and boost then v*=Config.TUNING.POTION_RARITY_ODDS_MULTIPLIER end
  weights[name]=v;total+=v
 end
 local roll=rng:NextNumber(0,total)
 for name,w in pairs(weights) do roll-=w;if roll<=0 then return rarity(name) end end
 return Config.RARITIES[1]
end
local function makeSlime(parent,name,r,m,scale,anchored)
 local model=Instance.new("Model");model.Name=name
 local body=Instance.new("Part");body.Name="Body";body.Shape=Enum.PartType.Ball;body.Size=Vector3.new(4,3.2,4)*(scale or 1)
 body.Color=m.Name=="Normal" and r.Color or m.Color;body.Material=m.Name=="Diamond" and Enum.Material.Glass or Enum.Material.SmoothPlastic
 body.Transparency=m.Name=="Diamond" and .12 or 0;body.Anchored=anchored~=false;body.CanCollide=false;body.Parent=model
 local core=Instance.new("Part");core.Name="Core";core.Shape=Enum.PartType.Ball;core.Size=body.Size*.5;core.Color=r.Color;core.Material=Enum.Material.Neon;core.Transparency=.45;core.Anchored=anchored~=false;core.CanCollide=false;core.Parent=model
 for _,x in ipairs({-.65,.65}) do
  local eye=Instance.new("Part");eye.Name="Eye";eye.Shape=Enum.PartType.Ball;eye.Size=Vector3.new(.38,.48,.2)*(scale or 1);eye.Color=Config.PALETTE.DARK;eye.Anchored=anchored~=false;eye.CanCollide=false;eye.CFrame=CFrame.new(x*(scale or 1),.35*(scale or 1),-1.72*(scale or 1));eye.Parent=model
 end
 model.PrimaryPart=body;model.Parent=parent
 if m.Name=="Rainbow" then task.spawn(function() while model.Parent do body.Color=Color3.fromHSV((os.clock()%4)/4,.8,1);task.wait(.12) end end) end
 if r.Name=="Legendary" or r.Name=="Mythic" then local l=Instance.new("PointLight");l.Color=r.Color;l.Range=16;l.Brightness=1.5;l.Parent=body end
 local tween=TweenService:Create(body,TweenInfo.new(.8,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Size=body.Size*Vector3.new(1.08,.9,1.08)});tween:Play()
 return model
end
local function updateStats(p)
 local d=profile(p);if not d then return end
 local ls=p:FindFirstChild("leaderstats") or Instance.new("Folder");ls.Name="leaderstats";ls.Parent=p
 for k,v in pairs({Cash=d.Cash,Gems=d.Gems,Rebirths=d.Rebirths,Zone=d.Zone}) do
  local x=ls:FindFirstChild(k) or Instance.new("IntValue");x.Name=k;x.Value=v;x.Parent=ls
 end
end
local function multiplier(p,d)
 local n=1+d.Rebirths*Config.REBIRTH.INCOME_BONUS
 if d.Passes.DoubleCash then n*=2 end
 if d.Passes.VIP then n*=1.15 end
 n*=1+(friendBonus[p] or 0)
 return n
end
local function base(p) return playerBase[p] end
local function freePad(p,d)
 local b=base(p);if not b then return nil end
 for i=1,math.min(d.Pads,Config.SLIMES.MAX_PADS) do
  local pad=b.Pads:FindFirstChild("Pad"..i)
  if pad and not pad:GetAttribute("Occupied") then return pad end
 end
 return nil
end
local function slimeCount(d) local n=0;for _ in pairs(d.Slimes) do n+=1 end;return n end
local function refreshSlimedex(p,d)
 local count=0;for _ in pairs(d.Slimedex) do count+=1 end
 local pct=count/(#Config.RARITIES*#Config.MUTATIONS)*100
 d.SlimedexRewardsClaimed=d.SlimedexRewardsClaimed or {}
 for _,reward in ipairs(Config.SLIMEDEX_REWARDS) do
  local key=tostring(reward.Percent)
  if pct>=reward.Percent and not d.SlimedexRewardsClaimed[key] then d.Gems+=reward.Gems;d.SlimedexRewardsClaimed[key]=true end
 end
end
local function addQuestProgress(p,kind,amount)
 local d=profile(p);if not d then return end
 local today=day()
 if d.Daily.QuestDay~=today then
  d.Daily.QuestDay=today;d.Daily.Quests={};d.Daily.QuestChestClaimed=false
  local pool=table.clone(Config.RETENTION.QUESTS)
  for i=1,Config.RETENTION.DAILY_QUEST_COUNT do
   if #pool==0 then break end
   local index=rng:NextInteger(1,#pool);table.insert(d.Daily.Quests,{Id=pool[index].Id,Progress=0,Claimed=false});table.remove(pool,index)
  end
 end
 for _,q in ipairs(d.Daily.Quests) do
  for _,def in ipairs(Config.RETENTION.QUESTS) do
   if q.Id==def.Id and def.Type==kind and not q.Claimed then q.Progress=math.min(def.Target,(q.Progress or 0)+amount) end
  end
 end
end
local function placeStoredSlime(p,info,pad)
 local d=profile(p);local b=base(p)
 if not d or not b or not pad then return false end
 local r,m=rarity(info.Rarity),mutation(info.Mutation)
 pad:SetAttribute("Occupied",true);info.Placed=true
 local model=makeSlime(b.Model,"Slime_"..info.Id,r,m,Config.TUNING.SLIME_VISUAL_SCALE,true);model:PivotTo(pad.CFrame*CFrame.new(0,3,0))
 local pile=Instance.new("Part");pile.Name="CashPile_"..info.Id;pile.Size=Vector3.new(3,.35,3);pile.Anchored=true;pile.CanCollide=false;pile.Material=Enum.Material.Neon;pile.Color=Config.PALETTE.LEMON;pile.CFrame=pad.CFrame*CFrame.new(0,.7,0);pile:SetAttribute("Amount",0);pile.Parent=b.Piles
 local prompt=Instance.new("ProximityPrompt");prompt.ActionText="Collect";prompt.ObjectText="Cash pile";prompt.MaxActivationDistance=10;prompt.Parent=pile
 prompt.Triggered:Connect(function(who)
  if who~=p then return end
  local rr=root(p);if not rr or (rr.Position-pile.Position).Magnitude>Config.WORLD.COLLECT_DISTANCE then return end
  local amount=math.floor(pile:GetAttribute("Amount") or 0);if amount<=0 then return end
  d.Cash+=amount;d.Stats.TotalCash+=amount
  if d.Stats.DailyDay~=day() then d.Stats.DailyDay=day();d.Stats.DailyCash=0 end
  d.Stats.DailyCash+=amount;pile:SetAttribute("Amount",0)
  local g=pile:FindFirstChild("AmountGui");if g then g.TextLabel.Text="$0" end
  updateStats(p);FX:FireClient(p,"Collect",amount)
  if not d.Tutorial.Complete and d.Tutorial.Step>=2 then d.Tutorial.Step=3;d.Tutorial.Complete=true;FX:FireClient(p,"Tutorial","Tutorial complete!") end
 end)
 local gui=Instance.new("BillboardGui");gui.Name="AmountGui";gui.Size=UDim2.fromOffset(100,30);gui.StudsOffset=Vector3.new(0,2,0);gui.AlwaysOnTop=true;gui.Parent=pile
 local label=Instance.new("TextLabel");label.Size=UDim2.fromScale(1,1);label.BackgroundTransparency=1;label.Text="$0";label.Font=Enum.Font.FredokaOne;label.TextScaled=true;label.TextColor3=Config.PALETTE.DARK;label.Parent=gui
 runtimeSlimes[p]=runtimeSlimes[p] or {};runtimeSlimes[p][info.Id]={Data=info,Model=model,Pile=pile,Pad=pad}
 return true
end
local function addSlime(p,r,m)
 local d=profile(p);if not d or slimeCount(d)>=Config.SLIMES.MAX_PER_PLAYER then return nil end
 local id=HttpService:GenerateGUID(false)
 local info={Id=id,Rarity=r.Name,Mutation=m.Name,Income=r.Income*m.Multiplier,Created=os.time(),Placed=false}
 d.Slimes[id]=info;d.Slimedex[r.Name..":"..m.Name]=true;refreshSlimedex(p,d)
 local pad=freePad(p,d);if pad then placeStoredSlime(p,info,pad) end
 updateStats(p);return info
end
local function eggModel(p,zoneId,hp,nest)
 local z=Map.Zones[zoneId];local model=Instance.new("Model");model.Name=(nest and "NestEgg_" or "PersonalEgg_")..p.UserId
 model:SetAttribute("OwnerUserId",p.UserId);model:SetAttribute("ZoneId",zoneId);model.Parent=Map.World
 local shell=Instance.new("Part");shell.Name="Shell";shell.Shape=Enum.PartType.Ball;shell.Size=Vector3.new(7,9,7);shell.CFrame=(nest and z.Nest.CFrame or z.EggSpawn.CFrame)*CFrame.new(0,6,0)
 shell.Color=Config.ZONES[zoneId].Accent;shell.Anchored=true;shell.Material=Enum.Material.SmoothPlastic;shell.Parent=model;model.PrimaryPart=shell
 local hpGui=Instance.new("BillboardGui");hpGui.Name="Health";hpGui.Size=UDim2.fromOffset(150,36);hpGui.StudsOffset=Vector3.new(0,6,0);hpGui.AlwaysOnTop=true;hpGui.Parent=shell
 local text=Instance.new("TextLabel");text.Name="HPText";text.Size=UDim2.fromScale(1,1);text.BackgroundTransparency=1;text.Text=tostring(hp).." HP";text.Font=Enum.Font.FredokaOne;text.TextScaled=true;text.TextColor3=Config.PALETTE.DARK;text.Parent=hpGui
 return model
end
local function spawnEgg(p)
 local d=profile(p);if not d then return end
 local old=eggByPlayer[p];if old and old.Model then old.Model:Destroy() end
 local hp=Config.ZONES[d.Zone].EggHP
 if not d.Tutorial.Complete and d.Tutorial.Step==0 then hp=Config.PICKAXE.TUTORIAL_EGG_HP end
 local model=eggModel(p,d.Zone,hp,false)
 eggByPlayer[p]={Model=model,HP=hp,MaxHP=hp,Zone=d.Zone,Nest=false}
end
local function spawnGuard(p,zoneId)
 local d=profile(p);if not d then return end
 local z=Map.Zones[zoneId]
 local model=eggModel(p,zoneId,Config.ZONES[zoneId].EggHP*3,true)
 model.Name="GuardedNestEgg_"..p.UserId
 local guard=Instance.new("Part");guard.Name="JellyGuard";guard:SetAttribute("OwnerUserId",p.UserId);guard.Size=Vector3.new(5,7,4);guard.Color=Config.PALETTE.GRAPE;guard.Material=Enum.Material.SmoothPlastic;guard.Anchored=true;guard.CFrame=z.Nest.CFrame*CFrame.new(8,4,0);guard.Parent=Map.World
 local prompt=Instance.new("ProximityPrompt");prompt.ActionText="SMASH NEST";prompt.ObjectText="Guarded Nest";prompt.HoldDuration=0;prompt.MaxActivationDistance=Config.WORLD.EGG_MAX_DISTANCE;prompt.Parent=model.PrimaryPart
 prompt.Triggered:Connect(function(who)
  if who~=p then return end
  local info=eggByPlayer[p];if info and info.Nest then return end
  if info and info.Model then info.Model:Destroy() end
  local rootPart=root(p);if not rootPart or (rootPart.Position-model.PrimaryPart.Position).Magnitude>Config.WORLD.EGG_MAX_DISTANCE then return end
  eggByPlayer[p]={Model=model,HP=Config.ZONES[zoneId].EggHP*3,MaxHP=Config.ZONES[zoneId].EggHP*3,Zone=zoneId,Nest=true,Guard=guard}
  FX:FireClient(p,"Nest","Guard awake! Get the wild slime back to your base.")
 end)
end
local function hatch(p,zoneId,forced,nest)
 local r=forced or randomRarity(p,zoneId)
 local m=randomMutation(p,zoneId)
 local info=addSlime(p,r,m)
 if info then
  FX:FireClient(p,"Hatch",r.Name,m.Name,info.Income)
  if r.Name=="Mythic" then FX:FireAllClients("Announcement",p.DisplayName.." hatched a MYTHIC slime!") end
 end
 return info
end
local function smash(p,eggId)
 if type(eggId)~="string" or #eggId>100 or not limited(p,"smash",Config.PICKAXE.SWING_INTERVAL*.85) then return end
 local info=eggByPlayer[p];if not info or not info.Model or info.Model.Name~=eggId or info.HP<=0 then return end
 local rp=root(p);local shell=info.Model.PrimaryPart
 if not rp or not shell or (rp.Position-shell.Position).Magnitude>Config.WORLD.EGG_MAX_DISTANCE then return end
 local d=profile(p);if not d then return end
 local damage=Config.PICKAXE.START_POWER+d.PickaxeLevel*Config.PICKAXE.DAMAGE_PER_LEVEL
 if d.Passes.AutoSmash then damage*=1 end
 info.HP=math.max(0,info.HP-damage)
 info.Model:SetAttribute("HP",info.HP)
 local hp= shell:FindFirstChild("Health");local txt=hp and hp:FindFirstChild("HPText");if txt then txt.Text=tostring(info.HP).." / "..info.MaxHP end
 shell.Size=Vector3.new(7,9,7)*(1-(1-info.HP/info.MaxHP)*.08)
 shell.CFrame*=CFrame.Angles(0,0,math.rad(rng:NextInteger(-5,5)))
 FX:FireClient(p,"Hit",info.HP,info.MaxHP,damage)
 d.Stats.EggsSmashed+=1;addQuestProgress(p,"Smash",1)
 if info.HP>0 then return end
 local zoneId,nest=info.Zone,info.Nest
 local position=shell.Position
 info.Model:Destroy()
 if nest then
  local guard=info.Guard
  local r=randomRarity(p,zoneId,3);local slime=hatch(p,zoneId,r,true)
  if not slime then eggByPlayer[p]=nil;return end
  local wild=runtimeSlimes[p] and runtimeSlimes[p][slime.Id]
  if wild then wild.IsWild=true;wild.Model.Parent=Map.World;wild.Pile:SetAttribute("Amount",0) end
  local deadline=os.clock()+Config.GUARDS.ESCAPE_SECONDS
  local b=base(p);local target=b and b.Spawn.Position
  local active=true
  task.spawn(function()
   while active and p.Parent and os.clock()<deadline do
    local rr=root(p)
    if not rr or not target then break end
    local delta=target-rr.Position
    if wild and wild.Model then wild.Model:PivotTo(rr.CFrame*CFrame.new(0,2,4)) end
    if delta.Magnitude<12 then
     if wild then wild.IsWild=false;wild.Model.Parent=b.Model;wild.Model:PivotTo(wild.Pad.CFrame*CFrame.new(0,3,0)) end
     local d=profile(p);local bonus=Config.GUARDS.NEST_BONUS_CASH[zoneId] or 0;d.Cash+=bonus;d.Stats.TotalCash+=bonus;updateStats(p)
     FX:FireClient(p,"NestWin",slime.Rarity,bonus);addQuestProgress(p,"Nest",1);active=false;break
    end
    if guard and guard.Parent then
     local rideSpeed=p:GetAttribute("RideSpeed") or Config.SLIMES.RIDE_BASE_SPEED
     local step=delta.Unit*Config.GUARDS.SPEED_MULTIPLIER*rideSpeed*Config.WORLD.GUARD_STEP_INTERVAL
     guard.CFrame=CFrame.lookAt(guard.Position+Vector3.new(step.X,0,step.Z),rr.Position)
     if (guard.Position-rr.Position).Magnitude<Config.GUARDS.TOUCH_RANGE then
      if profile(p).Boosts.GuardShield then profile(p).Boosts.GuardShield=false;if wild then wild.IsWild=false;wild.Model.Parent=b.Model;wild.Model:PivotTo(wild.Pad.CFrame*CFrame.new(0,3,0)) end;FX:FireClient(p,"Shield","Guard Shield used")
      else
       profile(p).Slimes[slime.Id]=nil
       local runtime=runtimeSlimes[p] and runtimeSlimes[p][slime.Id]
       if runtime then runtime.Model:Destroy();runtime.Pile:Destroy();runtime.Pad:SetAttribute("Occupied",false);runtimeSlimes[p][slime.Id]=nil end
       FX:FireClient(p,"NestFail","The guard caught you. The wild slime escaped.")
      end
      active=false;break
     end
    end
    task.wait(Config.WORLD.GUARD_STEP_INTERVAL)
   end
   if active then
    local runtime=runtimeSlimes[p] and runtimeSlimes[p][slime.Id]
    if runtime then runtime.Model:Destroy();runtime.Pile:Destroy();runtime.Pad:SetAttribute("Occupied",false);runtimeSlimes[p][slime.Id]=nil end
    profile(p).Slimes[slime.Id]=nil;FX:FireClient(p,"NestFail","The wild slime returned to its nest.")
   end
   if guard then guard:Destroy() end
   eggByPlayer[p]=nil
   task.delay(Config.WORLD.GUARD_EGG_RESPAWN_SECONDS,function() if p.Parent then spawnEgg(p);spawnGuard(p,zoneId) end end)
  end)
  return
 end
 eggByPlayer[p]=nil
 local forced=nil
 if not d.Tutorial.Complete and d.Tutorial.Step==0 then forced=rarity("Common") end
 hatch(p,zoneId,forced,false)
 if d.Tutorial.Step==0 then d.Tutorial.Step=1;FX:FireClient(p,"Tutorial","Slime hatched! Tap RIDE, then collect the pile at your base.") end
 task.delay(Config.WORLD.EGG_RESPAWN_SECONDS,function() if p.Parent and profile(p) then spawnEgg(p) end end)
end
local function assignBase(p)
 for _,b in ipairs(Map.Bases) do if not b.Owner then b.Owner=p;playerBase[p]=b;b.Model:SetAttribute("OwnerUserId",p.UserId);return b end end
end
local function updateFriendBonus(p)
 local count=0
 for _,other in ipairs(Players:GetPlayers()) do
  if other~=p then local ok,yes=pcall(function() return p:IsFriendsWith(other.UserId) end);if ok and yes then count+=1 end end
 end
 friendBonus[p]=math.min(count*Config.SLIMES.FRIEND_INCOME_PER,Config.SLIMES.FRIEND_INCOME_MAX)
end
local function state(p)
 local d=profile(p);if not d then return nil end
 local income=0;local firstId=nil
 for id,s in pairs(d.Slimes) do if s.Placed~=false then income+=s.Income or 0 end;if not firstId then firstId=id end end
 local egg=eggByPlayer[p]
 local total=#Config.RARITIES*#Config.MUTATIONS;local found=0;for _ in pairs(d.Slimedex) do found+=1 end
 local z=Config.ZONES[math.min(d.Zone+1,#Config.ZONES)]
 local padCost=math.floor(Config.SLIMES.PAD_UPGRADE_BASE_COST*Config.SLIMES.PAD_UPGRADE_MULTIPLIER^(d.Pads-Config.SLIMES.START_PADS))
 return {Cash=d.Cash,Gems=d.Gems,Income=math.floor(income*multiplier(p,d)),Zone=d.Zone,ZoneName=Config.ZONES[d.Zone].Name,
  ZoneCost=d.Zone<#Config.ZONES and z.UnlockCost or 0,NextZoneUnlocked=d.Zone<#Config.ZONES and d.ZoneUnlocks[d.Zone+1] or false,PadCount=d.Pads,PadCost=padCost,ZoneOdds=Config.ZONES[d.Zone].Odds,PickaxeLevel=d.PickaxeLevel,PickaxePower=Config.PICKAXE.START_POWER+d.PickaxeLevel,
  UpgradeCost=math.floor(Config.PICKAXE.UPGRADE_BASE_COST*Config.PICKAXE.UPGRADE_COST_MULTIPLIER^d.PickaxeLevel),
  EggId=egg and egg.Model and egg.Model.Name or "",EggHP=egg and egg.HP or 0,FirstSlimeId=firstId,SlimeCount=slimeCount(d),
  Rebirths=d.Rebirths,SlimedexPercent=math.floor(found/total*100),ZoneOfDay=((os.date("!*t").wday+5)%7)%#Config.ZONES+1,ZoneOfDayName=Config.ZONES[((os.date("!*t").wday+5)%7)%#Config.ZONES+1].Name,DailyClaimed=d.Daily.Claimed,
  Tutorial=d.Tutorial,DailyQuests=d.Daily.Quests,QuestChestClaimed=d.Daily.QuestChestClaimed,Event=eventName,EventEndsAt=eventEnds,SumoActive=sumoActive,SumoNext=sumoNext}
end
State.OnServerInvoke=function(p) if not limited(p,"State",0.5) then return nil end;return state(p) end
local function upgradePads(p)
 local d=profile(p);local b=base(p)
 if not d or not b or d.Pads>=Config.SLIMES.MAX_PADS then return end
 local cost=math.floor(Config.SLIMES.PAD_UPGRADE_BASE_COST*Config.SLIMES.PAD_UPGRADE_MULTIPLIER^(d.Pads-Config.SLIMES.START_PADS))
 if d.Cash<cost then return end
 d.Cash-=cost;d.Pads+=1
 local pad=b.Pads:FindFirstChild("Pad"..d.Pads);if pad then pad.Transparency=.18;for _,stored in pairs(d.Slimes) do if stored.Placed==false then placeStoredSlime(p,stored,pad);break end end end
 updateStats(p);FX:FireClient(p,"PadUpgrade",d.Pads)
end
local function upgradePickaxe(p)
 local d=profile(p);if not d or d.PickaxeLevel>=Config.PICKAXE.MAX_LEVEL then return end
 local cost=math.floor(Config.PICKAXE.UPGRADE_BASE_COST*Config.PICKAXE.UPGRADE_COST_MULTIPLIER^d.PickaxeLevel)
 if d.Cash<cost then return end
 d.Cash-=cost;d.PickaxeLevel+=1;updateStats(p);FX:FireClient(p,"Upgrade",d.PickaxeLevel)
end
local function unlockZone(p,id)
 local d=profile(p);if not d or type(id)~="number" or id~=math.floor(id) or id~=d.Zone+1 or id>#Config.ZONES then return end
 local z=Config.ZONES[id];if d.Cash<z.UnlockCost then return end
 d.Cash-=z.UnlockCost;d.ZoneUnlocks[id]=true;updateStats(p)
 FX:FireClient(p,"GatePurchased",z.Name)
end
local function rebirth(p)
 local d=profile(p);if not d or d.Cash<Config.REBIRTH.REQUIRED_CASH or d.Rebirths>=Config.REBIRTH.MAX then return end
 d.Cash=0;d.PickaxeLevel=0;d.Slimes={};d.Rebirths+=1;d.Zone=1;d.ZoneUnlocks={[1]=true}
 local b=base(p);if b then
  for _,obj in ipairs(b.Model:GetChildren()) do if obj.Name:match("^Slime_") then obj:Destroy() end end
  if b.Piles then b.Piles:ClearAllChildren() end
  for _,pad in ipairs(b.Pads:GetChildren()) do pad:SetAttribute("Occupied",false) end
 end
 runtimeSlimes[p]={};spawnEgg(p);updateStats(p);FX:FireClient(p,"Rebirth",d.Rebirths)
end
local function ride(p,id)
 local d=profile(p);local s=d and d.Slimes[id];if not s then return end
 local index=1;for i,r in ipairs(Config.RARITIES) do if r.Name==s.Rarity then index=i end end
 local speed=math.min(Config.SLIMES.RIDE_MAX_SPEED,Config.SLIMES.RIDE_BASE_SPEED+(index-1)*2.8)
 local h=humanoid(p);local rp=root(p);if not h or not rp then return end
 if rideModels[p] then rideModels[p]:Destroy() end
 local m=makeSlime(p.Character,"RideSlime",rarity(s.Rarity),mutation(s.Mutation),Config.TUNING.RIDE_VISUAL_SCALE,false)
 for _,part in ipairs(m:GetDescendants()) do if part:IsA("BasePart") then part.Massless=true;part.CanCollide=false;local w=Instance.new("WeldConstraint");w.Part0=rp;w.Part1=part;w.Parent=part end end
 m:PivotTo(rp.CFrame*CFrame.new(0,-3,0));rideModels[p]=m
 h.WalkSpeed=speed;h.JumpPower=math.min(Config.SLIMES.RIDE_JUMP_MAX,Config.SLIMES.RIDE_JUMP_BASE+(index-1)*5)
 p:SetAttribute("RideSpeed",speed);FX:FireClient(p,"Ride",s.Rarity)
end
local function dailyClaim(p)
 local d=profile(p);if not d then return end
 local today=day()
 if d.Daily.Day~=today then
  if d.Daily.Day==-1 then d.Daily.Streak=0
  elseif d.Daily.Day==today-1 then d.Daily.Streak+=1
  elseif d.Daily.Day<today-1 then if not d.Daily.GraceUsed then d.Daily.GraceUsed=true else d.Daily.Streak=0 end end
  d.Daily.Day=today;d.Daily.Claimed=false
 end
 if d.Daily.Claimed then return end
 local index=(d.Daily.Streak%7)+1;local reward=Config.RETENTION.DAILY_REWARDS[index]
 if reward.Type=="Cash" then d.Cash+=reward.Amount elseif reward.Type=="Gems" then d.Gems+=reward.Amount
 elseif reward.Type=="LuckPotion" then d.Boosts.LuckUntil=os.time()+reward.Amount
 elseif reward.Type=="RareSlime" then addSlime(p,rarity("Rare"),randomMutation(p))
 elseif reward.Type=="EpicSlime" then addSlime(p,rarity("Epic"),randomMutation(p)) end
 d.Daily.Claimed=true;if index==7 then d.Daily.GraceUsed=false end
 updateStats(p);FX:FireClient(p,"DailyClaimed",index)
end
local function claimQuest(p)
 local d=profile(p);if not d or d.Daily.QuestDay~=day() then return end
 for _,q in ipairs(d.Daily.Quests) do
  if not q.Claimed then
   for _,def in ipairs(Config.RETENTION.QUESTS) do
    if def.Id==q.Id and (q.Progress or 0)>=def.Target then
     q.Claimed=true;d.Gems+=def.Gems;updateStats(p);FX:FireClient(p,"QuestClaimed",def.Name);return
    end
   end
  end
 end
end
local function claimQuestChest(p)
 local d=profile(p);if not d or d.Daily.QuestDay~=day() or d.Daily.QuestChestClaimed then return end
 if #d.Daily.Quests<Config.RETENTION.DAILY_QUEST_COUNT then return end
 for _,q in ipairs(d.Daily.Quests) do if not q.Claimed then return end end
 d.Daily.QuestChestClaimed=true;d.Gems+=Config.RETENTION.QUEST_ALL_GEMS;updateStats(p);FX:FireClient(p,"QuestChest")
end
local function action(p,intent,value)
 if type(intent)~="string" or #intent>32 then return end
 if intent=="Smash" then smash(p,value)
 elseif intent=="UpgradePickaxe" then upgradePickaxe(p)
 elseif intent=="UpgradePads" then upgradePads(p)
 elseif intent=="UnlockZone" then unlockZone(p,value)
 elseif intent=="Ride" then
  ride(p,value)
  local d=profile(p)
  if d and not d.Tutorial.Complete then d.Tutorial.Step=2;FX:FireClient(p,"Tutorial","Your slime earns Cash. Collect the pile at your base!") end
 elseif intent=="Rebirth" then rebirth(p)
 elseif intent=="ClaimDaily" then dailyClaim(p)
 elseif intent=="ClaimQuest" then claimQuest(p)
 elseif intent=="ClaimQuestChest" then claimQuestChest(p)
 elseif intent=="Invite" then local ok,can=pcall(function() return SocialService:CanSendGameInviteAsync(p) end);if ok and can then SocialService:PromptGameInvite(p) end
 elseif intent=="MegaSmash" then
  if megaEgg and megaEgg.Parent and root(p) and (root(p).Position-megaEgg.Position).Magnitude<Config.WORLD.MEGA_EGG_HIT_RANGE then
   megaHP=math.max(0,megaHP-(Config.PICKAXE.START_POWER+profile(p).PickaxeLevel));megaContrib[p]=(megaContrib[p] or 0)+1
   FX:FireAllClients("MegaHP",megaHP)
   if megaHP==0 then
    local topPlayer,topHits=nil,0
    for who,hits in pairs(megaContrib) do if who.Parent and hits>=Config.MEGA_EGG.MIN_CONTRIBUTION then if hits>topHits then topPlayer,topHits=who,hits end end end
    for who,hits in pairs(megaContrib) do
     if who.Parent and hits>=Config.MEGA_EGG.MIN_CONTRIBUTION then
      local rewardIndex=who==topPlayer and Config.MEGA_EGG.TOP_REWARD_RARITY_INDEX or Config.MEGA_EGG.PARTICIPATION_RARITY_INDEX
      addSlime(who,Config.RARITIES[rewardIndex],randomMutation(who));profile(who).Gems+=10;updateStats(who)
     end
    end
    megaEgg:Destroy();megaEgg=nil;megaContrib={};FX:FireAllClients("MegaDone")
   end
  end
 end
end
Action.OnServerEvent:Connect(function(p,intent,value)
 if not limited(p,"remote",.05) then return end
 if intent=="Smash" then action(p,intent,value) elseif limited(p,tostring(intent),.12) then action(p,intent,value) end
end)
-- Touching a purchased zone gate is the second half of zone progression.
for zoneId,z in ipairs(Map.Zones) do
 z.Gate.Touched:Connect(function(hit)
  local p=Players:GetPlayerFromCharacter(hit.Parent);if not p then return end
  local d=profile(p);if not d or not d.ZoneUnlocks[zoneId] or zoneId<=d.Zone then return end
  local rp=root(p);if not rp or (rp.Position-z.Gate.Position).Magnitude>18 then return end
  d.Zone=zoneId;spawnEgg(p);spawnGuard(p,zoneId);updateStats(p);addQuestProgress(p,"NewZone",1);FX:FireClient(p,"Zone",Config.ZONES[zoneId].Name)
 end)
 z.Checkpoint.Touched:Connect(function(hit)
  local p=Players:GetPlayerFromCharacter(hit.Parent);if p and profile(p) then p:SetAttribute("CheckpointZone",zoneId);p:SetAttribute("CheckpointPosition",z.Checkpoint.Position+Vector3.new(0,4,0)) end
 end)
end
for _,piece in ipairs(Map.World:GetDescendants()) do
 if piece:IsA("BasePart") and piece:GetAttribute("BouncePad") then
  piece.Touched:Connect(function(hit)
   local p=Players:GetPlayerFromCharacter(hit.Parent)
   local rp=p and root(p)
   if rp and (rp.Position-piece.Position).Magnitude<8 then
    rp.AssemblyLinearVelocity=Vector3.new(rp.AssemblyLinearVelocity.X,68,rp.AssemblyLinearVelocity.Z)
   end
  end)
 end
end
-- Basic timed Sumo queue: entrants use identical movement stats; no paid advantage.
Map.SumoSignup.Touched:Connect(function(hit)
 local p=Players:GetPlayerFromCharacter(hit.Parent);if not p or sumoActive or not sumoSignupOpen or os.time()>sumoSignupEnds then return end
 if #sumoQueue<Config.SUMO.MAX_PLAYERS and not table.find(sumoQueue,p) then table.insert(sumoQueue,p);FX:FireClient(p,"SumoQueue",#sumoQueue) end
end)
local function startSumo()
 if sumoActive then return end
 sumoSignupOpen=false
 local entrants={};for _,p in ipairs(sumoQueue) do if p.Parent then table.insert(entrants,p) end end
 sumoQueue={}
 if #entrants<Config.SUMO.MIN_PLAYERS then sumoNext=os.time()+Config.SUMO.INTERVAL_SECONDS;return end
 sumoActive=true
 for i,p in ipairs(entrants) do
  local rp=root(p);local h=humanoid(p)
  if rp then local a=(i-1)*math.pi*2/#entrants;rp.CFrame=CFrame.new(math.cos(a)*20,5,math.sin(a)*20) end
  if h then h.WalkSpeed=Config.SUMO.BASE_WALK_SPEED;h.JumpPower=Config.SUMO.BASE_JUMP_POWER end
 end
 local alive=table.clone(entrants);local finish=os.clock()+Config.SUMO.ROUND_SECONDS
 task.spawn(function()
  while os.clock()<finish and #alive>1 do
   local radius=math.max(Config.SUMO.PLATFORM_END_RADIUS,Config.SUMO.PLATFORM_START_RADIUS-math.floor((Config.SUMO.ROUND_SECONDS-(finish-os.clock()))/Config.SUMO.SHRINK_INTERVAL)*Config.SUMO.SHRINK_STEP)
   Map.SumoPlatform.Size=Vector3.new(radius*2,3,radius*2)
   for i=1,#alive do for j=i+1,#alive do
    local a,b=root(alive[i]),root(alive[j])
    if a and b and (a.Position-b.Position).Magnitude<5 then
     local dir=(a.Position-b.Position).Unit;a:ApplyImpulse(dir*Config.SUMO.BUMP_IMPULSE*a.AssemblyMass);b:ApplyImpulse(-dir*Config.SUMO.BUMP_IMPULSE*b.AssemblyMass)
    end
   end end
   for i=#alive,1,-1 do local rp=root(alive[i]);if not rp or rp.Position.Y<Config.WORLD.SUMO_FALL_Y then table.remove(alive,i) end end
   task.wait(Config.SUMO.BUMP_CHECK_INTERVAL)
  end
  local winner=alive[1]
  for _,p in ipairs(entrants) do
   local d=profile(p)
   if d then
    if p==winner then d.Gems+=Config.SUMO.WIN_GEMS;d.Cash+=Config.SUMO.WIN_CASH;d.Stats.SumoWins+=1;addQuestProgress(p,"SumoWin",1);FX:FireClient(p,"SumoWin")
    else d.Gems+=Config.SUMO.PARTICIPATION_GEMS;d.Cash+=Config.SUMO.PARTICIPATION_CASH end
    updateStats(p)
    local b=base(p);local rp=root(p);if b and rp then rp.CFrame=b.Spawn.CFrame*CFrame.new(0,4,0) end
    local h=humanoid(p);if h then h.WalkSpeed=Config.SUMO.BASE_WALK_SPEED;h.JumpPower=Config.SUMO.BASE_JUMP_POWER end
   end
  end
  sumoActive=false;sumoNext=os.time()+Config.SUMO.INTERVAL_SECONDS;Map.SumoPlatform.Size=Vector3.new(Config.SUMO.ARENA_SIZE,3,Config.SUMO.ARENA_SIZE)
 end)
end
local function spawnMegaEgg()
 if megaEgg then return end
 local egg=Instance.new("Part");egg.Name="MegaEgg";egg.Shape=Enum.PartType.Ball;egg.Size=Vector3.new(Config.WORLD.MEGA_EGG_SIZE,Config.WORLD.MEGA_EGG_SIZE+4,Config.WORLD.MEGA_EGG_SIZE);egg.Anchored=true;egg.Material=Enum.Material.Neon;egg.Color=Config.PALETTE.LEMON;egg.CFrame=Map.MegaEggPad.CFrame*CFrame.new(0,Config.WORLD.MEGA_EGG_HEIGHT,0);egg.Parent=Map.World
 local prompt=Instance.new("ProximityPrompt");prompt.ActionText="SMASH";prompt.ObjectText="Mega Egg";prompt.MaxActivationDistance=Config.WORLD.MEGA_EGG_HIT_RANGE;prompt.Parent=egg;prompt.Triggered:Connect(function(p) FX:FireClient(p,"MegaReady") end)
 megaEgg=egg;megaHP=Config.MEGA_EGG.BASE_HP+Config.MEGA_EGG.HP_PER_PLAYER*#Players:GetPlayers();megaContrib={}
 FX:FireAllClients("MegaEgg",megaHP)
end
local function updatePasses(p,d)
 for name,pass in pairs(Config.MONETIZATION.Passes) do
  if pass.Id>0 then
   local ok,owned=pcall(function() return MarketplaceService:UserOwnsGamePassAsync(p.UserId,pass.Id) end)
   if ok then d.Passes[name]=owned;passCache[p.UserId..":"..name]=owned end
  end
 end
 if d.Passes.ExtraPads then d.Pads=math.min(Config.SLIMES.MAX_PADS,math.max(d.Pads,Config.SLIMES.START_PADS+6)) end
end
local function givePickaxe(character)
 local hand=character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
 if not hand then return end
 local old=character:FindFirstChild("CandyPickaxe");if old then old:Destroy() end
 local toolModel=Instance.new("Model");toolModel.Name="CandyPickaxe";toolModel.Parent=character
 local handle=Instance.new("Part");handle.Name="Handle";handle.Size=Vector3.new(.45,3.6,.45);handle.Color=Config.PALETTE.DARK;handle.Material=Enum.Material.SmoothPlastic;handle.CanCollide=false;handle.Massless=true;handle.Anchored=false;handle.CFrame=hand.CFrame*CFrame.new(0,-1,-.8)*CFrame.Angles(math.rad(25),0,math.rad(-35));handle.Parent=toolModel
 local hw=Instance.new("WeldConstraint");hw.Part0=hand;hw.Part1=handle;hw.Parent=handle
 local head=Instance.new("Part");head.Name="PickaxeHead";head.Size=Vector3.new(3.8,.9,1.1);head.Color=Config.PALETTE.PINK;head.Material=Enum.Material.Neon;head.CanCollide=false;head.Massless=true;head.Anchored=false;head.CFrame=handle.CFrame*CFrame.new(0,1.35,0)*CFrame.Angles(0,0,math.rad(90));head.Parent=toolModel
 local wh=Instance.new("WeldConstraint");wh.Part0=handle;wh.Part1=head;wh.Parent=head
end
Players.PlayerAdded:Connect(function(p)
 local d=Data.Load(p);if not d then p:Kick("Your data could not load safely. Please rejoin.");return end
 local b=assignBase(p);if not b then p:Kick("This server is full.");return end
 p:SetAttribute("CheckpointPosition",b.Spawn.Position+Vector3.new(0,4,0))
 runtimeSlimes[p]={};updatePasses(p,d);for _,pad in ipairs(b.Pads:GetChildren()) do pad.Transparency=(pad:GetAttribute("PadIndex") or 99)<=d.Pads and .18 or .78 end;updateStats(p)
 p.CharacterAdded:Connect(function(char)
  task.wait(Config.TUNING.PLAYER_SPAWN_DELAY);givePickaxe(char);local rp=char:FindFirstChild("HumanoidRootPart");if rp then local cp=p:GetAttribute("CheckpointPosition");rp.CFrame=cp and CFrame.new(cp) or b.Spawn.CFrame*CFrame.new(0,4,0) end
  local h=char:FindFirstChildOfClass("Humanoid");if h then h.WalkSpeed=p:GetAttribute("RideSpeed") or Config.WORLD.DEFAULT_WALK_SPEED;h.JumpPower=Config.WORLD.DEFAULT_JUMP_POWER end
 end)
 for _,stored in pairs(d.Slimes) do
  local pad=freePad(p,d)
  if pad then placeStoredSlime(p,stored,pad) else stored.Placed=false end
 end
 local elapsed=math.clamp(os.time()-(d.Stats.LastSeen or os.time()),0,Config.SLIMES.OFFLINE_MAX_SECONDS)
 local rate=0;for _,s in pairs(d.Slimes) do if s.Placed~=false then rate+=s.Income or 0 end end
 local offline=math.floor(rate*elapsed*Config.SLIMES.OFFLINE_RATE*multiplier(p,d))
 if d.Boosts.DoubleOffline then offline*=2;d.Boosts.DoubleOffline=false end
 d.Cash+=offline;p:SetAttribute("OfflineCash",offline)
 spawnEgg(p);spawnGuard(p,d.Zone)
 task.delay(1,function() if p.Parent then FX:FireClient(p,"Welcome",offline,state(p)) end end)
 task.delay(2,function() if p.Parent then updateFriendBonus(p);for _,other in ipairs(Players:GetPlayers()) do updateFriendBonus(other) end end end)
end)
Players.PlayerRemoving:Connect(function(p)
 local b=base(p);if b then
  b.Owner=nil;b.Model:SetAttribute("OwnerUserId",nil)
  for _,child in ipairs(b.Model:GetChildren()) do if child.Name:match("^Slime_") then child:Destroy() end end
  b.Piles:ClearAllChildren();for _,pad in ipairs(b.Pads:GetChildren()) do pad:SetAttribute("Occupied",false) end
 end
 local e=eggByPlayer[p];if e and e.Model then e.Model:Destroy() end
 for _,obj in ipairs(Map.World:GetChildren()) do if obj:GetAttribute("OwnerUserId")==p.UserId then obj:Destroy() end end
 eggByPlayer[p]=nil;runtimeSlimes[p]=nil;friendBonus[p]=nil;rateLimits[p]=nil
 if rideModels[p] then rideModels[p]:Destroy() end;rideModels[p]=nil
 Data.Unload(p);playerBase[p]=nil
 for _,other in ipairs(Players:GetPlayers()) do if other~=p then updateFriendBonus(other) end end
end)
-- Hide other players' personal eggs and nests locally. Server still owns all HP and rolls.
-- Pass ownership is cached; the server applies no paid Sumo stat advantage.
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(p,id,bought)
 if not bought then return end
 local d=profile(p);if not d then return end
 for name,pass in pairs(Config.MONETIZATION.Passes) do if pass.Id==id and id>0 then d.Passes[name]=true;passCache[p.UserId..":"..name]=true end end
end)
for name,product in pairs(Config.MONETIZATION.Products) do if product.Id>0 then products[product.Id]={Name=name,Config=product} end end
MarketplaceService.ProcessReceipt=function(receipt)
 local p=Players:GetPlayerByUserId(receipt.PlayerId);if not p then return Enum.ProductPurchaseDecision.NotProcessedYet end
 local d=profile(p);if not d then return Enum.ProductPurchaseDecision.NotProcessedYet end
 local id=tostring(receipt.PurchaseId)
 if Data.HasReceipt(d,id) then return Data.Save(p,false) and Enum.ProductPurchaseDecision.PurchaseGranted or Enum.ProductPurchaseDecision.NotProcessedYet end
 local item=products[receipt.ProductId];if not item then return Enum.ProductPurchaseDecision.NotProcessedYet end
 local name,cfg=item.Name,item.Config
 if name:match("^Gems") then d.Gems+=cfg.Gems
 elseif name=="Cash30m" or name=="Cash2h" then local r=0;for _,s in pairs(d.Slimes) do r+=s.Income or 0 end;d.Cash+=math.max(Config.MONETIZATION.CASH_PACK_MIN,r*cfg.Seconds)
 elseif name=="EggLuckPotion" then d.Boosts.LuckUntil=os.time()+cfg.Seconds
 elseif name=="DoubleOffline" then d.Boosts.DoubleOffline=true
 elseif name=="GuardShield" then d.Boosts.GuardShield=true
 elseif name=="GoldenEgg" then
  local r=randomRarity(p,d.Zone,3);if not addSlime(p,r,randomMutation(p)) then return Enum.ProductPurchaseDecision.NotProcessedYet end
 elseif name=="StarterPack" then
  if d.StarterPack.Purchased then return Enum.ProductPurchaseDecision.PurchaseGranted end
  if not addSlime(p,rarity("Epic"),mutation("Normal")) then return Enum.ProductPurchaseDecision.NotProcessedYet end
  d.StarterPack.Purchased=true;d.Boosts.LuckUntil=os.time()+900;d.Cosmetics.StarterHat=true
 else return Enum.ProductPurchaseDecision.NotProcessedYet end
 Data.RecordReceipt(d,id);updateStats(p)
 return Data.Save(p,false) and Enum.ProductPurchaseDecision.PurchaseGranted or Enum.ProductPurchaseDecision.NotProcessedYet
end
-- Shared income, playtime, session gifts, autosave and event rotation.
task.spawn(function()
 local lastEvent=os.time()
 while true do
  task.wait(Config.WORLD.CASH_TICK_SECONDS)
  for p,d in pairs(Data.Profiles()) do
   if p.Parent then
    local rp=root(p);local checkpoint=p:GetAttribute("CheckpointPosition")
    if rp and checkpoint and rp.Position.Y < Config.WORLD.FALL_RESET_Y then rp.CFrame=CFrame.new(checkpoint);rp.AssemblyLinearVelocity=Vector3.zero end
    local mult=multiplier(p,d)
    for _,s in pairs(runtimeSlimes[p] or {}) do
     local amount=(s.Pile:GetAttribute("Amount") or 0)+(s.Data.Income or 0)*mult
     if s.IsWild then amount=s.Pile:GetAttribute("Amount") or 0 end
     s.Pile:SetAttribute("Amount",amount)
     local gui=s.Pile:FindFirstChild("AmountGui");local label=gui and gui:FindFirstChild("TextLabel");if label then label.Text="$"..number(amount) end
    end
    d.Stats.PlaySeconds+=1;addQuestProgress(p,"PlaySeconds",1)
    if d.Daily.SessionGiftDay~=day() then d.Daily.SessionGiftDay=day();d.Daily.SessionClaims={};d.Daily.SessionPlaySeconds=0 end
    d.Daily.SessionPlaySeconds+=1
    for _,minutes in ipairs(Config.RETENTION.SESSION_GIFT_MINUTES) do
     local key=tostring(minutes)
     if d.Daily.SessionClaims[key]~=true and d.Daily.SessionPlaySeconds>=minutes*60 then
      d.Daily.SessionClaims[key]=true
      if minutes==10 or minutes==30 or minutes==60 then d.Gems+=5*math.floor(minutes/10) else d.Cash+=minutes*50 end
      FX:FireClient(p,"SessionGift",minutes)
     end
    end
    if d.Daily.Day~=day() then d.Daily.Claimed=false end
    if d.Stats.PlaySeconds%Config.AUTOSAVE_SECONDS==0 then Data.Save(p,false) end
    updateStats(p)
   end
  end
  if not sumoActive and not sumoSignupOpen and os.time()>=sumoNext then sumoSignupOpen=true;sumoSignupEnds=os.time()+Config.SUMO.SIGNUP_SECONDS;FX:FireAllClients("SumoSignup",Config.SUMO.SIGNUP_SECONDS) end
  if not sumoActive and sumoSignupOpen and os.time()>=sumoSignupEnds then startSumo() end
  if os.time()-lastMegaEgg>=Config.MEGA_EGG.INTERVAL_SECONDS then spawnMegaEgg();lastMegaEgg=os.time() end
  if os.time()-lastEvent>=1800 then
   local eligible={}
   for _,e in ipairs(Config.EVENTS) do if e.Id~="rainbow_weekend" and e.Id~="frozen_winter" then table.insert(eligible,e) end end
   local e=eligible[rng:NextInteger(1,#eligible)];eventName=e.Name;eventEnds=os.time()+e.Duration;lastEvent=os.time()
   FX:FireAllClients("Event",eventName,e.Duration)
  end
  if eventEnds>0 and os.time()>=eventEnds then eventName="";eventEnds=0 end
 end
end)
task.spawn(function()
 while true do
  task.wait(Config.PICKAXE.SWING_INTERVAL)
  for p,d in pairs(Data.Profiles()) do
   local egg=eggByPlayer[p]
   if d.Passes.AutoSmash and egg and egg.Model and egg.HP>0 then
    local rp=root(p)
    if rp and egg.Model.PrimaryPart and (rp.Position-egg.Model.PrimaryPart.Position).Magnitude<=Config.WORLD.EGG_MAX_DISTANCE then
     smash(p,egg.Model.Name)
    end
   end
  end
 end
end)
game:BindToClose(function() for p in pairs(Data.Profiles()) do Data.Save(p,true) end end)
