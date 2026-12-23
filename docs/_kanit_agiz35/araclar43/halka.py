# halka.py <model…>: kesim halkasında yama dokusu ile gövde dokusu arasındaki ton farkı (sRGB 0–255), saat yönüyle
import sys,io; sys.path.insert(0,'/home/user/nothistorygame/tools/yuz'); sys.path.insert(0,'/home/user/nothistorygame/tools/agiz35')
ms=sys.argv[1:]; sys.argv=['x']
import numpy as np, yama, json
from ortak import *
from PIL import Image
from scipy.spatial import cKDTree
from scipy.ndimage import map_coordinates
from glb import oku as ho
def resim(j,b,mat):
    t=j['materials'][mat]['pbrMetallicRoughness']['baseColorTexture']['index']; im=j['images'][j['textures'][t]['source']]; bv=j['bufferViews'][im['bufferView']]; o=bv.get('byteOffset',0)
    return np.asarray(Image.open(io.BytesIO(b[o:o+bv['byteLength']])).convert('RGB')).astype(float)
def orn(t,uv):
    h,w=t.shape[:2]; return np.stack([map_coordinates(t[...,k],[uv[:,1]%1*h-.5,uv[:,0]%1*w-.5],order=1,mode='nearest') for k in range(3)],-1)
AY=json.load(open('/home/user/nothistorygame/tools/agiz35/ayar.json'))
for m in ms:
    j,b=ho('/home/user/nothistorygame/assets/models/g/kadro/%s.glb'%m)[:2]
    py=j['meshes'][-1]['primitives'][0]; V=yama.acc(j,b,py['attributes']['POSITION']).astype(float); Uy=yama.acc(j,b,py['attributes']['TEXCOORD_0']).astype(float)
    ty=resim(j,b,py['material']); best=None
    P=[];C=[]
    for me in j['meshes'][:-1]:
        for pe in me['primitives']:
            if 'TEXCOORD_0' not in pe['attributes'] or 'baseColorTexture' not in j['materials'][pe['material']].get('pbrMetallicRoughness',{}): continue
            P.append(yama.acc(j,b,pe['attributes']['POSITION']).astype(float)); C.append(orn(resim(j,b,pe['material']),yama.acc(j,b,pe['attributes']['TEXCOORD_0']).astype(float)))
    P=np.concatenate(P);C=np.concatenate(C); d,ix=cKDTree(P).query(V); q=np.nonzero(d<1.5e-5)[0]
    cy=orn(ty,Uy[q]); T=cKDTree(P); ce=np.array([(lambda K:K[np.abs(K-cy[n]).max(1).argmin()])(C[T.query_ball_point(V[i],2e-5)]) for n,i in enumerate(q)])
    a=AY[m]; s=-V[q,2] if abs(V[q,2]).max()>abs(V[q,0]).max() and False else V[q,2]; t=V[q,1]-a['y0']; ph=np.degrees(np.arctan2(t,V[q,2]-a.get('z0',0)))%360
    f=(cy-ce); o=np.argsort(ph); say=0
    big=[(int(ph[i]),*(f[i].round().astype(int)),*(ce[i].round().astype(int))) for i in o if abs(f[i]).max()>14]
    print("%-13s kose %3d ort %.1f en %3.0f | "%(m,len(q),np.abs(f).mean(),np.abs(f).max())+" ".join("%d(%.1f):%+d"%(ph[i],abs(V[q[i],2])*1e3,round(f[i].mean())) for i in o if abs(f[i]).max()>14))
