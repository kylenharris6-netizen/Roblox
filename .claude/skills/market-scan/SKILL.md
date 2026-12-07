---
name: market-scan
description: Run the researcher agent for a dated Roblox market scan and post the headline to the hub. Use for "research", "what's trending", or the weekly scheduled run.
---
1. Use the **researcher** agent. Give it the list of games in `hub/hub.json` so its steal list can target them.
2. Make sure the report is saved under `research/`, that a hub event was posted, and that any pitches went to the review queue.
3. Commit on branch `claude/research-<YYYY-MM-DD>` and push.
4. Give the user a 5-line summary: the top mover, the best mechanic to steal for each game, and any pitch waiting for review.
