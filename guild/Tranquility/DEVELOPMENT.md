# Tranquility — development must read

Updated 2026-11-21. This is an engineering handoff, not proof of native acceptance.

## Scope and package ownership

Public modular guild toolkit: 12 guild folders plus legacy TranquilityLFG. release.json explicitly excludes Uber, FlightPathFinder, WorldNavigation, LookingForProfession and Tranquility_LFP. Keep standalone splash/download pages with copyable CurseForge links. Do not embed or start those standalone addons from the public dashboard.

Core namespaces/registration, Access/Vault, shared WHO, work/verification/contracts, settings and dashboard live in guild/Tranquility. Optional modules depend on core; disabled modules must not break startup. Consult the per-module DEVELOPMENT.md before changes.

Protected descendants must be detected BEFORE dashboard reparenting. Keep secure panels separate; ordinary pages can navigate/close in combat. Construction of secure Summons waits for an allowed context. A blanket combat UI lock was a confirmed bad design and must not return.

WorkBoard claims/submissions require actual queue acceptance before showing a pending/sent receipt. Authority and verification use native sender identity; a claimed payload owner is not authentication. Validate saved work/security containers. Preserve bounded queues, request IDs, cancellation and explicit user intent. Do not expose private recruitment/combat automation through a public module.

## Validation

Test every optional-module configuration, shared broker ownership, guild/security/vault/defense/work/control suites, queue saturation, malformed settings and protected descendant isolation. Inspect ZIP top-level folders; source-only stale standalone folders must not leak through packaging. Native combat X/Escape, secure summons, mailbox/network and actual API availability remain separate acceptance checks.

## Manifest snapshot (2026-11-21)

Primary: Tranquility.toc; compare Tranquility_Camelot.toc. Header values and file lists below are a source snapshot; the current TOC wins after a later change.

```text
## Interface: 16001
## Version: 1.0.0-beta.15
## OptionalDeps: Uber, FlightPathFinder
## SavedVariables: TranquilityDB
```

Runtime load order:

- Access.lua
- Vault.lua
- Core.lua
- UI.lua
- EnemyMarkers.lua
- QuickControls.lua
- RecruitData.lua
- Settings.lua
- Who.lua
- WorkBoard.lua
- Verification.lua
- WorkUI.lua
- Contracts.lua
- ContractUI.lua
- Dashboard.lua
- DashboardIntegration.lua

## Development rules

Read this guide and the TOC before editing. Treat declared load order, saved-data structure, public/private boundaries and native API restrictions as contracts. Preserve explicit user settings; validate malformed saved data without wiping unrelated history. Never decode secret values or treat unavailable data as success. Do not register restricted raw combat-log events through pcall. Ordinary dashboards must remain closeable in combat; protected descendants stay in separate windows.

An input send, announcement, queued request or local receipt is not proof of native delivery, acceptance or completion. State claims must match their evidence. Bound peer caches, incoming payloads, work queues and retry loops; retain cancellation/request identity for asynchronous work. Add a regression check for a real failure, not a test that merely repeats the implementation.

Source changes are local until explicitly approved for GitHub/CurseForge publication. Keep install ZIPs manifest-driven, verify contents/CRC/hash and compare both client TOCs. Never package private companions or the whole checkout into a public release. Native gameplay and independent-client validation remain separate from offline simulations.

When learning a failure or changing behavior, update this guide with environment, symptom, evidence, fix, affected symbols/tests and remaining validation. User instructions supersede historical design notes.

## Stable push releases — 2026-11-22 (supersedes tag-only guidance)

Owner requests stable public releases on default-branch pushes. Plain X.Y.Z TOC versions now produce CurseForge release and GitHub non-prerelease/latest downloads on default-branch pushes as well as matching version tags. Explicit beta/alpha versions retain their prerelease channels. Feature branches only build artifacts; existing publication gates remain. Branch ZIP/tag labels retain commit hashes to distinguish pushes. Increment the TOC version for subsequent user-facing updates. Both client TOCs must match. Local edits do not publish/promote old remote files; no push/upload was performed. Moderation, compatible game-version metadata and addon-manager matching still affect update availability. Stable channel classification is not proof that pending native acceptance checks passed.

## Automatic worldwide guild map — 2026-11-25

