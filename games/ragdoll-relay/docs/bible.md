# Ragdoll Relay: Reference Bible v1

**Status: v1, awaiting user approval.** Nothing is built against this bible until the user approves it. After approval, any change needs a dated Changelog entry (bottom of this file) and user approval.

## Pitch
A team relay party game for ragdolls. Teams of 3 race a glowing Spark Pod around a hazard arena in 90-second rounds. The carrier sprints a leg,
then hands the Pod to the next runner by throwing it or tagging them in a Handoff Zone. Swingers, spinners, conveyor belts and bounce pads
turn every runner into a flailing ragdoll at the worst moment, and a dropped Pod bounces everywhere. A Pod that is carried too long overheats
and throws its carrier, so the team has to keep passing. Rounds are short, readable and built for clips. Progress is cosmetic: trails, Pod skins,
emotes, outfits and titles, with no stat advantage. All visuals are code-built: capsule rigs, Parts, Neon, particles, springs and constraints.

## 1. Rules
| Rule | Spec |
|---|---|
| Server | 12 players max. Round needs 4 players minimum (2 teams of 2, bots never). Teams are 2 to 4 players, auto-balanced; 2 to 4 teams per round |
| Round flow | Lobby (20 s, vote an arena) → Intermission and team reveal (8 s) → Countdown (3 s) → Round (90 s) → Results and clip pick (12 s). About 2.5 min per loop |
| Objective | Carry the Spark Pod around the arena loop. Each completed lap scores 1 Lap for the team. Most Laps at 90 s wins. Tie-break: farthest Pod distance on the unfinished lap |
| Legs | A lap is split into legs, one per Handoff Zone. The carrier must hand off inside the next Handoff Zone or the Pod keeps heating |
| Handoff | Throw (aim, press F; arc of 40 studs max, server-simulated) or Tag (touch a teammate inside a Handoff Zone while carrying). A caught Pod resets the carry timer. A missed throw drops the Pod where it lands |
| Overheat | The Pod heats while carried (heat per second in Config, cooling when free or passed). At 100% the carrier ragdolls for 2 s and the Pod pops free at a random angle |
| Ragdoll | Players ragdoll on hazard hits, hard bumps and Overheat. 1.5 s recovery. Ragdolled players cannot carry; a held Pod is dropped |
| Drop | A dropped Pod is free for 8 s. Any teammate can grab it by touch. After 8 s it returns to the last Handoff Zone passed and the team loses 3 s of Pod lock (nobody may grab it) |
| Steal | Opposing teams may tackle (a shove, no damage) to ragdoll a rival carrier once per 6 s per player, only outside Handoff Zones. Shoves never push anyone out of the arena; arena edges have rails |
| Pod ownership | The Pod belongs to a team. Rival players cannot grab a team's Pod; only a tackle that makes it drop, after which the original team has 1.5 s priority |
| Anti-grief | No damage, no kills. No shoving inside spawn pads or Handoff Zones. A player who is shoved 3 times in 10 s becomes Shielded for 8 s. Idle players (no input 20 s) are removed from the team and their leg is skipped. No chat-based voting; votes are buttons only |
| Late join | Joiners spectate the current round and join the next team slot. Leavers are replaced on the next round, their leg skipped |
| Training | A solo Training Arena with a practice Pod, no scoring and no rewards, available from the lobby |
| Rewards | Per round: Sparks (soft currency) from placement and Laps, plus XP. Playing all rounds back to back gives a streak bonus |

## 2. Content
All values below are defaults for the Config modules. Prose never hard-codes a number that a table owns.

### 2.1 Arenas
Each arena is a closed loop built from modules by MapBuilder. Lap length is the path of the Pod carrier. Arenas unlock by Player level.
| # | Arena | Theme and code recipe | Lap length (studs) | Handoff Zones | Hazards present | Unlock |
|---|---|---|---|---|---|---|
| 1 | Tumble Track | Bright oval, foam walls, Parts and Neon strips | 360 | 3 | Bounce pad, spinner bar, conveyor | Level 1 |
| 2 | Spin Cycle | Giant washing-drum ring, rotating floor segments | 420 | 3 | Rotating floor, spinner bar, swinging hammer | Level 3 |
| 3 | Pudding Plains | Wobbly gelatin hills, slow sticky patches | 480 | 4 | Sticky goo, bounce pad, seesaw | Level 5 |
| 4 | Frost Flip | Icy figure-eight with a crossing bridge | 520 | 4 | Slick ice, swinging hammer, crossing gate | Level 8 |
| 5 | Cannon Canyon | Canyon walls, launch cannons across gaps | 560 | 4 | Cannon launcher, moving platform, crusher | Level 12 |
| 6 | Neon Nights | Dark arena lit by Neon, rotating laser sweepers (visual plus ragdoll hit) | 600 | 5 | Laser sweeper, conveyor, bounce pad, crusher | Level 16 |

