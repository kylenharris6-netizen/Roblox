# Wobble Freight: Reference Bible v1

**Status: v1, awaiting user approval.** Nothing is built against this bible until the user approves it. After approval, any change needs a dated Changelog entry (bottom of this file) and user approval.

## Pitch
A co-op delivery game about cargo that refuses to behave. A crew of 2 to 6 loads jelly crates, stacked eggs and tall cakes onto a rickety cart,
then hauls it along a route of ramps, seesaws, wind gusts, mud and bridges to the Depot before the stack topples. Drivers steer, loaders
steady the pile and re-stack mid-route, and everybody ragdolls at the worst moment. Every run ends in a payout, a cargo Index entry and,
often, a clip. Routes escalate (a longer, nastier route each stage), weather and timed route events rotate on a server clock, and the Depot
grows with every delivery. All visuals are code-built: primitives, Neon, particles, springs and constraints.

## 1. Rules
| Rule | Spec |
|---|---|
| Server | 6 players max; a crew is 2 to 6 (solo allowed in the Training Yard only). 3 route lanes run in parallel, 1 crew per lane |
| Roles | Driver (1 per cart, steers and brakes), Loaders (1 to 5, stack, steady and re-stack). Roles swap at the Depot between runs; a Driver may be voted out by the crew |
| Run flow | Depot (load, 45 s) → Route (stages 1 to 5) → Depot delivery → Payout. One run is about 6 to 9 min |
| Loading | Each cargo item is picked up from the Loading Dock, carried in both hands (WalkSpeed −20%), and placed on the cart bed on a snap grid. Max stack height and weight come from the cart tier |
| Stability | Every stack has a Wobble meter per item. Meter fills from tilt, bumps, wind and speed. Full meter = the item topples and falls off the cart (damaged) |
| Steady | A Loader holds Steady (hold E) next to a stack: −60% wobble gain on items within 6 studs. Costs Grip stamina |
| Re-stack | A fallen item can be carried back to the cart within 20 s. After that it despawns and counts as Lost |
| Ragdoll | Players ragdoll on hard bumps, wind gusts above Gale and on heavy cargo falls. 2 s to recover. Ragdolled players on the cart ride along (clip moment) |
| Payout | Per item: base value × condition (Pristine 1.0, Scuffed 0.7, Smashed 0.3, Lost 0) × stage multiplier × crew bonus. Split among all crew members equally |
| Checkpoints | After stage 2 and stage 4 a Checkpoint Station: free steady, repair the cart, swap roles. A run that fails (all cargo Lost or cart wrecked) pays a 20% consolation of cargo value |
| Anti-grief | Players cannot push crewmates off the cart or dump their cargo. No player-to-player damage. Crews never interact with other lanes. A crew may dump a cursed item only by unanimous vote |
| Offline | The Depot earns Freight Credits while away: 25% of the last delivery rate for up to 8 h (VIP: 50% for up to 24 h), paid on next join |

## 2. Content
All values below are defaults for the Config modules. Prose never hard-codes a number that a table owns.

### 2.1 Cargo rarities (40 cargo items)
| Tier | Items | Order weight | Base value | Wobble rating | Color |
|---|---|---|---|---|---|
| Common | 10 | 50 | 10 to 40 | 1 to 2 | #C9D3E0 |
| Uncommon | 9 | 26 | 60 to 160 | 2 to 3 | #6BE08A |
| Rare | 8 | 13 | 250 to 700 | 3 to 5 | #3FA9FF |
| Epic | 6 | 7 | 1K to 3K | 5 to 7 | #B35CFF |
| Legendary | 4 | 3.5 | 6K to 15K | 7 to 9 | #FFB020 |
| Mythic | 3 | 0.5 | 40K to 120K | 9 to 10 | #FF4D7A |

Wobble rating 1 is steady, 10 is a nightmare. Order weight is the chance of appearing on the Depot order board.

