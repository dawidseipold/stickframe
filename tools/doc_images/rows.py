import sys; sys.path.insert(0,'/tmp/sfc')
from strip import *
def rows(title,rowspecs,notes,out,S=2,CW=76,kind='c'):
    # rowspecs: (clip, row title, picks[(frame,label,phase)], ranges)
    data=[]
    for clip,rt,picks,ranges in rowspecs:
        m,ims=load(clip,kind); ub=bbox_union(ims,[p[0] for p in picks])
        data.append((clip,rt,picks,ranges,m,ims,ub))
    ncol=max(len(d[2]) for d in data); cell=CW*S; gap=8
    W=max(ncol*(cell+gap)+40,1400)
    heights=[(d[6][3]-max(0,d[6][1]-4)+2)*S+150 for d in data]
    C=Image.new('RGB',(W,70+sum(heights)+26*len(notes)+20),BG); D=ImageDraw.Draw(C)
    D.text((20,14),title,font=font(28,True),fill=FG)
    y=64
    for (clip,rt,picks,ranges,m,ims,ub),h in zip(data,heights):
        top=max(0,ub[1]-4); bot=ub[3]+2
        D.text((20,y),rt+f"  (v44 `{clip}`)",font=font(19,True),fill=FG); y+=28
        for i,(j,lab,ph) in enumerate(picks):
            hipx=m[j]['p'][2][0]; x0=int(max(0,min(ims[j].size[0]-CW,hipx-CW/2)))
            X=20+i*(cell+gap); C.paste(up(on_bg(ims[j].crop((x0,top,x0+CW,bot))),S),(X,y))
            D.rectangle([X,y+(ub[3]-top)*S,X+cell,y+(ub[3]-top)*S+1],fill=GRID)
            by=y+(bot-top)*S+6; D.rectangle([X,by,X+cell,by+20],fill=PH[ph])
            fs=15
            while font(fs,True).getlength(lab)>cell-8 and fs>9: fs-=1
            D.text((X+4,by+2),lab,font=font(fs,True),fill=(20,20,20)); D.text((X+4,by+23),f"f{j} · {m[j]['ms']} ms",font=font(13),fill=DIM)
        by=y+(bot-top)*S+48; tot=sum(m[k]['ms'] for a,b,_ in ranges for k in range(a,b+1)); bw=W-40; t=0
        for a,b,ph in ranges:
            d=sum(m[k]['ms'] for k in range(a,b+1)); x1=20+bw*t/tot; x2=20+bw*(t+d)/tot
            D.rectangle([x1,by,x2-2,by+22],fill=PH[ph]); lab=f"{ph} {d}ms"
            if font(13,True).getlength(lab)<x2-x1-6: D.text((x1+3,by+4),lab,font=font(13,True),fill=(20,20,20))
            t+=d
        D.text((W-20-font(13).getlength(f"frames {ranges[0][0]}-{ranges[-1][1]}: {tot} ms"),by+26),f"frames {ranges[0][0]}-{ranges[-1][1]}: {tot} ms",font=font(13),fill=DIM)
        y+=h-28
    for i,s in enumerate(notes): D.text((20,y+i*26),s,font=font(18),fill=FG)
    C=C.crop((0,0,W,y+len(notes)*26+12)); C.save(out); return C.size
