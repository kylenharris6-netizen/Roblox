# Long Haul: Reference Bible v1

**Status: v1, awaiting user approval.** Nothing is built against this bible until the user approves it. After approval, any change needs a dated Changelog entry (bottom of this file) and user approval.

## Pitch
A co-op escape game. A crew of 2 to 6 lives on a rail train, the Haul, fleeing the Gloam: a rolling storm wall that eats the line behind you. The
train is the base, the weapon and the health bar. Players split into stations (Stoker, Gunner, Fixer, Switcher, Scout), keep the engine fed,
patch breaches, blast or dodge track hazards, and throw the points that decide which branch of the line to take. A run is about 10 minutes and
ends at the Terminus gate (escaped) or when the last car is lost (caught). Every run pays Scrap and Parts into the Rail Yard, where the crew's
persistent upgrades, car blueprints and engine tunes live. The line escalates every Leg and weather and line events rotate on a server clock.
All visuals are code-built: primitives, Neon, particles, beams, springs and constraints.

**How this differs from Wobble Freight.** Wobble Freight is about balancing a pile of cargo on a cart (stack, steady, topple, deliver). Long Haul
has no cargo stacking, no wobble meter and no delivery payout. The vehicle is a living base with systems that fail and must be operated (fuel,
pressure, hull, guns, switches), the threat is a pursuing storm that sets a deadline, and the goal is survival and escape, not a delivery. The
two share only the studio's engine layer (Loader, Net, data), never design, names, art or UI.

## 1. Rules
| Rule | Spec |
|---|---|
| Server | 6 players max; a crew is 2 to 6 (solo allowed in the Yard Trial only). 1 train per server; a second server-wide train is not used. Late joiners board at the next Depot Stop |
| Stations | Stoker (feeds the engine), Gunner (turret on a roof mount), Fixer (patches breaches), Switcher (throws track points), Scout (rides the front platform, calls hazards, flips the beacon). Any player may use any station; one occupant per station; stations auto-fill from the nearest free one on join |
| Run flow | Yard (pick train build, 30 s) → Leg 1 to Leg 6 → Terminus gate → Payout. One run is about 8 to 12 min. A Depot Stop sits between Legs (20 s) |
| The Gloam | A storm wall follows the train. Its gap (studs behind the last car) shrinks when the train is slow and grows when the train is fast. Gap 0 = the rear car is consumed and lost. The gap is shown as a meter |
| Engine | Fuel and Pressure. Stoker shovels fuel (hold E at the firebox). Pressure sets top speed; Fuel feeds Pressure. Both drain over time and faster uphill. Empty Pressure = coast |
| Hull | Each car has Hull points. Hazards cause breaches on a car. A breach leaks Hull until the Fixer patches it (hold E, patch uses 1 Patch Kit). A car at 0 Hull is lost and detached |
| Cars | The train has an engine plus up to the maximum number of cars from the Engine tier. Each car type has a job (Section 2.3). Losing a car loses its job; a detached car is gone for the run |
| Track points | Forks present two branches (Safe Line: longer, fewer hazards; Short Line: shorter, more hazards, more Scrap). The Switcher throws the points before the fork marker; if nobody does, the default branch is Safe Line |
| Revive | A downed player (hit by a hazard ragdoll or hull-breach fall) can be revived by a crewmate (hold E for a short time); self-revive once per run with a Med Pack. A fully downed crew ends the run |
| Pay | Escaped: full Scrap and Parts, Terminus bonus split equally. Caught: partial pay for Legs cleared, no Terminus bonus. Contribution bonus for repairs, kills and revives is capped so no role outearns another by more than a set ratio (see Tuning) |
| Anti-grief | No player-to-player damage. The turret cannot hit crew or train. Players cannot push crewmates off the train, block stations or throw other players' points while a Switcher is seated. A crew may vote-kick a station hog (AFK for a set time) |
| Offline | The Rail Yard earns Scrap while away: 25% of the average last 5 runs' Scrap per hour, up to 8 h (VIP: 50%, up to 24 h), paid on next join |

## 2. Content
All values below are defaults for the Config modules. Prose never hard-codes a number that a table owns.

