-- ServerScriptService.MapBuilder
-- Slime Smash: procedural low-poly island world.
-- Geometry is intentionally built from a small set of reusable primitive shapes.
local Lighting=game:GetService("Lighting")
local C=require(game:GetService("ReplicatedStorage").Shared.Config)
local Builder={}

local function part(parent,name,size,cf,color,material,shape)
 local p=Instance.new("Part")
 p.Name=name
 p.Size=size
 p.CFrame=cf
 p.Anchored=true
 p.Material=material or Enum.Material.SmoothPlastic
 p.Color=color
 p.TopSurface=Enum.SurfaceType.Smooth
 p.BottomSurface=Enum.SurfaceType.Smooth
 p.Shape=shape or Enum.PartType.Block
 p.Parent=parent
 return p
end

-- Roblox cylinders run along local X. Rotate them so their long axis is vertical.
local function disc(parent,name,diameter,thickness,position,color,material)
 local p=part(parent,name,Vector3.new(thickness,diameter,diameter),CFrame.new(position)*CFrame.Angles(0,0,math.rad(90)),color,material,Enum.PartType.Cylinder)
 return p
end
local function column(parent,name,diameter,height,position,color,material)
 return part(parent,name,Vector3.new(height,diameter,diameter),CFrame.new(position)*CFrame.Angles(0,0,math.rad(90)),color,material,Enum.PartType.Cylinder)
end
local function orb(parent,name,pos,size,color,material)
 return part(parent,name,size,CFrame.new(pos),color,material or Enum.Material.SmoothPlastic,Enum.PartType.Ball)
end
local function sign(parent,text,cf,color,width,height)
 local p=part(parent,"SignBoard",Vector3.new(width or 16,height or 4,0.8),cf,C.PALETTE.DARK,Enum.Material.SmoothPlastic)
 local gui=Instance.new("SurfaceGui")
 gui.Face=Enum.NormalId.Front
 gui.LightInfluence=0
 gui.PixelsPerStud=45
 gui.Parent=p
 local l=Instance.new("TextLabel")
 l.Size=UDim2.fromScale(1,1)
 l.BackgroundTransparency=1
 l.Text=text
 l.TextColor3=color
 l.Font=Enum.Font.FredokaOne
 l.TextScaled=true
 l.Parent=gui
 return p
end
local function tree(parent,pos,scale,leafColor)
 scale=scale or 1
 column(parent,"TreeTrunk",1.8*scale,7*scale,pos+Vector3.new(0,3.5*scale,0),Color3.fromRGB(126,83,58),Enum.Material.Wood)
 orb(parent,"TreeCanopy",pos+Vector3.new(0,8*scale,0),Vector3.new(10,9,10)*scale,leafColor)
 orb(parent,"TreeCanopy",pos+Vector3.new(-3*scale,6.7*scale,1*scale),Vector3.new(6.5,6,6.5)*scale,leafColor)
 orb(parent,"TreeCanopy",pos+Vector3.new(3*scale,7*scale,-1*scale),Vector3.new(6.5,6.5,6.5)*scale,leafColor)
end
local function flower(parent,pos,color,scale)
 scale=scale or 1
 column(parent,"FlowerStem",0.25*scale,1.5*scale,pos+Vector3.new(0,.75*scale,0),Color3.fromRGB(78,166,111),Enum.Material.SmoothPlastic)
 orb(parent,"FlowerBloom",pos+Vector3.new(0,1.65*scale,0),Vector3.new(1.3,0.8,1.3)*scale,color,Enum.Material.Neon)
 for i=1,4 do
  local a=i*math.pi/2
  orb(parent,"FlowerPetal",pos+Vector3.new(math.cos(a)*.55*scale,1.6*scale,math.sin(a)*.55*scale),Vector3.new(.8,.45,.8)*scale,color)
 end
end
local function rock(parent,pos,size,color)
 local p=orb(parent,"LowPolyRock",pos,size,color,Enum.Material.Slate)
 p.CFrame=CFrame.new(pos)*CFrame.Angles(math.rad(8),math.rad(19),math.rad(13))
