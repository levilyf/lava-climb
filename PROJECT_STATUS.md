# PROJECT_STATUS.md — Lava Climb

Roblox game "Lava Climb". Phone-only development from Termux. All game content is generated
by Luau code; no Roblox Studio, no PC, no paid tools.

Shared GitHub repository is the source of truth. Pull before work, commit and push after work.

- Repository: `https://github.com/levilyf/lava-climb`
- Default branch: `main`
- Latest commit: see `git log -1` (last recorded SHA below)

---

## 1. Project architecture

No Rojo. `tools/build.mjs` is the place builder: it walks `src/` and emits Roblox XML
(`build/game.rbxlx`). Folder layout mirrors Rojo conventions so Rojo can be added later.

```
src/server   -> ServerScriptService
src/client   -> StarterPlayer.StarterPlayerScripts
src/shared   -> ReplicatedStorage.Shared
src/first    -> ReplicatedFirst
```

Naming rule: `Name.server.luau` -> Script, `Name.client.luau` -> LocalScript,
`Name.luau` -> ModuleScript.

Runtime layering:

```
Main.server.luau          boots everything: round flow, player handling, tower, lava, mutations
  +-- Rounds.luau         state machine: Intermission -> Starting -> InRound -> Ended
  +-- Tower.luau          builds/destroys the random tower map (basic parts only)
  +-- Lava.luau           rising lava, server-owned damage
  +-- MutationEffects.luau applies one round mutation, restores defaults on cleanup
  +-- Shop.luau           server-authoritative buy/equip + cosmetic effects
  +-- Data.luau           DataStore load/save (LavaClimb_v1), leaderstats
  +-- ErrorRelay.server.luau  forwards server errors/warnings to the on-screen DBG panel

client:
  RoundHud.client.luau    state/timer/mutation banner/coin counter
  Shop.client.luau        shop screen (buy/equip/unequip)
  DebugOverlay.client.luau  DBG button + panel: build stamp, errors, round state

shared (pure, testable in plain Lua):
  Config.luau             all tunables
  TowerLayout.luau        tower layout math
  LobbyLayout.luau        lobby sign facing math
  Economy.luau            coin/save-data rules
  Mutations.luau          mutation catalog + picker
  Shop.luau               cosmetic catalog + inventory rules
```

Rules that hold:
- Server owns coins, damage, stats, saving, purchases. Client sends intents only.
- Shared + server modules stay Lua 5.4 compatible so `lua tools/*.test.lua` runs in Termux.
- Mutations clean up fully (gravity, clock time, walk speed, lights) when a round ends.

## 2. Complete file tree

```
.env.example               template for secrets (real .env is gitignored)
.gitignore
AGENTS.md                  project operating rules
GAME-PLAN.md               game design + milestone list
PROJECT_STATUS.md          this file
default.project.json       Rojo project file (optional, for future Rojo use)
docs/01-setup.md           Termux setup, .env, Roblox account/API key
docs/02-project-structure.md
docs/03-build-and-publish.md
docs/04-testing-and-debugging.md
docs/05-luau-roblox-rules.md
docs/06-game-recipes.md
docs/07-assets-ui-polish.md
docs/08-release-and-rules.md
src/client/DebugOverlay.client.luau
src/client/RoundHud.client.luau
src/client/Shop.client.luau
src/first/.gitkeep
src/server/Data.luau
src/server/ErrorRelay.server.luau
src/server/Lava.luau
src/server/Main.server.luau
src/server/MutationEffects.luau
src/server/Rounds.luau
src/server/Shop.luau
src/server/Tower.luau
src/shared/Config.luau
src/shared/Economy.luau
src/shared/LobbyLayout.luau
src/shared/Mutations.luau
src/shared/Shop.luau
src/shared/TowerLayout.luau
tools/api-check.mjs         verifies every Roblox property we set against official class docs
tools/build.mjs             src/ -> build/game.rbxlx (place builder)
tools/build.test.mjs        regression test for the place XML output
tools/check.mjs             static Luau lint (deprecated APIs, client/server mixups, use-before-declare, arg count)
tools/economy.test.lua
tools/lobby-layout.test.lua
tools/mutations.test.lua
tools/publish.mjs           Open Cloud place publishing
tools/rounds.test.lua
tools/shop.test.lua
tools/tower-layout.test.lua
build/                       generated place files (gitignored)
```

## 3. Implemented features

- Random tower, 60 levels, safe platform every 10 levels, glow finish pad.
- Rising lava with speed ramp, slowdown near the top, kills on touch.
- Round state machine: 15s intermission -> 3s starting -> 150s round -> 8s ended.
- Winner rules: first to top, else highest height; solo death ends the round.
- Mobile HUD: state, timer, mutation name, coin counter, mutation banner with tween.
- 4 mutations, one random per round: Low Gravity, Fast Lava, Speed Boost, Darkness.
  Full cleanup on round end.
- Coins: `floor(height/4) + 10 survived + 40 win`. Leaderstats: Coins, BestHeight, Wins, RoundsPlayed.
- DataStore `LavaClimb_v1`: load on join, autosave every 120s, save on leave and on server close.
  Failed load never overwrites the real save; player plays with saving blocked and a visible warning.