### 2.2 Hazards
Hit effects are server-resolved. Cooldown is per player so a single hazard cannot chain-ragdoll someone.
| Hazard | Effect | Ragdoll | Cooldown per player (s) | Counterplay | Arenas |
|---|---|---|---|---|---|
| Bounce pad | Launches upward 55 studs/s | No (airborne 1 s) | 1.0 | Aim the landing; throw over it | 1, 3, 6 |
| Spinner bar | Sweeps and knocks sideways | Yes | 2.5 | Jump or time the gap | 1, 2 |
| Conveyor | Moves player 14 studs/s along a belt | No | n/a | Run with it or against it | 1, 6 |
| Rotating floor | Shoves player around the drum | No (movement shift) | n/a | Hug the center | 2 |
| Swinging hammer | Large arc swing | Yes | 3.0 | Wait for the swing, throw across | 2, 4 |
| Sticky goo | Speed ×0.5 | No | n/a | Jump out, hand off before it | 3 |
| Seesaw | Platform tips under weight | Yes (on tip) | 2.0 | Cross one at a time | 3 |
| Slick ice | Steering ×0.4 | No | n/a | Slow down | 4 |
| Crossing gate | Opens and closes on a 6 s cycle | Yes (if caught) | 2.5 | Time it | 4 |
| Cannon launcher | Fires a player across a gap | No (airborne 1.5 s) | 4.0 | Aim; throw the Pod first | 5 |
| Moving platform | Sideways sweep over a gap | Yes (on fall) | 2.0 | Time it | 5 |
| Crusher | Slams down on a 5 s cycle | Yes | 3.0 | Time it | 5, 6 |
| Laser sweeper | Rotating beam | Yes | 2.5 | Jump or duck | 6 |

### 2.3 Spark Pod modes
One mode per round, voted in the lobby with team-neutral weights. Modes change a few numbers, never the core loop.
| Mode | Weight | Change | Unlock |
|---|---|---|---|
| Classic Relay | 50 | Standard rules | Start |
| Hot Pod | 20 | Heat gain ×1.6, handoffs are worth +0.25 Lap bonus | Level 4 |
| Twin Pods | 15 | Two Pods per team, each lap is a separate Pod | Level 7 |
| Gravity Dip | 10 | Low gravity (workspace gravity ×0.55) | Level 10 |
| Mirror Run | 5 | The lap runs backward; hazards mirror | Level 14 |

### 2.4 Rounds events and hazards of the hour
A server-wide clock rotates a modifier. A banner announces it 30 s before.
| Event | Cycle | Duration | Effect | Reward note |
|---|---|---|---|---|
| Clear | Default | n/a | None | n/a |
| Foam Party | 1/4 of cycles | 5 min | Floor friction ×0.7, extra bounce pads | Sparks +10% |
| Windy Arena | 1/5 | 4 min | Lateral push gusts | Sparks +15% |
| Big Head Day | 1/6 | 4 min | Cosmetic head scale ×1.6 (visual only) | Clip bonus XP |
| Double Sparks | 1/6 | 5 min | Sparks ×2 | None |
| Grand Relay (global) | Every 60 min | 8 min | Server-wide goal: all teams complete 100 combined Laps | Cosmetic and Gem reward for everyone |

### 2.5 Scoring and rewards
| Placement (of N teams) | Sparks | XP |
|---|---|---|
| 1st | 120 | 100 |
| 2nd | 80 | 70 |
| 3rd | 60 | 50 |
| 4th | 50 | 40 |
| Participation | 30 | 30 |

Each Lap adds 8 Sparks and 6 XP. Each successful handoff adds 3 Sparks. Streak bonus: +10% per round played in a row, up to +50%. Clip of the Round winner gets a one-time +20 Sparks.

