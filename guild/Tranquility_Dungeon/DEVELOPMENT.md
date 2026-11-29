# Tranquility_Dungeon — development must read

Updated 2026-11-21. This is an engineering handoff, not proof of native acceptance.

Dungeon.lua owns local dungeon pressure statistics and deliberate party broadcast; XPWarning owns observed party/target level warnings. Do not infer unseen enemies, authoritative DPS or guaranteed XP from local observations. Preserve the target realm's documented level-rule conditions and native data availability. No restricted raw combat-log registration. Validate party changes, instance transitions, missing target levels and manual broadcast.

## Manifest snapshot (2026-11-21)

Primary: Tranquility_Dungeon.toc; compare Tranquility_Dungeon_Camelot.toc. Header values and file lists below are a source snapshot; the current TOC wins after a later change.

```text
## Interface: 16001
## Version: 1.0.0-beta.15
## Dependencies: Tranquility
```

Runtime load order:

- Dungeon.lua
- XPWarning.lua

## Development rules

Read this guide and the TOC before editing. Treat declared load order, saved-data structure, public/private boundaries and native API restrictions as contracts. Preserve explicit user settings; validate malformed saved data without wiping unrelated history. Never decode secret values or treat unavailable data as success. Do not register restricted raw combat-log events through pcall. Ordinary dashboards must remain closeable in combat; protected descendants stay in separate windows.

An input send, announcement, queued request or local receipt is not proof of native delivery, acceptance or completion. State claims must match their evidence. Bound peer caches, incoming payloads, work queues and retry loops; retain cancellation/request identity for asynchronous work. Add a regression check for a real failure, not a test that merely repeats the implementation.

Source changes are local until explicitly approved for GitHub/CurseForge publication. Keep install ZIPs manifest-driven, verify contents/CRC/hash and compare both client TOCs. Never package private companions or the whole checkout into a public release. Native gameplay and independent-client validation remain separate from offline simulations.

When learning a failure or changing behavior, update this guide with environment, symptom, evidence, fix, affected symbols/tests and remaining validation. User instructions supersede historical design notes.

## Stable push releases — 2026-11-22 (supersedes tag-only guidance)

Owner requests stable public releases on default-branch pushes. Plain X.Y.Z TOC versions now produce CurseForge release and GitHub non-prerelease/latest downloads on default-branch pushes as well as matching version tags. Explicit beta/alpha versions retain their prerelease channels. Feature branches only build artifacts; existing publication gates remain. Branch ZIP/tag labels retain commit hashes to distinguish pushes. Increment the TOC version for subsequent user-facing updates. Both client TOCs must match. Local edits do not publish/promote old remote files; no push/upload was performed. Moderation, compatible game-version metadata and addon-manager matching still affect update availability. Stable channel classification is not proof that pending native acceptance checks passed.

## Once-per-visit level warning — 1.0.5

Owner requested that the too-high-level XP warning never repeat during a dungeon visit. Confirmed code cause: the old deduplication key included the high member and enemy levels, so a different enemy/member level could warn again after 120 seconds; roster/world-entry events also cleared the seen table. This is replaced by a single visit.warned flag, consumed before attempting chat so failures/reentrant events cannot retry. The existing observed-enemy >12 level-gap rule, scope, chat channel and explicit on/off controls are unchanged. Turning off/on, roster changes, target/nameplate changes and elapsed time do not rearm it.

Both Dungeon TOCs declare SavedVariablesPerCharacter: TranquilityXPWarningVisit. This constant-size record stores only instance map ID and warned flag; it survives reload/logout in the same dungeon. Known different dungeon IDs or confirmed non-party-instance/outside state reset the visit. Missing/secret instance information preserves suppression. Loading events suspend visit evaluation until PLAYER_ENTERING_WORLD, so temporary loading-time roster events cannot clear the saved flag. A same-map instance replacement without an observed outside transition cannot be distinguished; conservatively no repeat occurs. No contact/history data is modified.

An observed party/instance-chat message beginning with [Tranquility XP] also consumes this client's visit warning. This reduces duplicates from participating addons but is not synchronized election: simultaneous first warnings on separate clients can still race before either message arrives. A quoted tag in the middle of ordinary chat does not suppress warnings. Failed chat has at most one existing local fallback; no repeated retries.

Offline xp-warning now tests 21 assertions for changed levels/targets, repeated roster events, time passage, same-dungeon transitions, off/on, reload persistence/loading, actual exit/reentry, different map, received warning, quoted tag, failed send and unknown levels. Guild optional configurations and tranquility-controls also pass. Native dungeon transition/reload/chat and multiplayer race behavior remain unverified; no release-readiness claim. Core/Dungeon source version 1.0.5; no installation or publication performed.
