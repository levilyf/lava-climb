# 08 — Release checklist, dashboard, monetization, rules

## Before going public (agent runs through this with the user)
- [ ] `Config.Debug = false` (hides the DBG panel and stops error relaying). Rebuild and publish.
- [ ] Remove leftover test code, test teleports, `print` spam.
- [ ] Data saving tested: play, earn something, leave, rejoin, it's still there.
- [ ] Tested on at least one small phone; ideally with a second person/device joining at the same time
      (multiplayer bugs only show up with 2+ players).
- [ ] No Studio-only assumptions, nothing placed by hand.
- [ ] Dashboard settings done (below).
- [ ] Nothing copied from another game, no copyrighted names, logos, music, characters.
- [ ] Git tag the release: `git tag v1.0`.

## Dashboard settings (create.roblox.com -> Creations -> experience; use the phone browser, Desktop site if needed)
These can't be set from code:
- Name, description, genre, **icon** and **thumbnails** (upload images; screenshots from the phone work).
- Max players, device support (keep phone ON), voice/chat settings as appropriate.
- **Maturity/age questionnaire**: required before the experience can be public.
- Access: Private -> Public when ready.
- Social links, badges, gamepasses, developer products (below).

## Monetization (do after the game is fun)
- **Gamepasses**: one-time purchases (2x coins, VIP). Created on the dashboard; the server checks ownership with
  `MarketplaceService:UserOwnsGamePassAsync(userId, passId)` and prompts with `PromptGamePassPurchase`.
- **Developer products**: repeatable purchases (coin packs). Handle `MarketplaceService.ProcessReceipt` on the server;
  return `Enum.ProductPurchaseDecision.PurchaseGranted` ONLY after the item was saved/granted, otherwise Roblox
  retries. Make granting idempotent (record the receipt ID).
- Premium payouts: automatic engagement-based income for Premium players who play.
- Eligibility/revenue rules and Robux cash-out (DevEx) requirements change; check current Roblox docs before promising anything.
- Keep monetization fair: no pay-to-win that ruins the core loop, no deceptive prompts. Never prompt purchases constantly.

## Roblox rules (short version; the real ones are on roblox.com/info and create.roblox.com/docs)
- Follow Roblox Community Standards and Terms of Use. No hate, harassment, real-world violence, sexual content, scams.
- No copying other creators' games, assets, music, or brand IP. Use original or properly licensed/marketplace-allowed assets.
- No off-platform payments, no collecting personal info, no linking users to external payment or "free Robux" stuff.
- No exploitative or deceptive mechanics, no fake "free Robux" promises.
- Games are played by many children: keep content and text age-appropriate; use Roblox's text filtering for any
  player-written text shown to others (`TextService:FilterStringAsync`) — never display raw user text.
- Backdoors/malicious scripts get games banned. See docs/05 Security.

## After launch
- Watch analytics in the dashboard (retention, session length). Fix where players quit.
- Ship small updates often using the same loop. Tag each good version.
- To roll back a bad update: `git checkout <good-tag> -- src && build && publish`.
- Updating doesn't always kick current players: new servers get the new version, old ones finish naturally.
