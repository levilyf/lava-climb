-- ServerScriptService.MapBuilder
-- All geometry is generated from simple Parts. No external assets.
local Lighting=game:GetService("Lighting")
local C=require(game:GetService("ReplicatedStorage").Shared.Config)
local Builder={}
local function part(parent,name,size,cf,color,material,shape)
 local p=Instance.new("Part"); p.Name=name;p.Size=size;p.CFrame=cf;p.Anchored=true;p.Material=material or Enum.Material.SmoothPlastic;p.Color=color
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Shape=shape or Enum.PartType.Block;p.Parent=parent;return p
end
local function sign(parent,text,cf,color)
 local p=part(parent,"Sign",Vector3.new(18,5,1),cf,C.PALETTE.DARK)
 local gui=Instance.new("SurfaceGui");gui.Face=Enum.NormalId.Front;gui.Parent=p
 local l=Instance.new("TextLabel");l.Size=UDim2.fromScale(1,1);l.BackgroundTransparency=1;l.Text=text;l.TextColor3=color;l.Font=Enum.Font.FredokaOne;l.TextScaled=true;l.Parent=gui
end
local function lighting()
 Lighting.Technology=Enum.Technology.Future;Lighting.ClockTime=C.LIGHTING.CLOCK_TIME;Lighting.Brightness=C.LIGHTING.BRIGHTNESS
 for _,name in ipairs({"SSAtmosphere","SSBloom","SSColor","SSRays"}) do local old=Lighting:FindFirstChild(name);if old then old:Destroy() end end
 local a=Instance.new("Atmosphere");a.Name="SSAtmosphere";a.Density=C.LIGHTING.ATMOSPHERE_DENSITY;a.Parent=Lighting
 local b=Instance.new("BloomEffect");b.Name="SSBloom";b.Intensity=C.LIGHTING.BLOOM_INTENSITY;b.Parent=Lighting
 local cc=Instance.new("ColorCorrectionEffect");cc.Name="SSColor";cc.Saturation=C.LIGHTING.SATURATION;cc.Parent=Lighting
 local r=Instance.new("SunRaysEffect");r.Name="SSRays";r.Intensity=C.LIGHTING.SUN_RAYS_INTENSITY;r.Parent=Lighting
