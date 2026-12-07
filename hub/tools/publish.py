#!/usr/bin/env python3
"""Publish a game's built place to its TEST place via Roblox Open Cloud.

Refuses any target other than test_place_id from hub/hub.json.
Needs ROBLOX_API_KEY in the environment (an Open Cloud key with place publishing
permission for that universe) and network access to apis.roblox.com.
"""
import argparse
import json
import os
import subprocess
import sys
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent


def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("--game", required=True)
    a = p.parse_args()

    hub = json.loads((ROOT / "hub" / "hub.json").read_text())
    game = next((g for g in hub["games"] if g["id"] == a.game), None)
    if game is None:
        sys.exit(f"unknown game {a.game}")
    universe, place = game.get("universe_id"), game.get("test_place_id")
    if not universe or not place:
        sys.exit("universe_id and test_place_id must be set: hub.py game set <id> --universe N --test-place N")
    if game.get("live_place_id") and int(place) == int(game["live_place_id"]):
        sys.exit("refusing: test_place_id equals live_place_id")
    key = os.environ.get("ROBLOX_API_KEY")
    if not key:
        sys.exit("ROBLOX_API_KEY is not set")

    game_dir = ROOT / game["path"]
    out = game_dir / "build.rbxlx"
    subprocess.run(["rojo", "build", "default.project.json", "-o", str(out)], cwd=game_dir, check=True)

    url = (f"https://apis.roblox.com/universes/v1/{int(universe)}/places/{int(place)}"
           f"/versions?versionType=Published")
    req = urllib.request.Request(url, data=out.read_bytes(), method="POST",
                                 headers={"x-api-key": key, "Content-Type": "application/xml"})
    try:
        with urllib.request.urlopen(req, timeout=120) as resp:
            body = json.loads(resp.read().decode())
    except urllib.error.HTTPError as e:
        sys.exit(f"publish failed: HTTP {e.code} {e.read().decode(errors='replace')}")
    version = body.get("versionNumber")
    print(f"Published {game['name']} to test place {place} as version {version}")
    subprocess.run([sys.executable, str(ROOT / "hub" / "tools" / "hub.py"), "event", "--game", a.game,
                    "--agent", "release-manager", f"Published version {version} to test place"], check=True)


if __name__ == "__main__":
    main()
