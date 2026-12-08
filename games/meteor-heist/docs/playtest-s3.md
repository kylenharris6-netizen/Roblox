# Playtest: Session 3 (meteors: warning, impact, crack into a Core)

Setup: `rojo serve` in `games/meteor-heist`, Studio → Rojo → **Connect**.
**Rebuild the map once** (lighting is brighter this session): in the Studio command bar run
`require(game.ServerScriptService.Server.World.MapBuilder).Build()` then save the place. The map and the lit bases should be visible in Studio edit mode right after this, without pressing Play.

1. **Edit-mode view.** Before pressing Play, look at Workspace. **Expect** the crater, 8 bases and crystals visible, and the bases and paths clearly readable (not near-black).
2. **Warning banner.** Press Play. About 20 s after start **Expect** a banner at the top: `⚠️ <RARITY> METEOR INBOUND, 0:30` counting down in the rarity colour, and a glowing ring plus light pillar in the crater.
3. **Impact.** At 0:00 **Expect** a rock falling from the sky onto the ring, a shockwave, particle burst, a short camera shake, the banner showing `💥 IMPACT!` for about 1.5 s, and a dark rock with glowing cracks and a `Crack Meteor` prompt.
4. **Crack.** Walk up and hold E for 3 s (instant for Mythic or Secret). **Expect** the rock bursts into a floating Core with glow and aura (workspace `MeteorField` folder, tagged `FieldCore`). Walking away mid-hold cancels it. Output prints `cracked a <Rarity> meteor into <Core> (<Mutation>)`. Mythic or Secret also show a gold-coloured announcement line under the banner.
5. **Force one.** In the Server command bar run
`require(game.ServerScriptService.Server.Services.MeteorService).spawnNow("Mythic", 8, true)`
**Expect** an 8 s warning, then the same sequence; the Mythic crack is instant and the rock cannot be cracked in the first 1.5 s after it lands.
6. **Minor meteors.** Wait 45 s. **Expect** a smaller meteor with an 8 s warning, mostly Common or Uncommon.
7. **Phone view.** Device emulator (phone): **Expect** the banner and announcement fit inside the safe area and are readable.