end
function Builder.Build()
 local old=workspace:FindFirstChild("SlimeSmashWorld");if old then old:Destroy() end
 local world=Instance.new("Folder");world.Name="SlimeSmashWorld";world.Parent=workspace

 -- Create a reliable safety floor and a real Roblox SpawnLocation first.
 -- Even if later decoration or gameplay setup fails, players never fall into void.
 local safetyFloor=part(world,"EmergencyHubFloor",Vector3.new(220,8,220),CFrame.new(0,-8,0),C.PALETTE.MINT,Enum.Material.SmoothPlastic);safetyFloor.Transparency=1
 local spawn=Instance.new("SpawnLocation")
 spawn.Name="HubSpawn"
 spawn.Size=Vector3.new(12,1,12)
 spawn.CFrame=CFrame.new(0,5,0)
 spawn.Anchored=true
 spawn.CanCollide=true
 spawn.Neutral=true
 spawn.Enabled=true
 spawn.Duration=0
 spawn.Transparency=0.15
 spawn.Material=Enum.Material.Neon
 spawn.Color=C.PALETTE.LEMON
 spawn.Parent=world
 pcall(lighting)
 local hub=part(world,"HubIsland",Vector3.new(116,8,116),CFrame.new(0,0,0),C.PALETTE.MINT,nil,Enum.PartType.Cylinder);hub.CFrame*=CFrame.Angles(0,0,math.rad(90))
 local hubRim=part(world,"HubRim",Vector3.new(122,2,122),CFrame.new(0,-3,0),C.PALETTE.SKY,Enum.Material.SmoothPlastic,Enum.PartType.Cylinder);hubRim.CFrame*=CFrame.Angles(0,0,math.rad(90))
 local sumo=part(world,"SumoSignup",Vector3.new(14,1,14),CFrame.new(0,5,38),C.PALETTE.PINK,Enum.Material.Neon,Enum.PartType.Cylinder);sign(world,"SLIME SUMO",CFrame.new(0,11,48),C.PALETTE.PINK)
 local mega=part(world,"MegaEggPad",Vector3.new(18,2,18),CFrame.new(0,5,-38),C.PALETTE.LEMON,Enum.Material.Neon,Enum.PartType.Cylinder);sign(world,"MEGA EGG",CFrame.new(0,12,-48),C.PALETTE.LEMON)
 local bases={}
 for i=1,C.WORLD.BASE_COUNT do
  local angle=(i-1)*math.pi*2/C.WORLD.BASE_COUNT
  local center=Vector3.new(math.cos(angle)*C.WORLD.BASE_RADIUS,4,math.sin(angle)*C.WORLD.BASE_RADIUS)
  local model=Instance.new("Model");model.Name="Base"..i;model.Parent=world
  local platform=part(model,"BasePlatform",C.WORLD.BASE_SIZE,CFrame.new(center),({C.PALETTE.MINT,C.PALETTE.PINK,C.PALETTE.LEMON,C.PALETTE.SKY})[(i-1)%4+1])
  local baseSpawn=part(model,"BaseSpawn",Vector3.new(5,1,5),CFrame.new(center+Vector3.new(0,3,0)),C.PALETTE.WHITE,Enum.Material.Neon);baseSpawn.Transparency=0.35
  local pads=Instance.new("Folder");pads.Name="Pads";pads.Parent=model
  for n=1,C.SLIMES.MAX_PADS do
   local row=math.floor((n-1)/6);local col=(n-1)%6
   local pad=part(pads,"Pad"..n,Vector3.new(5,0.8,5),CFrame.new(center+Vector3.new((col-2.5)*C.WORLD.SLIME_PAD_SPACING,2.2,(row-1)*C.WORLD.SLIME_PAD_SPACING)),C.PALETTE.WHITE,Enum.Material.Neon,Enum.PartType.Cylinder)
   pad:SetAttribute("PadIndex",n);pad.Transparency=n<=C.SLIMES.START_PADS and 0.18 or 0.78
  end
  local piles=Instance.new("Folder");piles.Name="CashPiles";piles.Parent=model
  local podium=part(model,"ShowcasePodium",Vector3.new(8,2,8),CFrame.new(center+Vector3.new(0,2,-13)),C.PALETTE.LEMON,Enum.Material.Neon,Enum.PartType.Cylinder)
  bases[i]={Model=model,Spawn=baseSpawn,Pads=pads,Piles=piles,Podium=podium,Owner=nil}
 end
 local zones={}
 for _,z in ipairs(C.ZONES) do
  local m=Instance.new("Model");m.Name="Zone"..z.Id;m.Parent=world
  local island=part(m,"Island",Vector3.new(76,8,76),CFrame.new(z.Position),z.Color,nil,Enum.PartType.Cylinder);island.CFrame*=CFrame.Angles(0,0,math.rad(90))
  local egg=part(m,"PersonalEggSpawn",Vector3.new(10,1,10),CFrame.new(z.Position+Vector3.new(0,5,0)),z.Accent,Enum.Material.Neon,Enum.PartType.Cylinder);egg.Transparency=0.45
  local gate=part(m,"ZoneGate",Vector3.new(18,12,2),CFrame.new(z.Position+Vector3.new(0,6,39)),C.PALETTE.DARK)
  gate:SetAttribute("ZoneId",z.Id);sign(m,z.Name.."\n"..z.EggName,CFrame.new(z.Position+Vector3.new(0,14,43)),z.Accent)
  local climb=Instance.new("Folder");climb.Name="JellyClimb";climb.Parent=m
  for step=1,5 do
   local pos=z.Position+Vector3.new(step%2==0 and 17 or -17,3+step*2,18-step*8)
   local ledge=part(climb,"Ledge"..step,Vector3.new(14,2,10),CFrame.new(pos),z.Accent,step%2==0 and Enum.Material.Neon or Enum.Material.SmoothPlastic)
   if step==2 or step==4 then ledge:SetAttribute("Bounce",true) end
  end
  local checkpoint=part(m,"Checkpoint",Vector3.new(7,1,7),CFrame.new(z.Position+Vector3.new(0,5,-38)),C.PALETTE.LEMON,Enum.Material.Neon,Enum.PartType.Cylinder);checkpoint:SetAttribute("ZoneId",z.Id)
  local nest=part(m,"GuardedNest",Vector3.new(12,2,12),CFrame.new(z.Position+Vector3.new(25,5,0)),C.PALETTE.PINK,Enum.Material.Neon,Enum.PartType.Cylinder);nest:SetAttribute("ZoneId",z.Id)
  zones[z.Id]={Model=m,EggSpawn=egg,Gate=gate,Checkpoint=checkpoint,Nest=nest}
 end
 -- Wide connecting ledges make the mountain climb continuous and forgiving.
 for zoneIndex=1,#C.ZONES-1 do
  local from=C.ZONES[zoneIndex].Position
  local to=C.ZONES[zoneIndex+1].Position
  for step=1,8 do
   local alpha=step/9
   local x=(step%2==0 and 12 or -12)
   local pos=from:Lerp(to,alpha)+Vector3.new(x,math.sin(alpha*math.pi)*5,0)
   part(world,"JellyBridge_"..zoneIndex.."_"..step,Vector3.new(18,2,16),CFrame.new(pos),C.ZONES[zoneIndex+1].Accent,Enum.Material.SmoothPlastic)
   if step==3 or step==6 then
    local bounce=part(world,"BouncePad_"..zoneIndex.."_"..step,Vector3.new(8,1,8),CFrame.new(pos+Vector3.new(0,1.5,0)),C.PALETTE.LEMON,Enum.Material.Neon,Enum.PartType.Cylinder)
    bounce:SetAttribute("BouncePad",true)
   end
  end
 end
 local arena=part(world,"SumoArena",Vector3.new(C.SUMO.ARENA_SIZE,3,C.SUMO.ARENA_SIZE),CFrame.new(0,-18,0),C.PALETTE.PINK,Enum.Material.Neon,Enum.PartType.Cylinder);arena.CFrame*=CFrame.Angles(0,0,math.rad(90))
 return {World=world,HubSpawn=spawn,Bases=bases,Zones=zones,SumoSignup=sumo,SumoPlatform=arena,MegaEggPad=mega}
end
return Builder
