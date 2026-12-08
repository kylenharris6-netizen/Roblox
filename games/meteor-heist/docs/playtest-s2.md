# Playtest: Session 2 (world: map, bases, Lock, collector)

Setup: `rojo serve` in `games/meteor-heist`, Studio → Rojo → **Connect**.
**One-time build:** in the Studio command bar run
`require(game.ServerScriptService.Server.World.MapBuilder).Build()`
then save the place. (If you skip it, the server builds the map at start and warns in Output.)

1. **Map.** After the build, look at Workspace. **Expect** a `Map` folder with `Bases` (Plot1 to Plot8 in a ring), `LobbySpawn`, `MeteorZones` (6 parts, tagged `MeteorZone`), `Crystals`. A dark bowl-shaped crater sits in the middle of a rock disc, night lighting, glowing crystals. Run `Build()` a second time: **Expect** no duplicate Map folders.
2. **Spawn at your own base.** Press Play. **Expect** Output `Server: loaded 3 modules` and no red errors. Your character ends up on a base's spawn pad within a few seconds. The sign says `<your name>'s Base`, 4 pedestals are visible, and your Player has attribute `PlotId`.
3. **Two players.** Test → Local Server, 2 players. **Expect** each player gets a different base; the other base sign reads the other name. Closing one client resets that sign to `Free Base`.
4. **Lock.** Stand at the orange button in your base and hold E. **Expect** the front of your base shows a translucent barrier for 60 s. You walk through it; in the 2-player test the other player cannot walk in, and if they were already inside they are moved to the lobby within a second. The prompt stays hidden for 60 s + 90 s after pressing (the 90 s recharge starts when the lock ends). Leave and rejoin: the prompt must still be hidden until the recharge is over.
5. **Collector.** In the Server command bar run
`require(game.ServerScriptService.Server.Services.PlotService).addToPool(game.Players:GetPlayers()[1], 250)`
**Expect** the green pad's label shows `Stardust: 250`. Step on the pad: the label returns to 0 and your `Stardust` attribute becomes 250. The other player stepping on your pad changes nothing.
6. **Phone view.** Device emulator (phone): **Expect** labels readable, no errors in Output.