### 2.2 Cargo catalog
Shape and material are code recipes (primitives plus a constraint "jiggle" spring). Base values are the middle of the tier range unless noted.
| # | Name | Tier | Shape recipe | Wobble | Base value |
|---|---|---|---|---|---|
| 1 | Cardboard Box | Common | Cube, Cardboard | 1 | 10 |
| 2 | Sack of Flour | Common | Squashed sphere, Fabric | 1 | 12 |
| 3 | Bread Loaf Stack | Common | 3 stacked blocks | 2 | 15 |
| 4 | Milk Crate | Common | Open crate, Plastic | 1 | 18 |
| 5 | Pumpkin | Common | Sphere, Granite | 2 | 20 |
| 6 | Jar Tower | Common | 3 glass cylinders | 2 | 25 |
| 7 | Pillow Bundle | Common | Soft block, Fabric | 1 | 28 |
| 8 | Potted Cactus | Common | Cylinder plus spikes | 2 | 32 |
| 9 | Tin Drum | Common | Cylinder, Metal | 2 | 36 |
| 10 | Spare Tire | Common | Torus, Rubber | 2 | 40 |
| 11 | Egg Carton (6) | Uncommon | 6 egg ovals in a tray | 3 | 60 |
| 12 | Cheese Wheel | Uncommon | Wide cylinder, Foil | 2 | 75 |
| 13 | Fish Tank (small) | Uncommon | Glass box, water slosh | 3 | 90 |
| 14 | Watermelon Pile | Uncommon | 4 spheres in a pyramid | 3 | 105 |
| 15 | Bookshelf Flatpack | Uncommon | Tall thin panel | 3 | 120 |
| 16 | Soup Pot | Uncommon | Pot, liquid slosh | 3 | 130 |
| 17 | Tower of Pancakes | Uncommon | 8 discs | 3 | 140 |
| 18 | Lamp Stand | Uncommon | Thin pole, big shade | 3 | 150 |
| 19 | Beach Ball Cluster | Uncommon | 5 light spheres | 3 | 160 |
| 20 | Jelly Crate | Rare | Translucent cube, spring body | 4 | 250 |
| 21 | Stacked Eggs | Rare | 5 eggs balanced vertically | 5 | 320 |
| 22 | Wedding Cake (2 tier) | Rare | 2 discs plus topper | 4 | 400 |
| 23 | Grandfather Clock | Rare | Tall box, pendulum | 4 | 450 |
| 24 | Glass Chandelier | Rare | Neon crystals on a hoop | 5 | 520 |
| 25 | Goldfish Bowl | Rare | Sphere, water slosh | 4 | 580 |
| 26 | Bowling Pin Rack | Rare | 10 pins | 5 | 640 |
| 27 | Pudding Tower | Rare | 4 stacked puddings, spring | 5 | 700 |
| 28 | Giant Jelly Mold | Epic | Large jelly, strong spring | 6 | 1,100 |
| 29 | Tall Cake (5 tier) | Epic | 5 discs, candles | 7 | 1,500 |
| 30 | Marble Statue | Epic | Heavy humanoid pose | 5 | 1,900 |
| 31 | Ice Sculpture | Epic | Glass, melts over time | 6 | 2,300 |
| 32 | Balloon Bouquet | Epic | 12 balloons, wind sail | 7 | 2,700 |
| 33 | Piano | Epic | Heavy box, rolls on wheels | 6 | 3,000 |
| 34 | Egg Skyscraper | Legendary | 9 eggs stacked in 3 columns | 8 | 6,500 |
| 35 | Cake Cathedral | Legendary | 8 tier cake with spires | 9 | 9,000 |
| 36 | Jelly Whale | Legendary | Huge jelly, wobbles on every bump | 8 | 12,000 |
| 37 | Crystal Orchestra | Legendary | 6 Neon instruments on a stage | 7 | 15,000 |
| 38 | Golden Egg Pyramid | Mythic | 14 gold eggs | 10 | 45,000 |
| 39 | Cloud Pudding | Mythic | Floating low-gravity jelly | 9 | 80,000 |
| 40 | The Last Cake | Mythic | 12 tier cake, aura, candles that spark | 10 | 120,000 |

### 2.3 Condition and variants
| Variant | Chance on order | Value multiplier | Note |
|---|---|---|---|
| Plain | 1/1 remainder | ×1 | Default |
| Frosted | 1/12 | ×1.5 | Looks sweet, wobble +0.5 |
| Gilded | 1/40 | ×3 | Gold shell, wobble +1 |
| Rainbow | 1/150 | ×6 | Hue cycle, wobble +1.5 |
| Starry | 1/600 | ×12 | Neon particle trail, wobble +2 |

During the Sugar Rush route event the Frosted chance is 1/4. Variants are rolled on the server when the order is generated.