### 2.1 Legs
A run is 6 Legs. Each Leg is a stretch of line with its own theme, hazard set and Gloam speed. Difficulty tier is chosen in the Yard.
| Leg | Name | Hazards present | Length (studs) | Gloam speed | Payout multiplier |
|---|---|---|---|---|---|
| 1 | Cinder Cutting | Rockfall, loose rail | 900 | Low | ×1.0 |
| 2 | Hollow Gorge | Rockfall, bridge gaps, bats | 1,100 | Low | ×1.25 |
| 3 | Rust Marsh | Sinking track, sludge, bats | 1,200 | Medium | ×1.6 |
| 4 | Static Plains | Lightning strikes, raiders, loose rail | 1,300 | Medium | ×2.1 |
| 5 | Ashen Pass | Avalanche, raiders, bridge gaps, tunnel cave-in | 1,400 | High | ×2.8 |
| 6 | The Terminus Run | Every hazard, Gloam surge, final gate | 1,500 | Very High | ×3.8 |

| Difficulty | Hazard intensity | Gloam speed mult | Payout multiplier | Unlock |
|---|---|---|---|---|
| Local | ×0.7 | ×0.8 | ×1.0 | Start |
| Express | ×1.0 | ×1.0 | ×1.5 | Yard level 3 |
| Night Freight | ×1.4 | ×1.2 | ×2.3 | Yard level 6 |
| Endless Dark | ×1.8 | ×1.4 | ×3.6 | Yard level 9 |

### 2.2 Hazards
| Hazard | Effect on train | Counterplay | Legs |
|---|---|---|---|
| Rockfall | Boulders drop on a car; breach on hit | Gunner shatters them; Scout calls the lane | 1, 2, 5, 6 |
| Loose rail | Brief speed cut and derail shake | Slow down early or Switcher takes the other branch | 1, 4, 5, 6 |
| Bridge gap | A missing span; train must hold speed to jump or crew lays a Plank | Stoker keeps Pressure high; Fixer lays Plank | 2, 5, 6 |
| Bats | Swarm drains Fuel and knocks players off the roof | Gunner flak; crew hides inside | 2, 3 |
| Sinking track | Track sags, speed ×0.6 | Stoker overpressure burst | 3, 6 |
| Sludge | Corrodes Hull over time | Fixer cleans, speed through | 3, 6 |
| Lightning strike | Marks a car, strikes after a delay; engine stall on engine | Scout calls it; move the marker off by relocating the Lightning Rod | 4, 6 |
| Raiders | Boarders climb on the rear car and steal Fuel | Gunner picks them off; Fixer and crew fight them off with a wrench swing | 4, 5, 6 |
| Avalanche | Wall of rock from a side; lethal to roof players | Scout alarm; players leave the roof; Gunner breaks the wall | 5, 6 |
| Tunnel cave-in | Tunnel segments collapse in sequence | Hold Pressure high to outrun | 5, 6 |
| Gloam surge | Gloam gap shrinks fast for a set time | All hands: shovel, fix, flatten | 6 |
| Dead end (Short Line only) | Blocked rails force a reverse and cost Pressure | Switcher must throw the points back | Branch events |

### 2.3 Train cars (blueprints)
Cars are persistent blueprints bought with Parts. A train build is the engine plus the chosen cars, up to the Engine tier maximum.
| Car | Job | Hull | Cost (Parts) | Unlock |
|---|---|---|---|---|
| Coal Tender | Holds Fuel; refills Stoker's supply | 100 | 0 | Start |
| Crew Coach | Respawn point and Med Pack stock | 120 | 0 | Start |
| Turret Car | Roof mount for the Gunner (1 gun) | 110 | 0 | Start |
| Repair Shop | Holds Patch Kits; Fixer gets +1 stock | 110 | 80 | Yard level 2 |
| Armor Car | High Hull; takes breaches first | 220 | 150 | Yard level 2 |
| Lookout Car | Raised platform; Scout sees +1 hazard ahead | 100 | 250 | Yard level 3 |
| Boiler Car | +Pressure capacity | 130 | 350 | Yard level 4 |
| Flak Car | Anti-bat and anti-raider auto gun (low damage) | 120 | 500 | Yard level 5 |
| Rail Layer | Lets the Fixer lay Planks faster | 120 | 700 | Yard level 6 |
| Spark Coil | Lightning Rod on a car; draws strikes away from the engine | 110 | 900 | Yard level 7 |
| Cannon Car | Heavy single-shot gun; breaks avalanche walls | 140 | 1,400 | Yard level 8 |
| Refuge Car | Safe shelter during avalanche and surge; extra revive speed | 160 | 2,400 | Yard level 9 |

