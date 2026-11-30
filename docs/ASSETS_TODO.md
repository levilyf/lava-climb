# Assets To Do

All world geometry, slime bodies, base props, UI panels and simple effects are generated in Luau. No external models or toolbox assets are required.

## Owner-supplied items
- [ ] Music audio asset ID (loopable, Roblox-permitted).
- [ ] UI click sound ID.
- [ ] Slime buy sound ID.
- [ ] Cash collect sound ID.
- [ ] Rare and Epic reveal stings.
- [ ] Legendary and Mythic reveal stings.
- [ ] Event banner sound ID.
- [ ] Optional icon and thumbnail image uploads if you do not want to use the briefs in `docs/LAUNCH.md`.

## Current code state
All `Config.SOUNDS` values are intentionally empty strings. Do not invent IDs or use random catalog audio. Empty IDs must remain a safe no-op until verified audio is supplied.

## Visual asset notes
- Font target: Fredoka One. Confirm it renders correctly on the target Roblox clients.
- Slime faces are generated from Parts; no face textures are required.
- The first pass uses simple geometry and lights. Particle bursts, full-screen rarity reveals, camera FOV punch and mobile haptics still need implementation and device testing.
