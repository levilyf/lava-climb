# Deploy from Termux (Android) — Zero-PC Workflow

This guide takes you from a fresh Termux install to a live Roblox game using only your phone.
No PC, no Roblox Studio, no paid tools.

---

## 1. Prerequisites (run once)

```bash
# Update packages
pkg update && pkg upgrade -y

# Install Node.js 20+ (LTS), git, and curl
pkg install nodejs git curl -y

# Verify
node --version   # should be v20.x or higher
git --version
```

---

## 2. Clone the project

```bash
cd ~
git clone https://github.com/levilyf/lava-climb.git
cd lava-climb
```

---

## 3. Create your `.env` file

```bash
cp .env.example .env
chmod 600 .env
```

Edit `.env` and fill in **three values**:

```env
ROBLOX_API_KEY=your_opencloud_api_key_here
ROBLOX_UNIVERSE_ID=10779769464
ROBLOX_PLACE_ID=136868077289909
```

**Never commit `.env`** — it's in `.gitignore`.

---

## 4. Get the Roblox Open Cloud API Key

1. Open **https://create.roblox.com/** in your phone browser (Desktop site recommended).
2. Go to **Credentials** (left sidebar, under "Monetization" or via URL: `https://create.roblox.com/credentials`).
3. Click **Create API Key**.
4. Name it (e.g., "Termux Deploy").
5. **Permissions**: Enable **Place Publishing → Write**.
6. **IP Allowlist**: Set to `0.0.0.0/0` (allows any IP — required for Termux mobile data/WiFi changes).
6. Copy the key **immediately** — you won't see it again.
7. Paste it into `.env` as `ROBLOX_API_KEY`.

---

## 5. Get Universe ID and Place ID

1. In Creator Hub, open your experience.
2. **Universe ID**: In the URL `https://create.roblox.com/universes/10779769464/...` — the number after `/universes/`.
3. **Place ID**: Click the place → URL `https://create.roblox.com/universes/10779769464/places/136868077289909` — the number after `/places/`.
4. Paste both into `.env`.

---

## 6. Build & Deploy (one command)

```bash
node tools/deploy.mjs
```

Output you want to see:

```
Built build/game.rbxlx (73.7 KB) | build 202611301308 | 1 server, 1 client, 3 modules
PUBLISHED OK | place version 15 | 73.7 KB
```

**To save a version without going live:**

```bash
node tools/deploy.mjs --saved
```

---

## 7. Verify in Roblox App

1. Open the Roblox app on your phone.
2. Search for your experience or open via direct link: `https://www.roblox.com/games/136868077289909`
3. Join the game.
4. Tap the **DBG** button (top-right) — it shows the build stamp.
5. Confirm the stamp matches the deploy output (e.g., `202611301308`).

---

## 8. Troubleshooting

| Error | Fix |
|-------|-----|
| `PUBLISH FAILED: missing ROBLOX_API_KEY...` | `.env` not found or empty. Run step 3–4. |
| `HTTP 401` | API key invalid/expired. Regenerate in Creator Hub → Credentials. |
| `HTTP 403` | Key missing **Place Publishing (write)** permission, or IP allowlist not `0.0.0.0/0`. |
| `HTTP 404` | Wrong Universe ID or Place ID. Universe ID ≠ Place ID. |
| `HTTP 429` | Rate limited. Wait 60 seconds, run again. |
| `Network error` / `fetch failed` | DNS issue. Try `curl --resolve` workaround or retry later. |
| `BUILD FAILED: no .luau files` | Wrong folder. Run from project root where `src/` exists. |

---

## 9. Project Structure (what gets uploaded)

```
src/server/      → ServerScriptService (Scripts, ModuleScripts)
src/client/      → StarterPlayer.StarterPlayerScripts (LocalScripts, ModuleScripts)
src/shared/      → ReplicatedStorage.Shared (ModuleScripts only)
src/first/       → ReplicatedFirst (ModuleScripts)
```

**File naming rules:**
- `Name.server.luau` → Script
- `Name.client.luau` → LocalScript
- `Name.luau` → ModuleScript

Only basic `Part`, `Script`, `LocalScript`, `ModuleScript`, `Folder` instances are used — no unions, EditableImage, EditableMesh, SurfaceAppearance, or BaseWrap (Open Cloud doesn't update those).

---

## 10. Useful Commands

```bash
# Build only (no publish)
node tools/build.mjs

# Publish existing build/game.rbxlx
node tools/publish.mjs

# Run validation checks
node tools/check.mjs        # lint
node tools/api-check.mjs    # Roblox API property validation
node --test tools/build.test.mjs

# Pull latest changes before working
git pull --ff-only origin main
```

---

## 11. Security Checklist

- [ ] `.env` is **not** tracked by git (check `git status` — it should not appear)
- [ ] API key has **only** Place Publishing write permission
- [ ] IP allowlist is `0.0.0.0/0`
- [ ] Experience is **private** until you're ready to launch
- [ ] Never paste API key in chat, logs, or GitHub issues

---

## 12. Updating the Game

Every time you change code in `src/`:

```bash
git pull --ff-only origin main   # if collaborating
# edit src/...
node tools/deploy.mjs            # builds + publishes
```

That's it. One command from Termux → live on Roblox.