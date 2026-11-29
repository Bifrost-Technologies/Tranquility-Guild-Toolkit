## Floating radar (1.0.6)

Use /tqradar or /tranq radar to open the compact minimap-style radar. Drag the title bar to position it; Lock prevents accidental movement. Its position, range and open/closed state are remembered. X or Escape closes it. The PvP command center also offers Open movable radar.

Red P = hostile player; amber M = hostile mob; cyan + = you. The view stays north-up. Choose 50, 100, 200 or 500 yards. Only positions exposed accurately by the game are plotted. Contacts without coordinates and contacts outside the selected range are counted separately. Enable enemy nameplates in game settings for more local observations. Dungeon/client restrictions still apply.

The local panel updates twice per second while visible and does not start guild sharing or send messages. Closing it stops its collector. Native layout, map alignment and performance verification remain pending.

# Tranquility: PvP

Optional guild PvP command center. Requires the bundled Tranquility core, native Dedicated Member-or-higher rank and vault admission. Enable this folder in the character-selection AddOns menu. Open `/tranq pvp`; `/tranq defense` remains an alias.

- **Radar:** current reconnaissance diagnostics and recent enemy/friendly concentrations.
- **Heatmap:** fast-fading world-map circles and source/uncertainty legend.
- **Danger alerts:** configurable count/radius warnings as you approach recent concentrations. Alerts and sound are opt-in. Reports older than 15 seconds cannot trigger warnings.
- **Settings:** scouting, guild sharing, exact-only or optional scout fallback, and friendly display.

Uses only public native unit positions, normal visible unit tokens and admitted guild scout reports. Cannot enumerate an entire layer, expose hidden enemy data, render through-wall skeletons, target or attack automatically. Layer context is not independently verified. No recent sightings does not guarantee safety.

Data expires after 20 seconds and remains in memory. Disable this sub-addon to remove the collector and warnings independently of the rest of the guild toolkit. Future candidates include defense-channel alerts, explicit rally/mercenary links and manual incident reports; those are not advertised as implemented here.
