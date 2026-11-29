## Summon history moved to Uber (1.0.8)

Summon history, timestamps and private payment receipts now belong to Uber. Use /uber log or /ubersummonlog. The guild addon no longer records/displays summon history or sends order updates. Existing saved history is preserved for Uber migration. The guild's manual ritual tool remains available.

## Group ilvl report (1.0.4)

Open Gear and click **Broadcast group ilvls** after the whole current group, including you, has three matching complete readings. The button chooses /party or /raid automatically. It stays unavailable while scans are pending, incomplete or stale. Longer reports send in short paced lines and stop if group membership changes. Reports never broadcast automatically.

Automatic scanning now supports nearby raid members too. Your own gear is read locally. Once the whole group finishes, rechecks wait two minutes; cached confirmation expires after five minutes. Native in-game chat and inspection verification remain pending.

## Nearby party item level (1.0.3)

With Tranquility: Gear enabled, nearby party members are inspected automatically outside combat. After three matching complete readings, a compact cyan ilvl X appears beside their native party name and available friendly nameplate. No targeting or whispers are needed. Requests are spaced by at least five seconds and wait while the native inspect window is open. Results refresh periodically; unknown gear stays unconfirmed.

Friendly nameplates must be enabled and exposed by the client. Custom frames or restricted dungeon nameplates may not support a label; the Gear page still lists confirmed snapshots. Native client/layout verification remains pending.

## Live guild map (1.0.2)

Open **Guild map** in the dashboard or use /tranq map. While the addon is enabled, it automatically sends your native map coordinates to the guild every five seconds, without a separate opt-in. Disable the addon to stop sharing. Gold guild banners display online guild-roster counts at the center of each zone. These totals include members without the addon and include members with precise markers; do not add the counts together. Cyan pennants marked G show fresh addon coordinates, using a different shape and label from party/raid dots. Browse zones or continent maps where native map conversion is available. The paged member list includes roster-only zones.

Reports show their age and expire after 20 seconds. Locations are recent self-reports; different layers can overlap and missing native positions remain unknown. Roster zones can be delayed and do not supply exact coordinates. Unmatched or ambiguous zone names remain in the list without an invented map pin. A bad report is skipped without pausing the feature; independent collection, sending and rendering continue quietly. No movement history is saved. Independent-client gameplay and map alignment still need native verification.

# Tranquility Guild Toolkit

An optional, modular guild toolkit for World of Warcraft: Forever 1.60.1
(Interface 16001). This build is a beta submission candidate. Other client
flavors are not declared supported.

Extract every Tranquility folder directly into `Interface/AddOns`, or install
the suite from its CurseForge project once available. Keep **Tranquility**
enabled; each **Tranquility:** feature is independently disableable in the
character-selection AddOns menu. Reload after changing enabled modules.

Open with **/tranq**, **/tq**, or the **TQ** button beside the minimap.
Use **Help and settings** for a complete walkthrough, local data removal and
diagnostics. Panels are movable and close with Escape.

| Addon | Purpose |
| --- | --- |
| Tranquility | Shared menu, launcher, UI and public WHO result reader |
| Tranquility_Recruitment | Guildless WHO browser, per-person invite/greeting text and skip history |
| Tranquility_Auctions | Manually sampled asking prices, daily-low baselines and ignore list |
| Tranquility_Loot | Dungeon/open-world loot and group-roll source observations |
| Tranquility_Dungeon | Local tank/healer pressure stats and a party report button |
| Tranquility_Summons | Zone-aware party checklist and one-click-per-ritual secure spell button |
| Tranquility_Regions | Manual WHO zone samples and population hints |
| Tranquility_Gear | Target inspection, rarity score and average item level |
| Tranquility_Phases | Regional channel observations and peer comparisons |
| Tranquility_DB | Optional Classic gathering/drop reference routes |
| Tranquility_Info | Help, settings, diagnostics and local data controls |

Recruitment: prepare a WHO command, copy it into Blizzard chat and run it
yourself. Import results, select a player, then copy the prepared invite or
personalized greeting and send it yourself. Explicitly mark contacted or
ignored players to skip them later. A prepared command is not a confirmed
invite. Only explicitly empty guild fields qualify as guildless.

Auction comparisons require at least three previous days of observations.
High asking prices are research hints, not evidence of sales or profit.
WHO results can be capped or stale; counts represent returned rows. Channel
numbers are phase hints, not verified world-layer IDs. Gear scores describe
equipment, not gold balances or player skill. Restricted data stays unknown.

