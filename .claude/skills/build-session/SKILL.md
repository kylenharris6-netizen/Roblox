---
name: build-session
description: Run the next roadmap session for one game, end to end, through build, security review, QA, hub update and push. Use when the user says "build", "next session", "continue <game>".
---
Argument: `<id>`. If it's missing and the hub has exactly one game in the `build` stage, use that one.

1. `python3 hub/tools/hub.py review list`. If an item for this game is waiting and blocks this session (bible approval, or a "changes" decision not yet addressed), stop and ask the user.
2. Read `games/<id>/docs/bible.md` and `roadmap.md`. In `hub/hub.json`, `session` is the number of sessions completed (N). The work is roadmap row #N (rows are numbered from 0).
3. **design-lead**: break roadmap row #N into tasks with owners and Explorer paths.
4. Build each task with its owner (**systems-engineer**, **ui-engineer**, **world-builder**). Complete files only.
5. **security-reviewer** on the changed files. Fix every critical and high finding, then run the review again until none remain.
6. **qa**: lint, format, build, then write the playtest checklist and queue it for review.
7. `python3 hub/tools/hub.py game set <id> --session <N+1> --stage build`, plus an event summarizing the session.
8. Commit on `claude/<id>-s<N>` and push. If the game has a test place and the key is available, hand off to **release-manager**.
9. Report to the user: what was built, the review results, the QA output exactly as printed, and what is waiting for them.
