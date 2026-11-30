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

## 4. Open Cloud publishing
1. Creator Hub → Credentials → create an API key.
2. Grant Place Publishing write permission for this experience only.
3. Keep the key in the ignored local .env file as ROBLOX_API_KEY. Store Universe ID and Place ID there too.
4. Never put keys, cookies or passwords in Git.
5. Do not publish until the owner approves.
