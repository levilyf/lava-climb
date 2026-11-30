# Slime Smash — Creator Hub Setup

## 1. Experience settings
1. Open https://create.roblox.com/ and select the experience connected to this place.
2. Set the maximum server size to 8 players.
3. Keep the experience private while testing.
4. In Roblox Studio, open Game Settings → Security and enable Studio Access to API Services for DataStore testing.
5. Publish once so the place and universe have valid IDs.
6. Run the local build command to create build/game.rbxlx, open it in Studio, test it and publish manually only after approval.

## 2. Create game passes
Creator Hub → Monetization → Passes. Create each pass at the listed price and paste its numeric Pass ID into the matching Config.MONETIZATION.Passes entry.

| Pass | Price |
|---|---:|
| 2x Cash | 299 R$ |
| Auto Smash | 199 R$ |
| VIP | 399 R$ |
| Extra Pads (+6) | 249 R$ |
| Lucky Eggs | 199 R$ |

## 3. Create developer products
Creator Hub → Monetization → Developer Products. Create each product and paste its numeric Product ID into Config.MONETIZATION.Products.

| Product | Price |
|---|---:|
| 100 Gems | 49 R$ |
| 550 Gems | 249 R$ |
| 1,200 Gems | 499 R$ |
| 2,600 Gems | 999 R$ |
| Cash 30 minutes | 49 R$ |
| Cash 2 hours | 149 R$ |
| Egg Luck Potion | 39 R$ |
| Double Offline | 49 R$ |
| Guard Shield | 19 R$ |
| Golden Egg | 79 R$ |
| Starter Pack | 99 R$ |
| Weekly Featured Bundle | Not configured |

Keep all IDs at 0 until created. Do not enable prompts for random rewards until the exact odds are displayed in the purchase UI.

## 4. Phone-only Open Cloud publishing

The repository includes a manual GitHub Actions workflow at `.github/workflows/publish-roblox.yml`. It builds `build/game.rbxlx`, runs project checks, and publishes the place through Roblox Open Cloud. No local Roblox Studio installation is required for this workflow.

1. Open Creator Hub → Credentials and create a user-owned API key.
2. Under Access Permissions, add the target experience under **Universe**, then grant **Publish** (`universe:publish`) only. Do not grant unrelated permissions.
3. In GitHub, open this repository → Settings → Secrets and variables → Actions → New repository secret.
4. Add these two secrets:
   - `ROBLOX_OPEN_CLOUD_API_KEY`: the API key you just created.
   - `ROBLOX_PLACE_ID`: `136868077289909` (the existing start place ID).
5. Open Actions → **Build and publish Slime Smash** → Run workflow. Enter exactly `PUBLISH` to confirm the live-place update.

The workflow is manual-only. It does not publish on every push. It waits for Roblox's asynchronous operation and reports success only when Roblox confirms `isPublished: true`.

Never put the API key in source files, chat messages, or commits. If a key is exposed, revoke it in Creator Hub immediately. Keep the experience private while testing.