end
local function path(parent,name,a,b,width,color,y)
 local mid=(a+b)/2
 local length=(b-a).Magnitude
 local p=part(parent,name,Vector3.new(width,.45,length),CFrame.lookAt(Vector3.new(mid.X,y,mid.Z),Vector3.new(b.X,y,b.Z)),color,Enum.Material.Slate)
 return p
end
local function lighting()
 Lighting.Technology=Enum.Technology.Future
 Lighting.ClockTime=C.LIGHTING.CLOCK_TIME
 Lighting.Brightness=2.2
 Lighting.Ambient=Color3.fromRGB(145,151,170)
 Lighting.OutdoorAmbient=Color3.fromRGB(170,185,205)
 for _,name in ipairs({"SSAtmosphere","SSBloom","SSColor","SSRays"}) do
  local old=Lighting:FindFirstChild(name)
  if old then old:Destroy() end
 end
 local a=Instance.new("Atmosphere")
 a.Name="SSAtmosphere";a.Density=.22;a.Offset=.15;a.Color=Color3.fromRGB(205,231,255);a.Decay=Color3.fromRGB(120,160,190);a.Glare=.15;a.Haze=1.2;a.Parent=Lighting
 local b=Instance.new("BloomEffect")
 b.Name="SSBloom";b.Intensity=.22;b.Size=24;b.Threshold=1.1;b.Parent=Lighting
 local cc=Instance.new("ColorCorrectionEffect")
 cc.Name="SSColor";cc.Saturation=.12;cc.Contrast=.04;cc.Brightness=.02;cc.Parent=Lighting
 local r=Instance.new("SunRaysEffect")
 r.Name="SSRays";r.Intensity=.045;r.Spread=.8;r.Parent=Lighting
end