- Shop: 10 cosmetics (5 trails, 2 sparkles, 2 tags, 1 aura), buy/equip/unequip, server-authoritative,
  ownership and equipped kind saved.
- DBG overlay: build stamp, client + server errors (stamped with build id), round state, save-blocked warning.
- Code-generated volcanic basecamp lobby: layered plaza, cyan spawn pad, climb gate, guide lanes, decorative lava moat, landmark signs, and accent lighting. Signs are visual only; their interactions are not wired yet.
- Publish pipeline: `check` -> `build` -> `commit` -> `publish` (Open Cloud).

## 4. Missing features

Planned milestones not done yet:

1. Daily reward (7-day streak ladder) + lobby leaderboards (best height ever, wins today).
2. Gamepasses: 2x Coins, VIP, Extra Life. Needs dashboard IDs from the creator.
3. Remaining mutations from the plan: Slippery (ice), Jumbo Jumps, Rain of Rocks, Mirror Tower.
4. Extra tower platform types: moving, disappearing, bounce pad, spinner bar, narrow beam.
5. Functional lobby interactions: Daily reward, Invite (`SocialService:PromptGameInvite`), leaderboards, and camera/spectate next-prev buttons. Current lobby signs are visual landmarks only.
6. Polish pass: sounds, floating "+coins" feedback, UI tweens, icon, thumbnail, height meter bar.
7. Release: `Config.Debug = false`, release checklist from `docs/08`.

## 5. Known bugs

None open at this commit. Bugs found and fixed during development, kept here so nobody
reintroduces them:

- Lobby signs: a Part's Front face normal points toward -Z. The leaderboard sign at z = +39 was
  yawed 180 degrees, so its SurfaceGui text faced away from the plaza centre and read backwards from
  the middle of the hub. All four signs now use `Shared.LobbyLayout.facingYaw(x, z)`, covered by
  `tools/lobby-layout.test.lua`.

- `Workspace.FallenPartsDestroyHeight` write failed live ("lacking capability PluginOrOpenCloud").
  Removed. Roblox default fall cleanup is used.
- `RoundHud` called `update()` before `local function update` existed -> nil call on line 91.
  Fixed; `tools/check.mjs` now errors on use-before-declare.
- Cosmetic effect handlers declared `(character, item)` but were called `(player, character, item)`,
  so every effect was silently skipped. Fixed; `tools/check.mjs` now warns on argument-count mismatch.
- `Trail.LifetimeColor` does not exist in the Roblox API. Fixed; `tools/api-check.mjs` now verifies
  every property we set against the official class reference.
- Stale-server confusion: an old server instance keeps running old code. Force-close the Roblox app
  and wait ~60s after each publish.

## 6. Build instructions

Requirements: Node 18+ (for `fetch` in publish/api-check), Lua 5.4 for unit tests.

```bash
# 1. Secrets (never commit). Copy .env.example to .env and fill in:
#    ROBLOX_API_KEY, ROBLOX_UNIVERSE_ID, ROBLOX_PLACE_ID
cp .env.example .env
chmod 600 .env

# 2. Static checks
node tools/check.mjs
node tools/api-check.mjs        # needs network once (caches class docs in $TMPDIR)

# 3. Build the place
node tools/build.mjs            # -> build/game.rbxlx

# 4. Publish live (Open Cloud)
node tools/publish.mjs          # prints "PUBLISHED OK | place version N"
node tools/publish.mjs --saved  # upload without going live
```

Luau parse check (optional, needs a local luau-compile build):

```bash
find src -type f -name '*.luau' -print0 | xargs -0 luau-compile --only-parse
```

## 7. Testing instructions

Offline tests (no Roblox needed):

```bash
node --test tools/build.test.mjs
lua tools/tower-layout.test.lua
lua tools/lobby-layout.test.lua
lua tools/rounds.test.lua
lua tools/economy.test.lua
lua tools/mutations.test.lua
lua tools/shop.test.lua
```

In-game test loop (phone):

1. Force-close the Roblox app, wait 60s, reopen, join. Old server instances keep old code.
2. Tap **DBG**. Build stamp must match the published build.
3. Play a full round, then check the checklist below.

Per-milestone checklists are in the commit history and in `docs/04-testing-and-debugging.md`.

## 8. Development decisions

- No Rojo, no Studio. `tools/build.mjs` is the builder. Rojo project file kept for later.
- Pure logic lives in `src/shared/` and stays Lua 5.4 compatible, so tests run with plain `lua`
  on the phone. Roblox-only code stays in `src/server` and `src/client`.
- Rounds logic gets its services injected (`Players`, `World`, callbacks) so it can be unit tested
  off-Roblox.
- One feature per publish loop. Each loop = edit, check, build, commit, publish, phone test.
- Every commit is a rollback point. Never force-push, never overwrite uncommitted work.
- Static guards added after real bugs: use-before-declare check, argument-count check,
  API property check. These exist to stop repeat loops, not to look thorough.
- Secrets only in `.env` (chmod 600). `.env` is gitignored; `.env.example` is tracked.

## 9. Latest commit SHA

Recorded at the commit that wrote this file. Use `git log -1` for the live value.

```
0ceffd39ea393dd4808d085cd33aea4e97a5e55d
```
