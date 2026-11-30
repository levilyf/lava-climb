# Project structure

- `src/server/`: authoritative gameplay and profile systems.
- `src/client/`: touch-first HUD and local presentation.
- `src/shared/`: shared configuration and data.
- `src/first/`: reserved for loading UI.
- `tools/`: existing build, validation and publishing toolkit.
- `default.project.json`: Rojo mapping for the same source folders.

Read [AGENTS.md](../AGENTS.md) for rules and [PROJECT_STATUS.md](../PROJECT_STATUS.md) for the current feature state. The primary builder is still `node tools/build.mjs`.
