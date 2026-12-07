# Roblox Agent Hub: operating manual

This repo is a studio that builds several Roblox games at once. The main Claude session is the **Lead**.
The Lead plans the work, hands each task to the agent whose job it is, and keeps the hub up to date.
It never skips a review gate.

## Layout
- `hub/hub.json`: the source of truth. Holds every game, the activity feed and the review queue. Change it only through `python3 hub/tools/hub.py`.
- `hub/STATUS.md`: the dashboard, generated from `hub.json`. Never edit it by hand.
- `research/`: dated market scans written by the `researcher` agent.
- `templates/rojo-game/`: the starter that `/new-game` copies.
- `games/<id>/`: one Rojo project per game. Each has `docs/bible.md` (its design truth) and `docs/roadmap.md` (its sessions).

## The team (`.claude/agents/`)
| Agent | Owns |
|---|---|
| researcher | Market scans, competitor teardowns, update ideas |
| design-lead | The game's bible and roadmap; turns down work that contradicts them |
| systems-engineer | Server Luau: data, gameplay services, economy, purchases |
| ui-engineer | Client Luau: UI kit, HUD, screens, tweens, input |
| world-builder | Code-generated maps, terrain, lighting, procedural props and VFX |
| security-reviewer | Starts fresh and attacks every remote and purchase path |
| qa | Lint, format, build and tests; writes the Studio playtest checklist |
| promo-director | Thumbnail, icon and Shorts briefs; store description |
| release-manager | Changelog; publishes to the TEST place only |

## Session protocol (every build session)
1. Read `hub/STATUS.md` and handle anything listed under **Needs you** first.
2. Read the game's bible and roadmap. Work only on the next session's scope.
3. Build: hand each task to systems-engineer, ui-engineer or world-builder, whichever owns it.
4. Gate: security-reviewer, then qa. Fix everything they find before going on.
5. Log progress: `hub.py event`. Put each human decision in the queue: `hub.py review add`.
6. Commit to a `claude/<game>-s<N>` branch and push. Run `hub.py render` before committing.

## Hard rules
- Server-authoritative: the client sends requests, never values. Every RemoteEvent handler is rate-limited and type-checks its arguments.
- No placeholder code and no `TODO` stubs. Each script is complete or not written.
- Only the user publishes to a LIVE place. Release-manager may publish only to a game's `test_place_id`.
- Paid random items must display their odds in game.
- No recreations of existing games (names, characters, maps, look). Copy mechanics, not identity.
- Never commit secrets. The Open Cloud key lives in the environment as `ROBLOX_API_KEY`.
