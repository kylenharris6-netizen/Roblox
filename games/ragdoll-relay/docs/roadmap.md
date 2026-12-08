# Ragdoll Relay: Roadmap

| # | Session | Deliverables | Done when |
|---|---|---|---|
| 0 | Pipeline | Rojo project, Net, Loader, RateLimiter, lint and CI, hub registration | Place builds; Rojo syncs to Studio; Ping prints round trip |
| 1 | Foundation | Config modules (Arenas, Hazards, Modes, Events, Rewards, Levels, Cosmetics, Rarities, Products, Tuning), Format, WeightedRandom, Signal, DataService (ProfileStore, schema v1, reconcile) | Data persists across rejoin; remote spam is dropped |
| 2 | World | ArenaBuilder (Tumble Track and Lobby, handoff zones, lap checkpoints, rails, lighting visible in Studio edit mode), spawn pads and team assignment | You spawn in the Lobby; Tumble Track is visible in edit mode and a team slot is assigned |
| 3 | Runner and Pod | Movement and jump, capsule ragdoll rig, RagdollService (recovery, Shield), PodService (carry, heat, throw, drop, return), Tag handoff | Two players pass the Pod by Throw and Tag; an overheated carrier ragdolls and the Pod pops free |
| 4 | Round loop | RoundService state machine, mode vote, ScoringService (laps, ties, placement), results screen data, idle and late-join handling | A 4-player round runs Lobby to Results and ranks teams by Laps |
| 5 | Hazards and arenas | HazardService (all 13 hazards with cooldowns), arenas 2 to 4, Hot Pod and Twin Pods modes | Each hazard ragdolls or moves a player as specified; three arenas play through |
| 6 | Economy and progression | RewardService (Sparks, XP, streaks), player levels, milestones, shop (Sparks), CosmeticService (inventory, loadout, equip), Daily Shop | A few rounds unlock a level and a first cosmetic that is equipped and visible |
| 7 | UI kit and HUD | Kit builders, currency pills, round timer and Lap score, heat bar, throw and jump buttons, team roster, event feed, notifications | HUD correct in the phone emulator |
| 8 | Screens and meta | Shop, Collection, Emote wheel, Odds, Settings, rotating events, Grand Relay, ClipService, arenas 5 and 6, Gravity Dip and Mirror Run | All screens work with live data; an event fires on the server clock; a clip is offered after a round |
| 9 | Monetization | Pass cache, ProcessReceipt, Trail Crate, Cosmetic Crate (with pity), Starter Pack, Gem Packs, Private Server Boost | Test purchases grant exactly once; the odds panel matches Config |
| 10 | Hardening and launch kit | Anti-cheat checks, analytics funnel, tutorial, sound and VFX pass, balance, thumbnails, store page, Shorts list, soft launch, $20 test | A fresh account finishes the tutorial; exploit tests fail; live with Day-1 retention tracked |
