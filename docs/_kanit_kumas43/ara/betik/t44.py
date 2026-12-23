import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import numpy as np
from goster import yaz,KOK
from cekirdek import *; from PIL import Image
import olc
S='/tmp/claude-0/s/986356826775/scratchpad'
ad=[q.strip() for q in open(S+'/sira8.txt')]; k,n=map(int,sys.argv[1].split('/')); ad=sorted(ad)[k::n]; kar=[]
for x in ad:
    m=olc.yukle(S+'/poz2',x); dk=doku_oku(KOK,x); P=deri(m.V,m.J,m.W,m.MW[0]); im,(x0,y0,W,H)=ciz(m,P,20.,egim=0.,doku=dk,s=230.)
    im=im.copy()
    for y in np.arange(.1,1.0,.1):
        r=H-1-int((y-y0)*230); im[r,:6]=(255,0,0); im[r,-6:]=(255,0,0)
        if abs(y-.5)<.01: im[r,:14]=(0,0,255)
    c=im[-235:]; w=c.shape[1]//2; c=c[:,max(0,w-85):w+85]; c=np.pad(c,((235-c.shape[0],0),(0,170-c.shape[1]),(0,0)),constant_values=200); kar.append(yaz(c,x[:26]))
C=15; R=-(-len(kar)//C); kar+= [np.zeros_like(kar[0])]*(C*R-len(kar))
Image.fromarray(np.concatenate([np.concatenate(kar[i*C:(i+1)*C],1) for i in range(R)],0)).save(S+'/k/t44_%d.png'%k)
