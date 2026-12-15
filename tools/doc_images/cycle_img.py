import sys; sys.path.insert(0,'/tmp/sfc')
from lib import *
def cycle(src,title,labels,notes,CW,top,S,out,every=1,n=None):
    m,ims=load(src); W0,H0=ims[0].size
    js=list(range(0,n or len(m),every)); cell=CW*S; gap=4; pad=24
    Wt=max(len(js)*(cell+gap)+2*pad,1500); Hh=(H0-top)*S
    C=Image.new('RGB',(Wt,Hh+300),BG); D=ImageDraw.Draw(C)
    D.text((pad,14),title,font=font(28,True),fill=FG)
    y0=64; pts=[]
    for i,j in enumerate(js):
        hx=int(m[j]['p'][2][0]); x0=max(0,min(W0-CW,hx-CW//2)); X=pad+i*(cell+gap)
        C.paste(up(on_bg(ims[j].crop((x0,top,x0+CW,H0))),S),(X,y0))
        pts.append((X+(hx-x0)*S,y0+(m[j]['p'][2][1]-top)*S))
        if j in labels:
            c,l=labels[j]; D.rectangle([X,y0+Hh+6,X+cell,y0+Hh+28],fill=PH[c]); D.text((X+4,y0+Hh+8),l,font=font(15,True),fill=(20,20,20))
        D.text((X+4,y0+Hh+32),f"{j}",font=font(14),fill=DIM)
    gy=y0+(m[0]['p'][8][1]-top+1)*S
    D.line([pad,gy,pad+len(js)*(cell+gap),gy],fill=GRID,width=2)
    D.line(pts,fill=(255,255,255),width=2)
    for p in pts: D.ellipse([p[0]-4,p[1]-4,p[0]+4,p[1]+4],fill=(255,255,255))
    D.text((pad,y0+Hh+58),"White line = hip height on every frame (the up-and-down of the body).",font=font(17),fill=DIM)
    for i,n in enumerate(notes): D.text((pad,y0+Hh+90+i*26),n,font=font(18),fill=FG)
    C=C.crop((0,0,Wt,y0+Hh+90+len(notes)*26+20)); C.save(out); print(out,C.size)
cycle('run',"Run cycle: Dawid's red (v44 clip `run`), one stride (frames 0-8 of 16), 23 ms each (on ones)",
 {0:('contact','contact'),2:('absorb','down'),4:('extension','push'),6:('flight','up / air'),8:('contact','contact'),10:('absorb','down'),12:('extension','push'),14:('flight','up / air')},
 ["One stride = 8 frames (the next 8 mirror it with the other leg). Down pose right after contact (body compresses like a spring), push, then a short airborne pose.",
  "Low, long legs, body leaning forward, sword dragged behind the body. Small up-down; the motion goes forward, not up."],
 120,44,3,'/tmp/sfc/out/run_cycle.png',n=9)
cycle('walk',"Walk cycle: Dawid's red (v44 clip `walk`), every 2nd of 24 frames, 44 ms each",
 {0:('contact','contact (low)'),6:('apex','passing (high)'),12:('contact','contact (low)'),18:('apex','passing (high)')},
 ["One step = 12 frames. Relaxed, confident walk: natural leg extension, low foot lift, soft contact.",
  "Sword stays on the right shoulder; the body moves under it, the sword does not swing."],
 54,24,3,'/tmp/sfc/out/walk_cycle.png',every=2)
