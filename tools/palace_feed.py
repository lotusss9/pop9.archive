#!/usr/bin/env python3
"""Update and validate the Palace Watch status feed.

Every build (or a Claude thread working on it) reports its state here; the
watch only reads the result. Standard library only.

  python3 tools/palace_feed.py init                       # start a live feed from the sample
  python3 tools/palace_feed.py list
  python3 tools/palace_feed.py set atelier --status active --next "Order buffing motor" --progress 0.55
  python3 tools/palace_feed.py add film --name "Film" --lane creative --symbol video.fill --next "Shoot bench B-roll"
  python3 tools/palace_feed.py remind launch "Call the printer" --at 2026-12-15T16:00
  python3 tools/palace_feed.py unremind launch call-the-printer
  python3 tools/palace_feed.py remove film
  python3 tools/palace_feed.py focus "Ship the Launch Quest"
  python3 tools/palace_feed.py validate

The default file is feed/palace-feed.json (git-ignored, because this repo is
public). Use --file to point elsewhere, then publish it to a secret Gist:
  gh gist edit <gist-id> feed/palace-feed.json
"""
from __future__ import annotations

import argparse
import json
import re
import shutil
import sys
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_FILE = ROOT / "feed" / "palace-feed.json"
SAMPLE_FILE = ROOT / "feed" / "palace-feed.sample.json"

STATUSES = ["active", "blocked", "waiting", "paused", "done"]
LANES = ["creative", "business", "planning", "maintenance", "learning", "urgent"]
ID_RE = re.compile(r"^[a-z0-9-]+$")


def now_iso() -> str:
    return datetime.now(timezone.utc).replace(microsecond=0).strftime("%Y-%m-%dT%H:%M:%SZ")


def parse_when(value: str) -> str:
    """Accept 2026-12-15, 2026-12-15T16:00, or full ISO; local time if no zone."""
    v = value.strip().replace("Z", "+00:00")
    try:
        dt = datetime.fromisoformat(v)
    except ValueError:
        raise SystemExit(f"Not a date: {value!r} (use 2026-12-15 or 2026-12-15T16:00)")
    if dt.tzinfo is None:
        dt = dt.astimezone()  # interpret as local time
    return dt.astimezone(timezone.utc).replace(microsecond=0).strftime("%Y-%m-%dT%H:%M:%SZ")


def slug(text: str) -> str:
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")[:40] or "reminder"


def is_iso(value) -> bool:
    if not isinstance(value, str) or "." in value:
        return False  # the watch decoder rejects fractional seconds
    try:
        datetime.fromisoformat(value.replace("Z", "+00:00"))
        return value.endswith("Z") or "+" in value[10:] or "-" in value[10:]
    except ValueError:
        return False


def validate(feed: dict) -> list[str]:
    errs: list[str] = []
    if feed.get("version") != 1:
        errs.append("version must be 1")
    if not is_iso(feed.get("generatedAt")):
        errs.append("generatedAt must be an ISO date with a time zone and no fractions")
    builds = feed.get("builds")
    if not isinstance(builds, list):
        return errs + ["builds must be a list"]
    seen = set()
    for i, b in enumerate(builds):
        where = f"builds[{i}] ({b.get('id', '?')})"
        for key in ("id", "name", "status", "nextMove", "updatedAt"):
            if key not in b:
                errs.append(f"{where}: missing {key}")
        bid = b.get("id", "")
        if not ID_RE.match(str(bid)):
            errs.append(f"{where}: id must be lowercase letters, digits, dashes")
        if bid in seen:
            errs.append(f"{where}: duplicate id")
        seen.add(bid)
        if b.get("status") not in STATUSES:
            errs.append(f"{where}: status must be one of {STATUSES}")
        if "lane" in b and b["lane"] not in LANES:
            errs.append(f"{where}: lane must be one of {LANES}")
        if "progress" in b and not (isinstance(b["progress"], (int, float)) and 0 <= b["progress"] <= 1):
            errs.append(f"{where}: progress must be between 0 and 1")
        if "openLoops" in b and not (isinstance(b["openLoops"], int) and b["openLoops"] >= 0):
            errs.append(f"{where}: openLoops must be a whole number")
        for key in ("updatedAt", "due"):
            if key in b and not is_iso(b[key]):
                errs.append(f"{where}: {key} is not a valid ISO date")
        if len(str(b.get("name", ""))) > 18:
            errs.append(f"{where}: name over 18 characters will be cut off on the watch")
        if len(str(b.get("nextMove", ""))) > 60:
            errs.append(f"{where}: nextMove over 60 characters will be cut off on the watch")
        for r in b.get("reminders", []) or []:
            if not all(k in r for k in ("id", "text", "at")) or not is_iso(r.get("at")):
                errs.append(f"{where}: each reminder needs id, text and an ISO 'at'")
    return errs


def load(path: Path) -> dict:
    if not path.exists():
        raise SystemExit(f"{path} does not exist. Run: python3 tools/palace_feed.py init")
    with path.open() as f:
        return json.load(f)


def save(path: Path, feed: dict) -> None:
    feed["generatedAt"] = now_iso()
    errs = validate(feed)
    if errs:
        raise SystemExit("Not saved, the feed would be invalid:\n  " + "\n  ".join(errs))
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(".tmp")
    tmp.write_text(json.dumps(feed, indent=2, ensure_ascii=False) + "\n")
    tmp.replace(path)


