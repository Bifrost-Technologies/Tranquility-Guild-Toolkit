> Distribution update: Uber Summons, Flight Path Finder, World Navigation and Looking For Profession are separate downloads. Their guild dashboard pages provide copyable CurseForge project links and do not load/embed those addons. Guild LFG stays bundled for now; Enhanced LFG is planned separately. Ordinary dashboard navigation and closing remain available during combat; protected controls open separately.

# Tranquility Guild Toolkit

A modular guild toolkit specifically for Tranquility for World of Warcraft: Forever: private group finding, manual recruitment preparation, loot notes, auction research, dungeon information and a party summons checklist.

Feel free to fork for your own guild!

## Features

- Eleven toolkit folders: shared core plus ten independently enableable features.
- Dedicated Dungeon, Battleground and Arena group-finder pages, casual/ranked planning and available bracket ratings.
- An opt-out active-member directory, separate from the ready queue, with green leader flags.
- Leader-armed, paced formation using roles, level ranges, armor/stat intent and desired item IDs; soft loot warnings and leader-only carry mode.
- Observed loot/source journal, asking-price research, target equipment information, manual WHO samples and phase hints.
- A physical-click summons checklist; standalone download pages provide copyable CurseForge links.
- A Discord lounge for trusted-officer public-channel snapshots and acknowledged reply handoff. It is not a direct live Discord connection.

Dungeon XP warnings are a separate automatic, rate-limited party-message feature. `/tranqxp off` disables them for the session. Recruitment remains per-player/manual. LFG formation sends native invitation attempts only when the leader explicitly arms it; it does not enter Blizzard matchmaking or bypass native restrictions.

## Install

Use the named toolkit ZIP from a release. Extract its 12 toolkit folders and `TranquilityLFG` directly into `Interface/AddOns`, with no enclosing toolkit folder. Keep `Tranquility` enabled for its modules. Download Uber, Flight Path Finder, World Navigation and Looking For Profession separately using the dashboard links. The toolkit does not start or embed them. Restart after a fresh install. Use `/tqlfg` for the existing guild board; Enhanced LFG is planned separately.

From a source checkout, use `release.json` and `scripts/release.py` to build the current manifest-only install ZIP. Do not install this entire repository as one addon folder.

## Source layout

| Path | Purpose |
|---|---|
| guild/ | Eleven toolkit runtime folders, source license and player documentation |
| TranquilityLFG/ | Standalone guild group finder and Discord snapshot panel |
| Uber/ | Bundled, separately versioned optional Uber source |
| curseforge/ | Detailed listing, form entries, FAQ, screenshot list and release checks |
| docs/uber/ | Documentation/assets needed to build the bundled Uber independently |
| tests/ | Public toolkit, LFG and bundled-Uber simulations |
| scripts/ | Build, author-material generation and ZIP verification |
| Build.ps1 | Toolkit build entry point |

The Uber copy is bundled to match the current distribution; it is not a Git submodule or a required external download. Keep it aligned with the separate Uber repository intentionally, preserving its own version, license and changelog. Updating one repository does not automatically update the other.

## Build and verify

Use Windows PowerShell and a Lua 5.1+ compatible runner or LuaJIT/Fengari. Node.js is needed for Fengari and standalone ZIP verification. From this repository root:

```powershell
.\Build.ps1
.\Build.ps1 -LuaRunner 'C:\path\to\lua.exe'
```

The toolkit build runs module-contract and current LFG suites, checks source/manifest/package scope, verifies archive hashes, and writes the installable ZIP plus author handoff under `share/Tranquility/` and `submission/Tranquility/`. Generated output is ignored by Git. The build does not install into WoW or publish anywhere.

Optional standalone companion checks:

```powershell
.\scripts\build-lfg-release.ps1
.\scripts\build-uber-release.ps1
```

Simulated checks do not replace real-client protected-action, party, rank, mailbox, networking and UI validation. See [the live checklist](curseforge/LIVE-TEST.md).

## Discord integration

The optional external bot is deliberately excluded from this public addon repository, along with all credentials and local data. Normal guild LFG does not require it. The in-game panel consumes explicit public-channel snapshots from a trusted officer and queues replies until actual bot-post acknowledgement. See [Discord setup](curseforge/DISCORD-MIRROR-SETUP.md) for the handoff and limits. Bot credentials/intents must be configured locally by the owner; none are supplied here.

## Publishing and support

[HOW-TO-GITHUB.md](HOW-TO-GITHUB.md) covers GitHub Desktop. [RELEASE.md](RELEASE.md) identifies release assets and submission materials. [The detailed description](curseforge/DESCRIPTION.md) and [form entries](curseforge/FORM-ENTRIES.md) are ready for author review. Nothing is initialized, committed or pushed automatically.

For issues, include the toolkit/companion version, exact client build, enabled modules, steps and full Lua error with private details removed. See [CONTRIBUTING.md](CONTRIBUTING.md). Persistent records use local SavedVariables and documented in-game sharing, not a required cloud account.

MIT License. Independent community project, not endorsed by Blizzard or CurseForge. Normal game/API rules apply; native unavailable ranks, loot sources and observations stay unknown.


## Source-only tracking

Only Lua, required .toc manifests, Markdown, licenses, source build/verification scripts and Git/editor metadata are included. Images, archives, generated releases, local settings and credentials are ignored. WoW loads Lua directly; no C++ compilation is required. Run Build.ps1 to validate and package in one step. Submission artwork is optional for the build; supply it locally at curseforge/avatar.png when needed, without committing it.


## Current security release

Tranquility Toolkit 1.0.0-beta.7 uses a character-bound membership vault, native Dedicated Member-or-higher access checks, profession jobs, player contracts and officer-reviewed payroll/watchdog records. Its bundled LFG is 0.3.0-beta.1; optional Uber is 0.5.0-beta.1 with completed-order star-only feedback. The Discord bot is a separate private guild service and is excluded from these repositories. Run `./scripts/check-public-source.ps1 -Repository .` to check ignore rules and source credential signatures. No game-folder writes, commits, pushes or uploads are performed by Build.ps1.


Guild Overview (1.0.16): read the MOTD, guild description and any native guild news; explore class colors in the outer pie and race colors in the inner pie. Hover and mouse-wheel through member details. Online zones are ranked by member count, with ten visible rows and scrolling. Unavailable races/news are clearly labeled; charts use the roster entries the client actually exposes.


Overview additions (1.0.17): Upcoming events & Going/Maybe/Declined signups, online Tank/Healer/Damage/Unknown counts, clickable class/race member filters, pinned guild announcements, freshness and Guild map/Groups/Events/Announcements actions. Guild master/configured guild admins publish through their own windows; members RSVP and may explicitly save a declared role. Times display in your local time. Native group roles take priority; roles are never inferred from class. The guild board syncs among updated addon users: authors/respondents must be online to supply new clients, while received records are cached. Queued synchronization is not delivery confirmation.
