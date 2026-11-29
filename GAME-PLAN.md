# GAME-PLAN.md — "Lava Climb" (project 1)

Read AGENTS.md first. This file is the design for the first real game. Replace the starter obby with it.
Goal of this project: a small, fun game with regular players that earns ~$10/month, and teaches the
phone-only publish loop. Not a hit-chasing project. Keep it SMALL and polished.

## One-line pitch
Every round the server builds a random tower. Lava rises. Climb, survive, outlast others. Every round has a random
"mutation" (low gravity, fast lava, ice, darkness...) so no two rounds feel the same.

## Why players come back (design rules, do not drop these)
1. **One more round**: round = ~2.5 min, intermission = 15 s. Never make them wait.
2. **Variety**: tower is random every round + a mutation banner each round.
3. **Visible progress**: coins every round, a shop with cosmetics, a lifetime "best height" stat.
4. **Daily reason to return**: 7-day login streak reward + a daily mutation challenge (v2).
5. **Near-miss drama**: lava slows slightly near the top so the last 2-3 players fight for the win.
6. **Bragging**: lobby leaderboards (best height ever, wins today). Built with SurfaceGuis in code.
7. **Fairness**: all rules on the server. No pay-to-win. Gamepasses are coins boost + cosmetics + comfort.

## Round state machine (server, `Rounds.luau`)
`Intermission(15s) -> Starting -> InRound(max 150s) -> Ended(8s) -> Intermission`
- Needs >= 1 player to run (solo allowed so he can test alone; bots not needed).
- State + timer published via `workspace:SetAttribute("State"/"TimeLeft"/"Mutation")`; client UI reads them.
- Handle: player leaves mid-round, dies, rejoins mid-round (spectate until next round).
- Round ends when: only 0-1 players alive (if started with 2+), time runs out, or someone touches the top.
- Winner = reached top first, else highest height at the end. Everyone gets coins by height reached.

## Tower generation (server, `Tower.luau`, uses `Random.new(seed)`)
- Built from basic parts only, anchored, in a folder `Map` that is destroyed after each round.
- ~60 levels. Vertical step 4-5 studs (default jump is ~7 high). Horizontal edge gap 3-7 studs (default jump
  reaches ~8). ALWAYS keep every jump reachable. Gaps/difficulty grow with height.
- Platform types (weighted by height): static, moving (TweenService back and forth), disappearing (fades after
  touch, returns), bounce pad, spinner bar (rotating kill/knockback), narrow beam, ice (low friction) on Ice mutation.
- Safe landing platform every ~10 levels, colored differently (checkpoint feel, no respawn mid-round).
- Top: finish pad with a glow + celebration effect.
- Visuals: 4-color palette per round (random from a few hand-picked palettes), `Neon` accents, PointLights.

## Lava (server, `Lava.luau`)
- Big anchored neon part. Starts below the base, rises. Touching it kills (`Humanoid.Health = 0`).
- Start speed ~1.5 studs/s, ramp up ~2-3% every 10 s, slow to ~60% for the last 15% of the tower height.
  (STARTING GUESSES. Tune from tester feedback. Keep constants in `Config.luau`.)

## Mutations (`Mutations.luau`, one random per round, shown on a banner)
Low Gravity (workspace.Gravity 90), Fast Lava (x1.6), Slippery (ice platforms), Darkness (low ClockTime +
players get a light), Jumbo Jumps (JumpPower up, wider gaps), Rain of Rocks (falling parts, small knockback),
Speed Boost (WalkSpeed 22), Mirror Tower (just a different generation shape). Start with 4, add one per update.
Each mutation is a table: `{name, desc, apply(), cleanup()}`. Cleanup MUST fully restore defaults.

## Economy (starting numbers, tune later)
- Coins per round = `floor(height / 4) + 10 (survived) + 40 (win)`.
- Average casual round ~ 30-50 coins. Shop price ladder: 150 / 400 / 900 / 2000 / 5000.
- Gamepass `2x Coins` doubles coin gains (server-side check).
- Never sell anything that makes climbing easier in competition. Cosmetics and coin boost only.

