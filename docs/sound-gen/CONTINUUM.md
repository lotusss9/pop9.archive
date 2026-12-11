# Sound Gen · Continuum

The living summary of what Sound Gen is for, what must never be cut, and where it goes next. Update it whenever a build lands. Newest decisions at the top of each section.

- **Live builds:** [Sound Gen · Lean](https://claude.ai/artifact/SxjrJuVcuYHS6jx7Xqrerm) (current) · [Sound Gen Sandbox](https://claude.ai/artifact/KNVV9BiwgtLPe76UCrpYsq) (original, untouched)
- **Source:** [`tools/sound-gen/sound-gen-lean.html`](../../tools/sound-gen/sound-gen-lean.html)
- **Siblings:** Track Avatar.amxd (Max for Live, `~/Music/TrackAvatar`, built by Python scripts) · the JUCE WebView plugin host the page already detects

## North star

A studio companion that hears a song once and hands back the one move that matters, in your taste's terms, then carries that knowledge into Live without retyping anything.

## Objectives

1. **Concise over complete.** A glance layer (tiles + one next move) always comes before detail. Detail folds behind tabs.
2. **Taste-aware.** Every reading is compared against your starred songs and the traits you picked.
3. **One brain, many bodies.** The same analyzer runs in the browser, the desktop app and the DAW plugin. Companions talk through one packet format, `soundgen.sync/1`.
4. **Earned light.** Glow means something: bloom = chosen, ping = look here, flash = just saved, breathe = alive (Lightfield feedback grammar). Every effect has a calm path.
5. **Self-pruning.** The Log Legend counts what you actually use and flags anything untouched after 5 sessions as a fold candidate.

## Must-keep functions

| Function | Why it stays |
|---|---|
| Worker analyzer (LUFS, LRA, true peak, clip runs, ⅓-oct spectrum, tilt, cutoff, tuning, key, sub note, band widths, vocal band, tempo) | The engine. Pure JS, runs anywhere. Never fork it per host. |
| Spectrogram + up to 9 key moments with advice | Fastest route from "something's off" to the exact second. |
| Vocal and master chain inference with measured / inferred / guess labels | The actionable output. Honesty labels stay. |
| Taste profile, match score, ★ favourites with trait picks and tiers | What makes it yours, not a generic meter. |
| Bars → daily mantra | Songwriting thread through a mix tool; cheap to keep. |
| Host bridge (web / desktop / plugin capture) | Lets one page be three products. |
| XP, ranks, badges | Kept, but folded into one Progress panel. |
| Sync packet (`soundgen.sync/1`) | New. The contract every companion reads. |

## What the Lean build changed (v1, 2026-12-11)

- **Merged:** toast + log + legend + sync prompts → one floating **Log Legend** orb. Quests + badges + "what you value" → one **Progress** fold. Mantra panel → one-line ticker in the top bar. Confidence legend → Log Legend's Key tab.
- **Added:** hideable **navigator** (☰ or `[`), **analytics dock** (glance tiles, Next move, tabs 1–4), **guided play** tour, **utility supervisor**, **sync packet** button, calm-motion switch.
- **Cut:** charts drawing when hidden (only the open tab draws), full re-render on resize, repeated explanatory copy.
- **Kept verbatim:** analyzer, seeds, chain logic, achievements, spectrogram, favourites dialog. Same storage key, so existing data loads.

## Sync points the Log Legend raises

| Point | Side | State |
|---|---|---|
| Moments → Live locators | Patch | open |
| One spectrogram colour ramp (ink → violet → amber) | Both | open |
| One capture path (plugin vs M4L) | Both | open |
| Key, tuning, tempo hand-off | Patch | open |
| Tint Track Avatar by taste match | Patch | open |
| Chains as Live rack presets | Plugin | open |

## Companion devices (brainstorm)

Ranked by studio impact per effort. All speak `soundgen.sync/1`; the sidechain ones also pass audio or modulation.

1. **Track Avatar × Listen (exists).** Reads the packet: moments become locators, key/BPM print on the label, tint glow follows match score. *Effort: low.*
2. **Taste Meter (M4L audio effect on the master).** Live short-term loudness, tilt and low-end width vs your taste profile, as one breathing ring. Exports the same packet from a capture. *Effort: medium.*
3. **Moment Ducker (sidechain pair).** A sender on the vocal bus and a receiver on reverbs/pads: when Sound Gen marks a "Stereo opens" or "Harsh spike" moment, the receiver ducks or dips 3–5 kHz for that window. Uses the moment list, not guesswork. *Effort: medium.*
4. **Low-End Referee (sidechain pair).** Kick sender + 808 receiver. Compares their sub energy per beat and mono-folds below 120 Hz only when the low band goes wide, echoing the master chain's low-end rule. *Effort: medium.*
5. **Chain Builder.** Turns the inferred vocal/master chain into a Live rack with stock devices pre-dialled; confidence labels become macro names. *Effort: medium-high.*
6. **Mantra Scribe.** A clip-view text device that shows today's mantra bar and logs new bars you type in session back into Sound Gen. *Effort: low.*

## Open decisions

- Which capture engine wins: the JUCE plugin or the M4L device?
- Should the Lean build replace the Sandbox artifact once you've tried it?
- First companion to build (recommendation: Track Avatar packet reader, then Taste Meter).

## Taste notes (observed)

- Seeds: *Dreamin-4* (C♯ minor, 115 BPM, −9 LUFS, tuned +41¢, hot true peak) and *CHECK_4_ME* (D major, 134 BPM, −9.9 LUFS), both starred.
- Likes dark night-console UIs with earned glow, gamified progress, and concise, high-signal specs.
