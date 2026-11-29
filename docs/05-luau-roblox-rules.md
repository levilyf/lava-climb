# 05 — Luau and Roblox rules

## Where code runs
- **Script** (`.server.luau`): server. Runs when placed in ServerScriptService (our `src/server`) or Workspace.
- **LocalScript** (`.client.luau`): a player's device. Only runs under StarterPlayerScripts, StarterGui,
  StarterPack, StarterCharacterScripts or the player's Backpack. NOT in ServerScriptService / ReplicatedStorage.
- **ModuleScript**: runs when `require`d, once per side (server and client each get their own copy of state).
- Server and client are separate machines. Changes made on a client are NOT seen by others. Changes made on the
  server are seen by everyone (replicate down). Client -> server only via RemoteEvent/RemoteFunction.

## Modern Luau only (check.mjs flags the old stuff)
- `task.wait()`, `task.spawn(fn)`, `task.delay(t, fn)`, `task.defer(fn)`. Never `wait`, `spawn`, `delay`.
- `:Connect(...)`, never `:connect`. Store connections and `:Disconnect()` when done with them.
- `Instance.new("Part")`, set properties, set `.Parent` LAST (faster, avoids replication churn).
- Generic iteration: `for i, v in list do` (no `ipairs`/`pairs` needed).
- Compound ops `+=`, `-=`; string interpolation `` `Hello {name}` ``; if-expressions `local x = if a then b else c`.
- `Color3.fromRGB(0-255)`, `Color3.new(0-1)`. `Vector3.new`, `CFrame.new`, `UDim2.fromScale/fromOffset`.
- `model:PivotTo(cframe)`, not `SetPrimaryPartCFrame`. LinearVelocity/AlignPosition, not BodyVelocity etc.
- `workspace` / `game:GetService("X")` — always fetch services with GetService.
- Types are optional. Use `--!strict` only in pure-logic modules; strict mode on Instance-heavy code causes noise.
- No `goto`, no `getfenv/setfenv`, no `loadstring`, no `require(assetId)`.

## Client-server trust model (most important rule)
The client can be hacked/modified. So:
- Server owns: currency, stats, inventory, damage, cooldowns, purchases, saving, round state, teleports.
- Client owns: UI, input, camera, cosmetic effects.
- A client sends INTENT ("I clicked the button", "I want to buy item 3"). Server decides the result.
- Validate EVERY remote call on the server:
```lua
remote.OnServerEvent:Connect(function(player, itemId)
	if typeof(itemId) ~= "string" then return end
	local item = Items[itemId]
	if not item then return end
	if not rateLimit(player, "buy", 0.3) then return end
	-- check cost, ownership, etc. on the server, then apply
end)
```
- Never take amounts, prices, positions or damage values from the client.
- Never create a RemoteEvent that lets the client name what to do ("GiveMoney"). Remotes are verbs for intent only.
- Rate-limit spammy remotes (clicker!): keep `lastCall[player]` timestamps, ignore too-fast calls.
- Prefer RemoteEvent. Avoid `InvokeClient` (a missing/cheating client can hang the server).
- `Touched` handlers run on the server for server-side parts; validate who touched.

## Players and characters
```lua
local function onCharacter(player, character)
	local humanoid = character:WaitForChild("Humanoid")
	local root = character:WaitForChild("HumanoidRootPart")
end
local function onPlayer(player)
	player.CharacterAdded:Connect(function(c) onCharacter(player, c) end)
	if player.Character then onCharacter(player, player.Character) end
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do onPlayer(p) end -- players who joined before this script ran
```
- Always handle respawn (CharacterAdded fires every spawn). Clean per-character connections on death.
- `Humanoid.Died`, `Humanoid.Health = 0` to kill. `humanoid:TakeDamage(n)` for damage.
- Use `Players.PlayerRemoving` to clean up and SAVE data. Also `game:BindToClose` to save on shutdown.
- `HumanoidRootPart` may not exist yet. WaitForChild it.

## Instances and timing
- Client: replicated objects may not exist yet -> `WaitForChild(name, timeout)`.
- Server: objects you create yourself exist immediately; use `FindFirstChild` for optional things.
- Never poll in a tight loop; use events (`GetPropertyChangedSignal`, `ChildAdded`, `.Changed`).
- Destroy things you're done with (`:Destroy()`); `Debris:AddItem(obj, seconds)` for timed cleanup.
- Anchored parts for anything that shouldn't move. Unanchored parts replicate physics and cost performance.

## Performance (mobile first, many players have weak phones)
- Keep part count modest (a few thousand parts max for a typical map). Merge/avoid decorative micro-parts.
- Decorative parts: `CanCollide=false`, `CanTouch=false`, `CanQuery=false`, `Anchored=true`, `CastShadow=false`.
- Avoid per-frame loops over many instances. One `RunService.Heartbeat` connection, doing little work.
- Avoid `GetDescendants()` in hot paths; cache results.
- Use TweenService for movement of anchored parts instead of per-frame CFrame math.
- Limit ParticleEmitters rates; mobile lags with big particle counts.
- Debounce `Touched` (it fires many times per second):
```lua
local touched = {}
part.Touched:Connect(function(hit)
	local player = Players:GetPlayerFromCharacter(hit.Parent)
	if not player or touched[player] then return end
	touched[player] = true
	-- do thing
	task.delay(1, function() touched[player] = nil end)
end)
```

## Mobile-first UI/input
- Everyone is on a phone. UI uses Scale (`UDim2.fromScale`) with `UIAspectRatioConstraint`/`UISizeConstraint`.
- Touch targets at least ~44px, at the screen edges away from the jump button (bottom-right) and thumbstick (bottom-left).
- Respect the safe area: set `ScreenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets` for HUD that must not hide
  under notches (default insets already avoid the top bar).
- No keyboard-only controls. For extra actions use on-screen buttons (`TextButton.Activated`) or
  `ContextActionService:BindAction(name, fn, true, ...)` (the `true` makes a touch button).
- Use `.Activated` for buttons (works for tap, click, gamepad), not `MouseButton1Click`.

## Security
- Free models and plugin scripts can hide backdoors. Never insert a model with scripts you haven't read. Strip scripts:
```lua
for _, d in model:GetDescendants() do
	if d:IsA("LuaSourceContainer") then d:Destroy() end
end
```
- Never `require` a number ID. Never use `HttpService` with user-controlled URLs.
- No secrets (API keys) in `src/`. Only in `.env`.

## Checking the API (don't guess)
Priority: (1) Roblox engine reference. The raw docs live on GitHub, which is easy to `curl` from Termux:
`https://github.com/Roblox/creator-docs` (reference YAML under `content/en-us/reference/engine/` — path may change,
browse the repo if it 404s). (2) `create.roblox.com/docs`. (3) If you can't verify, use only APIs you are
certain about, wrap the risky call in `pcall`, and `warn` the failure so it shows in the debug panel.
When the user says an API "doesn't exist", believe the error text, not your memory.

## Things Studio-only people forget (we can't do these, work around them)
- No manually placed objects, no plugins, no terrain brush, no Explorer property edits, no `Lighting.Technology`.
- Do it in code: `Terrain:FillBlock`, Lighting properties set by a server script, objects created by scripts (docs/07).
