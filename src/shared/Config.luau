-- ReplicatedStorage.Shared.Config
-- One place for game-wide switches. Both server and client can read this.
return {
	GameName = "Lava Climb",
	Debug = true, -- true = on-screen debug panel. Set to false before a public release.
	Tower = {
		Levels = 60,
		MinVertical = 4,
		MaxVertical = 5,
		MinGap = 3,
		MaxGap = 7,
		PlatformSize = 8,
		SafeSize = 10,
		SafeEvery = 10,
		BaseSize = 14,
		FinishSize = 12,
		Colors = {
			Color3.fromRGB(55, 190, 255),
			Color3.fromRGB(170, 90, 255),
			Color3.fromRGB(255, 90, 180),
			Color3.fromRGB(255, 210, 70),
		},
		SafeColor = Color3.fromRGB(235, 235, 245),
		FinishColor = Color3.fromRGB(80, 255, 120),
	},
	Lava = {
		StartY = -12,
		Speed = 1.5,
		Ramp = 1.025,
		RampInterval = 10,
		SlowFactor = 0.6,
		SlowAt = 0.85,
	},
	Round = {
		IntermissionDuration = 15,
		StartingDuration = 3,
		RoundDuration = 150,
		EndedDuration = 8,
	},
	Mutation = {
		LowGravity = 90,
		SpeedBoostWalkSpeed = 22,
		DarkClockTime = 2,
		FastLavaMultiplier = 1.6,
	},
}
