# 02 — Project structure

## Folder layout
```
<game>/
  AGENTS.md  docs/  tools/
  src/
    server/    -> ServerScriptService            (server code)
    client/    -> StarterPlayer.StarterPlayerScripts   (client code, runs for each player)
    shared/    -> ReplicatedStorage.Shared        (modules both sides can require)
    first/     -> ReplicatedFirst                 (loading screen code, runs before anything)
  build/game.rbxlx   (generated, git-ignored)
  .env  .gitignore  default.project.json (only for Rojo)
```
Workspace and StarterGui start empty. Build the world from server scripts at runtime.
Build adds `ReplicatedStorage.Shared.BuildInfo` automatically (build stamp). Don't create a file with that name.

## File name = script type
| File | Becomes | Runs |
|---|---|---|
| `Name.server.luau` | Script | on the server |
| `Name.client.luau` | LocalScript | on each player's device |
| `Name.luau` | ModuleScript | only when another script `require`s it |
- `.lua` also works, use `.luau`.
- Folder with no init file -> plain Folder.
- Folder with `init.server.luau` / `init.client.luau` / `init.luau` -> that folder becomes the script and the other
  files inside become its children (good for a module with helper submodules).
- Any other file type in `src/` is ignored.

## Where each kind of code goes
| Code | Put in | Why |
|---|---|---|
| Game rules, money, saving, spawning, damage | `src/server` | server is the truth, clients can't cheat it |
| UI, camera, input, local effects, sounds for the player | `src/client` | only exists on the device |
| Config, constants, pure helper functions, item tables | `src/shared` | both sides need the same data |
| Loading screen | `src/first` | runs before the game loads |

## Requiring modules
```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
```
Server-only modules: put them in a folder under `src/server` and require via
`script.Parent:WaitForChild("Name")` or `ServerScriptService`. Clients can't see them (good, keep secrets there).

## Naming conventions
- Files/modules: PascalCase (`PlotManager.luau`). Locals/functions: camelCase. Constants: UPPER_SNAKE.
- One responsibility per file. If a file passes ~300 lines, split it.
- Remotes: create them in code from ONE server module (`Net.luau`) so server and client agree on names.

## Suggested layout as a game grows
```
src/shared/  Config, Items (data tables), Build (part-making helpers), Net (remote names)
src/server/  Main (boot), Data (saving), plus one file per system (Obby, Shop, Rounds...)
src/client/  Main (boot), UI/ (one module per screen), Effects
```
`Main.server.luau` only starts systems; logic lives in modules.

## Rojo file (only if Rojo is installed): `default.project.json`
```json
{
  "name": "MyGame",
  "tree": {
    "$className": "DataModel",
    "Workspace": { "$className": "Workspace" },
    "ReplicatedStorage": { "$className": "ReplicatedStorage", "Shared": { "$path": "src/shared" } },
    "ReplicatedFirst": { "$className": "ReplicatedFirst", "$path": "src/first" },
    "ServerScriptService": { "$className": "ServerScriptService", "$path": "src/server" },
    "StarterPlayer": {
      "$className": "StarterPlayer",
      "StarterPlayerScripts": { "$className": "StarterPlayerScripts", "$path": "src/client" }
    }
  }
}
```
Build with `rojo build -o build/game.rbxl default.project.json` and publish the `.rbxl` with
`node tools/publish.mjs build/game.rbxl`. (Rojo build doesn't include BuildInfo, so the debug panel would fail.
Prefer `tools/build.mjs`.)
