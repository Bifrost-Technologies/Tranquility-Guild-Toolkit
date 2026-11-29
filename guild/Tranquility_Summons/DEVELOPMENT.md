# Tranquility_Summons — development must read

Updated 2026-11-21. This is an engineering handoff, not proof of native acceptance.

Zone-aware party rituals require a physical secure button click per summon. Native class/spell/helpers/reagents and zone evidence are prerequisites; unknown zones are skipped. Stop chain in combat, preserve spell/cast ownership and post-ritual delay. Do not reparent the secure button or its protected ancestor into the dashboard. Do not convert this module into public Uber admin or automatic ritual casting. Native checks must cover combat entry, cancellation, zone changes, skipped recipients and an actual ritual.

## Manifest snapshot (2026-11-21)

Primary: Tranquility_Summons.toc; compare Tranquility_Summons_Camelot.toc. Header values and file lists below are a source snapshot; the current TOC wins after a later change.

```text
## Interface: 16001
## Version: 1.0.0-beta.15
## Dependencies: Tranquility
```

Runtime load order:

- Summons.lua

## Development rules

Read this guide and the TOC before editing. Treat declared load order, saved-data structure, public/private boundaries and native API restrictions as contracts. Preserve explicit user settings; validate malformed saved data without wiping unrelated history. Never decode secret values or treat unavailable data as success. Do not register restricted raw combat-log events through pcall. Ordinary dashboards must remain closeable in combat; protected descendants stay in separate windows.

An input send, announcement, queued request or local receipt is not proof of native delivery, acceptance or completion. State claims must match their evidence. Bound peer caches, incoming payloads, work queues and retry loops; retain cancellation/request identity for asynchronous work. Add a regression check for a real failure, not a test that merely repeats the implementation.

Source changes are local until explicitly approved for GitHub/CurseForge publication. Keep install ZIPs manifest-driven, verify contents/CRC/hash and compare both client TOCs. Never package private companions or the whole checkout into a public release. Native gameplay and independent-client validation remain separate from offline simulations.

When learning a failure or changing behavior, update this guide with environment, symptom, evidence, fix, affected symbols/tests and remaining validation. User instructions supersede historical design notes.

## Stable push releases — 2026-11-22 (supersedes tag-only guidance)

Owner requests stable public releases on default-branch pushes. Plain X.Y.Z TOC versions now produce CurseForge release and GitHub non-prerelease/latest downloads on default-branch pushes as well as matching version tags. Explicit beta/alpha versions retain their prerelease channels. Feature branches only build artifacts; existing publication gates remain. Branch ZIP/tag labels retain commit hashes to distinguish pushes. Increment the TOC version for subsequent user-facing updates. Both client TOCs must match. Local edits do not publish/promote old remote files; no push/upload was performed. Moderation, compatible game-version metadata and addon-manager matching still affect update availability. Stable channel classification is not proof that pending native acceptance checks passed.

## Private summon orders / trade receipts — 2026-11-27, 1.0.7

Owner requested numbered summon orders, party/raid status updates and a list of all their summons, then explicitly made the history/payment list private and requested timestamps/payment recording. Orders.lua loads after Summons.lua. Both Summons TOCs declare SavedVariablesPerCharacter: TranquilitySummonLedgerDB. The ledger stores numbered orders, attempt timestamps, native ritual-success timestamps, status and separate confirmed trade receipts. Existing orders/payments are retained with no automatic pruning, per owner request for all records; disk size grows with history. It cannot recover summons that happened before tracking was installed/loaded. No external transmission of the ledger, timestamps or payments.

/tqsummonlog, /tranq summonlog or Private summon history opens a separate ordinary, combat-closeable window with ten-record pages for Summons and Trades/payments. The secure ritual panel is never reparented into the ledger/dashboard. Times are local date/time and explicitly labelled Queued/Requested/Ritual cast; a cast-success event is not evidence the recipient accepted or arrived. Unknown timestamps remain unknown. Reloads retain all history and mark old queued/in-progress work as not resumed/unconfirmed, without resuming casts or replaying chat. No new secure automation: one physical click per native ritual remains required.

