-- ReplicatedStorage.Shared.LobbyLayout
-- Pure lobby placement math. Kept free of Roblox APIs so it is testable in Termux.
local LobbyLayout = {}

-- A sign board is a thin Part. Its SurfaceGui sits on the Front face, and a Part's
-- Front face normal points toward -Z. Facing a sign at the plaza centre means
-- rotating it so that normal points from the sign back to (0, 0).
--
-- After a yaw of t, the -Z normal becomes (-sin(t), -cos(t)) in (x, z).
-- We want it parallel to (-x, -z), so sin(t) = x / r and cos(t) = z / r.
function LobbyLayout.facingYaw(x, z)
	return math.atan2(x, z)
end

return LobbyLayout
