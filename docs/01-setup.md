# 01 — Setup (Termux + Roblox account)

## Termux side
```
pkg update -y && pkg upgrade -y
pkg install -y nodejs git curl
node -v        # must be 18 or higher (built-in fetch is required by publish.mjs)
```
- Work in `$HOME` (e.g. `~/roblox-games/<game-name>`), NOT in `/sdcard` (no exec perms, symlink trouble).
- One folder per game. Each has its own `.env`, git repo, and Roblox experience.
- Long jobs: run `termux-wake-lock` first so Android doesn't kill Termux.
- If Termux gets killed mid-work: `git status` first, nothing is lost that was saved to disk.

### Project files to create
`.gitignore`:
```
.env
build/
node_modules/
```
`.env` (never commit, never print):
```
ROBLOX_API_KEY=
ROBLOX_UNIVERSE_ID=
ROBLOX_PLACE_ID=
```
Also: `mkdir -p src/first src/server src/client src/shared build`

### Optional: Rojo
NOT needed. `tools/build.mjs` replaces it. Only try if the user insists:
`pkg install rust` then `cargo install rojo --locked` (can take 30+ min, lots of RAM, may fail on Android).
If it fails, drop it and move on. The same `src/` layout works with Rojo (see docs/02).

## Roblox side (one time per game). Walk the user through it step by step.
All of this is done in a phone browser. Use "Desktop site" mode in the browser menu if pages look broken.

1. **Experience must already exist.** Go to create.roblox.com -> Creations. You need one experience with one place
   (it can be empty, any name, set to Private).
   - KNOWN BLOCKER (unverified): creating a brand-new experience may force Studio. If the user can't create one from
     the phone: (a) try Desktop site mode, (b) a 5-minute visit to a cyber cafe / friend's PC: open Studio, File ->
     Publish to Roblox, done once forever, (c) any experience he already owns works, you will overwrite its place.
2. **Get the IDs.**
   - Universe ID: open the experience in Creator Hub. The URL looks like
     `create.roblox.com/dashboard/creations/experiences/<UNIVERSE_ID>/overview`.
   - Place ID: open the game's public page; the URL is `roblox.com/games/<PLACE_ID>/<name>`
     (or Creator Hub -> experience -> Places).
   - They are DIFFERENT numbers. Mixing them up gives a 404.
3. **Create the API key.** create.roblox.com/dashboard/credentials -> Create API Key.
   - Name: anything (e.g. termux-publish).
   - Access Permissions: add API System **Place Publishing** (shows as `universe-places`), pick THIS experience,
     operation: **write**.
   - Security -> Accepted IP Addresses: `0.0.0.0/0` (phone IP changes all the time).
   - Set an expiration far enough out (or none), Save, copy the key immediately (shown once).
4. Put the three values into `.env` (user pastes them; agent never echoes the key back).
5. Test: `node tools/build.mjs && node tools/publish.mjs`. Expect `PUBLISHED OK | place version N`.

## Keeping the experience private while building
Creator Hub -> experience -> Settings/Access: keep it Private until docs/08 release checklist is done.
The owner can still play a private experience from the Roblox app.
