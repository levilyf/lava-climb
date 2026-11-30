# CHANGELOG — Slime Smash

- 2026-11-30: Created a checkpoint commit before the Slime Smash conversion. Baseline checkpoint: ca7a03bf88905b1bba24c11be8e1b3ba6b0c87af.
- 2026-11-30: Replaced Slime Heist as the active game. All player-vs-player stealing and defense mechanics are removed.
- 2026-11-30: Removed src/server/Tower.luau and src/client/RoundHud.client.luau, which belonged to the previous implementation.
- 2026-11-30: Removed the old Lua tests for Lava/Slime Heist gameplay; retained build, static-check, API-check and publishing tools.
- 2026-11-30: Removed stale numbered Slime Heist documentation and replaced it with Slime Smash setup, launch and asset guides.
- 2026-11-30: Preserved tools, .gitignore, .env.example, build, src/first and the Rojo mapping.
- 2026-11-30: Used procedural Parts for the map, eggs, slimes, UI and simple effects. No external models or unverified assets.
- 2026-11-30: Personal eggs are server-owned per player; clients hide eggs belonging to other players.
- 2026-11-30: Zone progression requires a Cash unlock and physical contact with the zone gate.
- 2026-11-30: Ride stats are capped and intended as convenience, not a competitive advantage.
- 2026-11-30: Sumo movement stats are standardized. Robux purchases do not change Sumo stats.
- 2026-11-30: Game pass and developer product IDs remain 0 until created in Creator Hub.
- 2026-11-30: Sound IDs remain empty because no audio IDs have been verified.
- 2026-11-30: Several retention, monetization and competitive systems remain incomplete and are listed in PROJECT_STATUS.md.
- 2026-11-30: No Roblox runtime test or publish was performed in this environment.
