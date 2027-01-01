# Nexus Quest Tools 1.5.2608

- New optional **Show PVP Icon on Nameplate** checkbox under Settings → Nameplates → Enemy NPC Nameplates; off by default. When the game supplies ordinary current opposing-faction PvP identity and an accessible native NPC nameplate, the small faction icon is drawn just left of the visible name. This is a visual reminder only; attacking an opposing PvP-flagged NPC may flag you.
- Outside combat only, and no marker for players, pets, neutral/non-opposing, unavailable/opaque, foreign or protected native identity/layout. No stock art, native nameplate setting, tracking, target assignment or combat action is changed. The stock layout and existing friendly raid mark remain separate.
- One bounded ordinary same-owner next-frame readiness check prevents missing a supported marker when a native nameplate or its name is temporarily incomplete. No repeated polling or global census on target changes.

Existing Find Gather Professions option, all earlier settings, route modules, quest data, and existing gathering marker are preserved. Offline tests exercise actual addon entrypoints and native-shaped adapters, not the live game; this cannot guarantee an icon on every NPC.