GuildMap.lua loads in core in both TOCs (core version 1.0.1). Owner explicitly requested automatic sharing without opt-in; disabling the addon stops sharing. /tranq map and the Guild map dashboard disclose this. TQPOS1 v1 sends map ID and normalized coordinates (1/100000 resolution) every five seconds over GUILD. Identity comes exclusively from the native sender checked against the current guild roster. All guild ranks participate. Reports expire after 20 seconds, accept at most one update per sender/second and cap at 2,000 peers/pins. Membership loss removes reports. Malformed, oversized, non-guild and unknown-sender packets are discarded. No WHO, external bridge or saved movement history.

Native position sampling does not change the selected map. Source-map pins and native world-position conversions support zone/continent browsing where available. Missing/restricted values stay unknown. Recent self-reported coordinates do not confirm a matching layer, physical presence or delivery. The paged worldwide list (15 members/page) and pin tooltips show report age. Seven offline suites passed: guild-map, guild (24 optional module configurations), security, vault, tranquility-controls, dashboard-combat and defense.

Regression: owner-workspace tests/guild-map.lua covers identity, bounds, expiry, projection and guild departure. Native independent-client delivery, alignment/zoom, cross-continent/floor coverage, layering and large-guild traffic remain unverified. Offline checks are not release acceptance. No remote publication authorized.

## Quiet tracking and bounded work — 2026-11-26

Owner requested silent tracking with minimal performance impact. GuildMap emits no chat, sound, notification or popup in passive operation. Tracker callbacks (including its explicit UI and tooltip callbacks) contain their own failures with pcall, pause this feature for the session and hide its pins; reload retries. A short status remains available inside the explicitly opened Guild map page. No global error handler changes, Blizzard warning suppression or retries of restricted APIs. Other addons' errors remain visible. Event registration failures are contained.

Confirmed code defect: GetTime produces fractional report ages, which integer string formatting can reject on newer Lua runtimes. Displayed ages now use math.floor; regression uses a fractional clock. Background maintenance is reduced from four passes/second to one. Sending stays at most once per five seconds; no catch-up bursts. Closed views do no projection or list sorting. Visible map layout is cached until reports/map/canvas size change; list sorting is cached until reports change. Pin creation is limited to 25 per layout pass (2,000 total); large populations populate over multiple seconds. Shared Access owns roster refresh, avoiding duplicate full roster scans here.

Offline checks passed: guild-map (silence, fractional ages, cached sorting, send pacing, local error containment and no repeated failing calls), guild (24 module configurations), tranquility-controls and dashboard-combat. Native FPS/CPU, network load with a populated guild, protected-client warnings and map/UI behavior remain unmeasured. These changes reduce work but cannot establish zero performance impact or guarantee that the entire addon has no errors. Protocol and core version remain 1.0.1; no publication performed.

## Roster fallback and isolated failures — 2026-11-26 (supersedes session pause)

Owner rejected pausing the tracker when a single report fails. Core/TOCs 1.0.2 replace the session-wide failure latch with operation-local containment. Projection/pin creation and roster-row reads are individually guarded; a throwing member report is discarded without blocking subsequent members. Prune, native sampling/send, roster scan, rendering and list refresh run independently. Transient API failures can recover without reload, at the normal bounded maintenance/send cadence. No global error suppression, chat output, sounds, popups or restricted-API bypass. Bad or unprojectable coordinates never become zone-center precise markers.

Native GetGuildRosterInfo name/zone/online fields provide online roster totals without requiring every guildmate to run the addon. Duplicate native names are counted once; offline, unknown-zone and unreadable rows are excluded from zone totals (online unknown-zone members remain in the list). Roster events are coalesced to at most one scan per five seconds; no WHO or active roster-request loop. Values are a cached native snapshot, not independent live verification. The tooltip shows snapshot age. All guild ranks count.

Gold pennant banners display the roster count at normalized zone-map center (.5,.5). On continent/world maps those centers are projected using native map conversions. Localized roster zone names are matched to native selected/descendant map names, capped at 2,000 map entries, cached for the displayed map. Ambiguous/unavailable names stay in the list; no static guessed locations. Current-zone map identity wins over duplicate child floor names. Zone totals include precise participants and must not be added to precise marker counts.

Precise reports use cyan cloth pennants with a dark G and pole; roster totals use gold cloth with a dark number. Both use code-native texture rectangles and labels, avoiding atlas availability and distinguishing guild symbols by shape and text as well as color from party/raid dots. Hover identifies the guild member or approximate roster total. No native party/raid markers are altered. Roster-only members appear in the paged list; precise reports replace the same member row rather than duplicating it. Five-second sharing, 20-second peer expiry, cached layouts, 25-new-pins/pass and 2,000-pin total limits remain.