### 2.4 Engines
| Engine | Max cars | Top speed | Fuel capacity | Pressure cap | Cost (Scrap) | Unlock |
|---|---|---|---|---|---|---|
| Kettle | 4 | 1.0 | 100 | 100 | 0 | Start |
| Switchback | 5 | 1.1 | 130 | 120 | 5,000 | Yard level 2 |
| Rivet Runner | 6 | 1.2 | 170 | 150 | 60,000 | Yard level 4 |
| Cinderclad | 7 | 1.3 | 220 | 190 | 600,000 | Yard level 6 |
| Stormbreaker | 8 | 1.45 | 300 | 250 | 6,000,000 | Yard level 8 |
| Last Light | 10 | 1.6 | 420 | 340 | 60,000,000 | Yard level 10 |

### 2.5 Station tools and tunes
Tools are per-station gear. Tunes are persistent engine and car upgrades (Section 2.6). Tools are found as drops (Section 2.8) and upgraded with Scrap.
| Tool | Station | Rarity | Effect | Note |
|---|---|---|---|---|
| Iron Shovel | Stoker | Common | Baseline fuel rate | Start |
| Deep Scoop | Stoker | Uncommon | +fuel per swing | Drop |
| Pressure Valve | Stoker | Rare | Overpressure burst (short speed boost, cooldown) | Drop |
| Patch Roller | Fixer | Common | Baseline patch speed | Start |
| Quick Weld | Fixer | Uncommon | Faster patch | Drop |
| Hull Foam | Fixer | Rare | Patch also restores Hull | Drop |
| Flare Gun | Scout | Common | Marks hazard for crew | Start |
| Spyglass | Scout | Uncommon | Longer hazard lookahead | Drop |
| Siren | Scout | Rare | Crew gets short speed buff on warning | Drop |
| Roof Gun | Gunner | Common | Baseline turret | Start |
| Scatter Barrel | Gunner | Uncommon | Wider cone, short range | Drop |
| Hammer Cannon | Gunner | Epic | High damage, slow reload | Drop |
| Points Lever | Switcher | Common | Baseline | Start |
| Auto-Latch | Switcher | Rare | Remembers the last branch choice | Drop |

### 2.6 Rail Yard upgrades (Scrap)
Level-based. Costs grow by a ×1.6 per level multiplier (rounded). Effects are per-level. Parts are only for car blueprints, never for these.
| Upgrade | Max level | Base cost | Effect per level |
|---|---|---|---|
| Insulated Hull | 10 | 300 | +5% Hull on all cars |
| Efficient Firebox | 10 | 300 | −4% Fuel drain |
| Pressure Gauge | 8 | 600 | +5% Pressure cap |
| Patch Stock | 8 | 500 | +1 Patch Kit at run start |
| Roomy Coach | 6 | 900 | +1 Med Pack at run start |
| Steady Hands | 8 | 800 | −5% patch time |
| Long Lens | 6 | 1,200 | Hazards called 0.5 s earlier |
| Gloam Brake | 10 | 1,500 | −2% Gloam speed |
| Scrap Magnet | 10 | 1,500 | +3% Scrap |
| Parts Drill | 8 | 2,000 | +4% Parts |
| Second Wind | 5 | 3,000 | Self-revive time −10% |
| Lucky Drop | 10 | 2,000 | +2% rare tool drop weight |

**Yard level:** earned from total Scrap earned; each level unlocks engines, cars, difficulties and Yard cosmetics.
| Yard level | Scrap earned (cumulative) |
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

### 2.7 Weather and timed line events
Weather and line events rotate on a server clock; one event per 10 min, one weather change per 6 min, with a 30 s on-screen warning. They apply to the next run that starts during them and to the current Leg for a run in progress.
| Event / weather | Cycle | Duration | Effect | Reward note |
|---|---|---|---|---|
| Clear | Default | n/a | None | n/a |
| Fog Bank | 1/4 of weather rolls | 4 min | Visibility 80 studs; Scout lookahead ×1.5 value | Scrap +5% |
| Downpour | 1/5 | 4 min | Sludge ×1.5, patching slower | Scrap +10% |
| Thunderline | 1/8 | 3 min | Lightning strikes ×2 | Scrap +20% |
| Heat Haze | 1/10 | 4 min | Fuel drain ×1.2, Pressure builds faster | Parts +10% |
| Cold Snap | 1/10 | 4 min | Rails brittle; loose rail ×1.5 | Scrap +20% |
| Ghost Train (event) | 1/4 of events | 3 min | An empty derelict train runs on the opposite track; loot Fuel and Patch Kits | Tool drop chance +50% |
| Raider Season (event) | 1/4 of events | 3 min | Raider boarding ×2 | Parts ×1.5 |
| Meteor Dust (event) | 1/4 of events | 3 min | Gloam slower; rockfall ×1.5 | Scrap ×1.2 |
| Golden Line (event) | 1/4 of events | 3 min | Bonus Scrap crates on branch lines; rare drop weight ×2 | Rare window |
| Grand Haul (global) | Every 60 min | 6 min | Server-wide co-op goal: all crews together clear a combined number of Legs | Cosmetic and Gem reward for everyone |

