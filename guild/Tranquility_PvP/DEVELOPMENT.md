# Tranquility_PvP — development must read

Updated 2026-11-21. This is an engineering handoff, not proof of native acceptance.

Observed guild scouting, short-lived heatmaps and danger alerts. PvP.lua is state/transport, Alerts.lua thresholds/alerts, Interface.lua presentation. Preserve freshness/TTL, native sender identity, bounded contacts and exposed nameplate/map data. Unknown positions are not coordinates; unseen players cannot be inferred. Keep manual observations distinct from peer reports and avoid unbounded alarm/message loops. Tests include defense and guild module configurations; native map/nameplate checks remain necessary.

## Manifest snapshot (2026-11-21)

Primary: Tranquility_PvP.toc; compare Tranquility_PvP_Camelot.toc. Header values and file lists below are a source snapshot; the current TOC wins after a later change.

```text
## Interface: 16001
## Version: 1.0.0-beta.15
## Dependencies: Tranquility
```

Runtime load order:

- PvP.lua
- Alerts.lua
- Interface.lua

## Development rules

Read this guide and the TOC before editing. Treat declared load order, saved-data structure, public/private boundaries and native API restrictions as contracts. Preserve explicit user settings; validate malformed saved data without wiping unrelated history. Never decode secret values or treat unavailable data as success. Do not register restricted raw combat-log events through pcall. Ordinary dashboards must remain closeable in combat; protected descendants stay in separate windows.

An input send, announcement, queued request or local receipt is not proof of native delivery, acceptance or completion. State claims must match their evidence. Bound peer caches, incoming payloads, work queues and retry loops; retain cancellation/request identity for asynchronous work. Add a regression check for a real failure, not a test that merely repeats the implementation.

Source changes are local until explicitly approved for GitHub/CurseForge publication. Keep install ZIPs manifest-driven, verify contents/CRC/hash and compare both client TOCs. Never package private companions or the whole checkout into a public release. Native gameplay and independent-client validation remain separate from offline simulations.

When learning a failure or changing behavior, update this guide with environment, symptom, evidence, fix, affected symbols/tests and remaining validation. User instructions supersede historical design notes.

## Stable push releases — 2026-11-22 (supersedes tag-only guidance)

Owner requests stable public releases on default-branch pushes. Plain X.Y.Z TOC versions now produce CurseForge release and GitHub non-prerelease/latest downloads on default-branch pushes as well as matching version tags. Explicit beta/alpha versions retain their prerelease channels. Feature branches only build artifacts; existing publication gates remain. Branch ZIP/tag labels retain commit hashes to distinguish pushes. Increment the TOC version for subsequent user-facing updates. Both client TOCs must match. Local edits do not publish/promote old remote files; no push/upload was performed. Moderation, compatible game-version metadata and addon-manager matching still affect update availability. Stable channel classification is not proof that pending native acceptance checks passed.

## Movable local radar — 1.0.6

Owner requested a separate minimap-style panel that can be moved. Radar.lua loads after Interface.lua in both PvP TOCs; /tqradar, /tranq radar or Open movable radar on the PvP Radar page opens it. The compact 248x318 UIParent window stays outside dashboard reparenting and contains no secure controls. Drag its title, use Lock/Unlock, X or Escape. Position is stored as normalized screen center and restored/clamped on reopen/reload; locked state, range and explicit visibility are stored in TranquilityDB.defense.radar. Missing/malformed position/range data falls back to defaults without wiping other settings. An explicitly open panel reopens on login for an allowed member.

The north-up 200px circular radar has a player-centered cyan +, compass/grid and 50/100/200/500-yard range button. Hostile players use red P glyphs; hostile mobs use amber M glyphs. Tooltips identify each local contact. This local panel is independent of guild scouting/sharing switches and changes neither consent nor the existing TQDEF1 player-report protocol. Opening it does not start guild sharing, chat messages, alarms or sound. It does not change native minimap/nameplate CVars. Closing it stops its collector; existing separately enabled guild scouting remains controlled by its own switch.

Each visible half-second pass checks at most eighty exposed nameplates plus target/focus/mouseover, deduplicates public GUID/unit identity and caps eighty local contacts/pooled symbols. Only visible, existing, attackable native units with known player/NPC classification are counted. Per-unit failures are skipped. Map position/calibration/scale are sampled once per pass using existing reviewed PvP helpers. Relative coordinates are plotted only from exposed native positions with validated world/map alignment; unknown or uncalibrated positions are counted as no position, never put at the player's center. Out-of-range observations are counted separately rather than clamped to a misleading edge point. No guild scout approximations are plotted as exact targets. Position-unavailable dungeon clients may expose contacts without bearings. Panel collection does no work while hidden; faults are contained locally without global error suppression or a session-wide failure latch.

D.Stop clears local radar symbols; map/scouting transitions retain an explicitly open window, while access loss hides it. Ordinary X/Escape remains available in combat. No changes to private EnemyRadar, movement helpers or protected game frames. Core/PvP TOCs use 1.0.6. Native drag/reload/screen-scale/combat X/Escape, real coordinate alignment, dungeon nameplate restrictions and visible-panel FPS/CPU still need in-game checks; offline mocks do not prove them.

Regression floating-radar uses real PvP calibration/transport fixtures and checks separate UIParent ownership, player/mob glyphs, identity deduplication, title dragging, normalized position persistence, lock/range controls, reopening, missing native coordinates, no invented center/edge markers, hidden-view collection cost, half-second pacing and access revocation. Defense/guild tests remain required. No local install or public publication performed.
