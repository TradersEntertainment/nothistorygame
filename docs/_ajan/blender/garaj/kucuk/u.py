import sys
from PIL import Image
g=sys.argv[1]; W=Image.new('RGB',(1800,1560))
k=lambda f,b,x,y,w,h: W.paste(Image.open('/root/is/lab/'+g+'/'+f+'.jpg').crop(b).resize((w,h),3),(x,y))
k('hikmet',(870,130,1390,630),0,0,900,865); k('oyuncu',(620,240,980,640),900,0,900,865); k('oyuncu',(0,0,1600,900),0,870,900,506); k('panel',(0,0,700,560),900,870,860,688)
W.save('/root/is/goz/k/'+g+'.png')
