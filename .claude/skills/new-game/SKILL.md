---
name: new-game
description: Scaffold a new Roblox game in this studio from the Rojo template, register it in the hub, and start its bible. Use when the user says "new game", "start a game", or approves a researcher pitch.
---
Arguments: `<id>` (kebab-case) and `"<Display Name>"`. If either is missing, ask.

1. Refuse if `games/<id>` already exists.
2. `cp -r templates/rojo-game games/<id>`, then replace `__GAME_NAME__` with the display name in `games/<id>/default.project.json`.
3. `python3 hub/tools/hub.py game add <id> "<Display Name>" --sessions 11`
4. Use the **design-lead** agent to write `games/<id>/docs/bible.md` (rules, content tables, UI tokens, systems, growth hooks) and `games/<id>/docs/roadmap.md` (sessions 0 to 10, each with deliverables and a "done when"). Base them on the pitch or the user's brief and on the latest `research/` report.
5. `python3 hub/tools/hub.py review add --game <id> --agent design-lead --title "Approve bible" --detail "games/<id>/docs/bible.md"`
6. Commit on branch `claude/<id>-bible` and push. Tell the user which items are waiting for them.
