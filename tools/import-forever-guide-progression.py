#!/usr/bin/env python3
"""Import numerical Level Guide evidence. No quest text or personal telemetry is bundled."""
from collections import defaultdict
from hashlib import sha256
import json, re, sys
from pathlib import Path
from statistics import median

EXPECTED = {
    'quests.enUS.json': '8048fa65bb8ac0ec088b47a6fcd2ee000df05664535ab32a49a52dd80ca6994b',
    'turn_ins.json': 'be84f99e2104c6375754e5af5948e10c0a4b76976d8872b45f6e26faf8e05d54',
}
prefix, catalog, output = map(Path, sys.argv[1:])
def read(name):
    raw = (prefix / ('1.60.1.71139-' + name)).read_bytes()
    if sha256(raw).hexdigest() != EXPECTED[name]:
        raise ValueError('unexpected revision: '+name)
    doc = json.loads(raw)
    assert doc['meta']['clientBuild'] == '1.60.1.71139' and doc['meta']['license'] == 'CC BY 4.0'
    return doc['quests']

ids = set(map(int, re.findall(r'^\s*\[(\d+)\]=', catalog.read_text(encoding='utf8'), flags=re.M)))
quest, samples = read('quests.enUS.json'), read('turn_ins.json')
chains, measured = defaultdict(list), defaultdict(lambda: defaultdict(list))
for k, data in quest.items():
    first, nxt = int(k), data.get('nextQuestId')
    if first in ids and nxt in ids and first != nxt:
        chains[nxt].append(first)
for k, rows in samples.items():
    if int(k) not in ids or k not in quest:
        continue
    row = quest[k]
    if not 1 <= row.get('level',0) <= 60:
        continue
    for r in rows if type(rows) is list else [rows]:
        pl, xp = r.get('level'), r.get('xp')
        if type(pl) is int and type(xp) is int and 0 < xp < 20000 and 1 <= pl <= 59:
            measured[int(k)][pl].append(xp)
if len(chains) < 700 or len(measured)<65:
    raise ValueError('unexpected evidence coverage')

# Exact client LevelExperience numeric thresholds, build 71139, published by
# https://zephras.com/forever/enUS/experience/ and checked against the 1-60 total.
level_xp = [400,900,1400,2100,2800,3600,4500,5400,6500,7600,8800,10100,11400,12900,14400,16000,17700,19400,21300,23200,25200,27300,29400,31700,34000,36400,38900,41400,44300,47400,50800,54500,58600,62800,67100,71600,76100,80800,85700,90700,95800,101000,106300,111800,117500,123200,129100,135100,141200,147500,153900,160400,167100,173900,180800,187900,195000,202300,209800]
assert len(level_xp)==59 and sum(level_xp)==4084700
lines=['-- BEGIN NQT guide progression evidence',
 '-- Efficient Games Forever 1.60.1.71139, CC BY 4.0; this addon reduces direct nextQuestId and observed XP to numeric facts.',
 '-- https://github.com/JIVESCORP/eg-link-output-wowf/tree/main/data/wowf/1.60.1.71139',
 '-- https://creativecommons.org/licenses/by/4.0/',
 '-- Edges are chain order, not proof every listed predecessor is a hard requirement.',
 'db.GuideChainPredecessors={']
for nxt, prev in sorted(chains.items()):
    lines.append(' [%d]={%s},' % (nxt, ','.join(str(k) for k in sorted(set(prev)))))
lines += ['}', '-- Observed payouts by character level. Estimates only, not base rewards.', 'db.GuideMeasuredQuestXP={']
for q, levels in sorted(measured.items()):
    lines.append(' [%d]={%s},' % (q, ','.join('[%d]=%d' % (pl,median(xps)) for pl,xps in sorted(levels.items()))))
lines += ['}', '-- Build 71139 LevelExperience: https://zephras.com/forever/enUS/experience/', 'db.GuideLevelXP={']
for i in range(0,59,10):
    lines.append(' '+','.join(map(str,level_xp[i:i+10]))+',')
lines += ['}', '-- END NQT guide progression evidence']
source=output.read_bytes()
newline=b'\r\n' if b'\r\n' in source else b'\n'
start,end=lines[0].encode(),lines[-1].encode()
if start in source:
    left, tail = source.split(start,1)
    _, right = tail.split(end,1)
    source=left+right.lstrip(b'\r\n')
output.write_bytes(source.rstrip()+newline+newline+newline.join(line.encode() for line in lines)+newline)
print(f'{len(chains)} chain recipients, {sum(map(len,chains.values()))} exact edges, {len(measured)} XP reward observations')
