# 07 — Assets, UI and polish (without Studio)

## UI in code (client)
- One `ScreenGui` per screen. `ResetOnSpawn = false` for persistent HUD.
- Layout with UIListLayout / UIGridLayout / UIPadding / UICorner / UIStroke / UIAspectRatioConstraint.
- Sizes in Scale; text with `TextScaled = true` plus a `UITextSizeConstraint` (min/max).
- Build every screen as a module that returns `create(parent)`; keep UI state in a table, update with events.
- Update numbers from server data via attributes/leaderstats `Changed` or a RemoteEvent. Never calculate the truth on the client.
- Animate with TweenService (`TweenInfo.new(0.25, Enum.EasingStyle.Quad)`), keep it subtle on mobile.
- Reference fonts: `Enum.Font.GothamBold`, `Enum.Font.FredokaOne` (chunky, kid-friendly), `Enum.Font.Code` (debug).
- Buttons: `TextButton` + `.Activated`. Hide default backpack UI if you don't use tools:
  `StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)` (client).

## World look: Lighting, sky, terrain (server, at boot)
```lua
local Lighting = game:GetService("Lighting")
Lighting.ClockTime = 14
Lighting.Brightness = 2
Lighting.Ambient = Color3.fromRGB(90, 90, 110)
local atmo = Instance.new("Atmosphere")
atmo.Density = 0.3
atmo.Parent = Lighting
local bloom = Instance.new("BloomEffect"); bloom.Intensity = 0.4; bloom.Parent = Lighting
local cc = Instance.new("ColorCorrectionEffect"); cc.Saturation = 0.15; cc.Parent = Lighting
```
- `Lighting.Technology` can't be set from scripts. Don't try.
- Terrain from code: `workspace.Terrain:FillBlock(CFrame.new(0, -8, 0), Vector3.new(512, 16, 512), Enum.Material.Grass)`,
  also `FillBall`, `FillCylinder`. Hills: loop a grid, `math.noise(x/40, z/40)` for height, FillBlock per column.
- Custom sky: `Instance.new("Sky")` with six `Skybox*` properties set to image asset IDs. Default sky is fine.
- Styling parts: `Material` (Neon, Glass, Wood, Brick, Grass), `Color`, `Reflectance`, `Transparency`. Few good colors
  beat many random ones. Pick a 4-color palette per game and keep it in `Config`.
- Props from basic parts: trees (cylinder trunk + ball leaves), houses (blocks + wedge roof), fences, lamps with
  `PointLight`. Build each as a function in `Build.luau` and reuse with variation (`Random.new(seed)`).

## Effects
- `ParticleEmitter` with the built-in texture `rbxasset://textures/particles/sparkles_main.dds` (no upload needed).
- `Trail`, `Beam`, `PointLight`, `Highlight` (outline glow, great for pickups), `Fire`/`Smoke`/`Sparkles` instances.
- Camera shake / FOV punch on the client with a short tween. Keep effects short.

## Sounds
- `Sound.SoundId = "rbxassetid://<id>"`, `Sound.Parent = part or SoundService`, `:Play()`.
- Audio assets can be private or restricted; if it doesn't play, the output says "Failed to load" (shows in DBG).
  Try another ID. Find audio at the Creator Store (create.roblox.com/store) in the phone browser; the ID is in the URL.
- Short UI clicks, pickup sounds, one looping music track at low volume. Respect a mute button.

## Images and decals
- UI images use an **Image** asset ID (`rbxassetid://<id>`). A "Decal" ID is not the same as the Image ID;
  if an image shows blank, the ID is likely a decal ID. Many free decals are moderated/removed. Prefer simple shapes
  and text built from UI objects.
- Uploading your own images/audio/meshes: through the creator dashboard in the phone browser (Creations -> Assets/Develop),
  then use the resulting IDs. Subject to Roblox moderation.

## Free models from the Creator Store (use carefully)
- Load at runtime on the server: `local model = game:GetService("InsertService"):LoadAsset(assetId)`; it returns a
  Model container. Wrap in `pcall` (can fail if the asset isn't available), take the child you want, parent it.
- IMMEDIATELY strip all scripts from loaded models (snippet in docs/05 Security). Never run their scripts.
- If `LoadAsset` fails for an asset, fall back to a part-built version. Don't depend on assets for core gameplay.
- Meshes/MeshParts: prefer first-party meshes; you can't inspect them visually from the terminal, so test and ask.

## Make it feel good (cheap wins)
- Instant feedback on every action: sound + small tween + floating "+5".
- Clear first 30 seconds: the player must know what to do without reading.
- Progress is visible: levels, bars, unlock previews.
- Don't ship ugly defaults: set a palette, a font, UICorner on every frame, consistent spacing.
- Test on a small phone screen: nothing overlapping the thumbstick/jump zones.
