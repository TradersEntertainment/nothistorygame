import sys
from PIL import Image
# izgara.py <etiket> "<is>" "<acilar>" [boy]
S='/tmp/claude-0/s/752809200498/scratchpad/st/'
t,is_,ac=sys.argv[1:4]; b=int(sys.argv[4]) if len(sys.argv)>4 else 480
W=[w.split('+')[:2] for w in is_.split(',')]; A=ac.split(',')
o=Image.new('RGB',(b*len(A),b*len(W)))
for r,(k,u) in enumerate(W):
    for c,a in enumerate(A):
        try: i=Image.open(S+f'{t}_{k}_{u}_{a}.jpg')
        except Exception as e: print(e); continue
        o.paste(i.crop((0,0,i.height,i.height)).resize((b,b)),(c*b,r*b))
o.save(S+t+'_K.jpg',quality=88); print(o.size)
