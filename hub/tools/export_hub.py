"""Export the Roblox agent hub's state as dashboard data files.

Usage: python export_hub.py <repo_root> <out_dir>
Writes games.json, agents.json, events.json, review.json and roadmap.json,
each {rows, meta}, from hub/hub.json, .claude/agents/*.md and games/<id>/docs/roadmap.md.
"""
import json
import re
import sys
from pathlib import Path

OWNS = {
    "researcher": "Market scans, competitor teardowns, update ideas",
    "design-lead": "Game bible and roadmap; turns down off-spec work",
    "systems-engineer": "Server Luau: data, gameplay, economy, purchases",
    "ui-engineer": "Client Luau: UI kit, HUD, screens, tweens, input",
    "world-builder": "Code-generated maps, terrain, lighting, props, VFX",
    "security-reviewer": "Attacks every remote and purchase path",
    "qa": "Lint, format, build, tests; Studio playtest checklist",
    "promo-director": "Thumbnail, icon and Shorts briefs; store page",
    "release-manager": "Changelog; publishes to the TEST place only",
}
ROLE = {
    "researcher": "Research", "design-lead": "Design",
    "systems-engineer": "Build", "ui-engineer": "Build", "world-builder": "Build",
    "security-reviewer": "Gate", "qa": "Gate",
    "promo-director": "Launch", "release-manager": "Launch",
}


def main() -> None:
    root, out = Path(sys.argv[1]), Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    code = Path(__file__).read_text(encoding="utf-8")
    hub = json.loads((root / "hub" / "hub.json").read_text(encoding="utf-8"))
    meta = [
        {"label": "export_hub.py", "value": code, "type": "code", "lang": "python"},
        {"label": "Input", "value": "hub/hub.json, .claude/agents/*.md, games/*/docs/roadmap.md"},
    ]

    def write(name: str, rows: list) -> None:
        (out / name).write_text(json.dumps({"rows": rows, "meta": meta}, indent=1), encoding="utf-8")

    games = []
    for g in hub["games"]:
        games.append({
            "id": g["id"], "name": g["name"], "stage": g["stage"],
            "session": g["session"], "sessions": g["sessions"],
            "test_place": "set" if g.get("test_place_id") else "not set",
            "live_place": "set" if g.get("live_place_id") else "not set",
        })
    write("games.json", games)

    agents = []
    for f in sorted((root / ".claude" / "agents").glob("*.md")):
        text = f.read_text(encoding="utf-8")
        name = re.search(r"^name:\s*(.+)$", text, re.M).group(1).strip()
        tools = re.search(r"^tools:\s*(.+)$", text, re.M).group(1).strip()
        agents.append({"agent": name, "role": ROLE.get(name, "Other"), "owns": OWNS.get(name, ""), "tools": tools})
    order = ["Research", "Design", "Build", "Gate", "Launch", "Other"]
    agents.sort(key=lambda a: (order.index(a["role"]), a["agent"]))
    write("agents.json", agents)

    events = [{"ts": e["ts"], "game": e["game"], "agent": e["agent"], "text": e["text"]} for e in hub["events"]]
    write("events.json", events)

    review = [{"id": r["id"], "ts": r["ts"], "game": r["game"], "agent": r["agent"], "title": r["title"],
               "detail": r["detail"], "status": r["status"], "note": r.get("note", "")} for r in hub["review"]]
    write("review.json", review)

    steps = []
    for r in hub["review"]:
        path = root / r["detail"]
        if path.suffix != ".md" or not path.exists():
            continue
        items, cur = [], None
        for line in path.read_text(encoding="utf-8").splitlines():
            m = re.match(r"^(\d+)\.\s+(.*)$", line)
            if m:
                cur = [int(m.group(1)), m.group(2).strip()]
                items.append(cur)
            elif cur and line.strip():
                cur[1] += " " + line.strip()
        for n, text in items:
            parts = re.split(r"\*\*Expect:?\*\*:?", text, maxsplit=1)
            action = parts[0].replace("**", "").strip()
            expect = parts[1].replace("**", "").strip() if len(parts) > 1 else ""
            steps.append({"item": r["id"], "step": n, "action": action, "expect": expect})
    write("steps.json", steps)

    roadmap = []
    for g in hub["games"]:
        path = root / g["path"] / "docs" / "roadmap.md"
        if not path.exists():
            continue
        for line in path.read_text(encoding="utf-8").splitlines():
            m = re.match(r"^\|\s*(\d+)\s*\|\s*([^|]+?)\s*\|\s*([^|]+?)\s*\|\s*([^|]+?)\s*\|$", line)
            if not m:
                continue
            n = int(m.group(1))
            status = "done" if n < g["session"] else ("next" if n == g["session"] else "planned")
            roadmap.append({"game": g["id"], "session": n, "name": m.group(2), "deliverables": m.group(3),
                            "done_when": m.group(4), "status": status})
    write("roadmap.json", roadmap)


if __name__ == "__main__":
    main()
