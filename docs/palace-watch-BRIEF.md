# SYNAPSE brief: Palace Watch

## Decode
- **Confirmed:** an Apple Watch app that keeps Lotus informed through widgets fed by their different POP9 / Palace of Psychedelia builds.
- **Inferred:** the point is executive continuity, not analytics. A glance should answer "where is each build, what is my next move, what is waiting on me". Watch faces and the Smart Stack matter more than the app itself.
- **Inferred:** builds live in many places (claude.ai artifacts, Palacekey graphs, the studio, docs), so the watch cannot read them directly. It needs one small status feed that every build can write to.
- **Unknowns:** where the live feed should be hosted (this repo is public, so the live feed should not live here); which builds Lotus wants on the face first.

## Amplify (kept, by impact ÷ effort)
1. **One JSON feed, many widgets.** Any build, script or Claude thread updates `palace-feed.json`; the watch only reads it. Zero coupling to any single tool.
2. **Configurable "Build" complication.** One widget, pick which build it shows (Launch, Atelier, Codex...). Adding a build to the feed adds it to the watch with no code change.
3. **Lane colours from Lotus's own legend:** 💚 creative · 💙 business · 💛 planning · ◻️ maintenance · 🩶 learning · ❤️ urgent.
4. **Smart Stack relevance:** blocked or due-soon builds float up the stack on their own.
5. **Reminders on the wrist:** reminders in the feed become local watch notifications.
- Cut: an iPhone companion, accounts, a backend server, editing from the watch. All add weight before the glance loop is proven.

## Architect
- **watchOS 10+ standalone SwiftUI app** (`Palace`): Pulse list (builds sorted by urgency) → Build detail (status, progress, next move, reminders, reflection) → Settings (feed URL, refresh, notifications).
- **WidgetKit extension** with three widgets, all families (circular, rectangular, inline, corner):
  - **Palace Pulse**: counts by status plus the single most urgent next move.
  - **Build**: one chosen build (App Intent configuration, recommended per build).
  - **Next Reminder**: the soonest upcoming reminder across all builds.
- **Data:** `PalaceFeed { version, generatedAt, focus, builds[] }`, each build `{ id, name, component, lane, symbol, status, progress, nextMove, due, openLoops, reminders[], reflection, link, updatedAt }`. Schema in `feed/palace-feed.schema.json`.
- **Flow:** feed URL → app/widget fetch (30 min timeline) → cache in App Group → fall back to bundled sample. Deep links `palace://build/<id>` open the matching detail.
- **Privacy:** live feed belongs in a secret Gist or any private HTTPS URL, not this public repo.

## MVP slice (minimum lovable)
Six default builds, chosen from the inventory as the live executive fronts:
Palace Key Launch Quest (💙), Atelier Conductor / studio (💛), POP9 Codex (💚), Sound tools: Psycho Spec + Tastemaker (💚), Quantum Quest library (🩶), POP9 Design System (💚).
Runs in the simulator with sample data; switches to a live feed by pasting one URL.

## Acceptance criteria
- `xcodegen` + Xcode builds and runs on a watchOS 10+ simulator with no code edits.
- All three widgets appear in the face editor and Smart Stack, in every supported family.
- The Build widget can show any build in the feed; a new build added to the feed appears without rebuilding.
- `python3 tools/palace_feed.py set launch --status blocked --next "..."` updates the feed and validates it.
- With the feed URL unreachable, the watch still shows the last good data and says how old it is.

## Later
iPhone companion for editing; auto-publish from Claude threads; Palace design tokens from the POP9 design system; Live Activity for studio sessions.
