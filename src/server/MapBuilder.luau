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
local function orb(parent,name,pos,size,color,material)
 return part(parent,name,size,CFrame.new(pos),color,material or Enum.Material.SmoothPlastic,Enum.PartType.Ball)
end
local function tree(parent,pos,scale,leafColor)
 scale=scale or 1
 part(parent,"TreeTrunk",Vector3.new(2.2,8,2.2)*scale,CFrame.new(pos+Vector3.new(0,4*scale,0)),Color3.fromRGB(126,83,58),Enum.Material.Wood,Enum.PartType.Cylinder)
 orb(parent,"TreeCanopy",pos+Vector3.new(0,9*scale,0),Vector3.new(10,9,10)*scale,leafColor)
 orb(parent,"TreeCanopy",pos+Vector3.new(-3*scale,7*scale,1*scale),Vector3.new(6,6,6)*scale,leafColor)
 orb(parent,"TreeCanopy",pos+Vector3.new(3*scale,7.5*scale,-1*scale),Vector3.new(6,6,6)*scale,leafColor)
end
local function flower(parent,pos,color)
 part(parent,"FlowerStem",Vector3.new(.35,2,.35),CFrame.new(pos+Vector3.new(0,1,0)),Color3.fromRGB(78,166,111),Enum.Material.SmoothPlastic)
 orb(parent,"FlowerBloom",pos+Vector3.new(0,2.2,0),Vector3.new(1.8,1.1,1.8),color,Enum.Material.Neon)
end
local function rock(parent,pos,size,color)
 local p=part(parent,"IslandRock",size,CFrame.new(pos)*CFrame.Angles(math.rad(12),math.rad(24),math.rad(8)),color,Enum.Material.Slate,Enum.PartType.Ball)
 p.CanCollide=true
