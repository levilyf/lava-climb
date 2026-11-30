# Luau and Roblox rules

- Server is authoritative for Cash, Gems, income, rarity, purchases, inventory, stealing, cooldowns and DataStore writes.
- Client sends intent strings and IDs only. Validate types, distance, ownership, state and rate limits.
- Never store Roblox Instances or Player objects in profile data.
- Use UpdateAsync and session locks for profiles. Never overwrite after a failed load.
- Keep all economy numbers and monetization IDs in `src/shared/Config.luau`.
- No Robux purchase may improve theft or defense.
- Do not prompt purchases during a chase or more than once per 10 minutes without a user action.
- Avoid unreviewed free models and unverified audio IDs.
- Prefer small, anchored geometry and client-side-only cosmetic effects for mobile performance.
