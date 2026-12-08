# Playtest: Session 4 (conflict: carry, tackle, ragdoll, dropped Cores, raids, new-player protection)

Setup: `rojo serve` in `games/meteor-heist`, Studio, Rojo, **Connect**. No map rebuild is needed this session (MapBuilder is unchanged apart from formatting).
Use **Test, Clients and Servers, 2 Players** (or Local Server with 2 players) for checks 2 to 7.

Handy Server command-bar snippets (Studio command bar, set to the **Server** context):

- Give a Core: `local p = game.Players:GetPlayers()[1]; require(game.ServerScriptService.Server.Services.CarryService).give(p, require(game.ReplicatedStorage.Shared.Config.CoreCatalog).List[1].Id, "Normal")`
- End new-player protection for everyone: `for _, p in game.Players:GetPlayers() do require(game.ServerScriptService.Server.Services.DataService).update(p, function(d) d.Stats.PlaySeconds = 700 end) end`
- Force a meteor: `require(game.ServerScriptService.Server.Services.MeteorService).spawnNow("Common", 8, true)`

1. **Edit-mode view.** Before pressing Play, look at Workspace. **Expect** the crater, 8 bases and crystals still visible and bright, bases and paths clearly readable, with no Play needed.
2. **Pick up and carry.** Force a meteor, crack it (hold E 3 s), then walk to the floating Core and press E on `Pick Up`. **Expect** the Core welded above your head with a rarity-coloured highlight around your body, your walk speed about 35% slower, a status line `Carrying <Core>: take it to your base!`, and (on the other player's screen) a marker over you with the Core name and distance in studs.
3. **Place on your pedestal.** Walk to your base and press E on an empty pedestal (`Place Core`). **Expect** the Core leaves your head, floats above that pedestal, your walk speed returns to normal, and the highlight and status line disappear. Rejoin check: leave and rejoin, the Core is still on the pedestal.
4. **Tackle steals a Core.** Player B carries a Core (use the give snippet). Player A faces B within 8 studs and presses Q (or taps the TACKLE button). **Expect** a 1.5 s wind-up (button shows `...`, A moves at half speed), then B ragdolls for about 2 s, the Core drops where B stood with a tall light beam, the steal feed shows `A tackled B and knocked the Core loose!`, and A cannot tackle again for about 6 s (the button fills and drains). After 0.75 s A can press E on the Core and carries it.
5. **Tackle edge cases.** A tackles with B behind a wall, behind A's back, or 12 studs away. **Expect** nothing happens (the wind-up and cooldown still run). Spamming Q during the wind-up or cooldown does nothing extra. If the carrier dies or resets, **Expect** the Core drops at that spot and can be picked up by anyone. A dropped Core nobody takes for 45 s turns into a new meteor warning of the same tier.
6. **Raid a pedestal.** Player B has a Core on a pedestal. End new-player protection (snippet above). Player A (carrying nothing) stands at B's pedestal and holds E on `Steal Core` for 2 s. **Expect** A carries the Core, the pedestal is empty, the feed shows `A raided B and took <Core>!`, and B gets a `... stole your <Core>!` line. Releasing early or walking away mid-hold steals nothing.
7. **Raid protection.** Do check 6 again but first: (a) leave protection on, **Expect** `That player is a new player and is protected.` and no steal; (b) end protection, B presses Lock on their base, **Expect** `That base is locked.` and no steal; (c) B leaves the server, **Expect** B's base is free and shows no Core. The protection timer `Protected from raids: m:ss` shows top-left for a new player and counts down.
8. **Phone view.** Device emulator (phone): **Expect** the TACKLE button on the right edge at least 44 px, the steal feed bottom right, and the carry status line fitting inside the safe area.