## Shop (cosmetics, all code-made, `Cosmetics.luau`)
Trails (Trail instance, colors), jump sparkles (ParticleEmitter, built-in sparkle texture), name tags/titles,
lava-proof glow aura (visual only). 10 items at launch, rarity colors. Equip UI with a preview.

## Data saved per player (DataStore, `Data.luau`, store name "LavaClimb_v1")
`{ Coins, BestHeight, Wins, RoundsPlayed, Owned = {id=true}, Equipped = {trail=id,...}, Streak, LastClaimDay }`
- `LastClaimDay` = `math.floor(os.time() / 86400)` (UTC day number). Claim if today > last; streak continues if
  today == last + 1, otherwise resets to 1.
- Daily reward ladder (7 days): 50, 75, 100, 150, 200, 300, then a rare cosmetic box item on day 7.

## UI (client, all in code, mobile-first)
- HUD top-center: state, timer, mutation name. Left: coins. Height meter bar on the screen edge.
- Mutation banner animation (tween in/out) at round start. Winner banner at the end.
- Buttons (bottom-left/right away from thumbstick/jump): Shop, Daily, Invite. Keep them small and tappable.
- Spectate: after death, camera follows another living player with Next/Prev buttons.
- Invite friends button: `SocialService:PromptGameInvite(player)` (verify API before use).

## Gamepasses (create on the dashboard; prices are starting suggestions, adjustable)
1. 2x Coins - 199 Robux
2. VIP (exclusive trail + gold name tag + 25% more coins) - 299 Robux
3. Extra Life: once per round, if you touch lava you respawn at your last safe platform - 99 Robux.
   (Server-side, once per round. Comfort, not a win-guarantee. Keep it cheap.)
Prompt purchase ONLY from a Shop screen button the player taps. Never spam popups.
Server verifies ownership with `MarketplaceService:UserOwnsGamePassAsync` on join and on purchase finished.

## Milestones (one feature per publish loop; each ends with a Test checklist for the user)
1. **Tower + lava, solo**: generate a tower, lava rises, die and respawn at base, round restarts.
   Test: can you climb it? Any impossible jump? Does lava kill? Does it restart?
2. **Round system**: Intermission/InRound/Ended with HUD, winner banner, multiple players.
   Test (needs a friend or 2nd device): timer, winner, leaving mid-round.
3. **Coins + saving**: coins per round, leaderboard stats, DataStore load/save.
   Test: earn coins, leave, rejoin, coins still there.
4. **Mutations**: 4 mutations with banner + cleanup. Test each one + that gravity/lighting reset after.
5. **Shop + cosmetics**: 10 items, equip, saved. Test buy/equip/rejoin.
6. **Daily reward + lobby leaderboards**.
7. **Gamepasses** (after he creates them on the dashboard and sends IDs).
8. **Polish pass**: sounds, hit/pickup feedback, UI tweens, thumbnails/icon (user, dashboard), `Config.Debug=false`,
   release checklist (docs/08).
After launch: add one mutation or one cosmetic batch per week. Small frequent updates help visibility.

## Launch + discovery (be honest with the user)
- Roblox recommends games based on early engagement (play time, return rate, likes). A strong icon, thumbnail, and
  a clear short title matter a lot. Nothing guarantees traffic.
- First players: friends, family, Discord/WhatsApp groups, short videos. Ask early players what felt bad and fix it.
- Watch dashboard analytics: where do players quit (first 60 seconds?), average session time, D1 return.
- If after ~a month it gets almost no players, do NOT sink more time into it: reuse the tools and ship the next small game.

## Test targets that mean "it's working"
Average session >= 8-10 min, people play 3+ rounds in a row, some come back next day, a few buy the cheap pass.