The suite is free, readable Lua. It requires no desktop helper, service,
account, bot, external download or extra library. No external telemetry. Enabled Dungeon XP warnings can send rate-limited party messages. WHO searches and recruitment commands are entered manually;
each summon requires a physical click. Dungeon broadcasting is opt-in per
click and rate limited. Dungeon statistics stop when their panel closes; XP warnings remain enabled until /tranqxp off or the module is disabled.

Persistent data is local to SavedVariables. Recruitment stores contacted and
ignored names by realm. Loot records item/source observations. Auctions save
price history by realm and faction. Phase comparisons save peer details you
enter. Gear and dungeon snapshots are session-only. Logout or a manual
Blizzard `/reload` saves data. Help provides per-module deletion controls.
Disabling a module stops its observation code from loading.

For bug reports, include client version/build, addon version, enabled modules,
steps to reproduce, and the full Lua error. Remove private character details
before sharing diagnostics. The publisher should enable CurseForge comments
or an issue tracker for support.

MIT licensed. This package contains no third-party Lua libraries or bundled
game artwork. It is not affiliated with or endorsed by Blizzard or CurseForge.

Dungeon XP warnings: enabled while the Dungeon module is loaded. In party dungeons, targeted enemies and visible nameplates are checked against party levels. A member more than 12 levels above an observed enemy triggers a concise party warning naming that member. Unknown levels are skipped. Warnings are limited to one per 120 seconds and the same player/enemy-level combination is not repeated until the roster or area changes. `/tranqxp off` disables warnings for the session; `/tranqxp on` enables them. This predicts kill XP under the November 14/15 rule; it does not measure XP or claim every enemy in the dungeon is affected. Quest XP is not assessed.
Rule source: https://us.forums.blizzard.com/en/wow/t/player-level-dungeon-xp-adjustment-november-14/2416343/1


Current toolkit: 1.0.0-beta.4. The distribution contains the eleven toolkit folders plus optional standalone TranquilityLFG and Uber 0.4.0-beta.1. The home panel opens those companions when enabled. /tqlfg is restricted to Tranquility guild members and exchanges listings through guild addon messages. Uber has separate native-mail pricing, location-sharing and delivery-evidence behavior documented in its README. It is not required by the core; its separate public approval is pending. This package therefore includes both local records and explicit in-game data sharing, not a promise that every feature stays on one client.


TranquilityLFG 0.2.0-beta.1 adds separate Dungeon/Battleground/Arena pages, casual/ranked planning, bracket ratings when available, an opt-out active-addon directory, green leader flags, role/level/loot-aware proposals and explicitly armed paced formation. Carry mode allows only the lower-level leader. The Discord lounge uses trusted public-channel snapshots and explicit reply handoff to the optional bot; it is not a live external connection. The bot's owner credentials are not configured. No external companion is required for normal LFG.


## Dedicated membership and guild work

Tranquility Toolkit admits all native Tranquility guild members, including Members and Recruits. No vault, code, Discord verification or minimum rank is required for entry. Nonmembers see a join-guild message and https://discord.gg/CMjbSRYt6. Officer, job and payout permissions remain separate. The tradesman board supports profession bank orders, player help offers, multi-participant mercenary contracts, reviewed payroll and withdrawal flags. Open `/tranq jobs`. Payments, bank privileges and punitive guild actions remain native/manual. See [Membership and jobs](../../curseforge/MEMBERSHIP-AND-JOBS.md) in the submission documentation for policy, workflow and evidence limits.

## Main-menu automatic features

Open `/tranq` (or `/tq`). The right-hand **Automatic features** panel contains 20 saved switches; scroll to see the full list. Hover a switch for its requirements. Missing optional addons are labeled and disabled instead of appearing active.

- Enhanced enemy nameplates: master switch, players, NPCs, outlines, names/type labels, skull icons, target and focus emphasis.
- WoW enemy nameplate visibility (normally V), changed only out of combat. The live status explains when hidden game nameplates prevent enhancements from appearing.
- PvP scouting/heatmaps, guild sharing, friendly sightings, approximate scout-location fallback, approaching-enemy warnings and sound. These use Tranquility PvP's existing settings and defaults; scouting/sharing remain opt-in.
- Passive loot journaling. Turning it off preserves history and stops new observations; it does not toggle the game's Auto Loot feature.
- Flight Path Finder's map markers, neutral hubs and labels, when that addon is loaded.
- The Tranquility minimap launcher. `/tranq` still opens the toolkit when the button is hidden.

Effects apply immediately and settings persist through reload. Enhancements only mark enemy nameplates actually exposed by the client. They do not reveal hidden units, extend render distance or provide a complete enemy census. Guild access is checked before showing effects. No combat farming, automated invitations, or setup-dependent workflow is added to these switches.
