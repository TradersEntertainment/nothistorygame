import sys,os
sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import numpy as np
from glb import oku,acc
from cekirdek import *
from PIL import Image
K='/home/user/nothistorygame/'
def glb_model(ad):
    j,b=oku(K+'assets/models/g/kadro/%s.glb'%ad)
    m=Model.__new__(Model)
    p=j['meshes'][0]['primitives'][0]; at=p['attributes']
    m.V=acc(j,b,at['POSITION']).astype(float); m.N=acc(j,b,at['NORMAL']).astype(float); m.UV=acc(j,b,at['TEXCOORD_0']); m.C=np.ones((len(m.V),4))
    m.F=acc(j,b,p['indices']).ravel().reshape(-1,3).astype(np.int32)
    m.J=acc(j,b,at['JOINTS_0']).astype(np.int32); m.W=acc(j,b,at['WEIGHTS_0']).astype(float)
    m.kemik=[j['nodes'][i]['name'] for i in j['skins'][0]['joints']]
    return m
if __name__=='__main__':
    for ad in sys.argv[2:]:
        m=glb_model(ad); d=doku_oku(K,ad)
        # model +X'e bakar -> +Z
        P=np.stack([-m.V[:,2]*1.8,m.V[:,1]*1.8,m.V[:,0]*1.8],1)
        ims=[]
        for y in (0,45,180):
            im,_=ciz(m,P,y,doku=d,s=300); ims.append(im)
        # alttan ve kesit: ön yarısı atılmış
        orta=P[m.F].mean(1)
        im,_=ciz(m,P,0,doku=d,s=300,tri=(orta[:,2]<np.median(P[:,2]))); ims.append(im)
        im,_=ciz(m,P,0,egim=-60,doku=d,s=300); ims.append(im)
        h=max(i.shape[0] for i in ims)
        Image.fromarray(np.concatenate([np.pad(i,((h-i.shape[0],0),(0,6),(0,0)),constant_values=200) for i in ims],1)).save(sys.argv[1]+'/ham_%s.png'%ad)
