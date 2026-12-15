# Generic pattern strip: picked key frames (cropped around the hips, ground fixed),
# optional world-space overlay, and a timing bar of every frame coloured by phase.
import sys,math; sys.path.insert(0,'/tmp/sfc')
from lib import *
EXTRA={'run':(150,150,165),'brake':(230,90,160),'turn':(200,200,90),'accelerate':(255,190,60),'block':(90,160,255),
 'brace':(60,110,220),'exit':(150,150,165),'down':(230,90,160),'getup':(120,220,140),'hit':(255,255,255),'stagger':(255,160,90),
 'hang':(200,200,90),'climb':(120,220,140),'taunt':(255,190,60),'spin':(120,200,220),'compress':(90,160,255),'ignite':(255,120,40),
 'loop':(120,200,220),'wall':(120,200,220),'reach':(255,190,60),'walk':(150,150,165),'pull':(60,110,220),'thrust':(255,80,60),
 'settle':(150,150,165),'lean':(90,160,255),'gesture':(255,190,60),'step':(255,150,50)}
PH.update({k:v for k,v in EXTRA.items() if k not in PH})
def bbox_union(ims,idx):
    bb=None
    for j in idx:
        b=ims[j].split()[3].getbbox()
        if b: bb=b if bb is None else (min(bb[0],b[0]),min(bb[1],b[1]),max(bb[2],b[2]),max(bb[3],b[3]))
    return bb
def strip(clip,picks,ranges,title,notes,out,kind='c',CW=None,S=3,world=False,world_every=2,world_S=2,ground=True,maxw=3400):
    m,ims=load(clip,kind)
    n=len(m); allidx=list(range(n))
    ub=bbox_union(ims,allidx); top=max(0,ub[1]-4); bot=ub[3]+2
    if CW is None:
        CW=max((ims[j].split()[3].getbbox() or (0,0,40,0))[2]-(ims[j].split()[3].getbbox() or (0,0,0,0))[0] for j,_,_ in picks)+8
        CW=max(CW,56)
    H=bot-top; cell=CW*S; gap=8
    S_=S
    while len(picks)*(cell+gap)+40>maxw and S_>1:
        S_-=1; cell=CW*S_
    S=S_
    W=max(len(picks)*(cell+gap)+40,1400)
    wy=70; wh=0
    if world:
        wcrop=(ub[0]-4,top,ub[2]+4,bot); ww=(wcrop[2]-wcrop[0])*world_S
        if ww>W-40: world_S=max(1,(W-40)//(wcrop[2]-wcrop[0])); ww=(wcrop[2]-wcrop[0])*world_S
        wh=(wcrop[3]-wcrop[1])*world_S+30
    Ht=wy+wh+H*S+300+26*len(notes)
    C=Image.new('RGB',(W,Ht),BG); D=ImageDraw.Draw(C)
    D.text((20,14),title,font=font(28,True),fill=FG)
    if world:
        L=Image.new('RGBA',(wcrop[2]-wcrop[0],wcrop[3]-wcrop[1]),(0,0,0,0))
        keys=[j for j,_,_ in picks]
        for j in range(0,n,world_every):
            if j not in keys: L.alpha_composite(tint(ims[j].crop(wcrop),0.18))
        for j in keys: L.alpha_composite(tint(ims[j].crop(wcrop),0.9))
        X0=20+(W-40-ww)//2; C.paste(up(on_bg(L),world_S),(X0,wy))
        D.line([X0,wy+(ub[3]-top)*world_S,X0+ww,wy+(ub[3]-top)*world_S],fill=GRID,width=2)
        for k,(j,lab,ph) in enumerate(picks):
            b=ims[j].split()[3].getbbox()
            if not b: continue
            x=X0+((b[0]+b[2])/2-wcrop[0])*world_S; y=wy+(b[1]-wcrop[1])*world_S-16
            D.ellipse([x-12,y-12,x+12,y+12],fill=PH[ph],outline=(20,20,20)); D.text((x-6 if k<9 else x-10,y-9),str(k+1),font=font(15,True),fill=(20,20,20))
        D.text((20,wy+wh-26),("Top: every frame" if world_every==1 else "Top: every %s frame"%({2:'2nd',3:'3rd'}.get(world_every,'%dth'%world_every)))+" in the clip's own space (faint), numbered key frames solid.",font=font(16),fill=DIM)
    y0=wy+wh+10
    for i,(j,lab,ph) in enumerate(picks):
        hipx=m[j]['p'][2][0]; x0=int(max(0,min(ims[j].size[0]-CW,hipx-CW/2)))
        crop=ims[j].crop((x0,top,x0+CW,bot)); X=20+i*(cell+gap)
        C.paste(up(on_bg(crop),S),(X,y0))
        if ground: D.rectangle([X,y0+(ub[3]-top)*S,X+cell,y0+(ub[3]-top)*S+1],fill=GRID)
        by=y0+H*S+8; D.rectangle([X,by,X+cell,by+24],fill=PH[ph])
        t=(f"{i+1} " if world else "")+lab
        fs=17
        while font(fs,True).getlength(t)>cell-8 and fs>10: fs-=1
        D.text((X+5,by+3),t,font=font(fs,True),fill=(20,20,20))
        D.text((X+5,by+30),f"frame {j} · {m[j]['ms']} ms",font=font(14),fill=DIM)
    tot=sum(f['ms'] for f in m); bx=20; bw=W-40; by=y0+H*S+70
    D.text((20,by),f"Timing of all {n} frames (width = time on screen, total {tot} ms)",font=font(19,True),fill=FG)
    by+=30; t=0
    for a,b,ph in ranges:
        d=sum(m[k]['ms'] for k in range(a,b+1)); x1=bx+bw*t/tot; x2=bx+bw*(t+d)/tot
        D.rectangle([x1,by,x2-2,by+34],fill=PH[ph])
        lab=f"{ph} {d}ms"
        if font(14,True).getlength(lab)<x2-x1-6: D.text((x1+4,by+8),lab,font=font(14,True),fill=(20,20,20))
        elif font(12,True).getlength(ph)<x2-x1-4: D.text((x1+2,by+9),ph,font=font(12,True),fill=(20,20,20))
        t+=d
    for k in range(n+1):
        tt=sum(f['ms'] for f in m[:k]); x=bx+bw*tt/tot; D.line([x,by+36,x,by+44],fill=DIM)
    for i,s in enumerate(notes): D.text((20,by+56+i*26),s,font=font(18),fill=FG)
    C=C.crop((0,0,W,by+56+len(notes)*26+16)); C.save(out); return C.size
