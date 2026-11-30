# CHANGELOG — Slime Heist conversion

- 2026-11-30: Preserved the pre-conversion Lava Climb baseline in Git history before replacing the active project direction.
- 2026-11-30: Reused the existing repository and retained `tools/`, `.gitignore`, `.env.example`, and the Rojo project mapping instead of creating a duplicate repository.
- 2026-11-30: Renamed the Rojo project root to `SlimeHeist` and enabled Workspace streaming in the project file.
- 2026-11-30: Set the game title to `Slime Heist`; this remains a working title and can be changed in Config.
- 2026-11-30: Interpreted the unspecified “+1 style progression” as incremental slime collection and income growth; no separate click-to-level mechanic is added.
- 2026-11-30: Used code-generated candy geometry and slimes only; no external models or unverified toolbox assets.
- 2026-11-30: Kept all pass and product IDs at 0 until the owner creates them in Creator Hub.
- 2026-11-30: Left all sound IDs empty because no audio asset IDs have been verified.
- 2026-11-30: Set the server target to eight players in game design; Creator Hub server-size configuration remains a manual requirement.
- 2026-11-30: Chose a one-second server income tick and per-pad cash piles to avoid per-slime background loops.
- 2026-11-30: Daily reset uses UTC epoch-day calculation (`floor(os.time()/86400)`).
- 2026-11-30: Kept trading out of v1 to reduce scam and moderation risk.
- 2026-11-30: Monetization remains disabled/incomplete until pass ownership, receipt processing, purchase UI, odds disclosures and cooldown enforcement are implemented and tested.
- 2026-11-30: Roblox runtime, API, static, unit and build checks were not run during this conversion; no publish was performed.
