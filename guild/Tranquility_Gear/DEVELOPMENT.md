# Tranquility_Gear — development must read

Updated 2026-11-21. This is an engineering handoff, not proof of native acceptance.

Manual native inspection and local snapshots of rarity score/item level. See the 2026-11-26 section for the owner-requested automatic party extension, which supersedes the older manual-only startup policy. A score is not a server-certified performance measure. Preserve inspect throttles, target/GUID ownership and late-response rejection; unknown slots stay incomplete. Do not automatically inspect everyone on login or treat missing gear as zero-quality evidence. Validate target changes during inspect and partial item information.

## Manifest snapshot (2026-11-21)

Primary: Tranquility_Gear.toc; compare Tranquility_Gear_Camelot.toc. Header values and file lists below are a source snapshot; the current TOC wins after a later change.

```text
## Interface: 16001
## Version: 1.0.0-beta.15
## Dependencies: Tranquility
```

Runtime load order:

- Gear.lua

## Development rules

Read this guide and the TOC before editing. Treat declared load order, saved-data structure, public/private boundaries and native API restrictions as contracts. Preserve explicit user settings; validate malformed saved data without wiping unrelated history. Never decode secret values or treat unavailable data as success. Do not register restricted raw combat-log events through pcall. Ordinary dashboards must remain closeable in combat; protected descendants stay in separate windows.

An input send, announcement, queued request or local receipt is not proof of native delivery, acceptance or completion. State claims must match their evidence. Bound peer caches, incoming payloads, work queues and retry loops; retain cancellation/request identity for asynchronous work. Add a regression check for a real failure, not a test that merely repeats the implementation.

Source changes are local until explicitly approved for GitHub/CurseForge publication. Keep install ZIPs manifest-driven, verify contents/CRC/hash and compare both client TOCs. Never package private companions or the whole checkout into a public release. Native gameplay and independent-client validation remain separate from offline simulations.

When learning a failure or changing behavior, update this guide with environment, symptom, evidence, fix, affected symbols/tests and remaining validation. User instructions supersede historical design notes.

## Stable push releases — 2026-11-22 (supersedes tag-only guidance)

Owner requests stable public releases on default-branch pushes. Plain X.Y.Z TOC versions now produce CurseForge release and GitHub non-prerelease/latest downloads on default-branch pushes as well as matching version tags. Explicit beta/alpha versions retain their prerelease channels. Feature branches only build artifacts; existing publication gates remain. Branch ZIP/tag labels retain commit hashes to distinguish pushes. Increment the TOC version for subsequent user-facing updates. Both client TOCs must match. Local edits do not publish/promote old remote files; no push/upload was performed. Moderation, compatible game-version metadata and addon-manager matching still affect update availability. Stable channel classification is not proof that pending native acceptance checks passed.

## Nearby party inspection — 2026-11-26, 1.0.3

Owner explicitly requested automatic inspection of nearby party members, three scans and compact ilvl labels. This supersedes the earlier manual-only policy for the current party, including after login; it does not enable general nearby-player, guild-roster or raid-wide inspection. PartyInspect.lua loads after Gear.lua in both TOCs. Core and Gear version 1.0.3; no new saved data, external helper, addon transport or whispers.

Four party tokens are checked on a half-second maintenance tick. CanInspect, CheckInteractDistance(unit,1), connected/existing unit and native GUID must all be publicly available and positive. Combat, guild access loss, raid groups and an open native InspectFrame prevent new requests. Existing manual target requests have priority. Manual and automatic paths share Gear.pending, pendingUnit and lastRequest: one outstanding request, at least five seconds between sends. Automatic requests time out after 12 seconds, rotate fairly, cap at nine attempts per member/cycle, then wait 60 seconds. Native failures stay silent and do not disable other members. No global error handler changes or restricted-API bypass. Other addons can still contend for the client's shared inspect buffer; independent interoperability testing is pending.