local function buildMeadowDecor(parent)
 local rng=Random.new(4102)
 local greens={Color3.fromRGB(82,177,112),Color3.fromRGB(102,196,121),Color3.fromRGB(125,211,137)}
 -- Tree clusters around the outer rim leave the central play space open.
 for i=1,16 do
  local a=(i-1)*math.pi*2/16
  local radius=rng:NextNumber(46,53)
  local pos=Vector3.new(math.cos(a)*radius,4.5,math.sin(a)*radius)
  tree(parent,pos,rng:NextNumber(.72,1.05),greens[(i-1)%#greens+1])
 end
 -- Garden beds and small flowers frame the plaza paths.
 for i=1,32 do
  local a=i*math.pi*2/32
  local radius=(i%2==0) and 35 or 39
  flower(parent,Vector3.new(math.cos(a)*radius,4.55,math.sin(a)*radius),({C.PALETTE.PINK,C.PALETTE.LEMON,C.PALETTE.WHITE,C.PALETTE.GRAPE})[(i-1)%4+1],rng:NextNumber(.75,1.05))
 end
 for i=1,10 do
  local a=i*math.pi*2/10
  local pos=Vector3.new(math.cos(a)*48,4.5,math.sin(a)*48)
  rock(parent,pos,Vector3.new(4,2.5,3),Color3.fromRGB(126,164,133))
 end
end

local function buildZoneDecor(parent,z)
 if z.Id==1 then return end
 local rng=Random.new(z.Id*917)
 for i=1,12 do
  local a=(i-1)*math.pi/6
  local radius=rng:NextNumber(30,35)
  local pos=z.Position+Vector3.new(math.cos(a)*radius,5,math.sin(a)*radius)
  rock(parent,pos,Vector3.new(rng:NextNumber(4,7),rng:NextNumber(3,6),rng:NextNumber(4,7)),z.Accent)
  if i%2==0 then
   column(parent,"ZoneCrystal",2.8,rng:NextNumber(6,10),pos+Vector3.new(0,4,0),z.Accent,Enum.Material.Neon)
  end
 end
 for i=1,7 do
  local a=i*math.pi*2/7
  orb(parent,"FloatingCrystal",z.Position+Vector3.new(math.cos(a)*23,10,math.sin(a)*23),Vector3.new(2.5,6,2.5),z.Accent,Enum.Material.Neon)
 end
end

function Builder.Build()
 local old=workspace:FindFirstChild("SlimeSmashWorld")
 if old then old:Destroy() end
 local world=Instance.new("Folder")
 world.Name="SlimeSmashWorld"
 world.Parent=workspace

 -- Safety catcher first, invisible but solid. The actual spawn is on the hub deck.
 local safetyFloor=part(world,"EmergencyHubFloor",Vector3.new(280,8,280),CFrame.new(0,-12,0),C.PALETTE.MINT)
 safetyFloor.Transparency=1
 safetyFloor.CanCollide=true
 local spawn=Instance.new("SpawnLocation")
 spawn.Name="HubSpawn";spawn.Size=Vector3.new(10,1,10);spawn.CFrame=CFrame.new(0,7,0)
 spawn.Anchored=true;spawn.CanCollide=true;spawn.Neutral=true;spawn.Enabled=true;spawn.Duration=0
 spawn.Transparency=1;spawn.Parent=world

 pcall(lighting)

 -- Main floating island: correct cylinder dimensions (8 tall, 124 wide).
 disc(world,"HubUnderside",128,10,Vector3.new(0,-1,0),Color3.fromRGB(75,119,104),Enum.Material.Slate)
 disc(world,"HubIsland",120,8,Vector3.new(0,4,0),C.PALETTE.MEADOW,Enum.Material.Grass)
 disc(world,"HubGrassLip",124,2,Vector3.new(0,-1,0),Color3.fromRGB(89,157,111),Enum.Material.SmoothPlastic)
 disc(world,"HubPlaza",82,0.7,Vector3.new(0,8.35,0),Color3.fromRGB(235,244,226),Enum.Material.SmoothPlastic)
 disc(world,"HubPlazaInlay",66,0.25,Vector3.new(0,8.85,0),Color3.fromRGB(210,232,210),Enum.Material.SmoothPlastic)
 spawn.CFrame=CFrame.new(0,9.5,0)
 buildMeadowDecor(world)

 -- Central landmark fountain.
 disc(world,"FountainBase",18,2,Vector3.new(0,9.4,0),C.PALETTE.SKY,Enum.Material.Marble)
 disc(world,"FountainBowl",12,2,Vector3.new(0,11.2,0),C.PALETTE.WHITE,Enum.Material.Marble)
 column(world,"FountainColumn",2.4,7,Vector3.new(0,14.5,0),C.PALETTE.SKY,Enum.Material.Glass)
 orb(world,"FountainOrb",Vector3.new(0,19,0),Vector3.new(5,5,5),C.PALETTE.MINT,Enum.Material.Neon)

 -- Event landmarks sit north and south of the fountain with clear signage.
 disc(world,"SumoSignup",14,1.2,Vector3.new(0,9.1,35),C.PALETTE.PINK,Enum.Material.Neon)
 sign(world,"SLIME SUMO",CFrame.new(0,14,45),C.PALETTE.PINK,15,3.5)
 disc(world,"MegaEggPad",16,1.2,Vector3.new(0,9.1,-35),C.PALETTE.LEMON,Enum.Material.Neon)
 sign(world,"MEGA EGG",CFrame.new(0,14,-45)*CFrame.Angles(0,math.pi,0),C.PALETTE.LEMON,15,3.5)

 -- Eight personal plots arranged around the meadow. Each has a raised rim,
 -- a colored owner canopy, a slime display grid, a cash collection area and a sign.
 local bases={}
 local baseColors={C.PALETTE.MINT,C.PALETTE.PINK,C.PALETTE.LEMON,C.PALETTE.SKY,C.PALETTE.GRAPE,Color3.fromRGB(255,177,112),Color3.fromRGB(132,221,222),Color3.fromRGB(247,164,205)}
 for i=1,C.WORLD.BASE_COUNT do
  local angle=(i-1)*math.pi*2/C.WORLD.BASE_COUNT
  local direction=Vector3.new(math.cos(angle),0,math.sin(angle))
  local center=direction*C.WORLD.BASE_RADIUS+Vector3.new(0,7.5,0)
  local model=Instance.new("Model");model.Name="Base"..i;model.Parent=world
  local color=baseColors[(i-1)%#baseColors+1]
  part(model,"PlotFoundation",Vector3.new(48,2,40),CFrame.new(center+Vector3.new(0,-1,0)),C.PALETTE.DARK,Enum.Material.Slate)
  part(model,"BasePlatform",Vector3.new(44,2,36),CFrame.new(center),color,Enum.Material.SmoothPlastic)
  part(model,"PlotFloor",Vector3.new(39,.35,31),CFrame.new(center+Vector3.new(0,1.15,0)),Color3.fromRGB(242,244,232),Enum.Material.SmoothPlastic)
  -- Corner pillars and a broad roof make every plot readable from a distance.
  for sx=-1,1,2 do for sz=-1,1,2 do
   column(model,"PlotPost",1.2,6,center+Vector3.new(sx*20,4,sz*16),C.PALETTE.WHITE,Enum.Material.SmoothPlastic)
  end end
  part(model,"BaseCanopy",Vector3.new(42,1.4,9),CFrame.new(center+Vector3.new(0,9,11)),color,Enum.Material.SmoothPlastic)
  part(model,"CanopyTrim",Vector3.new(42,.35,1),CFrame.new(center+Vector3.new(0,8.2,6.5)),C.PALETTE.WHITE,Enum.Material.Neon)
  sign(model,"PLAYER "..i,CFrame.new(center+Vector3.new(0,10,-17)),C.PALETTE.WHITE,14,3)
  local baseSpawn=part(model,"BaseSpawn",Vector3.new(5,.5,5),CFrame.new(center+Vector3.new(0,2.5,0)),C.PALETTE.WHITE,Enum.Material.Neon)
  baseSpawn.Transparency=.5;baseSpawn.CanCollide=false
  -- A paved spur joins the plot to the central plaza.
  local start=direction*59+Vector3.new(0,8.8,0)
  local finish=direction*(C.WORLD.BASE_RADIUS-21)+Vector3.new(0,8.8,0)
  path(world,"BaseWalkway"..i,start,finish,9,Color3.fromRGB(238,239,224),8.7)
  for side=-1,1,2 do
   local sideDir=Vector3.new(-direction.Z,0,direction.X)*side*5.3
   orb(world,"PathLamp",direction*67+sideDir+Vector3.new(0,10,0),Vector3.new(1.2,2.4,1.2),C.PALETTE.LEMON,Enum.Material.Neon)
  end
  local pads=Instance.new("Folder");pads.Name="Pads";pads.Parent=model
  for n=1,C.SLIMES.MAX_PADS do
   local row=math.floor((n-1)/6);local col=(n-1)%6
   local pos=center+Vector3.new((col-2.5)*5.5,1.65,(row-1)*6-3)
   local pad=disc(pads,"Pad"..n,4.5,.7,pos,C.PALETTE.WHITE,Enum.Material.SmoothPlastic)
   pad:SetAttribute("PadIndex",n)
   pad.Transparency=n<=C.SLIMES.START_PADS and .12 or .72
  end
  local piles=Instance.new("Folder");piles.Name="CashPiles";piles.Parent=model
  local podium=disc(model,"ShowcasePodium",7,1.5,center+Vector3.new(0,2,-12),C.PALETTE.LEMON,Enum.Material.Neon)
  bases[i]={Model=model,Spawn=baseSpawn,Pads=pads,Piles=piles,Podium=podium,Owner=nil}
 end

 -- The zone islands are arranged as a rising chain behind the hub.
 local zones={}
 for _,z in ipairs(C.ZONES) do
  local m=Instance.new("Model");m.Name="Zone"..z.Id;m.Parent=world
  local island
  if z.Id==1 then
   island=world:FindFirstChild("HubIsland")
  else
   disc(m,"IslandUnderside",82,8,z.Position+Vector3.new(0,-2,0),Color3.fromRGB(65,85,112),Enum.Material.Slate)
   island=disc(m,"Island",76,8,z.Position+Vector3.new(0,4,0),z.Color,Enum.Material.Grass)
   disc(m,"IslandRim",80,2,z.Position+Vector3.new(0,-1,0),C.PALETTE.DARK,Enum.Material.Slate)
  end
  buildZoneDecor(m,z)
  local surfaceY=(z.Id==1) and 9 or (z.Position.Y+9)
  local surfaceOffset=surfaceY-z.Position.Y
  local egg=disc(m,"PersonalEggSpawn",12,1.2,Vector3.new(z.Position.X,surfaceY,z.Position.Z),z.Accent,Enum.Material.Neon)
  egg.Transparency=.35
  local gate=part(m,"ZoneGate",Vector3.new(20,13,2),CFrame.new(z.Position+Vector3.new(0,surfaceOffset+6,35)),C.PALETTE.DARK,Enum.Material.SmoothPlastic)
  gate:SetAttribute("ZoneId",z.Id)
  sign(m,z.Name.."\n"..z.EggName,CFrame.new(z.Position+Vector3.new(0,surfaceOffset+15,39)),z.Accent,19,5)
  local climb=Instance.new("Folder");climb.Name="JellyClimb";climb.Parent=m
  for step=1,5 do
   local pos=z.Position+Vector3.new(step%2==0 and 17 or -17,surfaceOffset+1+step*2,18-step*8)
   local ledge=part(climb,"Ledge"..step,Vector3.new(14,2,10),CFrame.new(pos),z.Accent,Enum.Material.SmoothPlastic)
   if step==2 or step==4 then ledge:SetAttribute("Bounce",true) end
  end
  local checkpoint=disc(m,"Checkpoint",8,1.2,Vector3.new(z.Position.X,surfaceY,z.Position.Z-32),C.PALETTE.LEMON,Enum.Material.Neon)
  checkpoint:SetAttribute("ZoneId",z.Id)
  local nest=disc(m,"GuardedNest",13,1.5,Vector3.new(z.Position.X+24,surfaceY,z.Position.Z),C.PALETTE.PINK,Enum.Material.Neon)
  nest:SetAttribute("ZoneId",z.Id)
  zones[z.Id]={Model=m,EggSpawn=egg,Gate=gate,Checkpoint=checkpoint,Nest=nest}
 end

 -- Broad stepping-stone bridges: readable, forgiving jumps between zones.
 for zoneIndex=1,#C.ZONES-1 do
  local from=C.ZONES[zoneIndex].Position
  local to=C.ZONES[zoneIndex+1].Position
  local fromTop=(zoneIndex==1) and 8 or (from.Y+8)
  local toTop=to.Y+8
  for step=1,8 do
   local alpha=step/9
   local offset=(step%2==0 and 9 or -9)
   local horizontal=from:Lerp(to,alpha)
   local bridgeY=fromTop+(toTop-fromTop)*alpha+1.2+math.sin(alpha*math.pi)*1.5
   local pos=Vector3.new(horizontal.X+offset,bridgeY,horizontal.Z)
   local bridge=disc(world,"JellyBridge_"..zoneIndex.."_"..step,16,2,pos,C.ZONES[zoneIndex+1].Color,Enum.Material.SmoothPlastic)
   if step==3 or step==6 then
    local bounce=disc(world,"BouncePad_"..zoneIndex.."_"..step,9,1.2,pos+Vector3.new(0,1.5,0),C.PALETTE.LEMON,Enum.Material.Neon)
    bounce:SetAttribute("BouncePad",true)
   end
  end
 end

 -- Sumo arena remains below the hub and is returned to the gameplay controller.
 local arena=disc(world,"SumoArena",C.SUMO.ARENA_SIZE,3,Vector3.new(0,-18,0),C.PALETTE.PINK,Enum.Material.Neon)
 local cloudFolder=Instance.new("Folder");cloudFolder.Name="SkyDecor";cloudFolder.Parent=world
 for i=1,18 do
  local a=i*math.pi*2/18
  local pos=Vector3.new(math.cos(a)*165,78,math.sin(a)*165)
  orb(cloudFolder,"Cloud",pos,Vector3.new(22,8,15),Color3.fromRGB(248,251,255))
  if i%3==0 then orb(cloudFolder,"CloudHighlight",pos+Vector3.new(0,3,0),Vector3.new(13,5,10),Color3.fromRGB(255,255,255)) end
 end
 return {World=world,HubSpawn=spawn,Bases=bases,Zones=zones,SumoSignup=world:FindFirstChild("SumoSignup"),SumoPlatform=arena,MegaEggPad=world:FindFirstChild("MegaEggPad")}
end
return Builder
