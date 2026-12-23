# her modelde kol inikken iki yandan koltuk/yen çevresi: küçük resim tablosu
import sys,glob,os; sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
from multiprocessing import Pool
from PIL import Image,ImageDraw
import koltuk as K
D='/home/user/nothistorygame/assets/models/g/kadro/'
def is_(ad):
    o=Image.new('RGB',(480,250))
    try:
        d=K.kur(D+ad+'.glb',aci=74,on=5)
        h=abs(d['P'][:,1].max()-d['P'][:,1].min())
        for i,(y,yn) in enumerate((('L',(.8,0,-1)),('R',(.8,0,1)))):
            im,_=K.ciz(d,yn,d['bas'][y+'_Upperarm']+[0.02*h,-.09*h,0],.27*h,N=240); o.paste(Image.fromarray(im),(i*240,0))
    except Exception as e: ImageDraw.Draw(o).text((5,30),str(e)[:60],fill=(255,0,0))
    ImageDraw.Draw(o).text((4,236),ad,fill=(255,255,0)); return ad,o
if __name__=='__main__':
    L=sys.argv[2:]
    with Pool(4) as p: R=p.map(is_,L,1)
    s=4; c=Image.new('RGB',(480*s,250*((len(R)+s-1)//s)))
    for i,(a,o) in enumerate(R): c.paste(o,(i%s*480,i//s*250))
    c.save(sys.argv[1],quality=88)
