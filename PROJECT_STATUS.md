# Project Status — Slime Smash

Repository: https://github.com/levilyf/lava-climb  
Branch: main  
Game: Slime Smash  
Status: **core foundation committed; not launch-ready**

## Implemented
- Replaced active Slime Heist code with Slime Smash Config, Data, procedural MapBuilder, server gameplay and mobile HUD.
- Eight pastel bases, five candy-mountain zone islands, simple climb ledges, personal server-owned eggs and local hiding of other players' eggs.
- Server-validated smash intent, egg HP, pickaxe damage, zone rarity odds, mutations, hatch, slime pads, passive Cash piles and proximity collection.
- Pickaxe upgrades, Cash zone unlock purchase plus physical gate touch, ride speed convenience, rebirth reset and tutorial 5-HP first egg.
- Guarded Nest egg and NPC guard chase foundation, with timeout/return logic and one-use Guard Shield product flag.
- Basic Sumo queue/round and server impulse bump logic, shared Mega Egg prompt, event banner rotation, daily claim and session gift foundations.
- UpdateAsync profile wrapper with session locks, schema migration, retries, Studio memory fallback and 100 receipt IDs.
- One ProcessReceipt handler, cached pass ownership and grant-save idempotency pattern. All monetization IDs remain placeholders.

## Incomplete or unverified
- Guarded Nest success/fail flow needs multiplayer runtime testing and its wild slime follow animation is not finished.
- Sumo needs bot fill, proper signup countdown UI, arena camera/respawn polish and a full 4–8 player test.
- Mega Egg rewards and event modifiers need a complete balance and exploit pass.
- Full daily quest UI/claim chest, streak grace edge cases, Slimedex reward claim UI, gifts UI, daily egg and Zone of the Day are incomplete.
- Jelly Climb is procedural ledge geometry, but checkpoint recovery and gate reach checks are not fully enforced.
- Ride currently adjusts movement stats and attaches a simple slime visual; it is not a polished ride controller.
- Shop UI, random-reward odds disclosure, Starter Pack real 48-hour offer UI, cosmetics inventory, VIP visuals/chat tag and purchase prompt cooldown UX are incomplete.
- Auto Smash ownership is recognized but needs final pass testing; VIP, Extra Pads and Lucky Eggs require complete benefit/UI validation.
- Winter event data exists; snowy zone variants and Frostbite slime visuals are incomplete.
- Low Graphics and sound toggles are not complete. Sound IDs remain empty.
- No Roblox runtime test, static check, API check or build has been run after this conversion. No place was published.

## Local checks
Run node tools/check.mjs, node tools/api-check.mjs, node --test tools/build.test.mjs and node tools/build.mjs from the repository root.

Do not publish until static checks pass, the place is tested in Roblox on a phone and with multiple players, Creator Hub setup is complete, and the owner explicitly approves.
