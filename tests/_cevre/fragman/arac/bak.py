# bak.py <ad> [kare/sn=2] : cekimin acik penceresinden pafta → C:/oyun/fragman/pafta/<ad>.jpg ; pencereyi, sozleri yazar
import re,sys,subprocess,os,math
from PIL import Image,ImageDraw
import imageio_ffmpeg
FF=imageio_ffmpeg.get_ffmpeg_exe(); ad=sys.argv[1]; fps=float(sys.argv[2]) if len(sys.argv)>2 else 2
K='C:/oyun/fragman/kayit/'; os.makedirs('C:/oyun/fragman/pafta',exist_ok=True)
a=b=None; soz=[]
for l in open(K+ad+'.log',encoding='utf-8',errors='replace'):
    m=re.match(r'MONTAGE (in|out) seg=\d+ frame=(\d+)',l)
    if m: 
        if m[1]=='in': a=int(m[2])/30
        else: b=int(m[2])/30
    elif l.startswith('MONTAGE'): soz.append(l.strip()[:210])
print(ad,'pencere',a,b); print('\n'.join(soz[:24]))
if a is None: sys.exit()
b=b or a+8
W,H=480,270; n=int((b-a)*fps); T='C:/oyun/fragman/pafta/_t_'+ad; os.makedirs(T,exist_ok=True)
[os.remove(T+'/'+x) for x in os.listdir(T)]
subprocess.run([FF,'-v','error','-y','-ss',f'{a+0.034:.3f}','-t',f'{b-a-0.04:.3f}','-i',K+ad+'.avi','-vf',f'fps={fps},scale={W}:{H}',T+'/%04d.png'])
L=sorted(os.listdir(T)); im=Image.new('RGB',(W*4,H*math.ceil(len(L)/4))); d=ImageDraw.Draw(im)
for i,x in enumerate(L):
    p=((i%4)*W,(i//4)*H); im.paste(Image.open(T+'/'+x),p); d.text((p[0]+6,p[1]+4),f'{i/fps:.1f}',fill='yellow')
im.save(f'C:/oyun/fragman/pafta/{ad}.jpg',quality=84); print('kare',len(L))
