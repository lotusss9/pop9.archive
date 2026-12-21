# Palace Watch

An Apple Watch app and set of complications that keep Lotus informed about every
POP9 / Palace of Psychedelia build: status, progress, next move, reminders and a
reflection prompt. Brief: [docs/palace-watch-BRIEF.md](../../docs/palace-watch-BRIEF.md).

## What's on the wrist

| Widget | Shows | Families |
|---|---|---|
| **Palace Pulse** | Active / blocked / waiting counts and the most urgent next move | rectangular, circular, inline, corner |
| **Palace Build** | One build you pick: status, progress ring, next move | rectangular, circular, inline, corner |
| **Next Reminder** | Soonest upcoming reminder across all builds | rectangular, circular, inline, corner |

All three work on watch faces and in the Smart Stack. Blocked or due-soon builds
rise up the Smart Stack on their own. Tapping a complication opens that build.
Colours follow Lotus's legend: 💚 creative · 💙 business · 💛 planning ·
◻️ maintenance · 🩶 learning · ❤️ urgent (any blocked build turns red).

The app: **Pulse** (builds, most urgent first) → **Build detail** → **Settings**
(feed URL, reminder alerts). Reminders in the feed become watch notifications.

## Build it on your Mac (about 10 minutes)

Needs Xcode 15 or newer and a watch on watchOS 10 or newer.

```sh
brew install xcodegen          # once
git clone https://github.com/lotusss9/pop9.archive && cd pop9.archive
git checkout claude/project-thread-41kehk   # until the PR is merged
cd watch/PalaceWatch
xcodegen                       # writes PalaceWatch.xcodeproj
open PalaceWatch.xcodeproj
```

1. Select the **Palace** target → *Signing & Capabilities* → pick your Team.
   Do the same for **PalaceWidgets**. If the bundle id `art.pop9.palacewatch` is
   taken, change the prefix in `project.yml` and the App Group in `Config/*.entitlements`
   and `Shared/FeedStore.swift`, then run `xcodegen` again.
2. Pick an Apple Watch simulator (or your paired watch) and press Run.
   It opens with sample data from `feed/palace-feed.sample.json`.
3. Add complications: long-press the watch face → Edit → Complications →
   **Palace**. Scroll up from the face for the Smart Stack and add Palace widgets there.

If signing complains about the App Group (free Apple accounts sometimes do), delete
the App Groups capability from both targets. Everything still works: the widgets
fetch the feed themselves.

## Feed your builds into it

The watch reads one JSON file over HTTPS. Each build (or a Claude thread working on
it) updates its entry; the watch picks changes up within about 30 minutes, or at once
when you open the app.

This repo is public, so keep the live feed somewhere private. A **secret Gist** is easiest:

```sh
python3 tools/palace_feed.py init          # creates feed/palace-feed.json (git-ignored)
python3 tools/palace_feed.py list
python3 tools/palace_feed.py set atelier --status active --next "Order buffing motor" --progress 0.55
python3 tools/palace_feed.py remind launch "Review roadmap" --at 2026-12-15T16:00
python3 tools/palace_feed.py add film --name Film --lane creative --symbol video.fill --next "Shoot bench B-roll"

gh gist create feed/palace-feed.json        # once; note the gist id (keep it secret)
gh gist edit <gist-id> feed/palace-feed.json   # after each change
```

Then on the watch: **Palace → Feed & reminders → Feed URL** →
`https://gist.githubusercontent.com/<you>/<gist-id>/raw/palace-feed.json` → Save.
Or paste it into `PalaceConfig.defaultFeedURL` in `Shared/FeedStore.swift` before
building (only if you never push that change to this public repo).

Feed fields are documented in `feed/palace-feed.schema.json`. Keep `name` under 18
characters and `nextMove` under 60 so they fit on a complication. `symbol` is any
[SF Symbol](https://developer.apple.com/sf-symbols/) name.

## Default builds

Picked from the Palace inventory as the live executive fronts: Launch Quest (💙),
Atelier / studio (💛, currently blocked on the finishing-station gap), Codex (💚),
Sound tools (💚), Quantum Quest (🩶), Design System (◻️). Add, remove or rename
freely in the feed; no rebuild needed.

## Layout

```
watch/PalaceWatch/
  project.yml        XcodeGen spec (two targets: Palace app + PalaceWidgets extension)
  Shared/            feed model, fetch + cache, colours (in both targets)
  App/               SwiftUI watch app
  Widgets/           WidgetKit complications + build picker intent
  Config/            Info.plist fragments and entitlements
  Resources/         app icon (Lo Shu dots) and accent colour
feed/                sample feed + JSON schema
tools/palace_feed.py feed editor and validator (Python 3, no dependencies)
```

## Not yet verified

This was written without a Mac, so it has not been compiled. Expect at most a small
fix or two on first build; the Swift sticks to standard watchOS 10 SwiftUI,
WidgetKit and App Intents APIs.
