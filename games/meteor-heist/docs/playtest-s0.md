# Playtest: Session 0 (pipeline)

1. Install the Rojo CLI and plugin. In a terminal: `cd games/meteor-heist && rojo serve`. In Studio, open a new Baseplate, then click Rojo → **Connect**.
   **Expect:** `ReplicatedStorage > Shared` (Loader, Net, RateLimiter), `ServerScriptService > Server > Main + Services > PingService`, and `StarterPlayerScripts > Client > Main + Controllers > PingController` appear.
2. Press **Play**.
   **Expect** in Output: `Server: loaded 1 modules`, `Client: loaded 1 modules`, and `Client: server reachable, round trip <N> ms`.
3. In Play mode, paste this into the **client** command bar 20 times quickly:
   `game.ReplicatedStorage.Remotes.Ping:InvokeServer(1)`
   **Expect:** a server-side warning `Net: rate-limited 'Ping' from <you>` appears. Spam is dropped.