Regression tests/guild-map.lua now checks online counts without addon reports, malformed roster rows, unknown/offline/deduplicated names, ambiguous maps, zone centers, actual gold/cyan marker shape labels/colors, isolated throwing coordinates alongside healthy pins, transient recovery without reload, silence and unchanged-map caching. Native large-guild CPU/FPS, real roster zone freshness, localization, dungeon floors, layer overlap, symbol readability and independent-client delivery remain pending. No install or remote publication performed.

## Nearby party ilvl — 2026-11-26

Core/Gear version 1.0.3 updates the Gear catalog description. Optional Tranquility_Gear now loads PartyInspect.lua and automatically scans eligible nearby party members with three matching readings before ilvl labels. Core-only startup remains unaffected when Gear is disabled. See the Gear guide for ownership, pacing, cache/retry bounds, labels and native acceptance limits.

## Full-group item-level report — 1.0.4

Optional Gear now includes locally sampled self item level, native raid scanning and an explicit Broadcast group ilvls button guarded by full-group triple verification and an idle scan queue. It chooses party/raid chat from the current group type and cancels paced multi-line reports on membership changes. See the Gear guide for exact readiness, timing and remaining native acceptance checks. Core/TOCs and Gear are 1.0.4.

## Dungeon warning visit suppression — 1.0.5

Dungeon XP warnings now trigger once per dungeon visit rather than once per enemy/member-level combination. The Dungeon addon declares a per-character saved visit record to retain suppression across reloads. See Tranquility_Dungeon/DEVELOPMENT.md and owner-workspace xp-warning tests for transition, received-warning and failed-send behavior and remaining native acceptance limits. Core/Dungeon TOCs use 1.0.5.

## Floating radar — 1.0.6

Core /tranq radar opens the optional PvP module's independent movable radar, with /tqradar as a direct alias. Missing PvP module retains the standard availability message. The radar stays separate from dashboard reparenting. See Tranquility_PvP/DEVELOPMENT.md for persistence, contact bounds, no-position behavior and native validation limits.

## Private summon ledger — 1.0.7

Optional Summons now provides /tranq summonlog and /tqsummonlog for persistent per-character numbered summon history, local timestamps and private confirmed-trade receipts. Only brief current order statuses can be announced to current party/raid; the history/payment list stays private. See the Summons guide for native evidence limits, saved-data contract and pending gameplay validation. Core/Summons TOCs use 1.0.7.

## Summon history removed — 1.0.8

Owner moved history to Uber 0.5.1. /tranq summonlog and the guild ledger runtime/UI have been removed; use /uber log. Passive legacy SavedVariables remain for data preservation/migration. No Titans toolkit integration was made. See the Summons guide.

## Accented guild identity — 1.0.9, 2026-11-28

Owner reported a false not-in-Tranquility warning and supplied the actual guild name Tranquîlity. Confirmed code cause: core/fallback Access.Native and Access.Allowed matched only the unaccented literal tranquility. GuildMatches now explicitly accepts native Tranquîlity and the existing Tranquility spelling, preserving UTF-8 rather than stripping arbitrary accents. Other/similar guild names remain unauthorized. Rank/admin/native-sender checks are unchanged. This is the owner's exact guild-name correction, not removal of all guild authorization.

PendingGuild detects IsInGuild true with missing/restricted/empty GetGuildInfo during login/roster loading. Refresh defers and ShowDenied does not pop the outsider dialog until identity is known. It does not infer membership or grant authority from unknown values. Actual guild events retry naturally; no WHO/polling/chat loop. Fallback TranquilityLFG Access uses the same current policy, and its obsolete standalone PIN/Discord vault is replaced by the core compatibility shim so loading the optional module cannot restore old onboarding behavior. All guild ranks retain the already-established membership access; admin actions still require native ranks.

Regression vault adds the exact accented name, native rank check, no automatic officer rights, transient guild data, quiet explicit-open wait and recovery. Existing guild/security/LFG/radar suites remain required. Native guild identity/login and popup disappearance still need owner confirmation after reload. Core TOCs 1.0.9, legacy LFG 0.3.1; no remote publication.

