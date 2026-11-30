# NQT coverage checkpoint 1.5.533

- Clicking a quest on the stock map or Rank Quest now takes over a temporary Journey pickup route. An actual accepted manual click is required; only Journey-owned pickup state is replaced. Same-quest acceptance, explicit Browse waypoint, native map pin, and automatic navigation remain tested separately. The new case reproduces the stuck Journey pickup on the previous release.
- In the controlled Horde Hinterlands walk, Undamaged Venom Sac (#2934) now reaches the verified loot-credit site (1,268.93 yd); previously it stopped at a nearby approach (1,191.49 yd). The closer approach remains available if exact projection fails. Avenging the Fallen (#7830) takes a 2,040.17 yard exact route instead of 2,072.01 yards. Both renderers and retained prior alternatives pass; the disconnected coastal origin and unrelated blocked quests remain unresolved.
- Rank Quest can show the held Index Esoteria and Pouch of Tomb Dust on their exact unfinished quests, even when the game does not supply the special item button. It confirms the live item effect before drawing, and still requires the player to click.
- Nearby Services and Search All now find Ephram Barbaro at Bandarion Keep for Horde. Tests cover the local child chart and exact waypoint, without leaking to Alliance.

Exact release archive: all 332 Lua fixtures passed.
