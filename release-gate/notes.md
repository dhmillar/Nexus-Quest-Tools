## 1.5.2481
- Added a dedicated selected-quest objective panel in Quest Search, including chain steps, using the native objective information and existing verified quest data when available.
- Opening the Level Guide or Quest Search now spreads expensive initial filtering, ranking and result preparation across bounded cooperative work instead of one large synchronous step. Discard outdated generation work on navigation, filter, and map changes, and preserve complete ordered results.
- Guard unfinished results during cold loading, pagination and resizing. Offline tests cover slow readiness, close/reopen, resizing, requery, result ordering and all 5,653 search results. Final atomic paint may still be noticeable; live client performance is not yet verified.
