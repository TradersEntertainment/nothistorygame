import sys; sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
from PIL import Image
import koltuk as K
o=Image.new('RGB',(2000,1000))
for r,(aci,on) in enumerate(((66,12),(80,-14))):
    d=K.kur(sys.argv[1],aci=aci,on=on)
    for i,(y,yn) in enumerate((('L',(.7,0,-1)),('L',(1,0,-.2)),('R',(.7,0,1)),('R',(1,0,.2)))):
        im,_=K.ciz(d,yn,d['bas'][y+'_Upperarm']+[0.03,-.09,0],.2,N=500); o.paste(Image.fromarray(im),(i*500,r*500))
o.save(sys.argv[2])
