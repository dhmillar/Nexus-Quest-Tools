## Flight itinerary continuity

- Preserve the positively confirmed taxi departure when a loading transition begins before the next render update. Requires the exact same itinerary, owner, current native clock and supported duration; continuation is estimated. Unknown itineraries or durations, full UI reload, canceled/early landing, and stale or conflicting evidence remain unavailable rather than guessing.
- 60/60 modeled before-frame recoveries, 60 existing synchronous cases, 76 adverse controls and 640 catalog comparisons. In-game behavior remains unconfirmed.

## Gatherer visibility

- Preserve a positively verified native gathering-object address when the current matching token reports gathering cursor art but the soft-interact cursor initially returns ordinary false. Drawing still requires fresh positive soft cursor art, exact catalog/identity and profession, and current visible native host. No extra timers, hidden-object discovery, range policy or automatic interaction.
- Prevent configured vertical offsets pushing verified visible object markers entirely outside the viewport. Saved offset and X remain unchanged. Some extreme-edge clipping can still occur.
- In offline source-based replays, centered marker recovery improved from 0/54 to 54/54 and moving visibility from 0/900 to 900/900; movement edge clipping improved from 678/4,320 fully offscreen to zero. Negative and historical tests retained. Actual in-game behavior remains unconfirmed.
