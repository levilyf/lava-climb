# 03 — Build and publish

## Commands
```
node tools/check.mjs      # static check of src/ (no Luau compiler on the phone)
node tools/build.mjs      # src/ -> build/game.rbxlx
node tools/publish.mjs    # upload + go live. Must print: PUBLISHED OK | place version N
node tools/publish.mjs --saved   # upload a version but do NOT make it live
```
Chain: `node tools/check.mjs && node tools/build.mjs && node tools/publish.mjs`

## What publish does
POST `https://apis.roblox.com/universes/v1/{universeId}/places/{placeId}/versions?versionType=Published`
- Header `x-api-key: <key>`
- Header `Content-Type: application/xml` for `.rbxlx`, `application/octet-stream` for `.rbxl`
- Body: the raw place file
- Success returns JSON like `{"versionNumber": 12}`.
`Published` = live for everyone who can access the experience. `Saved` = stored but not live.
Publishing OVERWRITES the whole place. Everything must come from `src/`. Nothing placed by hand survives.

## Troubleshooting table
| Symptom | Likely cause | Fix |
|---|---|---|
| `missing ROBLOX_API_KEY...` | `.env` empty or wrong folder | run from project root, fill `.env` |
| HTTP 401 | bad/expired key | recreate key (docs/01) |
| HTTP 403 | key lacks Place Publishing write on this experience, or IP allow-list not `0.0.0.0/0` | edit key in credentials page |
| HTTP 404 | universe ID and place ID swapped/wrong | re-read both from URLs (docs/01) |
| HTTP 400 | Roblox can't parse the file | rebuild; check for weird characters; see "File won't load" |
| HTTP 429 | rate limit | wait a minute |
| Network error | no internet / Termux killed | retry; `termux-wake-lock` |
| `PUBLISHED OK` but game is empty/old | old server still running, wrong place, or scripts disabled | see docs/04 "Am I on the new version?" |
| Scripts don't run in game | wrong folder for script type | docs/02 table; LocalScripts only run under StarterPlayerScripts |

## File won't load / game opens blank (diagnosis order)
1. Open `build/game.rbxlx` head: `head -c 600 build/game.rbxlx`. Should start with `<roblox ...>`.
2. Count scripts in the build output line (`N server, N client, N modules`). If 0, `src/` is wrong.
3. Publish with `--saved` first when trying risky changes.
4. If rbxlx upload is rejected every time, UNVERIFIED fallback: build a binary `.rbxl` with Rojo or Lune and publish
   that file. (Neither is guaranteed to build on Android; try only if truly stuck.)

## Known unknowns (tell the user honestly if they bite)
- The minimal XML place file produced by `build.mjs` has been validated as well-formed XML, but acceptance by Roblox's
  servers is the real test. First publish = the test. If it works once, it keeps working.
- Creating the very first experience may need Studio once (docs/01).

## Last resort: one Studio visit (cyber cafe / friend's PC), ~5 minutes
Copy `build/game.rbxlx` to the PC, open Studio -> File -> Open from File, then File -> Publish to Roblox.
Use only when something must be placed visually or the first experience can't be created.

## Versioning habit
- Commit after every successful test: `git commit -am "stage 3 works"`.
- Tag known-good builds: `git tag good-<n>`. Roll back with `git checkout good-<n> -- src`.
