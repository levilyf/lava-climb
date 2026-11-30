# CHANGELOG — Slime Smash

- 2026-11-30: Created a checkpoint commit before the Slime Smash conversion. Baseline checkpoint: ca7a03bf88905b1bba24c11be8e1b3ba6b0c87af.
- 2026-11-30: Replaced Slime Heist as the active game. All player-vs-player stealing and defense mechanics are removed.
- 2026-11-30: Removed src/server/Tower.luau and src/client/RoundHud.client.luau, which belonged to the previous implementation.
- 2026-11-30: Removed docs/01-setup.md through docs/08-release-and-rules.md and the old Lava/Slime Heist Lua gameplay tests. Preserved the build test and all generic tooling.
- 2026-11-30: Preserved tools/, .gitignore, .env.example, build/, src/first/ and default.project.json.
- 2026-11-30: Set the project name and Config.GAME_NAME to Slime Smash.
- 2026-11-30: Used procedural Parts for the map, eggs, slimes, guards, pickaxe and UI. No external models or unverified toolbox assets.
- 2026-11-30: Personal eggs and guarded nests are server-owned per player; clients hide other players' egg models and guard parts.
- 2026-11-30: Zone progression requires a Cash unlock and physical contact with the zone gate.
- 2026-11-30: A full base keeps additional hatched slimes in inventory without income until the player unlocks another pad.
- 2026-11-30: Ride speed is capped at 30 and is a convenience stat; Sumo uses standardized movement stats.
- 2026-11-30: Zone of the Day rotates through five zones from Monday to Friday, then repeats the first two zones on the weekend.
- 2026-11-30: Guarded Nest bonus Cash was set to 500, 2,500, 10,000, 50,000 and 250,000 by zone because the request did not specify amounts.
- 2026-11-30: A full base stores additional slimes without income until another pad is unlocked.
- 2026-11-30: Mega Egg requires at least 10 hits for rewards; the top contributor receives Epic and other qualifying contributors receive Rare.
- 2026-11-30: Daily quests select three unique entries from the configured quest pool.
- 2026-11-30: Game pass and developer product IDs remain 0 until created in Creator Hub.
- 2026-11-30: Sound IDs remain empty because no audio IDs have been verified.
- 2026-11-30: Shop prompts are not exposed until odds disclosures and the purchase UI are implemented.
- 2026-11-30: Sumo bot fill, full event modifiers, leaderboards, complete shop/cosmetics and winter visuals remain incomplete.
- 2026-11-30: No static check, API check, build, Roblox runtime test or publish was performed in this environment.

## 2026-11-30 — Empty-world / spawn safety hotfix
- Create an emergency solid hub floor and a real neutral Roblox SpawnLocation before generating decorative map content.
- Run lighting setup under pcall so a lighting-property issue cannot prevent the world floor/spawn from existing.
- Build the map before loading the player Data module, so a DataStore/profile module failure cannot prevent world generation.
- Runtime verification in Roblox Studio is still required; this patch has not been tested in a live server from this environment.
