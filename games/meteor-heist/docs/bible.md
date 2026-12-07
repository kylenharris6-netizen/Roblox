# Meteor Heist: Reference Bible v1

Approved by the user on 2026-12-07. Any change needs a dated Changelog entry (bottom of this file) and user approval.

## Pitch
Every 4 minutes a server-wide warning appears (*"⚠️ MYTHIC METEOR INBOUND, 0:30"*), a meteor crashes into a random spot in the
central Crater Field, and every player races for it. Crack it open, carry the glowing Core home while others try to
tackle you, and place it on a pedestal where it earns Stardust per second. All visuals are code-built: primitives, Neon, particles, beams.

## 1. Rules
| Rule | Spec |
|---|---|
| Server | 8 players, 8 bases in a ring around the Crater Field |
| Meteor cycle | One major meteor every 240 s, with a 30 s warning (rarity + landing zone). One minor meteor every 45 s. |
| Crack | Hold E for 3.0 s (1.5 s with Auto-Crack pass; 0 s for Mythic and above). Moving cancels. |
| Carry | Core welded above the head. WalkSpeed −35% (reduced by Strength upgrades). The carrier is highlighted and has a distance marker. |
| Tackle | 1.5 s wind-up, 8-stud range, checked on the server. Target ragdolls for 2 s and drops the Core. 6 s cooldown. |
| Base raids | Only while the owner is in the server. New players are protected for 10 min. Free Lock button: 60 s locked, 90 s recharge. |
| Income | Each pedestal adds income to an uncollected pool. The player steps on the collector pad to collect. |
| Offline | 50% of income for up to 8 h (VIP: 100% for up to 24 h), paid on next join |

## 2. Content
**Rarities (60 Cores)**
| Tier | Cores | Weight | Base income/s | Color |
|---|---|---|---|---|
| Common | 12 | 55 | 1 to 5 | #B8C4D6 |
| Uncommon | 11 | 25 | 8 to 25 | #5CE07A |
| Rare | 10 | 12 | 40 to 120 | #3FA9FF |
| Epic | 9 | 5.5 | 200 to 600 | #B35CFF |
| Legendary | 8 | 2 | 1K to 4K | #FFB020 |
| Mythic | 6 | 0.45 | 10K to 40K | #FF3D6E |
| Secret | 4 | 0.05 | 150K+ | #FFFFFF + rainbow gradient |

**Mutations** (rolled when a Core is cracked): Golden 1/20 ×2 · Diamond 1/60 ×3 · Solar 1/150 ×5 (1/15 during a Solar Flare) · Void 1/400 ×8 · Rainbow 1/1000 ×15.

**Core recipe** (data only): inner Neon sphere, shell (Glass, ForceField or Foil), 0 to 3 orbit rings, 0 to 8 spikes, a PointLight and an aura particle.

**Rebirth:** cost ×2.5 per rebirth, +25% permanent income, +1 pedestal (maximum 20). Index and passes are kept.

## 3. Monetization
| Product | Type | R$ |
|---|---|---|
| 2x Stardust | Pass | 399 |
| 2x Meteor Luck | Pass | 299 |
| VIP (tag, early crater alert, +1 pedestal, full offline earnings) | Pass | 249 |
| Auto-Crack | Pass | 199 |
| Starter Pack (Rare Core + 30 min boost, once per account) | Product | 49 |
| Summon Meteor (server event, buyer gets a head start) | Product | 99 / 399 / 1499 |
| Shield Dome (15 min base immunity) | Product | 25 |
| Instant Rebirth | Product | 149 |
Odds panel required: reachable from Shop, Summon Meteor and Index.

## 4. UI tokens
Background gradient #1B1035→#2E1A5C · Primary #00D1FF→#0077FF · Buy #4CFF7A→#00B84A · Danger #FF8A00→#FF2E2E ·
Black UIStroke 3 px on buttons, 1.5 to 2.5 px on text · Fredoka One for headings and numbers, Builder Sans Bold for body · UICorner 0.25 on buttons, 0.08 on panels.

**Tweens (on UIScale):** open 0.6→1 Back Out 0.28 s · close 1→0.8 Quad In 0.15 s · hover 1.06 0.12 s · press 0.9 then back to 1 (Back Out 0.2 s).

**HUD:** top center, meteor warning banner · top left, currency pills · left, button rail (Shop, Index, Rebirth, Upgrades, Settings) ·
right, Lock and Tackle buttons · bottom center, context prompt · bottom right, steal feed. Respect the safe area; mobile first.

## 5. Systems
Service/Controller loader (`Shared/Loader`) · ProfileStore for data, with a versioned schema and reconcile · `Shared/Net` with a rate limit on every remote ·
MeteorService (server rolls, raycast landing in zones tagged `MeteorZone`) · server welds for carrying · server checks for tackles ·
BallSocket ragdoll · PlotService with an income loop once per second · ProcessReceipt that grants each receipt once (PurchaseId stored in profile) ·
AnalyticsService funnel steps · MapBuilder run from the command bar.

## 6. Growth hooks
Server-wide announcement for Mythic and Secret pulls · friend bonus of +10% per friend in the server (up to +40%) · group reward of +1 Luck ·
slow motion for the last 3 s before impact · first 60 s: a guaranteed Rare meteor next to spawn that only the new player can see, with a guide beam.

## Changelog
- 2026-12-07: v1. Shield Dome changed from carry protection to 15 min base immunity.