## Informative zone hover and native guild emblem — 1.0.10, 2026-11-29

Owner screenshot showed a verbose zone tooltip without member names; requested zone statistics then a list, scrolling beyond ten, and the actual guild emblem instead of yellow flags. ReadRoster now retains deduplicated online names per zone and sorts them once per roster scan. Zone hover displays zone name, N player(s) in zone, then numbered alphabetic names. The prior implementation/uncertainty paragraphs are removed from this hover. Native roster/cache freshness and layer limitations remain documented here and in the main map page rather than repeated over every marker.

A dedicated unprotected TOOLTIP-stratum frame has ten pooled name rows, a wheel handler and scrollbar only when count >10. Scrolling works over the marker or tooltip; clamped offset/footer show which members are visible. A brief hover handoff and mouse-over checks allow entering/dragging the scrollbar without the tooltip immediately disappearing. It closes on leaving both surfaces, hidden world map/marker, marker repurposing or revoked access. Visible names refresh from the latest roster; offsets clamp on shrink. No full roster sorting on every hover/tick and no unbounded tooltip widgets. Guild chat protocol and saved data unchanged.

Zone markers now display the owner's native tabard emblem/colors with the count underneath. C_GuildInfo.GetGuildTabardInfo(player) is cached for thirty seconds; the native SetLargeGuildTabardTextures helper renders emblem/background/border. Missing/failed native data uses the game's neutral no-logo badge, never a fabricated guild design. This uses native textures only, no raster asset or copied addon art. Exact cyan G player pennants remain distinct. Pooled pins reset emblem/flag visibility when reused between zone and precise kinds.

Regression guild-map exercises alphabetic names, count grammar, ten rows, >10 scrollbar, wheel and slider offsets, hover handoff/leave, list shrinking and actual native-helper emblem replacement. Guild, defense and floating-radar checks also pass. Native map hover/scrollbar behavior, actual tabard art/color availability, visual readability and frame stacking remain in-game acceptance work. Core/TOCs version 1.0.10; no publication performed.


## Enhanced guild map emblem — 1.0.11, 2026-11-29

Owner supplied TranquilityGuild.png (400x400, transparent RGBA). Replace native tabard assembly on zone markers with GuildEmblem.tga: faithfully resized 512x512 power-of-two, uncompressed true-color 32-bit BGRA with eight alpha bits and top-left origin. Transparency is preserved; no generated artwork or opaque backing. Native map display is 40x40 UI pixels, count below at y-42 inside a 44x56 hit area. It is not rendered at source-image size. Cyan precise-member pennants and count/list semantics are unchanged.

Texture is assigned only when a pooled pin first needs a zone emblem; reuse hides it for precise markers. No native tabard queries or recurring image processing. Existing manifest-only packager and testing installer include root TGA assets automatically, so the asset is not listed as a Lua file in the TOC. Both TOCs/Core are 1.0.11. Regression checks cover asset selection, display bounds and pooled marker reuse. Native in-game art loading/readability remains pending. No push/upload performed.

Validation: guild-map, guild (1,172 assertions / 24 configurations), defense and floating-radar checks pass; 131 declared Lua sources compile across 21 manifests. Converted TGA is verified as 512x512, 32-bit with alpha, 1,048,594 bytes; its PNG preview was visually inspected. Native WoW texture loading remains pending.


## Native 512px emblem source — 1.0.12, 2026-11-29
Owner replaced the source with Tranquility512.png, already 512x512. GuildEmblem.tga is now a direct format conversion of that PNG, without drawing, interpolation or resampling. All decoded BGRA bytes were compared against the written TGA payload and match; transparency is retained. Texture remains 512x512, uncompressed 32-bit alpha, top-left origin. GuildMap.lua continues to display it at 40x40 UI pixels with count beneath. Supersedes the 400px upscaling in 1.0.11. No runtime behavior changes; native texture-loading acceptance remains pending. No public push/upload performed.


## Restore native emblem — 1.0.13, 2026-11-29

Owner observed that the detailed enhanced artwork is unreadable at map size and requested the old emblem. Restore only ApplyZoneEmblem and pooled native layer hiding from verified 1.0.10 commit 67cd8a8b: native guild-tabard helper with 30-second info cache, neutral native fallback, 28px badge / 23x26 emblem, count beneath in a 30x40 pin. Keep current roster tooltip/list and cyan precise markers. Remove custom GuildEmblem.tga from runtime packaging; preserve the retired asset in the integration workspace. Both TOCs/Core 1.0.13. Native-art and pooled-marker regressions are required; post-revert native visual confirmation remains pending. No push/upload performed.