### 2.6 Player level
| Level | XP (cumulative) | Unlocks |
|---|---|---|
| 1 | 0 | Tumble Track, base emotes |
| 2 | 300 | Cosmetic slot 2 (trail plus outfit) |
| 3 | 800 | Spin Cycle |
| 4 | 1,500 | Hot Pod mode |
| 5 | 2,600 | Pudding Plains |
| 7 | 5,000 | Twin Pods mode |
| 8 | 7,000 | Frost Flip |
| 10 | 11,000 | Gravity Dip mode |
| 12 | 17,000 | Cannon Canyon |
| 14 | 25,000 | Mirror Run mode |
| 16 | 36,000 | Neon Nights |
| 20 | 60,000 | Title "Baton Legend" |

### 2.7 Cosmetics (no stat change)
| Category | Count | Slot | Sources |
|---|---|---|---|
| Trails | 24 | Worn behind the runner | Shop (Sparks), Crate, level, event |
| Pod skins | 16 | Look of your team's Pod when you carry | Shop, Crate, level |
| Emotes | 20 | Wheel of 6 | Shop, Crate, event |
| Outfits (capsule rig recipes) | 20 | Colors, hats, shapes | Shop, Crate, event |
| Ragdoll poses and splat effects | 12 | Played on ragdoll | Shop, Crate |
| Titles | 15 | Shown on the name tag | Milestone, event |

| Rarity | Color | Shop price (Sparks) | Crate weight |
|---|---|---|---|
| Common | #C9D3E0 | 300 | 50 |
| Uncommon | #6BE08A | 900 | 28 |
| Rare | #3FA9FF | 2,500 | 14 |
| Epic | #B35CFF | 7,000 | 6.5 |
| Legendary | #FFB020 | Crate and events only | 1.5 |

Legendary cosmetics: Comet Trail, Golden Pod, Phoenix Outfit, Confetti Cannon Splat, Ragdoll Ballet Emote, Rainbow Mist Trail.
Examples by rarity (each is a code recipe, not a copy of any existing item): Common "Chalk Dust" trail; Uncommon "Bubble Bounce" trail; Rare "Zig Zag" Pod; Epic "Prism Burst" splat.

### 2.8 Milestones
| Milestone | Requirement | Reward |
|---|---|---|
| First Lap | Complete 1 Lap | 150 Sparks |
| Clean Handoffs | 50 successful handoffs | Trail "Pass Streak" |
| Team Player | Win 10 rounds | Title "Team Player" |
| Clutch | Win a round by 1 Lap or less, 5 times | 50 Gems |
| Hazard Dancer | Survive 20 hazard hits with a held Pod and no Drop | Emote "Shrug Slide" |
| Collector | Own 40 cosmetics | Title "Collector" |
| Fan Favorite | Get a clip voted Clip of the Round 5 times | Outfit "Spotlight" |
| Neon Master | Win a round on Neon Nights | Trail "Neon Streak" |

## 3. Monetization
Everything paid is cosmetic or convenience. Nothing sold changes speed, throw range, heat, ragdoll timing or Laps scored.
| Product | Type | R$ |
|---|---|---|
| VIP (tag, 1 extra emote slot, VIP lobby color, +25% Sparks, 2 VIP-only cosmetics) | Pass | 249 |
| 2x Sparks | Pass | 399 |
| Cosmetic Slot Pack (3 extra loadout slots) | Pass | 149 |
| Custom Pod Color | Pass | 99 |
| Trail Crate (random trail; odds in section 3.1) | Product | 49 / 199 |
| Cosmetic Crate (random item from any category; odds in section 3.1) | Product | 99 / 399 |
| Gem Pack (Gems for shop skips and re-rolls) | Product | 99 / 399 / 999 |
| Starter Pack (2 Rare cosmetics and 500 Sparks, once per account) | Product | 49 |
| Private Server Boost (host chooses mode and arena for a private room) | Product | 199 |

Gems are a soft currency for crate keys, daily-shop rerolls and cooldown skips. Gems never buy stats or placement.
Odds panel required: reachable from Shop, Trail Crate and Cosmetic Crate.

### 3.1 Odds (shown in game)
| Trail Crate (trails only) | Chance |
|---|---|
| Common | 45% |
| Uncommon | 30% |
| Rare | 17% |
| Epic | 7% |
| Legendary | 1% |

| Cosmetic Crate (any category) | Chance |
|---|---|
| Common | 40% |
| Uncommon | 30% |
| Rare | 19% |
| Epic | 9% |
| Legendary | 2% |

The larger crate (the second price) guarantees at least Uncommon. Within a rarity every item has equal weight. Duplicates refund Gems (Common 5, Uncommon 10, Rare 25, Epic 60, Legendary 200).
There is a pity counter shown in the odds panel: every 30 Cosmetic Crates without an Epic or better guarantees an Epic.
Crates only grant cosmetics, and items found are recorded in the Collection. Ages and region rules for paid random items are respected: where a player's policy restricts paid random items, the crate buttons are hidden and replaced with direct shop purchases.

