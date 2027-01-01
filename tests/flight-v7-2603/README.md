# Exact merged Flight V7 replay
Python Lupa2.6 Lua 5.1, no actual game or user SavedVariables. Actual candidate runtime and all Database/Terrain/Core manifests load through the pre-existing split native adapter.

The developer source fixture files are preserved separately (original SHA in developer receipt). The merged replay copies have only two path substitutions in `late-fixture.py` and `prior.py`:
1. Read runtime ROOT from NQT_FLIGHT_TEST_ROOT.
2. Read existing bundled native Lua fixture from NQT_FLIGHT_NATIVE_FIXTURE.
Other fixture source logic unchanged, including all assertions. The initial adapter invocation failed before Lua ran because source-only stage intentionally omits historical nonruntime files; path correction re-runs exact fixture against the staged runtime without altering any assertion.

From a complete official checkout, set both environment variables to absolute paths:
```sh
export NQT_FLIGHT_TEST_ROOT="$PWD"
export NQT_FLIGHT_NATIVE_FIXTURE="$PWD/tests/split2579-flight/flight-native-split-fixture.lua"
export PYTHONPATH=/path/to/lupa-runtime
for name in late-fixture departure-v6 cached-v7; do
 python -B "tests/flight-v7-2603/merged/tests/$name.py" "$PWD/NQT/FlightCountdown.lua"
done
python -B tests/flight-v7-2603/merged/tests/prior.py "$PWD/NQT/FlightCountdown.lua" --matrix
```
Exact expected results: 15, 30, 13, 28 + matrix284 (256 known and 28 TBD). Full offline native API source adapter; no live confirmation.
