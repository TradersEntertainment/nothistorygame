# bak.py <çıktı.jpg> <sütun> bin:px,py,pz:bx,by,bz:fov …
import sys,subprocess,os
from PIL import Image
S='/tmp/claude-0/s/977169568003/scratchpad/isd_onizle/'
o,su=sys.argv[1],int(sys.argv[2]); W,H=960,540
ims=[]
for i,a in enumerate(sys.argv[3:]):
    if '@' in a:
        import json,math
        b,ad=a.split('@'); k=json.load(open(S+'kam_y.json'))[ad]; y=math.radians(k[3]); e=math.radians(k[4])
        p=','.join('%.3f'%v for v in k[:3]); f=str(k[5])
        q='%.3f,%.3f,%.3f'%(k[0]+math.sin(y)*math.cos(e)*10,k[1]+math.sin(e)*10,k[2]-math.cos(y)*math.cos(e)*10)
    else: b,p,q,f=a.split(':')
    t=S+f'_t{i}.ppm'
    r=subprocess.run([S+'ras',S+b+'.bin',str(W),str(H),t]+p.split(',')+q.split(',')+[f],capture_output=True,text=True)
    ims.append(Image.open(t).copy()); os.remove(t)
n=(len(ims)+su-1)//su
im=Image.new('RGB',(W*su,H*n))
for i,a in enumerate(ims): im.paste(a,((i%su)*W,(i//su)*H))
im.save(S+o,quality=88)
