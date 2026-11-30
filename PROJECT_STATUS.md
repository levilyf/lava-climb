# PROJECT_STATUS.md — Slime Heist

Repository: https://github.com/levilyf/lava-climb  
Branch: `main`  
Game: `Slime Heist`  
Status: **early code foundation, not launch-ready**

The old Lava Climb project is preserved in Git history. The working tree is being repurposed for Slime Heist. The existing Termux build/check/publish toolkit and Rojo project mapping are retained.

## Current code
- `src/shared/Config.luau`: central game tuning, rarity/economy tables, mutation odds, retention values, event dates, monetization prices, placeholder IDs and empty sound IDs.
- `src/server/Data.luau`: profile schema, migration, UpdateAsync session lock, retry/backoff, Studio memory fallback, autosave API and receipt-history helpers.
- `src/server/Tower.luau`: procedural candy island, central conveyor and eight pastel base platforms with pad layouts.
- `src/server/Main.server.luau`: initial server systems for base assignment, conveyor slime spawning, weighted rarity/mutation, buying, slime placement, passive pile accumulation, collection, Rare+ steal prompts, 25-second delivery, Bonk, Base Lock, pad upgrades, rebirth, daily claim stub, offline earnings calculation, autosave and invite intent.
- `src/client/RoundHud.client.luau`: first mobile HUD and touch menu for Shop, Daily, Quests, Slimedex, Lock, Rebirth, pad upgrade and Invite.
- `default.project.json`: renamed to SlimeHeist and enables Workspace streaming in the Rojo project.

## Not complete
1. Daily grace-day rules, session gifts, quest generation/progress/chest, full Slimedex completion rewards.
2. Complete tutorial flow with arrow and four required actions; current tutorial UI is only a basic hint.
3. Theft edge cases, robust owner-leave behavior, return-to-owner logic and full exploit testing.
4. Full shop UI and server purchase flow, pass ownership cache, ProcessReceipt idempotent grant/save path, real IDs, purchase prompt cooldown policy.
5. Luck upgrade, luck potions, all cosmetics, base themes, showcase podium, friend income UI and leaderboard rewards/boards.
6. Events scheduler, event modifiers, weekend event, Frozen winter visuals and Frostbite slime catalog.
7. Low graphics toggle, music/SFX toggles, verified audio assets, full juice/haptics and rarity reveal presentation.
8. Full HUD data formatting, red-dot badge system, settings and all screen flows.
9. Static checks, API checks, tests, place build and live Roblox verification have not been run after the replacement.

## Known implementation risks to fix before a public test
- Runtime testing has not happened. Roblox API/property compatibility and Luau syntax still need validation with the repo scripts and an actual Roblox server.
- Verify that the builder and old test suite do not include stale Lava Climb assumptions.
- Audit profile serialization and session locking under simultaneous joins, shutdown and DataStore failure.
- The current income display applies multipliers, but pile accumulation needs a final audit to ensure the same multiplier is applied to earned Cash.
- Base pads and the central conveyor need an in-game camera/scale check on a phone.
- Server max player count must be set to 8 in Creator Hub; a script cannot reliably change the experience's server-size setting.
- Pass/product IDs are zero placeholders. Purchases must remain disabled until the owner creates and configures them.
- All audio IDs are intentionally empty pending verification.

## Required local checks
```sh
git pull --ff-only origin main
node tools/check.mjs
node tools/api-check.mjs
node --test tools/build.test.mjs
node tools/build.mjs
```
The existing Lua tests are Lava Climb-specific and must be rewritten before their results can validate Slime Heist.

## Publishing
Do not publish until the checks pass, a Roblox runtime test has been completed, Creator Hub setup is done, and the owner explicitly approves publishing.
