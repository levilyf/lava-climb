-- StarterPlayerScripts.GameHUD
-- Large touch controls and compact progression display.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local Tween=game:GetService("TweenService")
local player=Players.LocalPlayer
local remotes=RS:WaitForChild("SlimeSmashRemotes")
local Action=remotes:WaitForChild("Action")
local State=remotes:WaitForChild("State")
local FX=remotes:WaitForChild("FX")
local Config=require(RS.Shared.Config)
local gui=Instance.new("ScreenGui");gui.Name="SlimeSmashHUD";gui.ResetOnSpawn=false;gui.DisplayOrder=30;gui.Parent=player:WaitForChild("PlayerGui")
local scale=Instance.new("UIScale");scale.Scale=math.clamp(workspace.CurrentCamera.ViewportSize.X/430,0.78,1.12);scale.Parent=gui
local function corner(x,r) local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,r or 16);c.Parent=x end
local function label(parent,txt,size,pos,font,color)
 local l=Instance.new("TextLabel");l.Size=size;l.Position=pos;l.BackgroundTransparency=1;l.Text=txt;l.Font=Enum.Font.FredokaOne;l.TextSize=font or 20;l.TextColor3=color or Config.PALETTE.DARK;l.Parent=parent;return l
end
local function button(parent,txt,size,pos,color)
 local b=Instance.new("TextButton");b.Size=size;b.Position=pos;b.BackgroundColor3=color;b.Text=txt;b.TextColor3=Config.PALETTE.DARK;b.Font=Enum.Font.FredokaOne;b.TextScaled=true;b.Parent=parent;corner(b,16);return b
