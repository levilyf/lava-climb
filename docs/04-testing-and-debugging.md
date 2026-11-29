# 04 — Testing and debugging (the phone loop)

You cannot see the game. The user is your eyes. Make his reports cheap and precise.

## Test loop
1. Agent publishes, tells the user the **build stamp** (e.g. `202611291432`, printed by build.mjs).
2. User fully LEAVES the game, waits ~30-60 seconds, then joins again from the Roblox app
   (profile -> Creations, or the experience page -> Play). Old servers keep running old code until empty.
3. User taps **DBG** (top-right). First line shows `build <stamp>`. If it doesn't match, he's on an old server:
   leave, wait longer, rejoin.
4. User does the Test checklist, taps DBG, screenshots the panel if anything is red/yellow.
5. User reports using the bug format below.

### Am I on the new version?
Compare the panel's build stamp to the one build.mjs printed. Mismatch = old server (wait and rejoin) or publish
didn't actually succeed (re-run publish, look for `PUBLISHED OK`).

## Debug panel
`Config.Debug = true` enables:
- DBG button, error counter, build stamp (client).
- Client + server errors and warnings shown on screen (server ones relayed by `ErrorRelay`).
Tip: sprinkle `print` for flow, `warn("tag: detail")` for things that should be visible in the panel
(warnings show yellow; prints don't show in the panel). For must-see debugging, use `warn`.

## Bug report format (teach the user this, once)
Ask for plain words in this shape:
1. What I did
2. What I expected
3. What happened
4. Screenshot of the DBG panel (if red/yellow lines exist)
If he sends less, ask ONE specific question (e.g. "does the lava kill you at stage 2 or never?").
For visual problems, get numbers: "too small / too big / how far from the edge / what color".

## Bug triage (agent procedure)
1. Red line in panel? Read the script name + line number. Fix exactly that. Most bugs are here.
2. No error but wrong behavior? Add `warn` logging at the decision points, publish, have him retest.
   Never guess-fix blind more than once; add logs instead.
3. "Nothing happens"? Check in order: script in right folder/type (docs/02) -> is the event even connected ->
   server vs client mix-up -> RemoteEvent name mismatch -> `WaitForChild` that never resolves (look for
   "Infinite yield possible" warning).
4. "Works for me, not him" / multiplayer bugs: server state vs client state, player-added timing (docs/05).
5. Behaviour changed after an edit: `git diff` the last commit, revert the smallest piece.
6. After a fix: re-run check, build, publish, give the new stamp.

## Common error messages
| Message | Meaning / fix |
|---|---|
| `attempt to index nil with 'X'` | something is nil: instance not there yet. Use `WaitForChild` (client) / check `FindFirstChild` result |
| `X is not a valid member of Y` | wrong name or not replicated yet. Check spelling, parent, timing |
| `Infinite yield possible on 'X:WaitForChild("Y")'` | Y never appears. Wrong name, wrong parent, or created on the wrong side |
| `Players.<name>.PlayerScripts.<script>:N: ...` | client script error, look at the line |
| `ServerScriptService.<script>:N: ...` | server script error |
| `Requested module experienced an error while loading` | the required module has its own error above this line |
| `Argument N missing or nil` | a function was called with a nil value |
| `HTTP 403` / `Studio access to APIs` in logs | DataStore/HTTP problem, see docs/06 data section |
| `Failed to load sound rbxassetid://...` | audio ID is private or wrong |
| `Unable to cast value to Object` | wrong type passed (e.g. a string instead of an Instance) |

## Pre-publish review (agent does this silently before every publish)
- Every `RemoteEvent` has a server handler AND a client caller, same name, validated args.
- No server-only service used in client code, and no `LocalPlayer` in server code (check.mjs catches most).
- Every `WaitForChild` target actually gets created somewhere.
- Every loop has a `task.wait()`. No infinite loops without waits.
- Every connection to a player/character handles respawn.
- Nothing relies on Studio-only features (plugins, manually placed objects, Lighting.Technology).
- New code can't crash the boot script: wrap risky boot parts in `pcall` and `warn` the error.
- Debug is still on (it should be until the release checklist).
