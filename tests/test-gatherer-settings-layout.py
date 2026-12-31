"""Run the actual Options and Gatherer preview code on a frame geometry adapter."""
from pathlib import Path
import argparse
from lupa.lua51 import LuaRuntime
p=argparse.ArgumentParser();p.add_argument('options',type=Path);p.add_argument('gatherer',type=Path);p.add_argument('--out',type=Path);p.add_argument('--baseline',action='store_true');args=p.parse_args()
script=Path(__file__).with_suffix('.lua').read_text()
configs=[(1920,1080,806,592),(1366,768,806,340),(1280,720,806,592),(2560,1440,1000,720),(3840,2160,1400,1000)]
failures=[]
for i,config in enumerate(configs if not args.baseline else configs[:1]):
    for offsets in (True,False) if not args.baseline else (True,):
        r=LuaRuntime(unpack_returned_tuples=True)
        try:
            r.execute(script,str(args.options.resolve()),str(args.gatherer.resolve()),*config,offsets,str(args.out) if args.out and i==0 and offsets else None)
        except Exception as e:
            failures.append(str(e));print(f'FAIL {config} {offsets}: {e}')
if not args.baseline:
    for offsets in (True,False):
        r=LuaRuntime(unpack_returned_tuples=True)
        try:r.execute(script,str(args.options.resolve()),str(args.gatherer.resolve()),*configs[0],offsets,None,True)
        except Exception as e:failures.append(str(e));print(f'FAIL no clipping {offsets}: {e}')
if not args.baseline and failures:raise SystemExit(1)
if args.baseline and not failures:raise SystemExit('Expected baseline regression did not reproduce')
