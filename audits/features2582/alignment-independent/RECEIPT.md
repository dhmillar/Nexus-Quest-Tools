# Independent Top10 chart alignment / hover gate
Exact final V3 source overlay nqt-top10-align2582-v3/NQT on official nqt-release2581-final/source. SHA256 LevelGuideBatchView.lua 8000e94ee5c7cf4f9411fcf50bb5fae943c7d95ca98de681c0d7f75ae446833b; LevelGuideTop10Chart.lua 7c498367a192de77867e4eeb236e04e2a6222bac0ff09e99284ba040c0ccf502. No source changes or client access by independent reviewer.

Independently reproduced two reds in prior versions before correction:
1. Held-only chart actual #47/#60 current plan 3,377 XP had stale contradictory hint "Active and completed quests are excluded." despite actual held rewards ranked. V3 exact clears stale generic subtitle while preserving meaningful capacity/group context.
2. Actual compact 750x526 max user scale160, readable native glyph line metric profile 1.33x nominal font points, 40-unit row. Prior numeric group midpoint 25.5 vs bar 27.0 (1.5 logical px, >1.1 accepted gate). V3 compact bar minimum4 permits centering with no text row crossover. Standard actual 10 rows / 1671 width / 58 row units unaffected; compact actual 9 rows at this maximum magnification safely page; ordinary minimum100% still ten visible.

Reset independent fresh five after correction:
- Mixed covered/partial/unknown 10 real forecast zones (3 caution/7 ordinary), two viewport sizes, aligned right block and common grid/axis, numeric width no clipping.
- 50 chart hit + underlying row hover cycles never create tooltip or alter unrelated ownership; explicit modal Quest preview retains four actual native preview-filter hover/show/hide handlers.
- Real native reward update / census replacement invalidates prior row mouse-down; deliberate fresh click opens correct modal and exact displayed metric, no native actions.
- Actual full log and unknown capacity hints preserved; no old hover phrase.
- Exact official .2581 vs V3 10-row ranked membership/model/axis labels/horizontal bar lengths identical after 20 native location-only notifications, zero rank recensus or Terrain request.

All 7 independent cases pass, v3-green.log. Source-based public native adapter fixtures only, not actual WoW. 
Run: PYTHONPATH=/tmp/nqt-flight-runtime python nqt-top10-align-independent/tests/run.py nqt-release2581-final/source nqt-top10-align2582-v3
