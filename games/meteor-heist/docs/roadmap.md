# Meteor Heist: Roadmap

| # | Session | Deliverables | Done when |
|---|---|---|---|
| 0 | Pipeline | Rojo project, Net, Loader, lint and CI, hub registration | Place builds; Rojo syncs to Studio; Ping prints round trip |
| 1 | Foundation | Config modules (Rarities, CoreCatalog, Mutations, Products, Upgrades, Tuning), Format, WeightedRandom, Signal, DataService (ProfileStore, schema v1, reconcile) | Data persists across rejoin; remote spam is dropped |
| 2 | World | MapBuilder (terrain, crater field, 8-base ring, lighting), PlotService (assign, pedestals, Lock, collector) | You spawn at your own base; Lock works |
| 3 | Meteors | MeteorService, CoreBuilder (60 recipes), mutations, warning broadcast, impact VFX | A meteor lands every cycle and cracks into a Core |
| 4 | Conflict | Carry, Tackle, ragdoll, dropped-Core pickup, raids, new-player protection | 2-player test: a tackle steals a Core and a raid steals from a pedestal |
| 5 | Economy | Income, collection, offline earnings, upgrades, Rebirth, Index, friend bonus, group reward | 10 min of play reaches a first Rebirth |
| 6 | UI kit + HUD | Kit builders, currency pills, warning banner, steal feed, notifications | HUD correct in the phone emulator |
| 7 | Screens | Shop, Index, Rebirth, Upgrades, Odds, Settings, rare-pull cinematic | All screens work with live data |
| 8 | Monetization | Pass cache, ProcessReceipt, Summon Meteor, Starter Pack, Shield Dome | Test purchases grant exactly once |
| 9 | Hardening + first-time experience | Anti-cheat checks, analytics funnel, tutorial, sound and VFX pass | A fresh account finishes the tutorial; exploit tests fail |
| 10 | Launch kit | Balance, thumbnails, store page, Shorts list, soft launch, $20 test | Live; Day-1 retention tracked |