Starting a chain assigns IDs to eligible candidates, without sending chat just for list preparation. Native player spell 698 SENT/START/channel/success/failure/interruption events track both chain and manual casts even when the secure window has never been opened. Cast GUID owns each attempt; native duplicate terminal events do not add duplicate records. Queue skips/cancellation persist; changed eligibility does not create successful delivery. Existing S.SpellEvent now validates cast ownership and does not count failed/interrupted rituals as completed attempts. The native recipient is resolved from the SENT payload; unavailable recipients are recorded as unknown rather than assuming the current target.

Current order status text may go to PARTY or RAID (requested, ritual cast with arrival unconfirmed, failure). It never includes timestamps, trade amounts, payments or history lists. Chat can be switched off inside the private ledger; background scan/list preparation remains silent. A maximum twenty pending messages, two-second send spacing and current native GUID-membership/type snapshot prevent loops or sending queued text to a changed group. Delivery remains unconfirmed. Active cast correlation is bounded to thirty-two entries; terminal correlation lasts up to three minutes and expired unconfirmed attempts remain private history.

Payments: native trade partner plus offered copper amounts are captured only when both parties accept. Changed money/items, cancellation or missing/restricted values invalidate the snapshot. Only the native ERR_TRADE_COMPLETE UI/system message finalizes a receipt; TRADE_CLOSED alone never confirms it. Event ordering allows five seconds after close for confirmation, and duplicate UI/system completion events cannot duplicate the receipt. Incoming and outgoing copper are recorded separately with completion time. No merchant, mailbox/COD, balance-change inference or automatic price/paid/delivered assertion. A unique matching requested recipient in the preceding fifteen minutes gets an explicitly inferred order link; ambiguous/unmatched receipts remain unassigned. A trade to that player does not prove it was summon payment. The private order row shows linked received gold as trade received (inferred), or Payment not recorded; neither means paid/unpaid certainty.

Validation: summon-orders covers real order model/native payloads, private queue preparation, timestamps, duplicate ritual events, manual/outside-UI casts, failures, paced party/raid updates, chat privacy, trade close vs confirmed completion, changed/cancelled trades, duplicate receipts, inferred/ambiguous associations, persistence, group changes and cancellation. Guild optional-module and dashboard-combat suites remain required. Native ritual helpers/reagent flow, target payload availability, cast event ordering, trade event ordering, recipient acceptance and real multiplayer/chat remain pending. No compilation/simulation is native release acceptance.

Local testing install observed 2026-11-27: installer hash-verified 84 runtime files across 13 public addon folders at D:/World of Warcraft/_forever_/Interface/AddOns. Core/Summons 1.0.7; backup D:/World of Warcraft/_forever_/AddonBackups/tranquility-test-20261127-105658. SavedVariables were untouched. Receipt: owner-workspace dist/TRANQUILITY-TEST-INSTALL-RECEIPT.json. Eleven targeted offline suites passed, with summon-orders/guild/dashboard-combat repeated after the final recipient-identity change. No native ritual, trade, chat delivery or recipient arrival was exercised. No public publication occurred.

## Moved to Uber — 2026-11-27, 1.0.8 (supersedes 1.0.7 ledger)

Owner explicitly removed summon logging from the guild addon/toolkit and moved it into Uber 0.5.1. Orders.lua is removed from source/TOCs; the private history button and /tranq summonlog route no longer exist. The ordinary native ritual tool and cast-ownership/failure fixes remain. SavedVariablesPerCharacter: TranquilitySummonLedgerDB stays declared solely to preserve old history for Uber's idempotent PLAYER_LOGIN migration. This declaration does not collect, transmit, display or replay history. No saved history is deleted. No Titans toolkit files were changed. Regression uber-summon-log covers migration and absence of the old guild runtime; guild/combat dashboard checks remain passing. Native migration/chat/ritual acceptance remains pending.

Observed local removal install 2026-11-27: 83 public runtime files hash-verified across 13 folders, core/Summons 1.0.8. Installed Orders.lua is absent. Backup: D:/World of Warcraft/_forever_/AddonBackups/tranquility-test-20261127-111632. Existing SavedVariables preserved; Uber 0.5.1 installed alongside for migration at next login/reload. No native migration/gameplay verification or remote publication performed.