## Transparent minimap launcher — 1.0.14, 2026-11-29

Replace the TQ rectangular template button with a 32px native guild-tabard emblem, matching map art and neutral fallback. Left drag saves launcherAngle around the minimap; update handler exists only during drag and is removed on stop/hide. Click opens toolkit, drag release does not open it; hide/access settings remain enforced. Native tabard lookup is cached 30s and runs on creation/hover, no idle polling. No generated redesign or opaque background; original transparent sources are preserved on the desktop. Native artwork/loading, minimap drag persistence and visual acceptance remain pending. No public push/upload performed.

Validation: affected guild (1,178 assertions / 24 module configurations), guild-map, vault/security, Uber notification/provider/public-private, flights, navigation-public and public-runtime-regressions pass. Manifest compilation passes 131 sources across 21 manifests. Transparent asset previews were visually inspected and zero-alpha pixels verified. New guild drag checks cover scale-correct saved angle, click suppression and update cleanup on stop/hide. These offline checks do not establish native UI appearance or persisted placement after an actual reload.


## Outer minimap rim — 1.0.15, 2026-11-29

Owner observed launchers covering the map. Fixed 82px placement (or the private toolkit corner anchor) did not adapt to enlarged minimaps. Center now follows half the native minimap width/height plus 28 UI pixels, enough for the full button diagonal and a gap. Square shape, when reported by GetMinimapShape, projects onto the outer rectangular rim. Existing public saved angles/drag behavior are preserved; private toolkit starts on the left (180 degrees) to separate defaults. A native OnSizeChanged hook recalculates placement without idle polling. Missing/invalid dimensions use 140px fallback. Map scale inheritance is retained. Native resized-map/shape/visual validation remains pending; no public publication performed.


## Guild information Overview — 1.0.16, 2026-11-29

Replace static welcome text with native guild MOTD, full readable description and available native news (maximum 30 entries). Missing/restricted APIs show honest empty states; no invented announcements. Refresh requests are explicit and paced to 30s. Read-only roster snapshots deduplicate native names, bound at 2,000 members, and exclude unreadable rows. Chart denominator is available roster entries (online and offline), with client-reported count displayed separately. No global offline filter changes, WHO queries or added addon messages.

Nested composition chart: outer classes (native class colors / stable fallback), inner races (assigned stable colors). Race comes only from readable player/group UnitRace and GetPlayerInfoByGUID cache data; guild roster alone has no race field. Unknown remains a visible gray category, with race-data coverage shown. GUID race cache is in memory, retried after 60s and pruned to current roster. Category count capped at 64 (Other retains full member details); online zone groups retain all observed zones.

Native chart uses 120 pooled 3-degree alpha wedges per disc plus a separator, assigned class/race colors at refresh. Tiny categories retain a visible wedge; tooltips report exact counts/percentages (visual quantization is not a precise angular measurement). Hit testing uses rendered wedge boundaries and inner/outer radius, not overlapping rectangular hit boxes. Scrollable 14-row tooltip gives counts, percentage, online/offline, race/class cross-breakdown and complete member names/level/class/race/online-zone detail. Zone list is ten pooled rows, highest count first with alphabetic ties and mouse-wheel access to remaining zones; zone hovers use the same detailed tooltip. No officer/public member notes are collected.

The content cards expand to readable text height in the existing dashboard page scroll area; there are no nested text scroll boxes. Roster events mark dirty; refresh coalesces at five seconds only while visible, with a 60s refresh for cache availability. Hidden pages do no scans or chart hit testing. Hover updates run at 20Hz only inside chart. Tooltip closes on page hide/access loss. Unsupported news events register under a local pcall; no global error suppression. Native client news/race availability, texture rotation and real gameplay visual/performance acceptance remain pending. No public push/upload performed.

API contracts referenced: generated Blizzard GuildInfoDocumentation.lua (MOTD/info/news structures) and PlayerScriptDocumentation.lua (GetPlayerInfoByGUID class/race returns), mirrored in Gethe/wow-ui-source. Actual Forever API support remains a native acceptance item. Tooltips open left of the chart/list to preserve access to the hovered segments.