### 2.4 Carts
| Cart | Slots | Max stack height | Max weight | Stability | Speed | Cost (Credits) | Unlock |
|---|---|---|---|---|---|---|---|
| Wobbly Wagon | 4 | 2 | 60 | 1.0 | 1.0 | 0 | Start |
| Pickup Trundle | 6 | 3 | 120 | 1.1 | 1.1 | 4,000 | Depot level 2 |
| Flatbed Rig | 8 | 3 | 200 | 1.25 | 1.1 | 40,000 | Depot level 4 |
| Box Truck | 10 | 4 | 320 | 1.4 | 1.2 | 400,000 | Depot level 6 |
| Tower Hauler | 12 | 5 | 500 | 1.6 | 1.15 | 4,000,000 | Depot level 8 |
| Grand Mover | 16 | 6 | 800 | 1.8 | 1.3 | 40,000,000 | Depot level 10 |

### 2.5 Route and stages
A route has 5 stages. Each stage is 60 to 90 s of travel. Stage multiplier applies to every item delivered. Route difficulty tier is chosen at the Depot.
| Stage | Name | Hazards present | Length (studs) | Payout multiplier |
|---|---|---|---|---|
| 1 | Cobble Lane | Speed bumps, small ramp | 400 | ×1.0 |
| 2 | Teeter Hills | Seesaw, ramps, mud patch | 520 | ×1.3 |
| 3 | Windy Bridges | Plank bridge, wind gusts, narrow lanes | 600 | ×1.7 |
| 4 | Mud Flats | Deep mud, slopes, seesaw chain | 650 | ×2.3 |
| 5 | Summit Run | All hazards, moving platforms, final ramp | 750 | ×3.2 |

| Route tier | Hazard intensity | Order size (items) | Payout multiplier | Unlock |
|---|---|---|---|---|
| Easy | ×0.7 | 3 to 6 | ×1.0 | Start |
| Normal | ×1.0 | 5 to 9 | ×1.5 | Depot level 3 |
| Hard | ×1.4 | 7 to 12 | ×2.2 | Depot level 6 |
| Brutal | ×1.8 | 9 to 16 | ×3.5 | Depot level 9 |

### 2.6 Hazards
| Hazard | Effect on cart | Wobble gain | Counterplay | Stages |
|---|---|---|---|---|
| Speed bump | Small vertical jolt | +8 per hit | Slow down | 1, 2, 5 |
| Ramp (up) | Cart tilts back 20° | +15 over duration | Steady the rear stack | 1, 2, 3, 5 |
| Ramp (down) | Cart tilts forward 20° | +15 over duration | Brake early, steady | 2, 4, 5 |
| Seesaw | Platform tips as weight shifts | +25 at the tip | Loaders move to balance it | 2, 4, 5 |
| Wind gust | Lateral push 40 studs/s², 3 s | +4 per s | Steady, low stacks, duck behind the cart | 3, 5 |
| Mud | Speed ×0.45, wheel spin | +3 per s | Push the cart (Loaders), keep momentum | 2, 4, 5 |
| Plank bridge | Narrow, edge fall resets the cart | +10 on wobble | Driver precision; Loaders stay centered | 3 |
| Moving platform | Sideways sweep | +12 per sweep | Time it | 5 |
| Loose boulder | Rolls down slopes, hits cart | +30 | Dodge | 4, 5 |
| Slick ice | Steering ×0.4 | +2 per s | Slow down | Winter weather only |

### 2.7 Weather and timed route events
Weather rotates on a server clock; one event per 10 min, one weather change per 6 min, with a 30 s on-screen warning.
| Event / weather | Cycle | Duration | Effect | Reward note |
|---|---|---|---|---|
| Clear | Default | n/a | None | n/a |
| Breeze | 1/4 of weather rolls | 4 min | Wind gusts ×1.3 | Stage payout +5% |
| Rain | 1/5 | 4 min | Mud patches ×1.5, steering ×0.9 | Stage payout +10% |
| Gale | 1/10 | 3 min | Wind gusts ×2, ragdoll threshold lowered | Stage payout +25% |
| Fog | 1/8 | 3 min | Visibility 80 studs | Index discovery chance +50% |
| Winter | 1/10 | 4 min | Slick ice on route, snow cargo set | Stage payout +20% |
| Sugar Rush (event) | 1/4 of events | 3 min | Frosted chance 1/4, cakes and puddings only on the board | Cake Index entries only |
| Rush Hour (event) | 1/4 of events | 3 min | Double orders per board, time limit on route (+20% payout) | Bonus Credits |
| Jelly Tide (event) | 1/4 of events | 3 min | Jelly cargo spawns with higher weight (×4), wobble +10% | Jelly Index entries |
| Golden Hour (event) | 1/4 of events | 3 min | Starry and Gilded chance ×3 | Rare variant window |
| Grand Order (global) | Every 60 min | 6 min | Server-wide co-op goal: all crews deliver a combined 100 items | Cosmetic and Gem reward for everyone |

