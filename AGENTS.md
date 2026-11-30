# AGENTS.md — Slime Smash

This repository contains Slime Smash. Do not restore Slime Heist or Lava Climb gameplay.

## Owner workflow
- The owner works from Android. Keep instructions short and actionable.
- Pull main, inspect git status, and never discard uncommitted work.
- Keep game source in src/server, src/client and src/shared.
- Preserve tools, .gitignore, .env.example, build, src/first and default.project.json.
- Never claim Roblox runtime tests passed unless they were run in Roblox.
- Never publish without explicit owner approval.

## Game rules
- Personal eggs only. No player-vs-player stealing.
- Server owns egg HP, smash damage, hatch rolls, mutations, currencies, upgrades, zones, rides, guards and Sumo results.
- Clients send intent names and IDs only. Validate types, distance, cooldowns, ownership and state.
- No Robux item improves Slime Sumo competitive stats.
- Show exact odds for random rewards before enabling a purchase prompt.
- Never invent audio IDs. Empty sound IDs are safe no-ops.
- All tuning, odds, prices, events and sounds live in src/shared/Config.luau.
- Profile writes use UpdateAsync, session locks, retries and idempotent receipt IDs.
- Keep mobile controls large and avoid keyboard-only actions.

## Build commands
node tools/check.mjs
node tools/api-check.mjs
node --test tools/build.test.mjs
node tools/build.mjs

## Secrets
Keep .env, Roblox cookies, Open Cloud keys and purchase credentials local. Never commit secrets.

## Creator Store asset workflow
- Read docs/ASSET_PIPELINE.md before selecting or importing external assets.
- Run `node tools/creator-store-curator.mjs` or trigger the "Curate Roblox Creator Store assets" GitHub Actions workflow to refresh free verified-creator candidates.
- Treat assets/creator-store-candidates.json as an unreviewed discovery list, not an approved import list.
- Never bulk-import all candidates. Inspect every model hierarchy and all scripts first; prefer static models with no scripts.
- Import reviewed models into the Roblox place through the connected Studio workflow. Do not runtime-load Creator Store assets with InsertService.
- Record accepted/rejected decisions and intended placements in a reviewed manifest before integration.
