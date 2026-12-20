## Flight countdowns and Level Guide reliability

- Added 43 directed, currently observed WoW Forever 1.60.1.71542 taxi timing records. A matching verified flight itinerary can now show a countdown when the game doesn't expose the speed perk. Pooled community times are labeled estimates. Prior clean personal rides remain preferred.
- When NQT has only elapsed time, it no longer suppresses a separate timer that may know the remaining time.
- The Level Guide doesn't issue a new recommendation from another character's or map's census, and treats contradictory quest-log counts as unknown.
- The guide now builds the peer XP index only when an estimate needs it; known XP and other guide output are unchanged across the tested cohorts.

Taxi observations: [Efficient Games, CC BY 4.0](https://github.com/JIVESCORP/eg-link-output-wowf/blob/b0d2b4e293834cf6113b69d29aa71dfd959bb6da/data/wowf/1.60.1.71542/flights.json). Offline tests covered all 43 directions, unsupported itineraries, older client data, personal measurements, early landing, and existing frame/event behavior. Unmeasured routes and unreadable itineraries still show elapsed time; general walking routes are unchanged.
