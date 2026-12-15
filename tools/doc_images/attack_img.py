import sys,math; sys.path.insert(0,'/tmp/sfc')
from lib import *
m,ims=load('attack1','f'); mc,imc=load('attack1','c')
ph=['stance','anticipation','anticipation','anticipation','hold','strike','impact','follow','follow','recovery','recovery','recovery','stance']
lab=['stance','wind-up','wind-up','wind-up','wind-up end','swing','hit','follow-through','follow-through','recovery','recovery','recovery','back on shoulder']
W0,H0=ims[0].size; x0,x1,top=20,210,30; S=2; cell=(x1-x0)*S; pad=24
Wt=7*(cell+6)+2*pad
C=Image.new('RGB',(Wt,2*((H0-top)*S+70)+330),BG); D=ImageDraw.Draw(C)
D.text((pad,14),"Charge long, strike fast: Dawid's red forward attack (v44 clip `attack1`)",font=font(30,True),fill=FG)
y=64
for j in range(13):
    r,c=divmod(j,7); X=pad+c*(cell+6); Y=y+r*((H0-top)*S+70)
    C.paste(up(on_bg(ims[j].crop((x0,top,x1,H0))),S),(X,Y))
    by=Y+(H0-top)*S+4; D.rectangle([X,by,X+cell,by+24],fill=PH[ph[j]])
    D.text((X+6,by+3),f"{j}  {lab[j]}",font=font(16,True),fill=(20,20,20)); D.text((X+6,by+28),f"{m[j]['ms']} ms",font=font(15),fill=DIM)
by=y+2*((H0-top)*S+70)+10; tot=sum(f['ms'] for f in m); bx=pad; bw=Wt-2*pad; t=0
D.text((bx,by),f"Timing (width = time on screen, total {tot} ms)",font=font(19,True),fill=FG); by+=30
for j in range(13):
    d=m[j]['ms']; a=bx+bw*t/tot; b=bx+bw*(t+d)/tot; D.rectangle([a,by,b-2,by+40],fill=PH[ph[j]])
    D.text((a+3,by+10),str(j),font=font(15,True),fill=(20,20,20)); t+=d
wind=sum(m[j]['ms'] for j in range(1,5)); hit=m[5]['ms']+m[6]['ms']
notes=[f"Wind-up (frames 1-4) = {wind} ms. Swing + hit (frames 5-6) = {hit} ms. The strike takes about 1/7 of the wind-up time.",
       "The swing frame carries a big smear; the hit frame is an impact frame (white outline on black). Follow-through keeps the arm extended before recovering.",
       "Recovery eases out (long frames) and the sword returns to the right shoulder."]
for i,n in enumerate(notes): D.text((pad,by+56+i*26),n,font=font(18),fill=FG)
C=C.crop((0,0,Wt,by+56+3*26+20)); C.save('/tmp/sfc/out/charge_long_strike_fast.png'); print(C.size)

# spacing + arc
L=32.5
def tipof(f): a=math.radians(f['a']); return (f['p'][6][0]+L*math.cos(a), f['p'][6][1]+L*math.sin(a))
S2=4; Lr=Image.new('RGBA',(x1-x0,H0-top),(0,0,0,0))
for j in [1,2,3,5,7,8,9,10,11]: Lr.alpha_composite(tint(imc[j].crop((x0,top,x1,H0)),0.16))
for j in [4,8]: Lr.alpha_composite(tint(imc[j].crop((x0,top,x1,H0)),0.85))
pad=24; C2=Image.new('RGB',((x1-x0)*S2+2*pad+560,(H0-top)*S2+110),BG); D2=ImageDraw.Draw(C2)
D2.text((pad,14),"Spacing and arc of the sword tip (same attack, frames 4 and 8 solid)",font=font(28,True),fill=FG)
oy=64; C2.paste(up(on_bg(Lr),S2),(pad,oy))
def P(x,y): return (pad+(x-x0)*S2,oy+(y-top)*S2)
# interpolated arc between frames (angle + hand lerp)
for j in range(12):
    f,g=mc[j],mc[j+1]; col=(255,210,80) if j<6 else (150,200,255)
    if j<4: col=(110,150,255)
    pts=[]
    for k in range(21):
        u=k/20; a=math.radians(f['a']+(g['a']-f['a'])*u)
        hx=f['p'][6][0]+(g['p'][6][0]-f['p'][6][0])*u; hy=f['p'][6][1]+(g['p'][6][1]-f['p'][6][1])*u
        pts.append(P(hx+L*math.cos(a),hy+L*math.sin(a)))
    D2.line(pts,fill=col,width=3)
for j in range(13):
    x,y=P(*tipof(mc[j])); D2.ellipse([x-9,y-9,x+9,y+9],fill=PH[ph[j]],outline=(20,20,20))
    off=(12,-12) if j not in (0,12,11) else ((12,4) if j==0 else (-28,-26) if j==12 else (12,-26))
    D2.text((x+off[0],y+off[1]),str(j),font=font(18,True),fill=FG)
tx=pad+(x1-x0)*S2+30
txt=["Dots = sword tip on each frame (number = frame).","Lines = the path between frames.","",
     "Wind-up 0-4 (blue): the sword is pulled back,","dots close together = slow. This reversal is","the deliberate wind-up, not a random back-and-forth.","",
     "4 -> 5 -> 6 (yellow): huge gaps = very fast.","Two frames cover most of the arc over the top.","",
     "Follow-through and recovery 6-12 (light blue):","the gaps shrink again (slow in) and the","sword comes back up to the shoulder.","",
     "In Japanese terms: the wind-up is the tame,","the 2-frame swing is the tsume."]
for i,s in enumerate(txt): D2.text((tx,oy+i*27),s,font=font(19),fill=FG)
C2.save('/tmp/sfc/out/spacing_and_arcs.png'); print(C2.size)
