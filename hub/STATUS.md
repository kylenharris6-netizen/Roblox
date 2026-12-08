# Studio Dashboard

_Generated 2026-12-08 03:46 UTC by `hub/tools/hub.py render`. Do not edit by hand._

## Needs you (3)

| ID | Game | From | Item | Detail |
|---|---|---|---|---|
| R4 | studio | researcher | Pitch: Ragdoll Relay | Team relay ragdoll party game, 90s rounds, clip-worthy physics, cosmetics monetization |
| R5 | studio | researcher | Pitch: Long Haul Co-op | Co-op escape journey on a vehicle through escalating hazards, persistent upgrades |
| R8 | meteor-heist | qa | Playtest session 4 | games/meteor-heist/docs/playtest-s4.md |

Tell the Lead `approve R<n>`, `changes R<n>: <what>` or `reject R<n>`, or run `/review`.

## Games

| Game | Stage | Session | Test place | Live place |
|---|---|---|---|---|
| [Meteor Heist](../games/meteor-heist) | build | 5/11 | not set | not set |

## What's happening

- `2026-12-08 03:46 UTC` **lead** · meteor-heist: Session 4 built: CarryService, CombatService (Tackle, ragdoll), RaidService (place, steal), pedestal Core displays, new-player protection, conflict HUD; playtest queued (R8)
- `2026-12-08 03:46 UTC` **security-reviewer** · meteor-heist: Session 4 review: 0 critical, 0 high; 2 medium fixed (hold reuse, claimed-table leak)
- `2026-12-08 03:35 UTC` **lead** · meteor-heist: Playtest session 3 approved (R6)
- `2026-12-08 03:35 UTC` **you** · meteor-heist: approved R6 (Playtest session 3)
- `2026-12-08 02:48 UTC` **lead** · meteor-heist: Session 3 built: MeteorService, CoreBuilder, meteor banner, impact VFX, brighter lighting
- `2026-12-08 02:48 UTC` **qa** · meteor-heist: stylua --check ok, lune tests 20 passed, rojo build ok; selene could not run (no network for std lib)
- `2026-12-08 02:48 UTC` **security-reviewer** · meteor-heist: 4 findings (0 critical/high), all fixed: crack failure cleanup, instant-crack arm delay, hold tolerance, stale warnings
- `2026-12-08 02:40 UTC` **you** · meteor-heist: approved R3 (Playtest session 2)
- `2026-12-08 00:40 UTC` **researcher** · studio: Niche scan: ragdoll/physics party and fighting are rising; brainrot steal clones saturated
- `2026-12-08 00:39 UTC` **lead** · meteor-heist: R2 approved. Session 2 built (MapBuilder, PlotService, MapLayout); playtest R3 waiting.
- `2026-12-08 00:39 UTC` **security-reviewer** · meteor-heist: session 2: first review 6 findings (2 high), all fixed; re-review found 0 critical/high, 1 medium fixed
- `2026-12-08 00:28 UTC` **you** · meteor-heist: approved R2 (Playtest session 1)
- `2026-12-07 23:58 UTC` **lead** · meteor-heist: R1 (session 0 playtest) approved. Session 1 is built; its playtest R2 is waiting.
- `2026-12-07 23:58 UTC` **you** · meteor-heist: approved R1 (Playtest session 0)
- `2026-12-07 22:51 UTC` **lead** · meteor-heist: Session 1 built: 6 config modules (60 Cores), Format/WeightedRandom/Signal, DataService on ProfileStore
- `2026-12-07 22:51 UTC` **qa** · meteor-heist: S1: stylua OK, 13/13 Lune unit tests pass, rojo build OK; selene not runnable here (runs in CI)
- `2026-12-07 22:51 UTC` **security-reviewer** · meteor-heist: Re-check: 5/5 fixed; 1 new medium found and fixed (malformed nested fields)
- `2026-12-07 22:49 UTC` **security-reviewer** · meteor-heist: 5 findings
- `2026-12-07 21:16 UTC` **qa** · meteor-heist: rojo build OK (Rojo 7.7.1), stylua OK; selene blocked here (no API dump access), runs in CI
- `2026-12-07 21:15 UTC` **researcher** · studio: Initial scan: Steal An Egg #2; steal-a-X reskins saturated
- `2026-12-07 21:15 UTC` **design-lead** · meteor-heist: Bible v1 and roadmap committed
- `2026-12-07 21:15 UTC` **lead** · meteor-heist: Created Meteor Heist

## Recent decisions

- R6 **approved** · meteor-heist · Playtest session 3: Approved in the Agent Hub
- R3 **approved** · meteor-heist · Playtest session 2: Approved in the Agent Hub
- R2 **approved** · meteor-heist · Playtest session 1: Approved in the Agent Hub
- R1 **approved** · meteor-heist · Playtest session 0: Approved in the Agent Hub. Playtest run in Studio: all 3 steps behaved as expected.
