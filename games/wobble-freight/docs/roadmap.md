# Wobble Freight: Roadmap

| # | Session | Deliverables | Done when |
|---|---|---|---|
| 0 | Pipeline | Rojo project, Net, Loader, RateLimiter, lint and CI, hub registration | Place builds; Rojo syncs to Studio; Ping prints round trip |
| 1 | Foundation | Config modules (Rarities, CargoCatalog, Variants, Carts, Stages, Hazards, Weather, Upgrades, Products, Tuning), Format, WeightedRandom, Signal, DataService (ProfileStore, schema v1, reconcile) | Data persists across rejoin; remote spam is dropped |
| 2 | World | MapBuilder (terrain, Depot, Loading Dock, 3 route lanes, lighting), cart spawn and lane assignment | You spawn at the Depot; a cart sits on your lane |
| 3 | Cart and cargo | CartService (server physics, steering, braking), CargoBuilder (40 recipes), WobbleSimulator, loading and snap-grid placement | Drive a loaded cart down a flat lane and items wobble and fall off when pushed |
| 4 | Route | RouteService, hazards (bump, ramp, seesaw, wind, mud, bridge, platform, boulder), stage sequencing, checkpoints | A full 5-stage route runs with every hazard affecting the cart |
| 5 | Crew and ragdoll | Roles (Driver and Loaders), Steady and Grip stamina, re-stack timer, RagdollService, crew vote, 2-player test | A 2-player crew delivers a cart; Steady reduces wobble; ragdolls recover |
| 6 | Economy | PayoutService, Credits, Depot upgrades, Depot levels, offline earnings, carts, order board and variants | 10 minutes of play unlocks the second cart and a first upgrade |
| 7 | UI kit and HUD | Kit builders, currency pills, role buttons, wobble bars, route banner, mishap feed, notifications | HUD correct in the phone emulator |
| 8 | Screens and meta | Shop, Index (with Depot shelf), Upgrades, Odds, Settings, weather and timed events, Grand Order, ClipService | All screens work with live data; an event fires on the server clock |
| 9 | Monetization | Pass cache, ProcessReceipt, Mystery Cargo Crate, Skin Crate, Starter Pack, Insurance, Gems | Test purchases grant exactly once; the odds panel matches Config |
| 10 | Hardening and launch kit | Anti-cheat checks, analytics funnel, tutorial, sound and VFX pass, balance, thumbnails, store page, Shorts list, soft launch, $20 test | A fresh account finishes the tutorial; exploit tests fail; live with Day-1 retention tracked |
