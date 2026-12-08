# Long Haul: Roadmap

| # | Session | Deliverables | Done when |
|---|---|---|---|
| 0 | Pipeline | Rojo project, Net, Loader, RateLimiter, lint and CI, hub registration | Place builds; Rojo syncs to Studio; Ping prints round trip |
| 1 | Foundation | Config modules (Legs, Difficulties, Hazards, Cars, Engines, Tools, Upgrades, Weather, Drops, Products, Tuning), Format, WeightedRandom, Signal, DataService (ProfileStore, schema v1, reconcile) | Data persists across rejoin; remote spam is dropped |
| 2 | World | MapBuilder (terrain, Rail Yard, rail spline for Legs 1 to 6, forks, lighting bright enough to see tracks and cars, visible in Studio edit mode after setup), train and car spawn | You spawn in the Yard; a train sits on the rails; the map is visible in edit mode |
| 3 | Train and engine | TrainService (server movement on the spline, car chain, detach), EngineService (Fuel, Pressure), Stoker station | A train runs a flat Leg; Pressure sets speed; Fuel drains and empty Pressure coasts |
| 4 | Hull and hazards | HullService (breaches, leak, patch, car loss), HazardService (rockfall, loose rail, bridge gap, bats, sinking track, sludge), Fixer station | Hazards breach cars; a Fixer patch stops the leak; a 0 Hull car detaches |
| 5 | Gloam and Legs | GloamService (gap, surge), LegService (6 Legs, Depot Stops, forks and Switcher), Lightning, raiders, avalanche, tunnel, dead end | A full 6-Leg run plays; the Gloam consumes a slow train; forks change the line |
| 6 | Crew | Stations (Gunner, Scout, Switcher), TurretService, ReviveService, station auto-fill, kick vote, 2-player test | A 2-player crew escapes a Local run; the turret hits; revives work |
| 7 | Economy | PayService, Scrap and Parts, Yard upgrades, Yard levels, engines, cars, tools, offline earnings, DropService | 10 minutes of play buys the second car and a first upgrade |
| 8 | UI kit and HUD | Kit builders, currency pills, Gloam meter, station buttons, car Hull bars, event feed, notifications | HUD correct in the phone emulator |
| 9 | Screens and meta | Shop, Logbook (with Yard shelf), Yard, Upgrades, Odds, Settings, weather and line events, Grand Haul, close-call clips | All screens work with live data; an event fires on the server clock |
| 10 | Monetization, hardening and launch kit | Pass cache, ProcessReceipt, Paint Crate, Tool Crate, Parts Pack, Starter Pack, Insurance, Gems; anti-cheat checks, analytics funnel, tutorial, sound and VFX pass, balance, thumbnails, store page, Shorts list, soft launch, $20 test | Test purchases grant exactly once; the odds panel matches Config; a fresh account finishes the tutorial; exploit tests fail; live with Day-1 retention tracked |
