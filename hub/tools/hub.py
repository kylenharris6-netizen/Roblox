#!/usr/bin/env python3
"""Hub CLI: the single writer of hub/hub.json and hub/STATUS.md.

Examples:
  hub.py game add meteor-heist "Meteor Heist" --sessions 11
  hub.py game set meteor-heist --stage build --session 1 --test-place 123 --universe 456
  hub.py event --game meteor-heist --agent qa "Build passed"
  hub.py review add --game meteor-heist --agent qa --title "Playtest S1" --detail "games/meteor-heist/docs/playtest-s1.md"
  hub.py review decide R3 approved --note "looks good"
  hub.py review list
  hub.py render
"""
import argparse
import json
import sys
from datetime import datetime, timezone
from pathlib import Path

HUB_DIR = Path(__file__).resolve().parent.parent
DATA = HUB_DIR / "hub.json"
STATUS = HUB_DIR / "STATUS.md"
STAGES = ["pitch", "design", "build", "test", "live", "paused"]
DECISIONS = ["approved", "changes", "rejected"]
MAX_EVENTS = 200


def now() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M UTC")


def load() -> dict:
    if not DATA.exists():
        return {"games": [], "events": [], "review": [], "next_review_id": 1}
    return json.loads(DATA.read_text())


def save(data: dict) -> None:
    data["events"] = data["events"][-MAX_EVENTS:]
    DATA.write_text(json.dumps(data, indent=2) + "\n")
    render(data)


def find_game(data: dict, game_id: str) -> dict:
    for g in data["games"]:
        if g["id"] == game_id:
            return g
    sys.exit(f"unknown game '{game_id}'. Known: {[g['id'] for g in data['games']]}")


def known_game(data: dict, game_id: str) -> None:
    if game_id != "studio":
        find_game(data, game_id)


def render(data: dict) -> None:
    waiting = [r for r in data["review"] if r["status"] == "waiting"]
    lines = [
        "# Studio Dashboard",
        "",
        f"_Generated {now()} by `hub/tools/hub.py render`. Do not edit by hand._",
        "",
        f"## Needs you ({len(waiting)})",
        "",
    ]
    if waiting:
        lines += ["| ID | Game | From | Item | Detail |", "|---|---|---|---|---|"]
        for r in waiting:
            lines.append(f"| {r['id']} | {r['game']} | {r['agent']} | {r['title']} | {r['detail']} |")
        lines += ["", "Tell the Lead `approve R<n>`, `changes R<n>: <what>` or `reject R<n>`, or run `/review`."]
    else:
        lines.append("All clear.")
    lines += ["", "## Games", ""]
    if data["games"]:
        lines += ["| Game | Stage | Session | Test place | Live place |", "|---|---|---|---|---|"]
        for g in data["games"]:
            lines.append(
                f"| [{g['name']}](../{g['path']}) | {g['stage']} | {g['session']}/{g['sessions']} "
                f"| {g.get('test_place_id') or 'not set'} | {g.get('live_place_id') or 'not set'} |"
            )
    else:
        lines.append("No games yet. Run `/new-game`.")
    lines += ["", "## What's happening", ""]
    for e in reversed(data["events"][-25:]):
        lines.append(f"- `{e['ts']}` **{e['agent']}** · {e['game']}: {e['text']}")
    if not data["events"]:
        lines.append("Nothing yet.")
    decided = [r for r in data["review"] if r["status"] != "waiting"][-10:]
    if decided:
        lines += ["", "## Recent decisions", ""]
        for r in reversed(decided):
            note = f": {r['note']}" if r.get("note") else ""
            lines.append(f"- {r['id']} **{r['status']}** · {r['game']} · {r['title']}{note}")
    STATUS.write_text("\n".join(lines) + "\n")


def main() -> None:
    p = argparse.ArgumentParser(description="Roblox agent hub")
    sub = p.add_subparsers(dest="cmd", required=True)

    game = sub.add_parser("game").add_subparsers(dest="action", required=True)
    ga = game.add_parser("add")
    ga.add_argument("id")
    ga.add_argument("name")
    ga.add_argument("--sessions", type=int, default=11)
    gs = game.add_parser("set")
    gs.add_argument("id")
    gs.add_argument("--stage", choices=STAGES)
    gs.add_argument("--session", type=int)
    gs.add_argument("--sessions", type=int)
    gs.add_argument("--test-place", type=int)
    gs.add_argument("--live-place", type=int)
    gs.add_argument("--universe", type=int)

    ev = sub.add_parser("event")
    ev.add_argument("--game", required=True)
    ev.add_argument("--agent", required=True)
    ev.add_argument("text")

    rv = sub.add_parser("review").add_subparsers(dest="action", required=True)
    ra = rv.add_parser("add")
    ra.add_argument("--game", required=True)
    ra.add_argument("--agent", required=True)
    ra.add_argument("--title", required=True)
    ra.add_argument("--detail", default="")
    rd = rv.add_parser("decide")
    rd.add_argument("id")
    rd.add_argument("decision", choices=DECISIONS)
    rd.add_argument("--note", default="")
    rv.add_parser("list")

    sub.add_parser("render")
    a = p.parse_args()
    data = load()

    if a.cmd == "game" and a.action == "add":
        if any(g["id"] == a.id for g in data["games"]):
            sys.exit(f"game '{a.id}' already exists")
        data["games"].append({
            "id": a.id, "name": a.name, "path": f"games/{a.id}", "stage": "design",
            "session": 0, "sessions": a.sessions,
            "universe_id": None, "test_place_id": None, "live_place_id": None,
        })
        data["events"].append({"ts": now(), "game": a.id, "agent": "lead", "text": f"Created {a.name}"})
    elif a.cmd == "game" and a.action == "set":
        g = find_game(data, a.id)
        for key, val in [("stage", a.stage), ("session", a.session), ("sessions", a.sessions),
                         ("test_place_id", a.test_place), ("live_place_id", a.live_place),
                         ("universe_id", a.universe)]:
            if val is not None:
                g[key] = val
    elif a.cmd == "event":
        known_game(data, a.game)
        data["events"].append({"ts": now(), "game": a.game, "agent": a.agent, "text": a.text})
    elif a.cmd == "review" and a.action == "add":
        known_game(data, a.game)
        rid = f"R{data['next_review_id']}"
        data["next_review_id"] += 1
        data["review"].append({"id": rid, "ts": now(), "game": a.game, "agent": a.agent,
                               "title": a.title, "detail": a.detail, "status": "waiting", "note": ""})
        print(rid)
    elif a.cmd == "review" and a.action == "decide":
        for r in data["review"]:
            if r["id"] == a.id:
                r["status"], r["note"], r["decided"] = a.decision, a.note, now()
                data["events"].append({"ts": now(), "game": r["game"], "agent": "you",
                                       "text": f"{a.decision} {r['id']} ({r['title']})"})
                break
        else:
            sys.exit(f"no review item {a.id}")
    elif a.cmd == "review" and a.action == "list":
        for r in data["review"]:
            if r["status"] == "waiting":
                print(f"{r['id']}  [{r['game']}] {r['title']} ({r['agent']}) {r['detail']}")
        return
    save(data)


if __name__ == "__main__":
    main()
