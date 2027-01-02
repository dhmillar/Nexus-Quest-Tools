# 1.5.2616 — Smart Innervate macro ownership and placement
- Uses the stock occupied account and character macro ranges instead of querying empty capacity. A refused unused slot no longer prevents creating or picking up the addon-owned character macro.
- Checks stable native counts and exact label/body ownership, including collisions and post-creation readback. Keeps unrelated macros, protected combat restrictions, native slot placement and explicit cast behavior intact.
- Retains .2615 left-click/drag pickup and right-click party or raid target selection. Routing and Guide files are unchanged. Offline verification only; actual client behavior remains unverified.
