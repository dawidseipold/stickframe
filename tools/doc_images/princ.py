import sys,math; sys.path.insert(0,'/tmp/sfc')
import json
from strip import *
O='/tmp/sfc/out/principles/'
J=sys.argv[1:]
def want(k): return not J or k in J
L=32.5
def tip(f):
    a=math.radians(f['a']); return (f['p'][6][0]+L*math.cos(a),f['p'][6][1]+L*math.sin(a))
def crop_hip(m,ims,j,CW,top,bot):
    hipx=m[j]['p'][2][0]; x0=int(max(0,min(ims[j].size[0]-CW,hipx-CW/2))); return ims[j].crop((x0,top,x0+CW,bot)),x0
def canvas(W,H,title):
    C=Image.new('RGB',(W,H),BG); D=ImageDraw.Draw(C); D.text((20,14),title,font=font(28,True),fill=FG); return C,D
def notes(D,y,lines):
    for i,s in enumerate(lines): D.text((20,y+i*26),s,font=font(18),fill=FG)
    return y+len(lines)*26

# 1 squash and stretch: measured body height through the jump
if want('squash'):
    m,ims=load('jump'); picks=[(0,'stance','stance'),(11,'crouch (squash)','hold'),(17,'extension (stretch)','extension'),(19,'take-off','takeoff'),(35,'apex','apex'),(51,'contact','contact'),(56,'absorb (squash)','absorb'),(70,'stance','stance')]
    S=3;CW=60;top=20;bot=168;cell=CW*S
    def hgt(f): p=f['p']; return max(p[8][1],p[10][1])-(p[0][1]-4)
    W=len(picks)*(cell+70)+40; C,D=canvas(W,(bot-top)*S+260,"Squash and stretch on a stickman: body length measured through red's jump (v44 `jump`)")
    base=hgt(m[0]); y0=70
    for i,(j,lab,ph) in enumerate(picks):
        X=20+i*(cell+70); im,x0=crop_hip(m,ims,j,CW,top,bot); C.paste(up(on_bg(im),S),(X,y0))
        D.rectangle([X,y0+(164-top)*S,X+cell,y0+(164-top)*S+1],fill=GRID)
        p=m[j]['p']; yt=y0+(p[0][1]-4-top)*S; yb=y0+(max(p[8][1],p[10][1])-top)*S; bx=X+cell+18
        D.line([bx,yt,bx,yb],fill=PH[ph],width=6); D.line([bx-6,yt,bx+6,yt],fill=PH[ph],width=2); D.line([bx-6,yb,bx+6,yb],fill=PH[ph],width=2)
        r=hgt(m[j])/base; D.text((bx-14,yb+6),f"{r*100:.0f}%",font=font(15,True),fill=FG)
        by=y0+(bot-top)*S+30; D.rectangle([X,by,X+cell,by+24],fill=PH[ph]); 
        fs=16
        while font(fs,True).getlength(lab)>cell-8: fs-=1
        D.text((X+5,by+3),lab,font=font(fs,True),fill=(20,20,20)); D.text((X+5,by+30),f"frame {j}",font=font(14),fill=DIM)
    notes(D,by+64,["Bar = head top to lowest foot, % of the stance height. The rig itself never changes length: squash and stretch come from folding and",
                   "unfolding the joints (crouch vs full extension). Extra 2D squash/stretch of limbs lives on the exaggeration layer, for 1-3 frames only."])
    C.save(O+'squash_stretch.png'); print('squash',C.size)

