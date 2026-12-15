import sys; sys.path.insert(0,'/tmp/sfc')
from lib import *
m,ims=load('skill2','f')
js=[29,31,33,36,40,44,48,52,56,60,64,68]
lab={29:'spin trail',31:'last spin',33:'contact = source',36:'violent growth',40:'fire masses',44:'peak',48:'breaking up',52:'smoke takes over',56:'smoke',60:'smoke drifts',64:'thinning',68:'clear'}
bb=None
for j in js:
    b=ims[j].split()[3].getbbox(); bb=b if bb is None else (min(bb[0],b[0]),min(bb[1],b[1]),max(bb[2],b[2]),max(bb[3],b[3]))
crop=(bb[0]-4,bb[1]-4,bb[2]+4,bb[3]+4); cw=crop[2]-crop[0]; ch=crop[3]-crop[1]
S=1 if cw>250 else 2; cols=6; pad=24; cell=cw*S+10
C=Image.new('RGB',(cols*cell+2*pad,2*(ch*S+50)+150),BG); D=ImageDraw.Draw(C)
D.text((pad,14),"Explosion development: Dawid's red skill (v44 `skill2`), selected frames",font=font(26,True),fill=FG)
for i,j in enumerate(js):
    r,c=divmod(i,cols); X=pad+c*cell; Y=60+r*(ch*S+50)
    C.paste(up(on_bg(ims[j].crop(crop)),S),(X,Y))
    D.text((X+4,Y+ch*S+4),f"{j}  {lab[j]}",font=font(16,True),fill=FG)
y=60+2*(ch*S+50)+6
for k,l in enumerate(["Source at the contact point, violent growth in a few frames, readable masses of fire, then it breaks into several forms and slower smoke takes over.",
                      "Every frame changes shape (simulated, never a scaled preset). The fighter stays readable; smoke may cover him only while he stands up at the end."]):
    D.text((pad,y+k*26),l,font=font(17),fill=FG)
C=C.crop((0,0,C.size[0],y+70)); C.save('/tmp/sfc/out/explosion_development.png'); print(C.size,cw,ch)
