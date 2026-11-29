-- ServerScriptService.ErrorRelay
-- Sends server errors and warnings to every client so DebugOverlay can show them on screen.
-- On a phone you cannot open the Studio output, so this is how you see server errors.
local LogService = game:GetService("LogService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
if not Config.Debug then
	return
end
local BuildInfo = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BuildInfo"))

local remote = Instance.new("RemoteEvent")
remote.Name = "DebugLog"
remote.Parent = ReplicatedStorage

LogService.MessageOut:Connect(function(message, messageType)
	if messageType == Enum.MessageType.MessageError then
		remote:FireAllClients("[SERVER ERROR " .. BuildInfo.Stamp .. "] " .. message, true)
	elseif messageType == Enum.MessageType.MessageWarning then
		remote:FireAllClients("[SERVER WARN " .. BuildInfo.Stamp .. "] " .. message, false)
	end
end)
