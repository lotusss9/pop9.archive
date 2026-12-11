#!/usr/bin/env bash
# Drive tools/palace_feed.py end to end against a throwaway feed and check
# every result. Never touches feed/palace-feed.json (the live feed).
#
#   bash .claude/skills/run-palace-watch/smoke.sh            # run from the repo root
#   KEEP=1 bash .claude/skills/run-palace-watch/smoke.sh     # keep the temp feed and print its path
#   SCHEMA_PY=/path/to/python bash ...                       # also check against the JSON schema
#                                                            # (that python needs `jsonschema`)
set -u
cd "$(git rev-parse --show-toplevel)"
T=$(mktemp -d); F="$T/feed.json"
P=(python3 tools/palace_feed.py --file "$F")
pass=0; fail=0

# expect <exit-code> <grep-pattern-or-empty> -- <args...>
expect() {
  local want=$1 pat=$2; shift 3
  local out rc
  out=$("${P[@]}" "$@" 2>&1); rc=$?
  if [[ $rc == "$want" && ( -z $pat || $out == *"$pat"* ) ]]; then
    pass=$((pass+1)); printf 'ok   %-60s\n' "$*"
  else
    fail=$((fail+1)); printf 'FAIL %-60s rc=%s want=%s\n%s\n' "$*" "$rc" "$want" "$out"
  fi
}

# Happy path: the flow a build (or a Claude thread) runs to report status.
expect 0 "Created"              -- init
expect 1 "already exists"       -- init
expect 0 "OK: 6 builds"         -- validate
expect 0 "Saved"                -- set atelier --status active --next "Order buffing motor" --progress 0.55
expect 0 "Saved"                -- add film --name Film --lane creative --symbol video.fill --next "Shoot bench B-roll"
expect 0 "Reminder id: call-the-printer" -- remind launch "Call the printer" --at 2026-12-15T16:00
expect 0 "Saved"                -- unremind launch call-the-printer
expect 0 "Saved"                -- set film --due 2026-12-20
expect 0 "Saved"                -- set film --due none
expect 0 "Saved"                -- focus "Ship the Launch Quest"
expect 0 "atelier      active    55%  Order buffing motor" -- list
expect 0 "Saved"                -- remove film
expect 0 "OK: 6 builds"         -- validate

# Guard rails: each must refuse and leave the file unchanged.
expect 1 "already exists"       -- add launch
expect 1 "cut off on the watch" -- add longname --name "A very long build name here"
expect 1 "between 0 and 1"      -- set codex --progress 1.5
expect 1 "No build 'ghost'"     -- set ghost --status done
expect 2 "invalid choice"       -- set codex --status nope
expect 1 "Not a date"           -- remind codex x --at tomorrow
expect 1 "No reminder"          -- unremind codex nope

# The file the watch would fetch.
echo "--- feed after the run ---"
"${P[@]}" list

if [[ -n ${SCHEMA_PY:-} ]]; then
  if "$SCHEMA_PY" -I - "$F" <<'PY'
import json, sys, jsonschema
schema = json.load(open("feed/palace-feed.schema.json"))
jsonschema.validate(json.load(open(sys.argv[1])), schema, format_checker=jsonschema.FormatChecker())
PY
  then pass=$((pass+1)); echo "ok   JSON schema"; else fail=$((fail+1)); echo "FAIL JSON schema"; fi
fi

echo "--- $pass passed, $fail failed ---"
if [[ -n ${KEEP:-} ]]; then echo "feed kept at $F"; else rm -rf "$T"; fi
[[ $fail == 0 ]]