Validation: all 47 integration-workspace suites pass, including 29 guild-overview checks covering native text, roster deduplication, unknown races, cache reuse, pie boundary hits, detailed tooltip scrolling, zone ordering/scrolling, explicit request pacing, per-row failure containment, access loss and hidden work. Manifest audit compiles 132 sources across 21 manifests. Chart TGA headers/alpha and approximately 2.997-degree wedge coverage are verified. These offline results do not establish native texture rotation, native news availability or actual gameplay UI/FPS acceptance.


## Events, signups and launcher actions — 1.0.17, 2026-11-29

Owner requested all proposed Overview additions in order: events/signups, online role summary, clickable chart filters, pinned announcements, freshness and quick actions. GuildHub.lua/GuildHubUI.lua load after GuildOverview and before DashboardIntegration. Both TOCs/Core are 1.0.17. Existing MOTD/description/news and chart/zone semantics remain.

Events and announcements are an addon guild board, not the native calendar or an external server. Guild master / configured guild admins (existing Access:Admin plus native Member identity) may publish; there is no new rank escalation. Posts include the actual author, date/revision and event start. Only the original author can cancel/remove their own posts. All members can RSVP Going/Maybe/Declined as themselves and choose a declared role. Event times are entered as YYYY-MM-DD HH:MM in the publisher's local time, validated by time/date round trip, transmitted as epochs and displayed in each viewer's local time. Invalid/past new starts and starts over one year away are rejected. There is no calendar mutation, invitation automation, chat announcement or reminder service.

Stored state is TranquilityDB.guildHub scoped by native realm + guild + faction, leaving all other settings/history intact. Limits: 32 retained event records, 16 retained announcement records, 200 responses per event, 2,000 declared roles. Events expire one day after start; active display/RSVP includes the first four hours after start. Announcements/tombstones expire after 31 days; roles expire after seven days. Persistent per-guild serials keep post IDs distinct after reload. Saved records are repaired/validated; changed realm/guild clears transient sync/assembly state. Cancellation revisions prevent stale replay while retained. Retained cancellations count toward record limits; deleting is not an instant storage reset.

Guild-only TQHUB1 packets: E/P are authored posts (id, revision, epoch, hex UTF-8 title/body, deletion flag); S is a response to event author/id with status/role/revision, whose subject is exclusively the native sender; R is that sender's declared role; Q requests synchronization. No forwarded native-author identity is trusted. Original authors reply only with their own posts; members reply only with their own role/RSVPs. New clients therefore need authors/respondents online to receive records they do not already cache. Offline authors' previously cached posts remain readable while membership/admin eligibility and expiry permit. Participants need this addon version. Native sends/queued state do not prove delivery, participation or attendance.

Packet fragmentation is F|messageID|part|total|payload, max 240 bytes per native message, ten 180-byte chunks / 1,800-byte logical body, 32 assemblies expiring after 15s, per-sender 20-packet/second budget (200 tracked senders), and 200 pending out-of-order RSVPs expiring after 60s. Duplicate/conflicting fragments, malformed fields, non-guild channels, nonmembers, stale revisions and unauthorized publishers are rejected before mutation. RSVP buffers attach only after a valid author event arrives. Sync requests/replies are paced at 60s, records are deferred rather than silently lost when the 160-packet queue fills, and native transport sends at two packets/second with at most three attempts per packet. There is no global error-handler replacement. Title/body limits are 80/480 UTF-8 bytes; bodies allow line breaks. Membership and permissions are checked again when applying messages. No member/officer notes, payment data or movement history is added.

Online roles use readable UnitGroupRolesAssigned for native group members first, then unexpired explicitly saved declarations, otherwise Unknown. Class never determines role. The card separately counts native versus declared coverage; role selection opens a filtered online member list. Class/race segment clicks also open an independent searchable/paged member list with an online-only filter; existing hover details still work. Group-role events mark the Overview dirty without hidden roster scans. No role is automatically declared on the player's behalf.

Layout: header stats, freshness and a four-button quick-action row sit above both columns. Left column flows Upcoming Events, Pinned Announcements, MOTD, Description, Native News by measured card height plus 16px gaps. Right column uses separated role, composition and zone cards; page height accommodates the larger column. Event manager, editor, announcement reader and member filter use independent movable FULLSCREEN_DIALOG/top-level windows, screen fitting and bounded/paged rows. There are no editor controls squeezed into the Overview. Compact labels cap line count; long announcement summaries expand vertically. Hidden member windows do not refresh. Roster age, race coverage, queued/delayed sync and last actual peer data are distinguished; local saves do not masquerade as peer receipts.

