import sys; sys.path.insert(0,'/tmp/sfc')
from lib import *
pad=24; Wt=2000
C=Image.new('RGB',(Wt,1400),BG); D=ImageDraw.Draw(C)
D.text((pad,14),"Holds and exposure: how long each drawing stays on screen",font=font(30,True),fill=FG)
# idle living hold
m,ims=load('idle','c'); W0,H0=ims[0].size
D.text((pad,64),"1. A living hold: Dawid's red idle (v44 `idle`, 23 frames). Never a frozen pose: the body breathes, and the frame times ease in and out.",font=font(19,True),fill=FG)
js=list(range(0,23,2)); S=2; cw=60; top=40; y0=100; cell=cw*S+8
for i,j in enumerate(js):
    hx=int(m[j]['p'][2][0]); x0=max(0,min(W0-cw,hx-cw//2)); X=pad+i*cell
    C.paste(up(on_bg(ims[j].crop((x0,top,x0+cw,H0))),S),(X,y0)); D.text((X+4,y0+(H0-top)*S+2),f"{j}",font=font(14),fill=DIM)
gx=pad+len(js)*cell+40; gw=Wt-gx-pad; gh=(H0-top)*S; mx=max(f['ms'] for f in m)
D.text((gx,y0-4),"time on screen per frame (ms)",font=font(15),fill=DIM)
bw=gw/len(m)
for j,f in enumerate(m):
    h=gh*f['ms']/mx*0.85; D.rectangle([gx+j*bw,y0+gh-h,gx+(j+1)*bw-3,y0+gh],fill=(90,160,255))
D.text((gx,y0+gh+4),"long at the ends of the breath, short in the middle",font=font(15),fill=DIM)
# exposure lanes
m2,ims2=load('run','c'); W2,H2=ims2[0].size
y=y0+gh+70
D.text((pad,y),"2. The same 1 second (24 cells) shot on ones, twos and threes, using the drawings of red's run:",font=font(19,True),fill=FG); y+=40
tw=62
def thumb(j):
    hx=int(m2[j]['p'][2][0]); x0=max(0,min(W2-110,hx-55)); return on_bg(ims2[j].crop((x0,40,x0+110,H2))).resize((tw,int(tw*(H2-40)/110)),Image.NEAREST)
th=thumb(0).size[1]
for name,step,desc in [("on ones",1,"24 drawings/s: fast action"),("on twos",2,"12 drawings/s: the anime default"),("on threes",3,"8 drawings/s: snappy, stylised")]:
    D.text((pad,y),name,font=font(20,True),fill=FG); D.text((pad,y+26),desc,font=font(14),fill=DIM)
    lx=pad+330
    for c in range(24):
        d=(c-c%step)%16; X=lx+c*tw
        new=c%step==0
        C.paste(thumb(d) if new else Image.new('RGB',(tw,th),BG),(X,y))
        if not new:
            D.rectangle([X+4,y+th//2-2,X+tw-4,y+th//2+2],fill=(110,110,120))
        D.rectangle([X,y,X+tw-1,y+th],outline=GRID)
    y+=th+24
D.text((pad,y),"A grey bar = the previous drawing is still held. Stickframe sets holds per key (1s/2s/3s or N frames) and keeps key-to-key timing at any game frame rate.",font=font(17),fill=DIM)
D.text((pad,y+26),"Mix them inside one move: holds and wind-ups on twos or threes, the strike and smears on ones (Japanese practice: tame on the hold, tsume on the hit).",font=font(17),fill=DIM)
C=C.crop((0,0,Wt,y+70)); C.save('/tmp/sfc/out/holds_and_exposure.png'); print(C.size)