### 2.8 Drops and loot
Drops are earned in play (cleared Leg, boss hazard, Ghost Train), not bought with random products. Each drop rolls on the server.
| Rarity | Weight | Color |
|---|---|---|
| Common | 50 | #C9D3E0 |
| Uncommon | 26 | #6BE08A |
| Rare | 13 | #3FA9FF |
| Epic | 7 | #B35CFF |
| Legendary | 3.5 | #FFB020 |
| Mythic | 0.5 | #FF4D7A |

Loot table (cosmetic and tool pools): 6 train paints, 6 horn sounds, 4 smoke trails, 4 engine decals, 8 tools (Section 2.5). Duplicate cosmetics refund Gems.

### 2.9 Logbook (collection)
The Logbook lists every Leg, hazard, car, engine, tool and cosmetic. An entry unlocks the first time it is encountered or earned.
| Milestone | Requirement | Reward |
|---|---|---|
| First Rails | 10 entries | 500 Scrap |
| Regular | 25 entries | Train paint "Soot" |
| Cartographer | All 6 Legs cleared at any difficulty | Title "Cartographer", +3% Scrap |
| Hazard Hand | Meet every hazard | 100 Gems |
| Full Consist | Own every car blueprint | Smoke trail "Long Plume" |
| Stormbreaker | Escape on Night Freight | Title "Stormbreaker", +5% Parts |
| Last Light | Escape on Endless Dark | Train paint "Last Light", +10% Scrap |

### 2.10 Cosmetics (no stat change)
| Item | Slot | Rarity | Source |
|---|---|---|---|
| Soot | Paint | Common | Logbook |
| Signal Red | Paint | Common | Crate |
| Brass Dawn | Paint | Uncommon | Crate |
| Moss Plate | Paint | Uncommon | Crate |
| Stormchaser | Paint | Rare | Crate |
| Neon Night | Paint | Epic | Crate |
| Whistle Low | Horn | Uncommon | Drop |
| Whistle Choir | Horn | Rare | Drop |
| Long Plume | Smoke | Rare | Logbook |
| Ember Trail | Smoke | Epic | Crate |
| Last Light | Paint | Mythic | Logbook |
| Golden Express | Paint | Mythic | Crate |

## 3. Monetization
Nothing here sells a win. Passes add convenience and Scrap and never reduce the Gloam or add Hull.
| Product | Type | R$ |
|---|---|---|
| 2x Scrap | Pass | 399 |
| Lucky Drops (+25% rare drop weight) | Pass | 299 |
| VIP (tag, +1 Patch Kit and +1 Med Pack at run start, 50% offline earnings up to 24 h, VIP train paint) | Pass | 249 |
| Auto-Stoke (a helper that feeds the engine when no Stoker is seated, at half rate) | Pass | 199 |
| Starter Pack (Switchback engine + 30 min of 2x Scrap, once per account) | Product | 49 |
| Parts Pack (a fixed amount of Parts; no randomness) | Product | 49 / 199 / 749 |
| Paint Crate (random cosmetic; odds in section 3.1) | Product | 99 / 399 |
| Tool Crate (random tool; odds in section 3.1) | Product | 99 / 399 |
| Gem Pack (Gems for rerolls and cooldown skips) | Product | 99 / 399 / 999 |
| Insurance (one Caught run pays as Escaped) | Product | 25 |
| Instant Yard Level | Product | 149 |

Gems are a soft currency for rerolling the Yard job board, cosmetic rerolls and cooldown skips; Gems never buy Hull, Fuel, Pressure or time against the Gloam.
Odds panel required: reachable from Shop, Paint Crate, Tool Crate and Logbook.

### 3.1 Odds (shown in game)
| Paint Crate | Chance |
|---|---|
| Common | 45% |
| Uncommon | 30% |
| Rare | 15% |
| Epic | 8% |
| Mythic | 2% |

| Tool Crate | Chance |
|---|---|
| Common | 40% |
| Uncommon | 30% |
| Rare | 18% |
| Epic | 9% |
| Legendary | 3% |

