"""Reproduce the ordinary numeric chart omitting the selected endpoints."""
import pathlib,sys
from lupa.lua51 import LuaRuntime
root=pathlib.Path(sys.argv[1]).resolve()
fixture=str(pathlib.Path(__file__).with_name("flight-booking-session-fixture.lua").resolve())
def scenario(mode):
  lua=LuaRuntime(unpack_returned_tuples=True)
  return lua.eval("assert(loadfile(...))",fixture)(str(root),mode)
expected={
  "nativeSinglePartial":"~3:44",
  "nativeSinglePartialCountdown":"~3:34",
  "nativeSinglePartialMissingDest":"~3:44",
  "nativeSinglePartialMissingOrigin":"~3:44",
  "nativeSinglePartialDuplicate":"Duration unavailable",
  "nativeSinglePartialTBD":"TBD · duration unknown",
  "nativeSinglePartialHopConflict":"Duration unavailable",
  "nativeSinglePartialOpaque":"Duration unavailable",
  "nativeSinglePartialIDConflict":"Duration unavailable",
  "nativeSinglePartialNameConflict":"Duration unavailable",
}
fail=[]
for mode, text in expected.items():
  a=scenario(mode)
  print(mode,repr(a))
  if text not in a or not a.endswith("/ saved "):fail.append(mode)
assert not fail,fail
