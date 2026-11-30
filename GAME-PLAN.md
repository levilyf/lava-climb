# Slime Heist — Game Plan

Working title: `Slime Heist` (configured in `Config.GAME_NAME`).

## Core loop
1. A cute slime spawns on the centre conveyor every 4 seconds.
2. Players buy it with Cash and it moves to an open pad at their base.
3. Every owned slime generates passive Cash into a collectable pile.
4. Cash buys stronger slimes, extra pads and belt luck. Rebirth resets Cash and slimes for permanent income growth.
5. Rare+ slimes can be stolen. The thief has 25 seconds to reach their base; the owner can use free Bonk and Base Lock defenses.

## Launch rules
- 8 players and 8 bases per server.
- 6 starting pads, upgrade path to 18.
- Only Rare and above can be stolen.
- Five minutes of new-player steal protection.
- Robux purchases never improve steal success or defense.
- No trading in v1.
- Server owns all economy and gameplay decisions.
- Daily systems reset at 00:00 UTC.
- Show odds for random rewards and use real countdowns only.
- No unsolicited purchase prompt more than once per 10 minutes; never prompt during a chase.

## Economy
All rarity odds, costs, income, mutations, upgrades, rebirths, rewards, monetization prices, event dates and sound IDs live in `src/shared/Config.luau`. Never duplicate these values in scripts.

## Visual identity
Pastel candy islands, mint/bubblegum/lemon/sky/grape palette, dark rounded UI, Fredoka One type, cute sphere slimes with eyes, rarity glow and mutation colors. Use code-generated parts only. Mobile touch targets are the priority.

## Planned systems
- Conveyor spawn, weighted rarity and mutation rolls.
- Base assignment, pads, slime placement, passive income and collect piles.
- Stealing, escape timer, Bonk, Base Lock and new-player protection.
- Daily streak, grace day, session gifts, daily quests and offline earnings.
- Rebirth, events, daily Cash and all-time rebirth leaderboards.
- Slimedex, friend bonus, showcase podiums and invite prompt.
- Cosmetic shop, game passes, developer products and idempotent receipts.
- Low graphics, sound settings, UI feedback and release hardening.

## Current implementation note
The first code pass is a playable foundation, not a finished launch build. Check `PROJECT_STATUS.md` for exact implemented and missing items. Do not describe unimplemented systems as complete.
