import sys
from PIL import Image
SP='/tmp/claude-0/s/980901168020/scratchpad/g/d/'; F=sys.argv[1].split(','); K=[int(x) for x in sys.argv[2].split(',')]; x0,y0,x1,y1=[int(v) for v in sys.argv[3].split(',')]; x2,y2=[int(v) for v in sys.argv[4].split(',')]
w,h=x1-x0,y1-y0; S=int(sys.argv[5]) if len(sys.argv)>5 else 4
W=Image.new('RGB',(w*S*2*len(K),h*S*len(F)))
for j,f in enumerate(F):
    im=Image.open(SP+f+'.png').convert('RGB')
    for i,k in enumerate(K):
        W.paste(im.crop((400*k+x0,y0,400*k+x1,y1)).resize((w*S,h*S),Image.LANCZOS),(w*S*(2*i),h*S*j))
        W.paste(im.crop((400*k+x2,400+y2,400*k+x2+w,400+y2+h)).resize((w*S,h*S),Image.LANCZOS),(w*S*(2*i+1),h*S*j))
W.save('/tmp/claude-0/s/980901168020/scratchpad/x.png'); print(W.size)
