# AGENTS.md — Slime Heist

Read this file first. This repository is now the Slime Heist project. Do not restore Lava Climb files or gameplay.

## Owner and workflow
The owner develops from an Android phone. Keep instructions short, plain and actionable. Edit repository files directly, do not paste large code dumps into chat. Never claim a Roblox runtime test passed unless it was actually run in Roblox.

## Game
Slime Heist is a mobile-first 8-player slime collecting and base-building game. Players buy slimes from a central conveyor, place them on base pads, collect passive Cash, upgrade pads and belt luck, and can steal Rare+ slimes with a 25-second escape window. Defense is free and must never be affected by Robux purchases.

## Architecture
- `src/server/`: authoritative game rules, profiles, world generation, purchases and validation.
- `src/client/`: touch-first UI, presentation and client-only effects.
- `src/shared/`: Config and shared pure data.
- `default.project.json`: Rojo project mapping. `tools/build.mjs` remains the primary place builder.
- `tools/`: preserve the existing build, API check, static check, publish scripts and adapt tests when needed.

## Rules
1. Pull `main` with `git pull --ff-only origin main`; inspect `git status` and `git log -1`. Never discard uncommitted work.
2. Server is authoritative for currency, income, rarity, purchases, pads, theft, cooldowns, quests, receipts and saving.
3. Clients send action names and identifiers only. Validate types, distance, ownership, state and rate limits on the server.
4. Never save Roblox Instances, Player objects, connections or runtime references in a profile. Persist only serializable values.
5. Profile writes use UpdateAsync, session locks, retries and idempotent receipt IDs. Do not overwrite a profile after a failed load.
6. Every tunable value, odds table, price, event and sound ID belongs in `src/shared/Config.luau`.
7. Gamepass and product IDs stay 0 until the owner creates them. Never invent audio IDs. No Robux item can improve stealing or defense.
8. Never prompt a purchase during a chase or steal, and never show more than one unsolicited purchase prompt in 10 minutes.
9. Keep mobile controls large, avoid keyboard-only actions, and support low graphics.
10. Commit after a coherent change. Never force-push. Update `PROJECT_STATUS.md` and `CHANGELOG.md`.
11. Run available checks and build before claiming completion. If Roblox tooling is unavailable, state that runtime behavior is unverified.
12. Never publish without explicit owner approval.

## Commands
```sh
node tools/check.mjs
node tools/api-check.mjs
node --test tools/build.test.mjs
node tools/build.mjs
```
Lua tests are only valid when they cover the current Slime Heist modules. Retire or rewrite Lava Climb-specific tests rather than treating them as Slime Heist validation.

## Secrets
Keep `.env`, Roblox cookies, Open Cloud keys and purchase credentials local. Never print or commit them. Use Creator Hub only for experience settings, pass/product creation and IDs.
