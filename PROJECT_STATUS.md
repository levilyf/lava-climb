# Project Status — Slime Smash

Repository: https://github.com/levilyf/lava-climb  
Branch: main  
Game: Slime Smash  
Status: **core gameplay foundation committed; not launch-ready or runtime-verified**

## Implemented
- Replaced Slime Heist with Slime Smash. No player-vs-player stealing remains in active source.
- Central Config for zone egg HP/odds, rarity income, mutation odds, pickaxe/pad economy, rebirth, guard/Sumo/Mega Egg settings, retention, event dates, prices and empty sound IDs.
- Procedural pastel hub, eight bases, five candy-mountain islands, connecting ledges, bounce pads, checkpoints, zone gates and Sumo arena.
- Server-owned personal eggs, local hiding of other players' eggs/guards, 5-HP tutorial egg, validated smash intents, server HP/damage/rarity/mutation rolls and hatch reveals.
- Generated candy pickaxe, slime bodies/faces, mutation colors, Rainbow hue cycle, rarity lights, idle bob, base pads, Cash piles and proximity collection.
- Pickaxe upgrades, 6-to-18 pad upgrades, unplaced slime inventory when pads are full, Cash zone unlock plus physical gate touch, capped ride movement and UTC zone-of-the-day mutation bonus.
- Rebirth, friend income bonus, offline earnings, daily streak claim, session gifts, three daily quests with claim/chest, Slimedex threshold rewards and first-session tutorial.
- Guarded Nest NPC chase, wild slime follow, 40-second return window, zone-scaled bonus Cash and Guard Shield flag.
- Basic timed Slime Sumo with server-side bump impulses and equal movement stats. It requires four human entrants; no Robux item changes Sumo stats.
- Shared Mega Egg with contribution thresholds/reward tiers and a rotating server event banner.
- Mobile HUD for smash, upgrades, ride, zones, egg odds, daily, quests, Slimedex, Sumo/Mega Egg feedback and a basic low-graphics toggle.
- UpdateAsync profile storage, session locks, schema migration, retry/backoff, Studio memory fallback, 60-second autosave, leave/shutdown saves and 100 receipt IDs.
- One ProcessReceipt handler with idempotent grant/save behavior and game pass ownership checks. IDs remain placeholders at 0.

## Visual world rebuild (2026-11-30)
- Rebuilt `src/server/MapBuilder.luau` around correctly oriented vertical cylinder geometry. The previous map used cylinder dimensions that made the large hub cylinder stand upright like a column instead of forming a flat island.
- Added a layered floating Meadow island, inset plaza, central fountain, garden ring, low-poly trees, flowers, rocks, cloud clusters and a clearer central event layout.
- Rebuilt all eight personal plots with raised colored decks, corner posts, canopies, owner signs, slime-pad grids, showcase podiums and paved connecting paths.
- Rebuilt later zone islands with layered rims, themed crystals/rocks, egg platforms, gates, checkpoints, nests and stepping-stone bridges.
- Corrected Zone 1 surface heights and bridge elevations so the egg, checkpoint, nest and route pieces sit near the actual island surfaces.
- Replaced the oversized blank-platform presentation with a cohesive low-poly pastel simulator style using native Roblox Parts only. No external mesh or image assets are required.
- Roblox Studio rendering, collision, spawn flow, mobile safe-area and performance checks remain pending. Do not treat this source rebuild as runtime-verified.

## Latest hotfix (2026-11-30)
- Added an emergency solid hub floor and neutral SpawnLocation before decorative generation.
- Lighting setup is now isolated with pcall.
- Map generation now runs before the player Data module is required.
- This is a defensive startup/spawn fix, not a confirmed root-cause diagnosis. Roblox Studio Output is still needed to identify any remaining runtime error.

## Incomplete or not verified
- No static check, API check, builder test or Roblox runtime test has been run in this environment. Source received a text-level structural review only.
- Sumo bot fill, signup countdown UI, camera/spectator flow and full 4–8 player testing are missing.
- Leaderboards and daily top-three Gem payouts are not implemented.
- Event banners rotate, but Golden Rush, Egg Frenzy, Lucky Hour, Gem Rain, weekend Rainbow and Frozen winter gameplay effects are not fully wired. Snowy zone variants and Frostbite slime content are missing.
- Guarded Nest collision/escape behavior needs multiplayer runtime tuning.
- Ride is a welded slime visual plus capped WalkSpeed/JumpPower, not a polished steering controller.
- Daily Egg, full session-gift screen, red-dot badges, Slimedex target/reward screen and showcase podium visuals are incomplete. Quest progress, claim and chest actions are implemented.
- Shop tabs, cosmetics catalog, daily deals, weekly bundle, random-purchase odds disclosure, Starter Pack 48-hour offer/countdown and purchase prompt cooldown UX are incomplete. No purchase prompts are exposed.
- Pass IDs and product IDs are 0. Auto Smash is implemented as a convenience pass; VIP visuals/chat tag and final Extra Pads/Lucky Eggs benefit validation remain.
- Low Graphics currently changes shadows only. Music/SFX toggles are not connected because all sound IDs are empty. Camera punch, haptics, swing animation, crack overlays and polished rarity reveal effects remain incomplete.
- Checkpoint recovery is a simple fall-height reset and needs phone testing. Zone gates require physical touch after Cash unlock.
- The current HUD is a functional starter interface, not the final screen set. Some decorative geometry dimensions, animation constants and UI layout values remain literal in source and should be centralized before frequent live tuning.

## Manual setup
1. Set the experience server limit to eight players in Creator Hub.
2. Enable Studio Access to API Services for DataStore testing.
3. Create passes/products and paste IDs into src/shared/Config.luau. Keep IDs at 0 until created.
4. Supply verified audio IDs only if desired; see docs/ASSETS_TODO.md.
5. Run local checks and test on a phone with multiple players before any public release.

## Local validation
Run from the repository root:
- node tools/check.mjs
- node tools/api-check.mjs
- node --test tools/build.test.mjs
- node tools/build.mjs

Do not publish until checks pass, the experience has been tested in Roblox on a phone and with multiple players, Creator Hub setup is complete, and the owner explicitly approves.
