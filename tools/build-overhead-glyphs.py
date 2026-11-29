"""Generate the transparent NQT overhead service glyph sheet from original geometry."""
from pathlib import Path
from PIL import Image, ImageDraw
S=4
sheet=Image.new("RGBA",(256,256))
INK="#2a1b11"
GOLD="#ffd487"
CREAM="#ffefca"
BLUE="#9addff"
GREEN="#a6e2a1"
PURPLE="#ddafff"
RED="#ff9c90"
def icon(index, shapes):
    im=Image.new("RGBA",(64*S,64*S)); d=ImageDraw.Draw(im)
    def points(coords): return [(int(x*S),int(y*S)) for x,y in zip(coords[::2],coords[1::2])]
    for method,coords,color in shapes:
        if method=="polygon":
            pts=points(coords);d.polygon(pts,fill=color);d.line(pts+[pts[0]],fill=INK,width=3*S,joint="curve")
        elif method=="line":
            pts=points(coords);d.line(pts,fill=INK,width=7*S,joint="curve");d.line(pts,fill=color,width=3*S,joint="curve")
        else:
            x,y,w,h=coords; d.ellipse(tuple(int(t*S) for t in (x,y,x+w,y+h)),fill=color,outline=INK,width=3*S)
    sheet.paste(im.resize((64,64),Image.Resampling.LANCZOS),((index%4)*64,(index//4)*64))
P=lambda c,*xy:("polygon",xy,c)
L=lambda c,*xy:("line",xy,c)
E=lambda c,*xy:("ellipse",xy,c)
# Each cell has real transparent gutters and no enclosing tile or border.
icon(0,[P(GOLD,15,23,22,14,40,14,49,23,54,50,46,56,18,56,10,49),P(CREAM,23,11,41,11,37,23,27,23),E(CREAM,25,32,14,15)])
icon(1,[P(GOLD,9,24,32,11,55,24,55,49,32,57,9,48),L(CREAM,10,24,32,32,54,24),L(CREAM,32,33,32,55),L(INK,20,19,43,28)])
icon(2,[P(BLUE,7,20,56,20,51,29,42,35,38,44,47,47,47,53,17,53,17,47,26,44,24,34,14,29),L(CREAM,10,22,53,22)])
icon(3,[E(BLUE,8,9,48,47),L(CREAM,37,21,26,19,21,27,28,34,39,31,43,37,36,46,27,46,21,40)])
icon(4,[P(PURPLE,25,11,39,11,39,28,51,46,47,54,17,54,13,46,25,28),P(GOLD,23,9,41,9,41,18,23,18),L(CREAM,22,43,43,43)])
icon(5,[P(BLUE,53,9,56,19,32,47,25,40),L(GOLD,21,37,35,51),L(CREAM,28,45,13,56)])
icon(6,[L(GOLD,22,9,41,14,49,29,49,35,41,50,22,55),L(CREAM,22,9,33,32,22,55),L(GREEN,11,32,55,32),P(GREEN,47,24,57,32,47,40,50,32)])
icon(7,[P(PURPLE,14,15,43,9,50,15,50,49,18,56,12,50,12,20),P(CREAM,19,22,50,15,50,48,19,55),L(GOLD,23,27,42,23,42,42,23,47)])
icon(8,[P(RED,11,32,17,19,32,12,48,20,54,32,45,39,21,39),P(GOLD,12,37,53,37,47,48,41,52,23,52,16,46),L(GREEN,12,37,28,40,34,36,46,40,53,37)])
icon(9,[P(GOLD,11,13,45,13,43,51,15,51),L(GOLD,45,21,53,22,55,28,53,37,45,39),P(CREAM,11,15,15,10,26,9,34,11,45,10,46,19,38,22,23,20,13,22)])
icon(10,[P(PURPLE,33,8,52,23,46,40,33,57,18,40,12,23),L(CREAM,13,23,51,23),L(CREAM,22,14,28,40,33,55,39,40,44,14)])
icon(11,[L(GREEN,19,54,32,36,45,13),P(GREEN,28,38,13,35,10,21,22,25),P(GREEN,32,36,29,19,48,10,54,14,50,28),P(GREEN,24,46,36,36,47,33,45,45,34,49)])
icon(12,[P(PURPLE,33,9,43,20,42,26,51,29,53,40,44,51,32,55,20,51,12,40,14,29,24,26,23,20),E(CREAM,26,31,12,14)])
icon(13,[P(BLUE,12,31,24,21,38,22,48,29,56,23,56,44,47,38,37,45,24,44),E(CREAM,21,29,7,7),L(CREAM,35,27,33,39)])
icon(14,[P(GOLD,46,12,57,23,32,48,20,36),P(CREAM,39,7,60,25,51,34,30,14),L(GOLD,24,42,12,55)])
icon(15,[P(BLUE,32,8,52,16,51,36,43,49,32,57,21,49,13,36,12,16),L(CREAM,32,19,32,44),L(CREAM,22,28,42,28)])
if __name__=="__main__":
    sheet.save(Path(__file__).resolve().parents[1]/"NQT"/"OverheadGlyphs.tga")