# 2 anticipation: anticipation time vs action time, four real moves
if want('anticipation'):
    rowsd=[('jump','Standing jump',(5,12),(13,19),11,19),('attack1','Forward attack',(1,4),(5,6),4,5),('variant3','Thrust',(1,5),(6,8),5,8),('dash','Dash',(2,3),(4,6),3,6),('skill2','Spin slam',(4,9),(10,12),8,12)]
    S=2;CW=90;rowh=130*S//2+60
    W=1900; C,D=canvas(W,80+len(rowsd)*(160)+90,"Anticipation: how long red prepares vs how long the action takes (measured from the v44 clips)")
    y=70
    for clip,name,(a0,a1),(b0,b1),ja,jb in rowsd:
        m,ims=load(clip); ub=bbox_union(ims,[ja,jb]); top=max(0,ub[1]-2); bot=ub[3]+2; h=bot-top; s=min(2,104/h)
        for k,(j,lab) in enumerate([(ja,'anticipation'),(jb,'action')]):
            im,_=crop_hip(m,ims,j,CW,top,bot); im=on_bg(im).resize((int(CW*s),int(h*s)),Image.NEAREST); C.paste(im,(20+k*(int(CW*s)+10),y+20))
            D.text((24+k*(int(CW*s)+10),y+22+int(h*s)),f"{lab}, f{j}",font=font(13),fill=DIM)
        tA=sum(m[k]['ms'] for k in range(a0,a1+1)); tB=sum(m[k]['ms'] for k in range(b0,b1+1))
        bx=460; D.text((bx,y+10),f"{name} (`{clip}`)",font=font(19,True),fill=FG); sc=2.0
        D.rectangle([bx,y+44,bx+tA*sc,y+74],fill=PH['anticipation']); D.text((bx+6,y+50),f"anticipation {tA} ms (frames {a0}-{a1})",font=font(14,True),fill=(20,20,20))
        D.rectangle([bx+tA*sc+3,y+44,bx+tA*sc+3+tB*sc,y+74],fill=PH['strike']); D.text((bx+tA*sc+8+tB*sc,y+50),f"action {tB} ms (frames {b0}-{b1})   ratio {tA/tB:.1f} : 1",font=font(14,True),fill=FG)
        y+=160
    notes(D,y,["Blue = the body prepares (crouch, wind-up, pull-back), red = the action it prepares for. Attacks prepare about 4x longer than they strike (3.8-4.7);",
               "locomotion (jump, dash) keeps the preparation short so the player's input still feels responsive."])
    C=C.crop((0,0,W,y+70)); C.save(O+'anticipation.png'); print('antic',C.size)

# 3 staging: silhouettes
if want('staging'):
    picks=[('idle',0,'stance'),('attack1',4,'wind-up'),('attack1',7,'lunge'),('jump',11,'jump crouch'),('run',6,'run, airborne'),('variant3',9,'thrust'),('groundBlock',10,'block brace'),('walkTurn',13,'turn')]
    S=3;CW=96;cells=[]
    for clip,j,lab in picks:
        m,ims=load(clip); bb=ims[j].split()[3].getbbox(); hipx=m[j]['p'][2][0]
        x0=int(max(0,min(ims[j].size[0]-CW,hipx-CW/2))); cells.append((ims[j].crop((x0,bb[1]-4,x0+CW,bb[3]+2)),lab,clip,j))
    hmax=max(c[0].size[1] for c in cells); W=len(cells)*(CW*S+12)+40
    C,D=canvas(W,2*hmax*S+230,"Staging: red's poses flat black (silhouette test), colour below for reference")
    for i,(im,lab,clip,j) in enumerate(cells):
        X=20+i*(CW*S+12); Y=70+(hmax-im.size[1])*S
        a=im.split()[3].point(lambda v:255 if v>0 else 0); sil=Image.new('RGB',im.size,(205,205,212)); sil.paste((15,15,18),mask=a)
        C.paste(up(sil,S),(X,Y)); C.paste(up(on_bg(im),S),(X,Y+hmax*S+10))
        D.text((X+4,70+2*hmax*S+18),f"{lab}",font=font(16,True),fill=FG); D.text((X+4,70+2*hmax*S+40),f"`{clip}` f{j}",font=font(14),fill=DIM)
    notes(D,70+2*hmax*S+76,["Wind-up, lunge, thrust and run read instantly: the sword and limbs stick out of the body shape. Block and turn are the hard cases:",
                            "the sword lies over the torso and head and merges into one mass; there the legs and the lean must carry the read."])
    C.save(O+'staging_silhouette.png'); print('staging',C.size)