end
local top=Instance.new("Frame");top.Size=UDim2.new(1,-24,0,108);top.Position=UDim2.fromOffset(12,8);top.BackgroundColor3=Config.PALETTE.WHITE;top.BackgroundTransparency=0.08;top.Parent=gui;corner(top,18)
local cash=label(top,"$0",UDim2.new(.42,0,0,32),UDim2.fromOffset(12,6),24)
local gems=label(top,"◆ 0",UDim2.new(.3,0,0,30),UDim2.new(.68,0,0,6),20,Config.PALETTE.GRAPE)
local income=label(top,"+$0/sec",UDim2.new(.42,0,0,24),UDim2.fromOffset(12,40),16)
local zone=label(top,"MEADOW",UDim2.new(.5,0,0,24),UDim2.new(.48,0,0,40),16)
local power=label(top,"PICKAXE +1",UDim2.new(.5,0,0,24),UDim2.fromOffset(12,74),15)
local smash=button(gui,"HOLD TO SMASH",UDim2.fromOffset(190,70),UDim2.new(.5,-95,1,-92),Config.PALETTE.PINK)
local upgrade=button(gui,"+1 POWER",UDim2.fromOffset(110,48),UDim2.new(1,-122,1,-150),Config.PALETTE.LEMON)
local padUpgrade=button(gui,"+1 PAD",UDim2.fromOffset(110,44),UDim2.new(1,-122,1,-202),Config.PALETTE.SKY)
local odds=button(gui,"ODDS",UDim2.fromOffset(86,40),UDim2.new(1,-98,0,222),Config.PALETTE.LEMON)
local mega=button(gui,"MEGA SMASH",UDim2.fromOffset(150,54),UDim2.new(.5,-75,1,-168),Config.PALETTE.LEMON);mega.Visible=false
local ride=button(gui,"RIDE",UDim2.fromOffset(86,46),UDim2.new(0,12,1,-150),Config.PALETTE.MINT)
local daily=button(gui,"DAILY",UDim2.fromOffset(86,40),UDim2.new(0,12,0,126),Config.PALETTE.SKY)
local nextZone=button(gui,"NEXT ZONE",UDim2.fromOffset(110,42),UDim2.new(1,-122,0,126),Config.PALETTE.GRAPE)
local rebirth=button(gui,"REBIRTH",UDim2.fromOffset(86,40),UDim2.new(0,12,0,174),Config.PALETTE.LEMON)
local quests=button(gui,"QUESTS",UDim2.fromOffset(86,40),UDim2.new(0,12,0,222),Config.PALETTE.PINK)
local slimedex=button(gui,"SLIMEDEX",UDim2.fromOffset(86,40),UDim2.new(0,12,0,270),Config.PALETTE.GRAPE)
local settings=button(gui,"SETTINGS",UDim2.fromOffset(86,40),UDim2.new(1,-98,0,270),Config.PALETTE.WHITE)
local invite=button(gui,"INVITE",UDim2.fromOffset(86,40),UDim2.new(1,-98,0,174),Config.PALETTE.SKY)
local toast=label(gui,"",UDim2.new(.82,0,0,46),UDim2.new(.09,0,.36,0),22);toast.BackgroundColor3=Config.PALETTE.LEMON;toast.BackgroundTransparency=0;toast.Visible=false;corner(toast,14)
local panel=Instance.new("Frame");panel.Size=UDim2.new(.84,0,0,230);panel.Position=UDim2.new(.08,0,.3,0);panel.BackgroundColor3=Config.PALETTE.WHITE;panel.Visible=false;panel.Parent=gui;corner(panel,18)
local ptitle=label(panel,"DAILY REWARD",UDim2.new(1,-20,0,40),UDim2.fromOffset(10,8),22)
local pbody=label(panel,"7-day streak rewards. Day 7 gives a guaranteed Epic slime.",UDim2.new(1,-28,0,110),UDim2.fromOffset(14,58),17);pbody.TextWrapped=true;pbody.TextYAlignment=Enum.TextYAlignment.Top
local claim=button(panel,"CLAIM",UDim2.fromOffset(100,42),UDim2.new(0,12,1,-54),Config.PALETTE.MINT)
local close=button(panel,"CLOSE",UDim2.fromOffset(100,42),UDim2.new(1,-112,1,-54),Config.PALETTE.PINK)
close.Activated:Connect(function() panel.Visible=false end)
local state,eggId,holding=nil,"",false
local claimMode="Daily"
local lowGraphics=false
local tutorial=label(gui,"STEP 1: HOLD SMASH ON THE EGG",UDim2.new(.8,0,0,36),UDim2.new(.1,0,.22,0),18,Config.PALETTE.DARK)
tutorial.BackgroundColor3=Config.PALETTE.LEMON;tutorial.BackgroundTransparency=.05;corner(tutorial,12)
local function fmt(n)
 local suffix={"","K","M","B","T","Qa"};local i=1
 while n>=1000 and i<#suffix do n/=1000;i+=1 end
 return i==1 and tostring(math.floor(n)) or string.format("%.1f%s",n,suffix[i])
end
local function toastMsg(s) toast.Text=s;toast.Visible=true;task.delay(2.5,function() if toast.Parent then toast.Visible=false end end) end
local function refresh()
 local ok,s=pcall(function() return State:InvokeServer() end);if not ok or not s then return end
 state=s;cash.Text="$"..fmt(s.Cash or 0);gems.Text="◆ "..fmt(s.Gems or 0);income.Text="+$"..fmt(s.Income or 0).."/sec"
 zone.Text=string.upper(s.ZoneName or "MEADOW").."  |  LUCKY: "..string.upper(s.ZoneOfDayName or "NONE");power.Text="PICKAXE +"..tostring(s.PickaxePower or 1)
 upgrade.Text="+1 POWER\n$"..fmt(s.UpgradeCost or 25);nextZone.Text="NEXT ZONE\n$"..fmt(s.ZoneCost or 0)
 eggId=s.EggId or "";tutorial.Visible=not(s.Tutorial and s.Tutorial.Complete);if s.Tutorial then tutorial.Text=s.Tutorial.Step==0 and "STEP 1: HOLD SMASH ON THE 5 HP EGG" or (s.Tutorial.Step==1 and "STEP 2: RIDE YOUR NEW SLIME" or "STEP 3: COLLECT CASH AT YOUR BASE") end;daily.Text=s.DailyClaimed and "DAILY ✓" or "DAILY •"
