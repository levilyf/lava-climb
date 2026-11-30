# Slime Heist implementation notes

The active design is in [GAME-PLAN.md](../GAME-PLAN.md). Implement systems in bounded server modules, expose validated intents through remotes, and keep the shared configuration as the only source of tuning values.

Do not copy old Lava Climb tower, round, lava or mutation code into the new game. The old implementation remains in Git history only.
