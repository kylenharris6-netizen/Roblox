---
name: review
description: Go through the hub review queue with the user and record their decisions (approve, ask for changes, reject). Use for "/review", "what needs me", "approve R3".
---
1. `python3 hub/tools/hub.py review list`
2. For each waiting item, show the user the title and a short summary of the file named in its detail, then ask for approve, changes (with what to change) or reject. If the user has already given the decision in their message, don't ask again.
3. Record each answer: `python3 hub/tools/hub.py review decide R<n> <approved|changes|rejected> --note "<user's words>"`
4. Follow-ups:
   - approved bible: set stage to `build`
   - approved pitch: run `/new-game`
   - changes: give the note to the owning agent in the next `/build-session`
5. Commit `hub/` on a `claude/review-<date>` branch and push.