## 4. UI tokens
Background gradient #1A1033→#2D1B5E · Primary #FF4FA3→#FF7A00 (hot pink to orange) · Buy #4CFF7A→#00B84A · Danger #FF5A5A→#C21F3A ·
Accent #3FD9FF · Team colors: Red #FF4D4D, Blue #4D8DFF, Green #4DFF8D, Yellow #FFD84D · Black UIStroke 3 px on buttons, 1.5 to 2.5 px on text ·
Fredoka One for headings and numbers, Builder Sans Bold for body · UICorner 0.25 on buttons, 0.08 on panels.

**Tweens (on UIScale):** open 0.6→1 Back Out 0.28 s · close 1→0.8 Quad In 0.15 s · hover 1.06 0.12 s · press 0.9 then back to 1 (Back Out 0.2 s) ·
Pod heat bar shake: ±3 px at 12 Hz above 80% · countdown number pop 1.5→1 Back Out 0.3 s.

**HUD:** top center, round timer and Lap score per team · top left, currency pills (Sparks, Gems) and level bar · left, button rail (Shop, Collection, Emotes, Settings) ·
right, action buttons (Throw, Jump, Emote wheel) · bottom center, Pod heat bar (carrier only) and context prompt · bottom left, team roster with leg progress ·
bottom right, event feed ("Maya passed to Leo!"). Respect the safe area; mobile first with thumb-reachable Throw and Jump.

## 5. Systems
Service/Controller loader (`Shared/Loader`) · ProfileStore for data, with a versioned schema and reconcile · `Shared/Net` with a rate limit on every remote ·
RoundService (state machine: Lobby, Intermission, Countdown, Round, Results; team assignment and balance; mode vote) ·
ArenaBuilder (code-built arenas from modules, handoff zone volumes, lap checkpoints) · HazardService (server-timed hazards, per-player cooldowns) ·
PodService (carry, heat, throw simulation, drop and return, ownership) · RagdollService (BallSocket ragdoll with recovery, Shield state) ·
ScoringService (laps, ties, placement) · RewardService (Sparks, XP, streaks, milestones) · CosmeticService (inventory, loadout, equip validation) ·
ShopService and CrateService (server rolls, pity, odds table from Config) · ProcessReceipt that grants each receipt once (PurchaseId stored in profile) ·
EventService (rotating modifiers, Grand Relay) · AnalyticsService funnel steps · ClipService (a replay camera that keeps the last 10 s of each round locally,
auto-picks the best moment by ragdoll and handoff events, and offers a "Clip!" button; data stays local).

### 5.1 Server-authoritative rules
- The client sends requests only: move input, jump, throw(aimDirection, power in [0,1]), tag(targetUserId), emote(id), equip(slot, itemId), vote(modeOrArena). Never positions of the Pod, heat, score, damage or rewards.
- The server owns the Pod, heat, hazards, ragdoll, laps, placement, rewards and every inventory write.
- Every RemoteEvent handler is rate-limited and type-checks arguments. Throw direction is normalized and range-clamped; Tag is validated by distance (max 8 studs) and zone.
- Pickup and handoff are validated by distance, zone, team ownership and carrier state.
- Crate and shop rolls run on the server; the result is saved before the client is told.
- Equip requests are checked against the owned inventory. Network ownership of the Pod stays with the server.

## 6. Growth hooks
Clip of the Round: the results screen shows the best moment and a vote; the winner gets a title flair · "Clip!" button and an auto-highlight for the best ragdoll per round ·
friend teams: friends are placed on the same team and get +10% Sparks per friend (up to +30%) · Grand Relay global goal every 60 minutes with a countdown board in the lobby ·
Daily Shop (6 cosmetic offers rotate every 24 h, with a visible countdown) · Daily First Win bonus (×2 Sparks on the first win of the day) ·
cosmetic Collection page with silhouettes of unowned items and a progress bar · first-round tutorial: a guided Training Arena run that ends with a free Common trail ·
event and weather countdown on the lobby banner so players return at the next one · rematch prompt after a round ("Run it back?" keeps the team) ·
season trails: a limited trail each month that is shown in the lobby on a pedestal (never random, always earnable by milestone play).

## Changelog
- 2026-12-08: v1 drafted for approval.