end
local function smashLoop()
 if holding then return end;holding=true
 task.spawn(function()
  while holding do if eggId~="" then Action:FireServer("Smash",eggId) end;task.wait(Config.UI.SMASH_HOLD_INTERVAL) end
 end)
end
local function stopSmash() holding=false end
smash.InputBegan:Connect(function(input) if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then smashLoop() end end)
smash.InputEnded:Connect(stopSmash);UIS.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then stopSmash() end end)
upgrade.Activated:Connect(function() Action:FireServer("UpgradePickaxe");task.delay(.2,refresh) end)
padUpgrade.Activated:Connect(function() Action:FireServer("UpgradePads");task.delay(.2,refresh) end)
odds.Activated:Connect(function() local t="EGG ODDS\\n";if state and state.ZoneOdds then for name,chance in pairs(state.ZoneOdds) do t=t..name..": "..tostring(chance).."%\\n" end end;pbody.Text=t;ptitle.Text="THIS EGG";claim.Visible=false;panel.Visible=true end)
local megaHolding=false
mega.InputBegan:Connect(function(input)
 if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then
  megaHolding=true
  task.spawn(function() while megaHolding do Action:FireServer("MegaSmash");task.wait(.25) end end)
 end
end)
mega.InputEnded:Connect(function() megaHolding=false end)
ride.Activated:Connect(function() if state and state.FirstSlimeId then Action:FireServer("Ride",state.FirstSlimeId) end end)
nextZone.Activated:Connect(function() if state then Action:FireServer("UnlockZone",state.Zone+1);task.delay(.3,refresh) end end)
rebirth.Activated:Connect(function() Action:FireServer("Rebirth");task.delay(.3,refresh) end)
invite.Activated:Connect(function() Action:FireServer("Invite") end)
daily.Activated:Connect(function() claimMode="Daily";ptitle.Text="DAILY REWARD";pbody.Text="7-day streak. Day 7: guaranteed Epic slime. Daily reset is 00:00 UTC.";claim.Text="CLAIM";claim.Visible=not(state and state.DailyClaimed);panel.Visible=true end)
quests.Activated:Connect(function()
 claimMode="Quest";ptitle.Text="DAILY QUESTS";local text=""
 local all=true
 for _,q in ipairs((state and state.DailyQuests) or {}) do
  local def
  for _,item in ipairs(Config.RETENTION.QUESTS) do if item.Id==q.Id then def=item end end
  if def then text=text..def.Name.."  "..tostring(q.Progress or 0).."/"..tostring(def.Target)..(q.Claimed and "  ✓" or "").."\n";if not q.Claimed then all=false end end
 end
 pbody.Text=text~="" and text or "Your three daily quests will appear here."
 if all and state and state.DailyQuests and #state.DailyQuests==Config.RETENTION.DAILY_QUEST_COUNT and not state.QuestChestClaimed then claimMode="Chest";claim.Text="CLAIM CHEST";claim.Visible=true else claim.Text="CLAIM QUEST";claim.Visible=true end
 panel.Visible=true
end)
slimedex.Activated:Connect(function()
 claim.Visible=false;ptitle.Text="SLIMEDEX"
 local pct=state and state.SlimedexPercent or 0
 pbody.Text=tostring(pct).."% discovered. Next rewards: 10%, 25%, 50% and 100%. Keep hatching new rarities and mutations!"
 panel.Visible=true
end)
settings.Activated:Connect(function()
 claimMode="LowGraphics";claim.Visible=true;claim.Text="TOGGLE LOW GRAPHICS";ptitle.Text="SETTINGS";pbody.Text="Low Graphics: "..(lowGraphics and "ON" or "OFF")..". Music and SFX are disabled until verified audio IDs are supplied.";panel.Visible=true
end)
claim.Activated:Connect(function()
 if claimMode=="Daily" then Action:FireServer("ClaimDaily")
 elseif claimMode=="Chest" then Action:FireServer("ClaimQuestChest")
 elseif claimMode=="LowGraphics" then lowGraphics=not lowGraphics;game:GetService("Lighting").GlobalShadows=not lowGraphics;pbody.Text="Low Graphics: "..(lowGraphics and "ON" or "OFF");toastMsg("Low Graphics "..(lowGraphics and "ON" or "OFF"));return
 else Action:FireServer("ClaimQuest") end
 panel.Visible=false;task.delay(.3,refresh)
end)
FX.OnClientEvent:Connect(function(kind,a,b,c)
 if kind=="Hit" then local size=smash.Size;smash.Size=size-UDim2.fromOffset(4,4);Tween:Create(smash,TweenInfo.new(.1),{Size=size}):Play();toastMsg("EGG HP "..tostring(a))
 elseif kind=="Hatch" then toastMsg(tostring(a).." "..tostring(b).." SLIME  +$"..fmt(c).."/sec")
 elseif kind=="Collect" then toastMsg("+$"..fmt(a))
 elseif kind=="Upgrade" then toastMsg("PICKAXE POWER +"..tostring(a))
 elseif kind=="Zone" then toastMsg("ZONE REACHED: "..tostring(a))
 elseif kind=="GatePurchased" then toastMsg("UNLOCKED! CLIMB TO THE GATE: "..tostring(a))
 elseif kind=="Announcement" then toastMsg(tostring(a))
 elseif kind=="Event" then toastMsg("SERVER EVENT: "..tostring(a).."  ("..tostring(b).."s)")
 elseif kind=="SessionGift" then toastMsg("SESSION GIFT CLAIMED: "..tostring(a).." MIN")
 elseif kind=="Shield" then toastMsg(tostring(a))
 elseif kind=="Rebirth" then toastMsg("REBIRTH "..tostring(a).." COMPLETE!")
 elseif kind=="Tutorial" then tutorial.Text=tostring(a);tutorial.Visible=true
 elseif kind=="PadUpgrade" then toastMsg("PAD UNLOCKED: "..tostring(a))
 elseif kind=="QuestClaimed" then toastMsg("QUEST COMPLETE: "..tostring(a))
 elseif kind=="QuestChest" then toastMsg("QUEST CHEST CLAIMED! +GEMS")
 elseif kind=="SumoSignup" then toastMsg("SLIME SUMO SIGN-UP IS OPEN!")
 elseif kind=="SumoQueue" then toastMsg("JOINED SUMO QUEUE")
 elseif kind=="SumoWin" then toastMsg("SUMO CHAMPION! +GEMS +CASH")
 elseif kind=="MegaEgg" then mega.Visible=true;toastMsg("MEGA EGG IS HERE! SMASH IT TOGETHER!")
 elseif kind=="MegaDone" then mega.Visible=false;megaHolding=false;toastMsg("MEGA EGG HATCHED!")
 elseif kind=="Nest" or kind=="NestWin" or kind=="NestFail" then toastMsg(tostring(a))
 elseif kind=="Welcome" and a>0 then toastMsg("WELCOME BACK  +$"..fmt(a))
 end
end)
local function hideForeignEggs(folder)
 for _,obj in ipairs(folder:GetDescendants()) do
  if obj:IsA("BasePart") and obj:GetAttribute("OwnerUserId") and obj:GetAttribute("OwnerUserId")~=player.UserId then obj.LocalTransparencyModifier=1 end
  if obj:IsA("Model") and (obj.Name:match("^PersonalEgg_") or obj.Name:match("^NestEgg_") or obj.Name:match("^GuardedNestEgg_")) then
   local owner=obj:GetAttribute("OwnerUserId")
   if owner and owner~=player.UserId then
    for _,part in ipairs(obj:GetDescendants()) do
     if part:IsA("BasePart") then part.LocalTransparencyModifier=1 end
     if part:IsA("ProximityPrompt") then part.Enabled=false end
    end
   end
  end
 end
end
task.spawn(function()
 while gui.Parent do
  local world=workspace:FindFirstChild("SlimeSmashWorld")
  if world then hideForeignEggs(world) end
  refresh();task.wait(1)
 end
end)
