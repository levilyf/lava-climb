# Slime Smash Creator Store asset pipeline

## Goal
Use real Creator Store assets to replace the prototype's primitive-only visual style. The target is a cohesive, stylized pastel fantasy simulator, not a random asset dump.

## Current acquisition catalog

See [`assets/low-poly-asset-catalog.json`](../assets/low-poly-asset-catalog.json) for the current categorized shortlist, direct asset links, reported triangle/part counts, license notes and rejection reasons. The catalog intentionally distinguishes creator claims from verified facts. No entry is approved for shipping until its actual files and scripts are inspected.

## Automated discovery
Run from the repository root with Node 20+:

```bash
node tools/creator-store-curator.mjs
```

Optional:
- `--limit 12` reduces results per search.
- Set `ROBLOX_API_KEY` if Roblox requires authentication for the Creator Store API.

The script uses the documented `GET /toolbox-service/v2/assets:search` endpoint with query parameters (`searchCategoryType`, `query`, `maxPageSize`, `pageNumber`, `searchView`, `includeOnlyVerifiedCreators`, `minPriceCents`, `maxPriceCents`). Roblox documents this endpoint in its Open Cloud reference. It writes `assets/creator-store-candidates.json`. It does not import models, execute scripts, or alter the live place.\n\nThe script may require `ROBLOX_API_KEY` depending on the API's current access policy. A successful HTTP response is not proof that a model is safe. The script filters for an explicit zero purchase price and verified creator flag; missing price or verification metadata is excluded.

## Search groups
- Meadow: low-poly trees, flowers, bushes, grass, rocks and floating islands.
- Architecture: fantasy village buildings, houses, bridges, fountains and shops.
- Props: mushrooms, crystals, lanterns, benches and signs.
- Slime: cute slime pets and blob monsters.
- Effects: sparkles, portals and coin effects.

## Phone-only model downloads

The repository includes `.github/workflows/download-low-poly-assets.yml`. It downloads candidate Roblox model files into a GitHub Actions artifact; it does not insert them into the place.

Before running it:
1. In Creator Hub → Credentials, use the existing `ROBLOX_UNIVERSAL_API_KEY` secret's matching Roblox Open Cloud API key.
2. Add **Assets** to Access Permissions and grant **Read** for the relevant experience, following Roblox's current Open Cloud asset permissions.
3. In GitHub → Settings → Secrets and variables → Actions, add `ROBLOX_UNIVERSAL_API_KEY`.
4. Open Actions → **Download low-poly Roblox assets** → Run workflow.
5. Download the `slime-smash-low-poly-models` artifact from the completed run.

If Roblox denies access to third-party Creator Store assets even with this key, those models cannot be fetched through this route. The workflow now reads `ROBLOX_UNIVERSAL_API_KEY`. Do not share the key in chat or commit it. For security, a dedicated key limited to the minimum required Assets → Read permission is safer than a universal key with every permission.

## Required review before import
For every candidate:
1. Open its Creator Store detail page and confirm it is free and usable in this experience.
2. Prefer coherent, stylized assets with consistent proportions and a low/moderate part count.
3. Inspect the complete model hierarchy and every Script, LocalScript and ModuleScript. Do not trust creator verification as proof that code is safe.
4. Reject obfuscated code, remote `require(assetId)`, `loadstring`, unexpected HTTP calls, DataStore access, hidden teleportation, or unrelated gameplay scripts.
5. Prefer static models with no scripts. Remove unnecessary scripts and dependencies only when the remaining model still works as intended.
6. Check that meshes, textures and other dependencies are available to this experience.
7. Record asset ID, creator, license/availability check, intended placement, estimated part count and review result in the manifest.

## Integration rules
- Do not load Creator Store models dynamically from live servers with `InsertService:LoadAsset`.
- Import reviewed models into the place in Studio/through the connected Studio agent, then save them as place content or packages owned/usable by this experience.
- Keep reusable assets under `ReplicatedStorage/Assets` or `ServerStorage/Assets` according to whether clients need them.
- Use server-side placement for map-critical objects. Anchor static environment models and set collision deliberately.
- Never put a full environment asset pack into every player plot. Reuse a small number of optimized shared assets.
- Keep the asset pack modular: Meadow, PlayerPlots, EggZones, Slimes, UI and Effects.
- Verify mobile rendering, memory, draw calls/part count, spawn safety and collisions after import.

## Visual art direction
- Palette: mint, meadow green, warm cream, sky blue, lilac, coral and lemon accents.
- Silhouette: rounded, chunky, readable shapes; avoid thin noisy detail.
- Meadow hub: landscaped floating island, curved paths, central fountain landmark, small fantasy buildings, layered foliage and clear sightlines.
- Player plots: themed little garden compounds with custom entry arch, compact house/shop silhouette, egg display, slime habitat and a clear collection area.
- Zone islands: distinct silhouettes and materials, not copies of the same disc recolored.
- Composition: leave negative space around gameplay and keep important navigation landmarks visible from the player camera.

## Important limitation
Creator Store search results are candidates, not pre-approved assets. This pipeline deliberately separates discovery from import because free models can contain unwanted scripts and dependencies. Roblox's own documentation warns creators to inspect what they insert and restricts unsafe/obfuscated model scripts.