Validation: guild-hub models independent clients, fragmented post sync, sender-owned RSVP updates, out-of-order delivery, forged/outsider/channel rejection, cancellation replay, saved-state repair, role provenance, full queue drain, bounded send failures, member search, role persistence, date rejection and actual card separation. Existing guild-overview tests remain required. Native guild transport, permission configuration, local-time/DST rendering, role API availability, dialog stacking, scrolling and real game performance remain pending gameplay acceptance. No public push/tag/upload performed.

Final validation: all 48 integration-workspace suites pass; extended guild-hub checks now cover 51 assertions, including local date round trips, invalid dates, start bounds, atomic full-queue failure and declared-role expiry. All 134 declared Lua sources compile across 21 manifests. Long editor/event/announcement text uses bounded scroll regions within separate windows, so it cannot cover response controls; Overview cards still expand by measured height. Auxiliary access checks are paced at 0.5s. Prefix registration works at module load and login; a guild scope change refreshes the central native membership cache before applying records. Actual native two-client transport, date/DST presentation, visual fit and gameplay performance remain pending.

Core 1.0.18 bundles PvP 1.0.7 radar fixes. See PvP DEVELOPMENT.md for NPC classification, event-token collection, native-coordinate fallbacks and pending native acceptance.

Core 1.0.19 / PvP 1.0.8 adds the compact top detection bar and strengthened mob/marker isolation. See PvP DEVELOPMENT.md for changed hidden-panel collection timing, native token bounds and pending gameplay acceptance.

Core 1.0.20 / PvP 1.0.9 adds explicit native nameplate-distance/readback/restore commands. See PvP DEVELOPMENT.md; the bounded max request is not a proven engine limit, and effective distance/performance remain native acceptance items.

Core 1.0.21 / PvP 1.0.10 adds bounded local fading last-location marks (15-minute players / 5-minute mobs), identity alias deduplication and age hover. See PvP DEVELOPMENT.md for native-coordinate requirements, memory-only retention, current-count separation and pending gameplay acceptance.

## Guild-color precise player dots — core 1.0.22, 2026-11-30

Owner replaces placeholder cyan G pennants for precise guild coordinates with a white / blue / gold circular dot. GuildPlayerDot.tga is a transparent 64x64 uncompressed 32-bit BGRA TGA, top-origin with eight alpha bits. Deterministic 4x supersampled concentric artwork gives a white center, blue body, thin gold rim and dark outer contrast edge. It is displayed at native party-pin size, not at source resolution. No image-generation/external dependency or new timer is used.

GuildMap:PrecisePinSize reads a native map data provider's GetUnitPinSizesTable().party when available (bounded scan of 32 providers), with the Classic 16px fallback. It divides by native canvas scale like Blizzard GroupMembersPinMixin:SynchronizePinSizes, so zoom does not enlarge the visible guild dot. A size change invalidates the existing render cache. Primary reference: Gethe/wow-ui-source classic Interface/AddOns/Blizzard_SharedMapDataProviders/GroupMembersDataProvider.lua, party=16 and size/scale; current live defaults differ and are read dynamically when exposed.

The flag pole/cloth/tail and G glyph are removed from runtime; the custom dot is hidden for zone pins and restored for precise pins. Native zone emblems, counts, scrollable member tooltips, coordinates, membership authorization, five-second sharing and twenty-second report freshness remain unchanged. Tooltip/list descriptions now name the guild-color dot. One shared texture per pooled pin, with no per-frame artwork generation.

Validation: guild-map checks native fallback size, party-provider override, zoom change cache invalidation, both directions of pooled emblem/dot reuse, fault containment and existing transport/layout behavior. Guild module suite also passes, and 135 Lua sources compile across 21 manifests. Texture header, alpha and PNG preview inspected offline. Actual Forever texture loading, native party-marker size comparison, layering and visual appearance remain pending in-game checks; offline checks do not establish release acceptance. No public push/tag/upload.

Local testing install: 1.0.22 hash-verified 90 files across 13 addons. Replaced files backed up at D:\World of Warcraft\_forever_\AddonBackups\tranquility-test-20261130-193035; SavedVariables preserved. Native appearance remains unverified.