def find(feed: dict, bid: str) -> dict:
    for b in feed["builds"]:
        if b["id"] == bid:
            return b
    ids = ", ".join(b["id"] for b in feed["builds"])
    raise SystemExit(f"No build {bid!r}. Builds: {ids}")


def apply_fields(b: dict, a: argparse.Namespace) -> None:
    mapping = {
        "name": "name", "component": "component", "lane": "lane", "symbol": "symbol",
        "status": "status", "next": "nextMove", "progress": "progress",
        "loops": "openLoops", "reflection": "reflection", "link": "link",
    }
    for arg, key in mapping.items():
        val = getattr(a, arg, None)
        if val is not None:
            b[key] = val
    if getattr(a, "due", None) is not None:
        if a.due in ("", "none"):
            b.pop("due", None)
        else:
            b["due"] = parse_when(a.due)
    b["updatedAt"] = now_iso()


def main(argv: list[str] | None = None) -> int:
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--file", type=Path, default=DEFAULT_FILE)
    sub = p.add_subparsers(dest="cmd", required=True)

    sub.add_parser("init", help="create the live feed from the sample")
    sub.add_parser("list", help="show builds")
    sub.add_parser("validate", help="check the feed")

    def build_fields(sp: argparse.ArgumentParser) -> None:
        sp.add_argument("--name")
        sp.add_argument("--component")
        sp.add_argument("--lane", choices=LANES)
        sp.add_argument("--symbol", help="SF Symbol name, e.g. diamond.fill")
        sp.add_argument("--status", choices=STATUSES)
        sp.add_argument("--next", help="next move, 60 characters max")
        sp.add_argument("--progress", type=float)
        sp.add_argument("--loops", type=int, help="open loops count")
        sp.add_argument("--due", help="ISO date, or 'none' to clear")
        sp.add_argument("--reflection")
        sp.add_argument("--link")

    s = sub.add_parser("set", help="update a build")
    s.add_argument("id")
    build_fields(s)

    s = sub.add_parser("add", help="add a build")
    s.add_argument("id")
    build_fields(s)

    s = sub.add_parser("remove", help="remove a build")
    s.add_argument("id")

    s = sub.add_parser("remind", help="add a reminder to a build")
    s.add_argument("id")
    s.add_argument("text")
    s.add_argument("--at", required=True)

    s = sub.add_parser("unremind", help="remove a reminder")
    s.add_argument("id")
    s.add_argument("reminder_id")

    s = sub.add_parser("focus", help="set the headline focus")
    s.add_argument("text")

    a = p.parse_args(argv)
    path: Path = a.file

    if a.cmd == "init":
        if path.exists():
            raise SystemExit(f"{path} already exists.")
        shutil.copy(SAMPLE_FILE, path)
        feed = load(path)
        feed["sample"] = False
        save(path, feed)
        print(f"Created {path} from the sample. Edit it to match reality.")
        return 0

    feed = load(path)

    if a.cmd == "validate":
        errs = validate(feed)
        if errs:
            print("Invalid:\n  " + "\n  ".join(errs))
            return 1
        print(f"OK: {len(feed['builds'])} builds")
        return 0

    if a.cmd == "list":
        if feed.get("focus"):
            print(f"Focus: {feed['focus']}\n")
        for b in feed["builds"]:
            pct = f"{round(b['progress'] * 100):>3}%" if "progress" in b else "   -"
            print(f"{b['id']:<12} {b['status']:<8} {pct}  {b['nextMove']}")
        return 0

    if a.cmd == "set":
        apply_fields(find(feed, a.id), a)
    elif a.cmd == "add":
        if any(b["id"] == a.id for b in feed["builds"]):
            raise SystemExit(f"Build {a.id!r} already exists; use set.")
        b = {"id": a.id, "name": a.name or a.id.title(), "status": a.status or "active",
             "nextMove": a.next or "Decide the next move", "lane": a.lane or "creative",
             "symbol": a.symbol or "circle.hexagongrid.fill", "reminders": []}
        apply_fields(b, a)
        feed["builds"].append(b)
    elif a.cmd == "remove":
        find(feed, a.id)
        feed["builds"] = [b for b in feed["builds"] if b["id"] != a.id]
    elif a.cmd == "remind":
        b = find(feed, a.id)
        rems = b.setdefault("reminders", [])
        rid = slug(a.text)
        if any(r["id"] == rid for r in rems):
            rid = f"{rid}-{len(rems) + 1}"
        rems.append({"id": rid, "text": a.text, "at": parse_when(a.at)})
        rems.sort(key=lambda r: r["at"])
        b["updatedAt"] = now_iso()
        print(f"Reminder id: {rid}")
    elif a.cmd == "unremind":
        b = find(feed, a.id)
        before = len(b.get("reminders", []))
        b["reminders"] = [r for r in b.get("reminders", []) if r["id"] != a.reminder_id]
        if len(b["reminders"]) == before:
            raise SystemExit(f"No reminder {a.reminder_id!r} on {a.id}")
        b["updatedAt"] = now_iso()
    elif a.cmd == "focus":
        feed["focus"] = a.text

    save(path, feed)
    print(f"Saved {path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
