# Feralas alternate dry entrance, build 71139

The shorter contour crosses 36 single-floor cells on world 1 tile 31_39. A bounded signed search of 274 cells went around a layered column at -3971.875, 213.542. The reciprocal centerline is 72.917 yards, maximum step slope is 43.434°, and each cell had at least 2.1 yards of standing clearance with no body-band wall at the traversed edges.

| Exact Horde pin pair | Prior route | New route | Saved |
| --- | ---: | ---: | ---: |
| 1 | 885.662 yd | 720.892 yd | 164.770 yd |
| 2 | 1002.334 yd | 837.564 yd | 164.770 yd |

Both directions draw on the world map and minimap without moving the pins. Four slightly shifted pins and four injected hostile-segment cases retain the prior legal route. Alliance remains blocked, and the excluded third pin pair is unchanged. These are exact packaged Lua tests, not proof of every Feralas route.

- Nav SHA-256: `e73b48d3809753632c322b1a6dfcba4ba0586d09916ef9dbb5cdd88b8cc17731`
- Wall SHA-256: `d8bb044b639f5a4fa7029e6fc9106991df63face3ec6391f395bb5fcfd4e786e`
- Replay `tests/test-feralas-native-pin-relay.lua`; set `NQT_599_FERALAS_ALT_BEFORE=1` on stock 1.5.599 to verify the prior routes.
