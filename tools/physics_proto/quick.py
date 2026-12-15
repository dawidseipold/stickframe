from model import WORK
import json,sys
from PIL import Image,ImageDraw
def sheet(name,every=6,view='side',cols=10):
    D=json.load(open(f'{WORK}/sim_{name}.json')); fr=D['frames'][::every]
    W,H,S=220,200,90
    im=Image.new('RGB',(W*cols,H*((len(fr)+cols-1)//cols)),'white'); dr=ImageDraw.Draw(im)
    P=(lambda p:(p[0],p[2])) if view=='side' else (lambda p:(p[1],p[2]))
    for i,f in enumerate(fr):
        ox=(i%cols)*W+W/2; oy=(i//cols)*H+H-10
        g=lambda n:(ox+P(f['S'][n])[0]*S, oy-P(f['S'][n])[1]*S)
        dr.line([(ox-W/2,oy),(ox+W/2,oy)],fill='gray')
        for a,b,c in [('head','neck','red'),('neck','hips','red'),('neck','elbow_l','blue'),('elbow_l','hand_l','blue'),('neck','elbow_r','red'),('elbow_r','hand_r','red'),('hips','knee_l','blue'),('knee_l','ankle_l','blue'),('hips','knee_r','red'),('knee_r','ankle_r','red'),('hilt','tip','black')]:
            dr.line([g(a),g(b)],fill=c,width=2)
        x,y=g('head'); dr.ellipse([x-8,y-8,x+8,y+8],outline='red')
        cx=ox+P(f['com'])[0]*S; dr.ellipse([cx-3,oy-3,cx+3,oy+3],fill='orange')
        if f.get('xi'): xx=ox+(f['xi'][0] if view=='side' else f['xi'][1])*S; dr.line([xx-4,oy-4,xx+4,oy+4],fill='red',width=2)
        dr.text((ox-W/2+4,oy-H+14),f"{f['t']:.2f}",fill='black')
    im.save(f'{WORK}/q_{name}_{view}.png')
for a in sys.argv[1:]:
    n,_,v=a.partition(':'); sheet(n,view=v or 'side')