INSPECT_READY must match both pending GUID and current request unit GUID; range/access/combat are checked again for automatic reads. Three consecutive complete identical item-link/item-level signatures are required before publishing. Unknown/restricted slots and all-empty equipment never count; gear changes restart agreement. Existing score conventions remain: empty slots contribute zero and two-handed weapons cover an empty off-hand. The average uses the existing 17 Classic equipment slots (including ranged), not a claim of a server-certified item level or skill rating. Three matching native readings increase consistency, but cannot prove a nil slot is truly empty on every client.

Confirmed results are cached in memory, refreshed after 120 seconds and hidden after 300 seconds without renewed confirmation. An unchanged old confirmed value may remain visible while the next triple is collected; detecting a changed signature hides it until reconfirmed. Party departure/GUID reuse discards automatic state; list records remain session snapshots. Clear session cancels/restarts automatic state. ClearInspectPlayer is used only for our automatic request when the native inspect window is not open; native inspection is never cleared to force auto inspection.

Compact cyan ilvl X labels use separate mouse-transparent UIParent frames anchored next to available native standard/compact party names and friendly nameplate names. Native names are not rewritten and no secure attributes are modified. Frame creation/anchoring waits until out of combat; existing labels can update or hide. Forbidden/unavailable frames are skipped. Custom party frames, disabled friendly nameplates and client-restricted friendly dungeon nameplates may have no compatible anchor. No claim that those restrictions can be bypassed.

Regression: owner workspace party-inspect exercises the real Gear.lua reader and PartyInspect.lua state machine: triple matching, changed equipment, incomplete reads, foreign/late GUIDs, slot reuse, manual ownership, range/secret range, disconnected units, combat/native-window priority, timeout recovery, refresh caching and party/nameplate labels. Existing guild optional-module checks also pass. Native client inspect delivery/throttle, friendly dungeon nameplate access, party/compact frame layouts, real empty-slot behavior and FPS/CPU remain acceptance work; offline checks are not release readiness. No install, push or upload performed.

## Full-group broadcast — 1.0.4 (supersedes party-only scope)

Owner requested an optional party/raid broadcast once the whole group is verified and idle. Gear's Broadcast group ilvls button enables only when every current native group slot has a connected, uniquely identified member with an unexpired triple-confirmed record, no partial rescan, no due recheck, and no pending manual/automatic inspect. Self is included through the same Snapshot reader sampled locally three times; never NotifyInspect(player). Raid groups now use up to forty native raid tokens, sharing the existing global five-second pacing, range/combat checks, bounded retries and GUID ownership. Standard party/friendly-nameplate label compatibility is unchanged; this does not add custom raid-frame labels.

Once every member completes, all rechecks wait 120 seconds from group completion, giving large raids a common idle window rather than immediately restarting early members. Five-minute confirmation expiry still applies. An active explicit broadcast temporarily defers new automatic scans. Manual inspect remains independent and invalidates report readiness while pending. No automatic announcement occurs on completion.

Clicking captures current native GUID membership and chooses PARTY or RAID at that moment. Named ilvl entries are sorted and packed at entry boundaries into lines no longer than 240 bytes. One line is attempted per 1.5 seconds, with a 15-second minimum between broadcast starts and a single bounded queue. Before every send, full readiness, GUID membership and channel are checked again; membership/type changes, expiry, inspection or failed sending cancel remaining lines. No stale list rows or incomplete/manual-only records are substituted. Names reject control/formatting characters. A send attempt is not confirmation of chat delivery. The button runs only on explicit clicks; background scanning remains silent.

Regression group-ilvl-report covers full group including self, three scans, no auto-chat, party/raid conversion, actual native raid inspection, manual/partial/stale guards, unsafe names, long forty-member reports, byte limits, pacing, repeat-click cooldown and roster-change cancellation. It also simulates a full forty-member scan batch and its shared idle/report window. Existing party-inspect and guild suites remain required. Native chat delivery/throttling, inspect contention, large-raid completion time and client labels/performance remain unverified. Source/TOCs 1.0.4; no install or publication performed.
