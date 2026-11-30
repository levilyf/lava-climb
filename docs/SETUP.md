# Slime Heist — Creator Hub Setup

Do these steps before enabling purchases or publishing a public server.

## 1. Experience settings
1. Open Creator Hub: https://create.roblox.com/
2. Select the experience that will host Slime Heist. The existing place will be overwritten by the build pipeline when published.
3. Set the server player limit to **8** in the experience's Places/Basic Settings.
4. Keep the experience private while testing.
5. In Studio settings, enable **Game Settings → Security → Enable Studio Access to API Services** for DataStore testing.
6. Publish the experience once so it has a valid place and universe.

## 2. Create game passes
In Creator Hub, open Monetization → Passes. Create each pass, set its listed price, then copy its numeric Pass ID into the matching `Config.MONETIZATION.Passes.*.Id`.

| Pass | Price | Config key |
|---|---:|---|
| 2x Cash | 299 R$ | `DoubleCash` |
| Auto Collect | 149 R$ | `AutoCollect` |
| VIP | 399 R$ | `VIP` |
| Extra Pads (+6) | 249 R$ | `ExtraPads` |
| Lucky Belt | 199 R$ | `LuckyBelt` |

The current code does not yet contain the final pass ownership cache and benefit application. Keep all pass IDs at 0 and do not advertise or sell passes until that code is completed and tested. Robux must never affect theft success, Bonk, Base Lock or steal protection.

## 3. Create developer products
Open Monetization → Developer Products. Create each product and copy its numeric Product ID into the matching `Config.MONETIZATION.Products.*.Id`.

| Product | Price | Config key |
|---|---:|---|
| 100 Gems | 49 R$ | `Gems100` |
| 550 Gems | 249 R$ | `Gems550` |
| 1,200 Gems | 499 R$ | `Gems1200` |
| 2,600 Gems | 999 R$ | `Gems2600` |
| 30 minutes Cash | 49 R$ | `Cash30m` |
| 2 hours Cash | 149 R$ | `Cash2h` |
| Luck Potion x2 (15 min) | 39 R$ | `LuckPotion` |
| Double Offline Earnings | 49 R$ | `DoubleOffline` |
| Lock Reset | 19 R$ | `LockReset` |
| Mystery Slime Egg | 79 R$ | `MysteryEgg` |
| Starter Pack | 99 R$ | `StarterPack` |

The Weekly Featured Bundle is intentionally not priced yet. Define its contents and price before creating it. Every random reward must show its odds in the purchase UI.

**Important:** ProcessReceipt and the complete grant/save/idempotency path are not finished in this code pass. Do not create live purchase prompts or sell developer products until that path is implemented and tested.

## 4. Add IDs safely
1. Pull the latest `main` branch.
2. Edit only the ID values in `src/shared/Config.luau`.
3. Keep every ID numeric. Do not paste dashboard URLs.
4. Never put Open Cloud keys, Roblox cookies or passwords in Config or Git.

## 5. Open Cloud publishing
1. Go to Creator Hub → Credentials → Create API Key.
2. Grant **Place Publishing → Write** for this experience only.
3. Set the accepted IP range as required for your network.
4. Store the key locally in the ignored `.env` file as `ROBLOX_API_KEY`; keep Universe ID and Place ID in the same local file.
5. Run:
   ```sh
   node tools/check.mjs
   node tools/api-check.mjs
   node tools/build.mjs
   ```
6. Test in a private server. Publish only after the owner explicitly approves.

## 6. First live test checklist
- Join with 1 player and verify base assignment.
- Join with 2 players and verify separate bases and stealing restrictions.
- Buy a Common slime, collect its Cash, leave and rejoin.
- Confirm the profile saves and no duplicate purchase occurs.
- Verify Bonk, Base Lock, and the 25-second steal return/delivery behavior.
- Confirm the server is limited to 8 players.

Do not turn on monetization until the incomplete items in `PROJECT_STATUS.md` are closed.
