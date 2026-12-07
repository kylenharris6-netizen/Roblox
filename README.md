# Roblox Agent Hub

A multi-game Roblox studio run by Claude agents. Each game is a Rojo project under `games/`.

- **Dashboard:** [`hub/STATUS.md`](hub/STATUS.md), which shows what every game and agent is doing and what needs your decision.
- **Rules and team:** [`CLAUDE.md`](CLAUDE.md)
- **Commands** (in a Claude Code session in this repo):
  - `/new-game <id> "<Name>"`: scaffold a new game from the template
  - `/build-session <id>`: run that game's next roadmap session through build, security review, QA and the hub
  - `/market-scan`: write a dated market research report
  - `/review`: go through the review queue and record your decisions

## Studio setup (once per computer)
1. Install the **Rojo** plugin in Roblox Studio.
2. Install the Rojo CLI (for example `cargo install rojo`, or Rokit using `rokit.toml`).
3. `cd games/<id> && rojo serve`, then click **Connect** in the Studio plugin.
