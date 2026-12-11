---
name: run-palace-watch
description: Run, test and smoke-check Palace Watch in pop9.archive - drive the feed editor tools/palace_feed.py (init, list, set, add, remind, validate) end to end, check a feed against the JSON schema, and build the watchOS app and complications. Use when asked to run, start, test, validate the feed, or build the Palace Watch app.
---

# Run Palace Watch

Palace Watch is two halves: a **status feed** (`feed/*.json`) edited by a
stdlib Python CLI (`tools/palace_feed.py`), and a **watchOS 10 app plus
WidgetKit complications** (`watch/PalaceWatch/`) that only reads that feed.
On Linux the feed half is fully drivable; the watch half needs a Mac with
Xcode (see "Watch app" below). The agent path is the smoke driver
`.claude/skills/run-palace-watch/smoke.sh`, which runs the real CLI
against a throwaway feed and checks every result.

All paths are relative to the repo root. Until PR #1 merges, the code lives
on branch `claude/project-thread-41kehk` (main holds only the README).

## Prerequisites

Python 3 (3.13 verified). No packages for the CLI. For the optional JSON
schema check, a venv with `jsonschema`:

```bash
python3 -m venv /tmp/pw-venv && /tmp/pw-venv/bin/pip install -q jsonschema
```

## Run (agent path): the smoke driver

```bash
bash .claude/skills/run-palace-watch/smoke.sh
```

Runs 20 checks: `init` from the sample, `set`/`add`/`remind`/`unremind`/
`focus`/`remove`/`list`/`validate`, then the guard rails (name over 18
chars, progress over 1, unknown build, bad status, bad date) must refuse
with the right exit code. Prints `--- 20 passed, 0 failed ---` and exits 0.
It writes only to a `mktemp -d` feed, never to `feed/palace-feed.json`.

With the schema check and the temp feed kept for inspection:

```bash
SCHEMA_PY=/tmp/pw-venv/bin/python KEEP=1 bash .claude/skills/run-palace-watch/smoke.sh
```

Ends with `ok   JSON schema`, `21 passed`, and `feed kept at /tmp/.../feed.json`.

When you change `tools/palace_feed.py`, add an `expect <rc> "<output substring>" -- <args>`
line to the driver for the new behaviour.

## Run (direct): one CLI call against a scratch feed

Always pass `--file` when poking by hand, so the live feed is untouched:

```bash
T=$(mktemp -d)
python3 tools/palace_feed.py --file $T/feed.json init
python3 tools/palace_feed.py --file $T/feed.json set atelier --status active --next "Order buffing motor" --progress 0.55
python3 tools/palace_feed.py --file $T/feed.json list
python3 tools/palace_feed.py --file $T/feed.json validate
```

`list` prints `id status progress nextMove`, one build per line, after a
`Focus:` header. `validate` prints `OK: 6 builds` for the sample.

## Run (human path)

Without `--file` the CLI reads and writes `feed/palace-feed.json`
(git-ignored because the repo is public). Publishing that file to a secret
Gist (`gh gist ...` in `watch/PalaceWatch/README.md`) was **not** run here:
it posts outside the repo, so only do it when Lotus asks.

## Watch app (Mac only)

`watch/PalaceWatch/` is SwiftUI + WidgetKit + App Intents with an XcodeGen
spec (`project.yml`). On 2026-12-11 Lotus built it on their Mac with
`xcodegen` + Xcode (zero errors, zero warnings) and ran it in the watchOS
simulator; steps are in `watch/PalaceWatch/README.md`. It cannot be built
or run in this Linux container: SwiftUI/WidgetKit don't exist on Linux, and
no Swift toolchain is reachable here (see Troubleshooting). Only
`watch/PalaceWatch/Shared/PalaceFeed.swift` (Foundation-only feed model)
could compile on Linux, given a toolchain.

## Gotchas

- **The Python validator stands in for the watch's Swift decoder.**
  `PalaceFeed.decoder` uses `.iso8601`, which rejects fractional seconds
  and dates without a zone. `is_iso()` in the CLI mirrors that, which is why
  it refuses any timestamp containing `.`. A hand-edited feed with
  `2026-12-15T16:00:00.000Z` passes the JSON schema but blanks the watch.
- **The 18 / 60 character limits are refusals, not warnings.** `add` with a
  long `--name` exits 1 and saves nothing; `add` without `--name` uses
  `id.title()`, so a long id fails the same way.
- **Duplicate reminder ids skip numbers.** A second `remind launch "Call the printer"`
  gets id `call-the-printer-3`, not `-2`: the suffix is the count of *all*
  reminders on the build (the sample already has one). Read the id from the
  `Reminder id:` line, never guess it.
- **`init --file` into a missing directory crashes** with a
  `FileNotFoundError` traceback (it copies the sample before `save()` would
  create the folder). `mktemp -d` the folder first.
- **`init` keeps the sample's builds and `updatedAt` stamps**; it only flips
  `sample` to false and refreshes `generatedAt`.
- **Bad `--status`/`--lane` exit 2** (argparse), every other refusal exits 1.

## Troubleshooting

| Symptom | Fix |
|---|---|
| `... does not exist. Run: python3 tools/palace_feed.py init` | No live feed yet. Run `init`, or pass `--file` to a scratch path. |
| `already exists.` on `init` | Intended; `init` never overwrites. Use a new `--file` path. |
| `FileNotFoundError` traceback on `init` | The `--file` folder does not exist. Create it first. |
| `docker pull swift:6.0-noble` → `429 Too Many Requests` | Docker Hub rate-limits this container's shared IP. `public.ecr.aws/docker/library/swift` resolves but its layers come from a CloudFront host the network policy blocks, and `download.swift.org` is not allowed either. A Swift check of `PalaceFeed.swift` needs one of those hosts allowed. |
| `dockerd` not running (`/var/run/docker.sock: no such file`) | `(dockerd >/tmp/dockerd.log 2>&1 &)` as root, then wait about 6 seconds. |
