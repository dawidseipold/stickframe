import sys,json
from PIL import Image,ImageDraw
src=sys.argv[1]; kind=sys.argv[2] if len(sys.argv)>2 else 'c'; cols=int(sys.argv[3]) if len(sys.argv)>3 else 14
d=f'clean/{src}'; m=json.load(open(d+'/meta.json'))
im=[Image.open(f'{d}/{kind}{j:03d}.png').convert('RGBA') for j in range(len(m))]
W=max(i.size[0] for i in im);H=max(i.size[1] for i in im);s=2
rows=(len(im)+cols-1)//cols
S=Image.new('RGB',(cols*W*s,rows*(H*s+14)),(40,40,46));D=ImageDraw.Draw(S)
for j,x in enumerate(im):
    bg=Image.new('RGBA',x.size,(40,40,46,255));bg.alpha_composite(x)
    X=(j%cols)*W*s;Y=(j//cols)*(H*s+14)
    S.paste(bg.convert('RGB').resize((x.size[0]*s,x.size[1]*s),Image.NEAREST),(X,Y+(H-x.size[1])*s))
    D.text((X+2,Y+H*s),f"{j} {m[j]['ms']}ms",fill=(220,220,220))
S.save(f'{src}_{kind}.png');print(S.size,[(i.size) for i in im[:1]])
