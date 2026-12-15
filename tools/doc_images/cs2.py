import sys,json; sys.path.insert(0,'/tmp/sfc')
from lib import *
def sheet(src,kind='c',cols=12,S=1,every=1):
    m,ims=load(src,kind)
    bb=None
    for im in ims:
        b=im.split()[3].getbbox()
        if b: bb=b if bb is None else (min(bb[0],b[0]),min(bb[1],b[1]),max(bb[2],b[2]),max(bb[3],b[3]))
    idx=list(range(0,len(ims),every)); cw=(bb[2]-bb[0])*S; ch=(bb[3]-bb[1])*S
    rows=(len(idx)+cols-1)//cols
    C=Image.new('RGB',(cols*(cw+4),rows*(ch+14)+16),BG);D=ImageDraw.Draw(C)
    D.text((2,2),src,font=font(11,True),fill=FG)
    for k,j in enumerate(idx):
        r,c=divmod(k,cols);X=c*(cw+4);Y=16+r*(ch+14)
        C.paste(up(on_bg(ims[j].crop(bb)),S),(X,Y));D.text((X+2,Y+ch),f"{j}:{m[j]['ms']}",font=font(10),fill=DIM)
    C.save(f'/tmp/sfc/cs/{src}_{kind}.png');return C.size
for s in sys.argv[1:]:
    print(s,sheet(s))
