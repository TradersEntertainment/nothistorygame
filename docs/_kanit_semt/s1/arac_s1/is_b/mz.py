# mz.py <tur> <ad1,ad2,…> <çıktı> [sütun]
import sys;from PIL import Image
S='/tmp/claude-0/s/977169568003/scratchpad';a=sys.argv[2].split(',');n=int(sys.argv[4]) if len(sys.argv)>4 else 2
W,H=960,540
im=Image.new('RGB',(W*n,H*((len(a)+n-1)//n)))
for i,x in enumerate(a):im.paste(Image.open(f'{S}/kare/is_b_{sys.argv[1]}/{x}.jpg').convert('RGB').resize((W,H)),((i%n)*W,(i//n)*H))
im.save(S+'/is_b_ara/'+sys.argv[3],quality=92)
