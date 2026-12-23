import sys
from PIL import Image
S='/tmp/claude-0/s/752809200498/scratchpad/bas/'
k=sys.argv[1:]
o=Image.new('RGB',(1400,700*len(k)))
for i,n in enumerate(k):
    a=[Image.open(S+n+x+'.png').convert('RGB') for x in ('_basamak_uydu_fp','_basamak_yan')]
    w,h=a[0].size
    o.paste(a[0].crop((w//2,h//3,w,h)).resize((700,700)),(0,700*i)); o.paste(a[1].crop((w//4,0,3*w//4,h)).resize((700,700)),(700,700*i))
if len(k)>2: o=o.resize((o.width*2//3,o.height*2//3))
o.save(S+'a.jpg',quality=88)
