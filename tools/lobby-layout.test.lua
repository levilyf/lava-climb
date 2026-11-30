local ok, LobbyLayout = pcall(dofile, "src/shared/LobbyLayout.luau")
assert(ok and type(LobbyLayout) == "table", "LobbyLayout module must exist")

-- A Part's Front face normal points toward -Z. After yaw t it becomes
-- (-sin(t), -cos(t)) in (x, z). A sign at (x, z) must look at the plaza
-- centre, so the normal must point back toward (0, 0): direction (-x, -z).
local function normalAfterYaw(yaw)
	return -math.sin(yaw), -math.cos(yaw)
end

local function assertFacesCentre(x, z, label)
	local yaw = LobbyLayout.facingYaw(x, z)
	local nx, nz = normalAfterYaw(yaw)
	local length = math.sqrt(nx * nx + nz * nz)
	assert(math.abs(length - 1) < 0.0001, label .. ": normal must be unit length")
	-- dot product of normal with direction to centre must be +1
	local toCentreX = -x / math.sqrt(x * x + z * z)
	local toCentreZ = -z / math.sqrt(x * x + z * z)
	local dot = nx * toCentreX + nz * toCentreZ
	assert(dot > 0.999, label .. ": sign must face plaza centre, dot=" .. tostring(dot))
end

assertFacesCentre(0, -39, "play sign")
assertFacesCentre(39, 0, "shop sign")
assertFacesCentre(-39, 0, "daily sign")
assertFacesCentre(0, 39, "leaderboard sign")

-- Known values: sign at +X must yaw so its normal points -X.
assert(math.abs(LobbyLayout.facingYaw(39, 0) - math.pi / 2) < 0.0001, "sign at +X must yaw 90 degrees")
assert(math.abs(LobbyLayout.facingYaw(-39, 0) + math.pi / 2) < 0.0001, "sign at -X must yaw -90 degrees")
assert(math.abs(LobbyLayout.facingYaw(0, 39)) < 0.0001, "sign at +Z must not yaw")
assert(math.abs(math.abs(LobbyLayout.facingYaw(0, -39)) - math.pi) < 0.0001, "sign at -Z must yaw 180 degrees")

print("Lobby layout tests passed")
