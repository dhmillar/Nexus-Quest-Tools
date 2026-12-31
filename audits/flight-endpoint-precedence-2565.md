# NQT 1.5.2565 candidate: actual leg precedence and native workbook aliases

Source-only follow-up on exact official .2564, not a new user live failure or a claim of live success.

## Defect and correction

- A separate non-direct workbook endpoint estimate was selected before inspecting the positively witnessed interior legs. Example Alliance 28>26>32 (Astranaar–Auberdine–Theramore): endpoint row 20 381 s hid the actual supplied 165+615=780 s. Full native leg sums now take precedence. If the interior contains an explicitly TBD station or leg, the unknown ride cannot be assigned the endpoint time: 2>5>3276>71>74 formerly returned 255 s, but now waits to record an actual completed ride and replays that exact ordered itinerary. These are constructed topology-supported fixtures, not the user's actual selected route.
- Preserve all workbook endpoint entries and direct values. An endpoint-only receipt or actual sequence with incomplete nominal timing may show a clearly labeled endpoint estimate after checking any available positive interior evidence against TBD. Never give a direct edge time for a different multi-leg route; never infer numeric saved identity from names alone.
- One unique faction-scoped native label can now map to its verified workbook spelling: Theramore/Theramore Isle, Feathermoon/Feathermoon Stronghold, Moonglade/Lake Elune'ara, Grom'gol/Grom'gol Base Camp, Crossroads/The Crossroads. Nighthaven remains separate. Actual native new-station names map to distinct display-only TBD IDs rather than a generic ambiguous Nordrassil/Riverglades label. No fabricated route or new durations.

## Validation

- Exact .2564 source commit `8dc9c7bcfe533513fc864fea756400430425b5d0`, tree `b43ada5df6057629b360cf8fdc1b9a1c4eddb538`, 42470298 bytes official ZIP `ad00f950701edd09779d5b4c48c219ca417e11b0bba84481cfee97016c96a1b7`; all 419 prior Git and archive entries exact.
- 326 alternative simple 2–5 hop fully timed native topology chains across non-direct known endpoint rows use sum, 284 actual native station label fixtures across faction/directions preserve supplied values or TBD; 3,124 prior workbook booking-shape cases and .2564 multileg tests pass. Actual source native numeric and name-only selected alternate route produce 13:00. Same actual numeric unknown interior route records 80.2s, exact replay 1:20, early landing never saves. Explicit labeled endpoint fallback only when missing non-TBD timing; malformed/repeated/conflicting sequence rejected. 374 Lua 5.1 compile; all 371 TOC paths present. No live client, game process, or SavedVariables access. Held for next qualified release; user has not approved .2565 publication.