end
local function islandDecor(parent,center,zoneId,accent)
 local rng=Random.new(zoneId*917)
 local greens={Color3.fromRGB(86,190,120),Color3.fromRGB(104,205,133),Color3.fromRGB(66,166,111)}
 for i=1,10 do
  local a=(i-1)*math.pi/5
  local radius=rng:NextNumber(43,49)
  local pos=center+Vector3.new(math.cos(a)*radius,4,math.sin(a)*radius)
  if zoneId==1 then tree(parent,pos,rng:NextNumber(.7,1),greens[(i-1)%#greens+1])
  else
   rock(parent,pos,Vector3.new(rng:NextNumber(5,9),rng:NextNumber(4,8),rng:NextNumber(5,9)),accent)
   orb(parent,"ZoneCrystal",pos+Vector3.new(0,5,0),Vector3.new(2,7,2),accent,Enum.Material.Neon)
  end
 end
 if zoneId==1 then
  for i=1,24 do
   local a=i*math.pi*2/24
   local pos=center+Vector3.new(math.cos(a)*31,4.7,math.sin(a)*31)
   flower(parent,pos,({C.PALETTE.PINK,C.PALETTE.LEMON,C.PALETTE.WHITE,C.PALETTE.GRAPE})[(i-1)%4+1])
  end
 else
  for i=1,8 do
   local a=i*math.pi/4
   local pos=center+Vector3.new(math.cos(a)*25,5,math.sin(a)*25)
   orb(parent,"FloatingCrystal",pos+Vector3.new(0,5,0),Vector3.new(3,9,3),accent,Enum.Material.Neon)
  end
 end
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
 local hubRim=part(world,"HubRim",Vector3.new(122,2,122),CFrame.new(0,-3,0),C.PALETTE.SKY,Enum.Material.SmoothPlastic,Enum.PartType.Cylinder);hubRim.CFrame*=CFrame.Angles(0,0,math.rad(90))\n local hubRing=part(world,"HubInlay",Vector3.new(96,0.5,96),CFrame.new(0,4.15,0),C.PALETTE.WHITE,Enum.Material.SmoothPlastic,Enum.PartType.Cylinder);hubRing.CFrame*=CFrame.Angles(0,0,math.rad(90))
 local sumo=part(world,"SumoSignup",Vector3.new(14,1,14),CFrame.new(0,5,38),C.PALETTE.PINK,Enum.Material.Neon,Enum.PartType.Cylinder);sign(world,"SLIME SUMO",CFrame.new(0,11,48),C.PALETTE.PINK)
 local mega=part(world,"MegaEggPad",Vector3.new(18,2,18),CFrame.new(0,5,-38),C.PALETTE.LEMON,Enum.Material.Neon,Enum.PartType.Cylinder);sign(world,"MEGA EGG",CFrame.new(0,12,-48),C.PALETTE.LEMON)
 local bases={}
 for i=1,C.WORLD.BASE_COUNT do
  local angle=(i-1)*math.pi*2/C.WORLD.BASE_COUNT
  local center=Vector3.new(math.cos(angle)*C.WORLD.BASE_RADIUS,4,math.sin(angle)*C.WORLD.BASE_RADIUS)
  local model=Instance.new("Model");model.Name="Base"..i;model.Parent=world
  local baseColor=({C.PALETTE.MINT,C.PALETTE.PINK,C.PALETTE.LEMON,C.PALETTE.SKY})[(i-1)%4+1]\n  local trim=part(model,"BaseTrim",Vector3.new(C.WORLD.BASE_SIZE.X+4,2,C.WORLD.BASE_SIZE.Z+4),CFrame.new(center+Vector3.new(0,-1,0)),C.PALETTE.DARK,Enum.Material.SmoothPlastic)\n  local platform=part(model,"BasePlatform",C.WORLD.BASE_SIZE,CFrame.new(center),baseColor)
  local baseSpawn=part(model,"BaseSpawn",Vector3.new(5,1,5),CFrame.new(center+Vector3.new(0,3,0)),C.PALETTE.WHITE,Enum.Material.Neon);baseSpawn.Transparency=0.35\n  local signPost=part(model,"BaseSignPost",Vector3.new(1,7,1),CFrame.new(center+Vector3.new(0,5,-15)),C.PALETTE.DARK,Enum.Material.Metal)\n  sign(model,"SLIME BASE "..i,CFrame.new(center+Vector3.new(0,10,-15)),baseColor)\n  local canopy=part(model,"BaseCanopy",Vector3.new(28,1.2,9),CFrame.new(center+Vector3.new(0,9,11)),baseColor,Enum.Material.SmoothPlastic);canopy.CanCollide=false\n  for side=-1,1,2 do part(model,"CanopyPost",Vector3.new(1,7,1),CFrame.new(center+Vector3.new(side*12,5,11)),C.PALETTE.WHITE,Enum.Material.Metal) end\n  local direction=Vector3.new(math.cos((i-1)*math.pi*2/C.WORLD.BASE_COUNT),0,math.sin((i-1)*math.pi*2/C.WORLD.BASE_COUNT))\n  local pathStart=direction*55+Vector3.new(0,5.1,0);local pathEnd=center-direction*17+Vector3.new(0,5.1,0);local pathMid=(pathStart+pathEnd)/2\n  local walkway=part(world,"BaseWalkway"..i,Vector3.new(12,1,(pathEnd-pathStart).Magnitude),CFrame.lookAt(pathMid,pathEnd),C.PALETTE.WHITE,Enum.Material.SmoothPlastic)\n  for edge=-1,1,2 do part(world,"WalkwayRail"..i,Vector3.new(1,2,(pathEnd-pathStart).Magnitude),CFrame.lookAt(pathMid+Vector3.new(-direction.Z,0,direction.X)*edge*6+Vector3.new(0,1,0),pathEnd+Vector3.new(-direction.Z,0,direction.X)*edge*6),baseColor,Enum.Material.SmoothPlastic) end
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
  local island\n  if z.Id==1 then island=hub else island=part(m,"Island",Vector3.new(76,8,76),CFrame.new(z.Position),z.Color,nil,Enum.PartType.Cylinder);island.CFrame*=CFrame.Angles(0,0,math.rad(90)) end\n  local rim=part(m,"IslandRim",Vector3.new(82,2,82),CFrame.new(z.Position+Vector3.new(0,-4,0)),C.PALETTE.DARK,Enum.Material.Slate,Enum.PartType.Cylinder);rim.CFrame*=CFrame.Angles(0,0,math.rad(90))\n  islandDecor(m,z.Position,z.Id,z.Accent)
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
   local bridge=part(world,"JellyBridge_"..zoneIndex.."_"..step,Vector3.new(18,2,16),CFrame.new(pos),C.ZONES[zoneIndex+1].Color,Enum.Material.SmoothPlastic)\n   local bridgeGlow=part(world,"BridgeGlow_"..zoneIndex.."_"..step,Vector3.new(10,.35,12),CFrame.new(pos+Vector3.new(0,1.15,0)),C.ZONES[zoneIndex+1].Accent,Enum.Material.Neon);bridgeGlow.CanCollide=false
   if step==3 or step==6 then
    local bounce=part(world,"BouncePad_"..zoneIndex.."_"..step,Vector3.new(8,1,8),CFrame.new(pos+Vector3.new(0,1.5,0)),C.PALETTE.LEMON,Enum.Material.Neon,Enum.PartType.Cylinder)
    bounce:SetAttribute("BouncePad",true)
   end
  end
 end
 local arena=part(world,"SumoArena",Vector3.new(C.SUMO.ARENA_SIZE,3,C.SUMO.ARENA_SIZE),CFrame.new(0,-18,0),C.PALETTE.PINK,Enum.Material.Neon,Enum.PartType.Cylinder);arena.CFrame*=CFrame.Angles(0,0,math.rad(90))\n local cloudFolder=Instance.new("Folder");cloudFolder.Name="SkyDecor";cloudFolder.Parent=world\n for i=1,14 do local a=i*math.pi*2/14;local pos=Vector3.new(math.cos(a)*155,78,math.sin(a)*155);orb(cloudFolder,"Cloud",pos,Vector3.new(18,7,12),Color3.fromRGB(245,250,255),Enum.Material.SmoothPlastic) end
 return {World=world,HubSpawn=spawn,Bases=bases,Zones=zones,SumoSignup=sumo,SumoPlatform=arena,MegaEggPad=mega}
end
return Builder
