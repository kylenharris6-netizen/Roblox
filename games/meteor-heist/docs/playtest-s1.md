# Playtest: Session 1 (foundation: config, utilities, save data)

Setup: `rojo serve` in `games/meteor-heist`, then in Studio click Rojo → **Connect**.
Data only saves in a **published** place with **Game Settings → Security → Enable Studio Access to API Services** turned on.
Without that, ProfileStore prints `Roblox API services unavailable - data will not be saved` and uses a temporary store. That's expected, but check 2 can't pass in that state.

1. Press **Play**.
   **Expect** in Output: `Server: loaded 2 modules`, `Client: loaded 1 modules`, the ping round trip, and no red errors.
   In Explorer, select your Player under `Players`. **Expect** attributes `DataLoaded = true`, `Stardust = 0`, `Rebirths = 0`, and `PlaySeconds` counting up once per second.
2. **Persistence** (needs API access on). Play for about 20 seconds, note `PlaySeconds`, then stop. Press Play again.
   **Expect:** `PlaySeconds` continues from where it stopped, not from 0.
3. **Server-only writes.** In Play mode, switch the command bar to **Client** and run:
   `game.Players.LocalPlayer:SetAttribute("Stardust", 999999)`
   Then switch to **Server** and run: `print(game.Players:GetPlayers()[1]:GetAttribute("Stardust"))`
   **Expect:** the server prints `0`. Client-side changes don't replicate.
4. **Rate limit still holds.** Client command bar, run 20 times quickly: `game.ReplicatedStorage.Remotes.Ping:InvokeServer(1)`
   **Expect:** a server warning `Net: rate-limited 'Ping'`.