# 4 pose to pose: keys, breakdowns, inbetweens in attack1
if want('pose'):
    m,ims=load('attack1','c'); kinds={0:'K',4:'K',6:'K',8:'K',12:'K',2:'B',10:'B'}
    S=2;CW=96;top=30;bot=128;cell=CW*S
    W=13*(cell+6)+40; C,D=canvas(W,(bot-top)*S+330,"Pose to pose: red's forward attack (v44 `attack1`) as keys, breakdowns and inbetweens")
    col={'K':(255,190,60),'B':(90,160,255),'I':(120,120,130)}; name={'K':'key','B':'breakdown','I':'inbetween'}
    for j in range(13):
        k=kinds.get(j,'I'); X=20+j*(cell+6); im,_=crop_hip(m,ims,j,CW,top,bot)
        if k=='I': im=tint(im,0.45)
        C.paste(up(on_bg(im),S),(X,70)); by=70+(bot-top)*S+6
        D.rectangle([X,by,X+cell,by+22],fill=col[k]); D.text((X+5,by+3),f"{j} {name[k]}",font=font(14,True),fill=(20,20,20)); D.text((X+5,by+26),f"{m[j]['ms']} ms",font=font(13),fill=DIM)
    # tsume gauge: cumulative distance travelled by the sword tip (always increases)
    cum=[0.0]
    for j in range(1,13): cum.append(cum[-1]+math.dist(tip(m[j-1]),tip(m[j])))
    gy=by+80; D.text((20,gy-26),"Distance travelled by the sword tip, drawn as a Japanese spacing gauge (one tick per drawing; close = slow, far = fast):",font=font(17,True),fill=FG)
    gx=20; gw=W-60; D.line([gx,gy+20,gx+gw,gy+20],fill=FG,width=2)
    for j in range(13):
        x=gx+gw*cum[j]/cum[-1]; k=kinds.get(j,'I'); h=16 if k!='I' else 9
        D.line([x,gy+20-h,x,gy+20+h],fill=col[k],width=3); D.text((x-4,gy+40),str(j),font=font(13,True),fill=FG)
    D.text((gx,gy+62),f"total tip path {cum[-1]:.0f} px; the gaps 4-5 and 5-6 alone are {100*(cum[6]-cum[4])/cum[-1]:.0f}% of it",font=font(14),fill=DIM)
    notes(D,gy+100,["Keys tell the story (stance, end of wind-up, hit, follow-through extreme, back on shoulder); breakdowns shape the arc; the faint",
                    "inbetweens are what Stickframe generates from spacing charts. Physics, secondary motion and FX are added straight-ahead on top."])
    C.save(O+'pose_to_pose.png'); print('pose',C.size)