### 2.8 Depot upgrades (Freight Credits)
Level-based. Costs grow by a ×1.6 per level multiplier (rounded). Effects are per-level.
| Upgrade | Max level | Base cost | Effect per level |
|---|---|---|---|
| Better Straps | 10 | 300 | −4% wobble gain from bumps |
| Grippy Gloves | 10 | 300 | +10% Grip stamina |
| Wide Loading Dock | 8 | 600 | +1 item visible on the order board |
| Strong Springs | 10 | 500 | −3% tilt on ramps |
| Steady Hands | 8 | 900 | Steady radius +0.5 studs |
| Quick Recovery | 8 | 800 | Ragdoll recovery −0.1 s (min 1.0 s) |
| Payout Polish | 10 | 1,500 | +3% payout |
| Bigger Bay | 6 | 5,000 | +1 cart slot on owned carts |
| Order Board+ | 6 | 3,000 | +1 cargo choice to pick from |
| Lucky Lane | 10 | 2,000 | +2% rare cargo order weight |

**Depot level:** earned from total Freight Credits delivered; each level unlocks carts, route tiers, upgrade tiers and Depot cosmetics.
| Depot level | Credits delivered (cumulative) |
|---|---|
| 1 | 0 |
| 2 | 1,500 |
| 3 | 10,000 |
| 4 | 60,000 |
| 5 | 300,000 |
| 6 | 1,500,000 |
| 7 | 8,000,000 |
| 8 | 40,000,000 |
| 9 | 200,000,000 |
| 10 | 1,000,000,000 |

### 2.9 Cargo Index
The Index lists all 40 cargo items and, per item, every variant (5). An entry is unlocked by delivering the item at Scuffed condition or better.
| Milestone | Requirement | Reward |
|---|---|---|
| Starter Shelf | 10 items | 500 Credits |
| Rising Stack | 20 items | Cart skin "Confetti" |
| Wobble Master | 30 items | Title "Wobble Master", +5% payout |
| Pristine Pro | 10 items delivered Pristine | Cart skin "Pristine" |
| Variant Hunter | 5 variants in 5 different items | 100 Gems |
| Completionist | All 40 items | Crown trail, +10% payout |
| Mythic Hauler | All 3 Mythic items | Cart skin "Mythic Mover" |

### 2.10 Cart skins (cosmetic only, no stat change)
| Skin | Rarity | Source | Note |
|---|---|---|---|
| Rusty Classic | Common | Start | Default look |
| Candy Stripe | Common | Crate | Paint |
| Sunset Cruiser | Uncommon | Crate | Gradient |
| Confetti | Uncommon | Index | Particles |
| Pristine | Rare | Index | White shine |
| Stormchaser | Rare | Crate | Lightning decals |
| Neon Night | Epic | Crate | Neon trim |
| Jelly Jalopy | Epic | Crate | Translucent body |
| Mythic Mover | Mythic | Index | Rainbow aura |
| Golden Haul | Mythic | Crate | Gold, trail |

## 3. Monetization
| Product | Type | R$ |
|---|---|---|
| 2x Credits | Pass | 399 |
| Lucky Cargo (+25% rare order weight) | Pass | 299 |
| VIP (tag, +1 cargo choice on the order board, 50% offline earnings up to 24 h, VIP cart skin) | Pass | 249 |
| Auto-Steady (hands-free Steady on the nearest stack, Loader only) | Pass | 199 |
| Starter Pack (Pickup Trundle + 30 min of 2x Credits, once per account) | Product | 49 |
| Mystery Cargo Crate (a random cargo to add to the next order; odds in section 3.1) | Product | 49 / 199 / 749 |
| Skin Crate (random cart skin; odds in section 3.1) | Product | 99 / 399 |
| Gem Pack (Gems for skips and re-rolls) | Product | 99 / 399 / 999 |
| Insurance (one failed run pays 100%) | Product | 25 |
| Instant Depot Level | Product | 149 |

