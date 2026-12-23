import sys
from PIL import Image
o=sys.argv[1]; n=int(sys.argv[2]); fs=sys.argv[3:]
w=960 if n==2 else 800; h=w*9//16
W=Image.new('RGB',(w*n,h*((len(fs)+n-1)//n)))
for i,f in enumerate(fs): W.paste(Image.open(f).convert('RGB').resize((w,h),Image.LANCZOS),(w*(i%n),h*(i//n)))
W.save(o,quality=88)