# 5 follow-through and overlapping action
if want('follow'):
    m,ims=load('attack1','c'); x0,x1,top=20,210,30; S=3
    Lr=Image.new('RGBA',(x1-x0,128-top),(0,0,0,0))
    for j,a in [(5,0.25),(6,0.5),(8,0.35),(7,0.95)]: Lr.alpha_composite(tint(ims[j].crop((x0,top,x1,128)),a))
    W=2000; C,D=canvas(W,(128-top)*S+330,"Follow-through and overlapping action (measured on red's v44 clips)")
    C.paste(up(on_bg(Lr),S),(20,70))
    pts={j:tip(m[j]) for j in (5,6,7,8)}
    for j,(x,y) in pts.items():
        X=20+(x-x0)*S;Y=70+(y-top)*S; c={5:(255,80,60),6:(255,255,255),7:(255,160,90),8:(150,150,165)}[j]
        D.ellipse([X-9,Y-9,X+9,Y+9],fill=c,outline=(20,20,20)); D.text((X+12,Y-10),str(j),font=font(17,True),fill=FG)
    D.text((20,70+(128-top)*S+8),"`attack1`: tip on the swing (5), hit (6), then it carries on PAST",font=font(16),fill=FG)
    D.text((20,70+(128-top)*S+30),"the hit (7, solid) before settling back (8). The arm stays extended.",font=font(16),fill=FG)
    # walk lag plot
    mw,_=load('walk'); px=640; pw=W-px-30; ph=(128-top)*S-20; py=80
    D.text((px,py-10),"`walk`: height of hips and head over one cycle (24 frames), each normalised",font=font(17,True),fill=FG)
    series=[('hips',2,(255,190,60)),('head',0,(120,220,140))]
    n=len(mw); gy0=py+30; gh=ph-60
    D.rectangle([px,gy0,px+pw,gy0+gh],outline=GRID)
    for nm,idx,c in series:
        ys=[-f['p'][idx][1] for f in mw]; lo,hi=min(ys),max(ys); pts=[(px+pw*j/(n-1),gy0+gh-(ys[j]-lo)/(hi-lo)*gh) for j in range(n)]
        D.line(pts,fill=c,width=4); jm=max(range(n//2),key=lambda j:ys[j]); X,Y=pts[jm]; D.ellipse([X-7,Y-7,X+7,Y+7],fill=c)
        D.text((X+10,Y-22-(0 if nm=='hips' else -36)),f"{nm} top: f{jm}",font=font(14,True),fill=c)
    for j in range(n): D.text((px+pw*j/(n-1)-5,gy0+gh+4),str(j),font=font(11),fill=DIM)
    notes(D,70+(128-top)*S+70,["Follow-through: the sword does not stop on the target; it overshoots and the body absorbs it. Overlap: in the walk the hips",
     "peak first (frames 6 and 18), the head one frame later (7 and 19). Parts carried by the body arrive late.",
     "In Stickframe the physics layer (item lag, secondary motion) produces most of this; check it, don't key it by hand."])
    C=C.crop((0,0,W,70+(128-top)*S+70+3*26+14)); C.save(O+'follow_overlap.png'); print('follow',C.size)

# 6 slow in / slow out: spacing gauges from real data
if want('slow'):
    W=1900; C,D=canvas(W,520,"Slow in / slow out: real spacing of red's moves drawn as tsume gauges (one tick = one drawing)")
    def gauge(y,vals,label,sub,marks=None):
        lo,hi=min(vals),max(vals); gx=40; gw=W-120
        D.text((20,y),label,font=font(19,True),fill=FG); D.text((20,y+26),sub,font=font(15),fill=DIM)
        y+=74; D.line([gx,y,gx+gw,y],fill=FG,width=2)
        for i,v in enumerate(vals):
            x=gx+gw*(v-lo)/(hi-lo); D.line([x,y-14,x,y+14],fill=(255,190,60) if (marks and i in marks) else FG,width=3)
        return y+40
    m=json.load(open('/tmp/sfc/clean/jump/meta.json')); hy=[-f['p'][2][1] for f in m[19:36]]
    y=gauge(64,hy,"Jump rise, hips height, frames 19-35 (`jump`)","Wide ticks after take-off, packed ticks into the apex: slow in to the top (the hang).")
    md=json.load(open('/tmp/sfc/clean/dash/meta.json')); hx=[f['p'][2][0] for f in md]
    y=gauge(y+10,hx,"Dash, hips position, frames 0-21 (`dash`)","Slow out of the push, wide even ticks in flight, shrinking ticks in the brake: slow out, fast middle, slow in.")
    mf=json.load(open('/tmp/sfc/clean/fastDrop/meta.json')); cum=[0.0]
    for j in range(1,13): cum.append(cum[-1]+math.dist(mf[j-1]['p'][2],mf[j]['p'][2]))
    y=gauge(y+10,cum,"Fast fall, distance travelled by the hips, frames 0-12 (`fastDrop`)","Packed ticks in the hang, then the gaps open up as gravity takes over: a slow out into a violent fall, stopped by the ground.")
    C=C.crop((0,0,W,y+10)); C.save(O+'slow_in_out.png'); print('slow',C.size)

# 7 secondary action: walk paths of free hand and head vs the sword tip
if want('secondary'):
    m,ims=load('walk'); S=5; bb=bbox_union(ims,range(len(ims))); x0,y0=bb[0]-6,bb[1]-6; x1,y1=bb[2]+6,bb[3]+4
    Lr=Image.new('RGBA',(x1-x0,y1-y0),(0,0,0,0)); Lr.alpha_composite(tint(ims[6].crop((x0,y0,x1,y1)),0.9))
    W=(x1-x0)*S+900; C,D=canvas(W,(y1-y0)*S+150,"Secondary action: what moves besides the walk (red, v44 `walk`)")
    C.paste(up(on_bg(Lr),S),(20,70))
    def path(fn,c,lab,dy):
        pts=[(20+(fn(f)[0]-x0)*S,70+(fn(f)[1]-y0)*S) for f in m]; D.line(pts+[pts[0]],fill=c,width=3)
        for p in pts: D.ellipse([p[0]-3,p[1]-3,p[0]+3,p[1]+3],fill=c)
        xs=[fn(f)[0] for f in m]; ys=[fn(f)[1] for f in m]
        D.text((40+(x1-x0)*S,90+dy),f"{lab}: travels {max(xs)-min(xs):.1f} px across, {max(ys)-min(ys):.1f} px up-down",font=font(17,True),fill=c)
    path(lambda f:f['p'][4],(120,200,220),'free hand',0); path(lambda f:f['p'][0],(120,220,140),'head',34); path(tip,(255,190,60),'sword tip',68)
    tx=40+(x1-x0)*S
    for i,s in enumerate(["The primary action is the legs and hips. The free hand swings","(secondary) and the head bobs a little; the sword rides on the","shoulder and only follows the body.","","Secondary action supports the walk's personality (relaxed, cocky)","and must never compete with the main action. On holds it is","what keeps a pose alive (breathing, the free hand, the gaze)."]):
        D.text((tx,210+i*26),s,font=font(17),fill=FG)
    C.save(O+'secondary_action.png'); print('secondary',C.size)

# 8 exaggeration: same frame, exaggeration layer experiments
if want('exag'):
    sets=[('attack3_7','Uppercut follow-through (`attack3` f7)',[('orig','as keyed'),('neck','neck x1.7')]),('attack1_7','Lunge (`attack1` f7)',[('orig','as keyed'),('arm','sword arm x1.35')]),('jump_56','Landing (`jump` f56)',[('orig','as keyed'),('squash','body squashed to 80%')])]
    cells=[]
    for d,t,v in sets:
        ims=[Image.open(f'/tmp/sfc/exag/{d}/exag_{k}.png').convert('RGBA') for k,_ in v]
        bb=bbox_union(ims,range(len(ims))); cells.append((t,[(im.crop((bb[0]-4,bb[1]-4,bb[2]+4,bb[3]+2)),l) for im,(k,l) in zip(ims,v)]))
    S=3; hmax=max(im.size[1] for _,c in cells for im,_ in c)
    W=int(max(sum(max(sum(im.size[0]*S+10 for im,_ in c),font(17,True).getlength(t)+20)+50 for t,c in cells)+20,1720))
    C,D=canvas(W,hmax*S+220,"Exaggeration layer: the same red frame, keyed vs exaggerated")
    X=20
    for t,c in cells:
        D.text((X,64),t,font=font(17,True),fill=FG); X0=X
        for im,l in c:
            C.paste(up(on_bg(im),S),(X,96+(hmax-im.size[1])*S)); D.text((X+4,100+hmax*S),l,font=font(15,True),fill=(255,190,60) if l!='as keyed' else DIM); X+=im.size[0]*S+10
        X=int(max(X,X0+font(17,True).getlength(t)+20))+50
    notes(D,140+hmax*S,["2D cheats on the 3D rig, for 1-3 frames on the fastest moments only (never in base keys). If you notice it at normal speed it is too much.",
                         "Rendered by the prototype from the same frame with edited points (tools/doc_images/exag.js): experiments, not approved animation."])
    C.save(O+'exaggeration.png'); print('exag',C.size)

# 9 solid drawing: line of action
if want('solid'):
    picks=[('attack1',7,'lunge'),('variant3',9,'thrust'),('runJump',10,'run-jump push'),('attack3',3,'low gather'),('run',6,'run airborne'),('idle',0,'stance')]
    S=3;CW=110; cells=[]
    for clip,j,lab in picks:
        m,ims=load(clip); f=m[j]; bb=ims[j].split()[3].getbbox(); hipx=f['p'][2][0]; x0=int(max(0,min(ims[j].size[0]-CW,hipx-CW/2))); top=bb[1]-4
        cells.append((ims[j].crop((x0,top,x0+CW,bb[3]+2)),f,x0,top,lab,clip,j))
    hmax=max(c[0].size[1] for c in cells); W=len(cells)*(CW*S+14)+40
    C,D=canvas(W,hmax*S+210,"Solid drawing: line of action through red's real poses (head -> hips -> the foot furthest from the head)")
    for i,(im,f,x0,top,lab,clip,j) in enumerate(cells):
        X=20+i*(CW*S+14); Y=70+(hmax-im.size[1])*S; C.paste(up(on_bg(im),S),(X,Y))
        p=f['p']; foot=max((8,10),key=lambda k:math.dist(p[k],p[0]))
        P=lambda q:(X+(q[0]-x0)*S,Y+(q[1]-top)*S)
        D.line([P(p[0]),P(p[2]),P(p[foot])],fill=(255,255,255),width=4)
        for q in (p[0],p[2],p[foot]): x,y=P(q); D.ellipse([x-6,y-6,x+6,y+6],fill=(255,255,255))
        bend=abs(math.degrees(math.atan2(p[2][1]-p[0][1],p[2][0]-p[0][0])-math.atan2(p[foot][1]-p[2][1],p[foot][0]-p[2][0])))%360; bend=min(bend,360-bend)
        D.text((X+4,74+hmax*S),lab,font=font(16,True),fill=FG); D.text((X+4,96+hmax*S),f"`{clip}` f{j} · bend {bend:.0f} deg",font=font(14),fill=DIM)
    notes(D,140+hmax*S,["Action poses have one long, clear line from the head to the pushing foot (bend 1-21 deg here); the stance is the calm vertical.",
                        "Also check twinning: both arms or both legs in the same position looks stiff. In red's run and lunge every limb has its own job."])
    C.save(O+'solid_drawing.png'); print('solid',C.size)

# 10 appeal: personality strip
if want('appeal'):
    picks=[('idle',0,'stance: sword on the shoulder'),('walk',6,'cocky walk'),('aura',4,'"come on" taunt'),('run',6,'low aggressive run'),('attack1',7,'committed lunge')]
    S=3;CW=100; cells=[]
    for clip,j,lab in picks:
        m,ims=load(clip); bb=ims[j].split()[3].getbbox(); hipx=m[j]['p'][2][0]; x0=int(max(0,min(ims[j].size[0]-CW,hipx-CW/2)))
        cells.append((ims[j].crop((x0,bb[1]-4,x0+CW,bb[3]+2)),lab,clip,j))
    hmax=max(c[0].size[1] for c in cells); W=len(cells)*(CW*S+14)+40
    C,D=canvas(W,hmax*S+200,"Appeal: red's personality is in how he holds the sword and how he moves")
    for i,(im,lab,clip,j) in enumerate(cells):
        X=20+i*(CW*S+14); C.paste(up(on_bg(im),S),(X,70+(hmax-im.size[1])*S))
        D.text((X+4,76+hmax*S),lab,font=font(16,True),fill=FG); D.text((X+4,98+hmax*S),f"`{clip}` f{j}",font=font(14),fill=DIM)
    notes(D,140+hmax*S,["Confident and cocky: relaxed stance with the heavy sword resting on the right shoulder, a walk that lets the body move under it,",
                        "a free-hand taunt, then full commitment when he attacks. The same move on blue, purple or green must look like THEM."])
    C.save(O+'appeal.png'); print('appeal',C.size)