The larger-priced crate of each type guarantees at least Rare. Duplicate cosmetics refund Gems (Common 5, Uncommon 10, Rare 25, Epic 60, Mythic 200).
Duplicate tools upgrade the owned tool's level up to its cap, then refund Gems. Crates never grant Hull, Fuel or Gloam advantages beyond the tool's stated effect, and
every tool obtainable from a crate is also a free drop.

## 4. UI tokens
Background gradient #1A1420→#33263A · Primary #FF8A3D→#E5481A (furnace orange) · Buy #4CFF7A→#00B84A · Danger #FF5A5A→#C21F3A ·
Accent #6BD5FF · Gloam purple #7A3DFF · Black UIStroke 3 px on buttons, 1.5 to 2.5 px on text · Fredoka One for headings and numbers, Builder Sans Bold for body ·
UICorner 0.25 on buttons, 0.08 on panels.

**Tweens (on UIScale):** open 0.6→1 Back Out 0.28 s · close 1→0.8 Quad In 0.15 s · hover 1.06 0.12 s · press 0.9 then back to 1 (Back Out 0.2 s) ·
Gloam gap meter pulse: scale 1 to 1.08 at 2 Hz when the gap is under 25%; Fuel and Pressure gauges flash red below 20%.

**HUD:** top center, Leg progress, Gloam gap meter and weather banner · top left, currency pills (Scrap, Parts, Gems) · left, button rail (Shop, Logbook, Yard, Upgrades, Settings) ·
right, station action buttons (per station) · bottom center, context prompt · bottom left, train cars with Hull bars and breach icons · bottom right, event feed ("Maya patched the Armor Car!").
Respect the safe area; mobile first.

## 5. Systems
Service/Controller loader (`Shared/Loader`) · ProfileStore for data, with a versioned schema and reconcile · `Shared/Net` with a rate limit on every remote ·
TrainService (server-owned train movement along a rail spline, car chain, detach rules) · EngineService (Fuel, Pressure and speed model) ·
HullService (breaches, Hull leak, patching, car loss) · GloamService (storm gap, surge, consume) · LegService (Leg sequencing, hazard spawning on a server clock, forks) ·
HazardService (hazard spawn and resolve; recipes per hazard) · StationService (seat, occupancy, role actions, auto-fill) ·
TurretService (server-side hit scan with fire-rate limits) · ReviveService (downed state, revive, self-revive) · PayService (Scrap and Parts, contribution cap, split) ·
YardService (upgrades, levels, blueprints, Logbook, offline earnings) · DropService (rarity weights and cosmetics/tool drops) ·
ProcessReceipt that grants each receipt once (PurchaseId stored in profile) · AnalyticsService funnel steps · MapBuilder run from the command bar ·
EventService (weather, line events, Grand Haul).

### 5.1 Server-authoritative rules
- The client sends requests only: board(stationId), shovel(on/off), patch(breachId), throw(branch), fire(aimVector, tool), revive(userId), vote(kick), buy(productId). Never positions, speeds, Fuel, Hull, Gloam gap, damage, Scrap or payout.
- The server owns train position and speed, Fuel and Pressure, Hull and breaches, the Gloam gap, hazard hits, kills, Pay and Logbook writes.
- Every RemoteEvent handler is rate-limited and type-checks arguments. Aim vectors are normalized and clamped; fire rate is enforced on the server by tool cooldown.
- Station actions are validated by distance (max 10 studs), seat state (occupied by the sender) and cooldown.
- Shop and crate rolls run on the server; the roll result is stored before the client is told.
- The train is moved by the server along the spline; network ownership of train parts stays with the server.
- Run state is per-crew: no crew can read or influence another train.

## 6. Growth hooks
Server-wide announcement for Endless Dark escapes and Mythic drops · friend bonus of +10% Scrap per friend in the crew (up to +40%) ·
Grand Haul global goal every 60 minutes with a countdown board in the Yard · "Close call" auto-clip and a "Clip!" button when a car is saved at 1 Hull or the Gloam gap hits 0 and recovers ·
Logbook with a visible shelf of silhouettes in the Yard · a Daily Route (one fixed Leg modifier, ×2 Scrap, resets every 24 h) ·
first run: a guided Local run on a short line with a guaranteed Repair Shop car, a Fixer patch tutorial and a gentle Gloam ·
weather and event countdown on the server banner so players return at the next one · crew invite prompt after run 1 ("Haul with friends, +10% each") ·
the post-run "How far did we get?" summary card with a shareable Leg and time.

## Changelog
- 2026-12-08: v1 drafted for approval.
