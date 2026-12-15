import sys; sys.path.insert(0,'/tmp/sfc')
from lib import *
def crop_bb(im,pad=6):
    bb=im.split()[3].getbbox(); return im.crop((max(0,bb[0]-pad),max(0,bb[1]-pad),min(im.size[0],bb[2]+pad),min(im.size[1],bb[3]+pad)))
_,a1=load('attack1','f'); _,s2=load('skill2','f')
y=Image.open('/home/claude/stickframe/docs/style/img/yellow_smear.png').convert('RGBA'); y=y.crop((0,0,y.size[0],int(y.size[1]*0.84)))
panels=[(crop_bb(a1[5]),"Arc smear on the swing","red `attack1` frame 5: the whole arc the\nsword covers is drawn as one jagged shape"),
        (crop_bb(a1[7]),"Trail after the hit","frame 7: the arc stays for a frame and\nbreaks up; arm stays extended"),
        (crop_bb(s2[24]),"Spin trail","red `skill2` frame 24: the trail follows\nthe body rotation in a somersault"),
        (crop_bb(a1[6]),"Impact frame","frame 6: one frame of inverted look\n(outline only) on the hit"),
        (y,"Yellow (style reference)","jagged smear on a limb: broken,\nsaw-tooth edges, never a soft blur")]
S=3; pad=24; hmax=max(p[0].size[1] for p in panels[:4])*S; panels[4]=(panels[4][0].resize((int(panels[4][0].size[0]*hmax/panels[4][0].size[1]),hmax),Image.NEAREST),)+panels[4][1:]
Wt=sum(max(p[0].size[0]*S,330)+40 for p in panels[:4])+panels[4][0].size[0]+2*pad
C=Image.new('RGB',(Wt,hmax+230),BG); D=ImageDraw.Draw(C)
D.text((pad,14),"Smears and impact frames in the real style (Dawid's red clips + the Yellow reference)",font=font(28,True),fill=FG)
X=pad
for i,(im,t,n) in enumerate(panels):
    sc=S if i<4 else 1
    big=up(on_bg(im),sc) if sc>1 else on_bg(im)
    Y=70+hmax-big.size[1]; C.paste(big,(X,Y))
    D.text((X,70+hmax+12),t,font=font(20,True),fill=FG)
    for k,l in enumerate(n.split('\n')): D.text((X,70+hmax+40+k*22),l,font=font(16),fill=DIM)
    X+=max(big.size[0],330)+40
D.text((pad,70+hmax+100),"Rules: smears only on the fastest 1-2 frames, shape follows the real path of the sword or limb, edges jagged, never on holds, never hiding the impact.",font=font(17),fill=FG)
C=C.crop((0,0,Wt,70+hmax+140)); C.save('/tmp/sfc/out/smears.png'); print(C.size)