Gems are a soft currency for order re-rolls, cosmetic re-rolls and cooldown skips; it does not buy stat advantages beyond convenience.
Odds panel required: reachable from Shop, Mystery Cargo Crate, Skin Crate and Index.

### 3.1 Odds (shown in game)
| Mystery Cargo Crate | Chance |
|---|---|
| Common | 40% |
| Uncommon | 28% |
| Rare | 18% |
| Epic | 9% |
| Legendary | 4.5% |
| Mythic | 0.5% |

| Skin Crate | Chance |
|---|---|
| Common | 45% |
| Uncommon | 30% |
| Rare | 15% |
| Epic | 8% |
| Mythic | 2% |

The 749 R$ crate guarantees at least Rare. Duplicate skins refund Gems (Common 5, Uncommon 10, Rare 25, Epic 60, Mythic 200).
Crates never grant stat advantages; items found are added as one-time orders and recorded in the Index on delivery.

## 4. UI tokens
Background gradient #14202B→#24394A · Primary #FFB020→#FF7A00 (warm freight orange) · Buy #4CFF7A→#00B84A · Danger #FF5A5A→#C21F3A ·
Accent #3FA9FF · Black UIStroke 3 px on buttons, 1.5 to 2.5 px on text · Fredoka One for headings and numbers, Builder Sans Bold for body ·
UICorner 0.25 on buttons, 0.08 on panels.

**Tweens (on UIScale):** open 0.6→1 Back Out 0.28 s · close 1→0.8 Quad In 0.15 s · hover 1.06 0.12 s · press 0.9 then back to 1 (Back Out 0.2 s) ·
Wobble meter shake: ±3 px at 12 Hz when above 70%.

**HUD:** top center, route progress and weather banner · top left, currency pills (Credits, Gems) · left, button rail (Shop, Index, Depot, Upgrades, Settings) ·
right, role action buttons (Driver: Brake and Honk; Loader: Steady and Grab) · bottom center, context prompt · bottom left, crew cargo health bars ·
bottom right, mishap feed ("Maya's cake toppled!"). Respect the safe area; mobile first.

## 5. Systems
Service/Controller loader (`Shared/Loader`) · ProfileStore for data, with a versioned schema and reconcile · `Shared/Net` with a rate limit on every remote ·
RouteService (stage sequencing, hazard spawning on a server clock, weather and events) · CartService (cart physics driven by the server; assembly with AssemblyLinearVelocity limits) ·
CargoService (order generation, variants, wobble meters) · WobbleSimulator (server-side spring and tilt model per item; the client renders a smoothed copy) ·
RagdollService (BallSocket ragdoll with 2 s recovery) · PayoutService (condition, multipliers, split) · DepotService (upgrades, levels, Index, offline earnings) ·
ProcessReceipt that grants each receipt once (PurchaseId stored in profile) · AnalyticsService funnel steps · MapBuilder run from the command bar ·
ClipService (a replay camera and a "Clip!" button that triggers a short slow-motion and highlights the mishap; data stays local).

### 5.1 Server-authoritative rules
- The client sends requests only: pickup(itemId), place(slotId), steady(on/off), steer(axis, throttle in [-1,1]), brake(on/off), vote(role). Never positions, wobble values, payout or damage.
- The server owns cart movement, wobble meters, hazard hits, ragdoll, cargo condition, payout and Index writes.
- Every RemoteEvent handler is rate-limited and type-checks arguments. Steer input is clamped and filtered at the server.
- Item pickup is validated by distance (max 10 studs), state (item not already held) and hands-free state.
- Shop and crate rolls run on the server; the roll result is stored before the client is told.
- Cart physics assigns network ownership to the server; Driver input is applied as force requests only.

## 6. Growth hooks
Server-wide announcement for Mythic deliveries and Starry variants · friend bonus of +10% per friend in the crew (up to +40%) ·
Grand Order global goal every 60 minutes with a countdown board in the lobby · "Clip!" button and an auto-highlight for the best mishap per run ·
Cargo Index with a visible shelf in the Depot (a shelf of silhouettes you want to fill) · a Daily Order (one fixed cargo, ×2 payout, resets every 24 h) ·
first run: a guided Easy route with a guaranteed Jelly Crate and a gentle wobble tutorial · weather and event countdown shown on the server banner so players return at the next one ·
crew invite prompt after run 1 ("Haul with friends, +10% each").

## Changelog
- 2026-12-08: v1 drafted for approval.
