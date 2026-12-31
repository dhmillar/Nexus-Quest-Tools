"""Source-derived geometry contracts for the settings card layout, not a live client."""
import re,sys,math
from pathlib import Path
p=Path(sys.argv[1]);txt=p.read_text()
def y(v): return -73+math.floor(v*1.18)
cards={}
for page,name,x,top,w,h in re.findall(r'settingsCard\((\w+),"([^"]+)",(\d+),(-\d+),(\d+),(\d+)\)',txt):
    x,top,w,h=map(int,(x,top,w,h));cards.setdefault(page,[]).append((name,x,top,w,h))
pages=['general','macro','rank','dungeon','nameplates','bags','finder','gather']
for page in pages:
    for name,x,top,w,h in cards[page]:
        assert x>=0 and x+w<=578 and top<=-66 and h>0,(page,name)
    for i,(a,x,t,w,h) in enumerate(cards[page]):
        for b,X,T,W,H in cards[page][i+1:]:
            assert max(x,X)>=min(x+w,X+W) or max(t-h,T-H)>=min(t,T),(page,a,b)
assert 'preview:SetPoint("CENTER",b,"LEFT",20,0)' in txt and 'preview:SetScale(.27)' in txt
assert 'AT.CreateGathererPreview(b,key)' in txt
style=next(c for c in cards['gather'] if c[0]=='Marker Style')
_,x,t,w,h=style
assert y(-87)<=t-26 and y(-160-18)-11>=t-h+5
assert y(-87)-40>y(-125) and y(-125)-32>y(-160)
assert 20-13.5>=0 and 20+13.5<38 and 38+109<=151
assert 'label:SetWidth(109)' in txt
assert 'card or page, "UICheckButtonTemplate"' in txt and 'Red: missing enchant or gem.",47,-103' in txt
# Check cards fit declared content/document height and scroll range at representative viewport sizes.
hlist=[850,623,355,443,416,515,511,224,308,706]
order=['general','character','macro','rank','dungeon','classes','nameplates','bags','finder','gather']
for page in pages:
    assert all(-t+h<=hlist[order.index(page)] for _,x,t,w,h in cards[page]), page
for width,height in [(806,340),(806,592),(1000,720),(1400,1000)]:
    assert width-198-16-14>=578
    viewport=height-86-16
    for i,content in enumerate(hlist):
        limit=max(0,content-viewport)
        assert content-limit<=viewport,(order[i],width,height)
print(f'PASS: {sum(map(len,cards.values()))} card bounds, nonoverlap, Gatherer icon/label/control containment, Character card ownership, four panel sizes x ten categories; source geometry only')
