# kafa_bak.py <ad,ad2> <cikti.jpg> [klasor] : tasinan basin (asker_on.py ciktisi) govdeyle birlikte hizli on/yan/arka izi, Blender'siz
import sys,numpy as np; sys.path.insert(0,'C:/oyun/arac/donem1815'); from PIL import Image,ImageDraw; from govde import Govde; from asker_tablo import ASKER
A=sys.argv[1].split(','); G=sys.argv[3] if len(sys.argv)>3 else 'D:/oyun_gecici/donem1815/'; T=Image.new('RGB',(1890,600*len(A)),(170,176,184)); D=ImageDraw.Draw(T)
al=lambda im,m:im[m[:,1].astype(int).clip(0,im.shape[0]-1),m[:,0].astype(int).clip(0,im.shape[1]-1)]
for r,ad in enumerate(A):
    z=np.load(G+ad+'_kafa.npz'); g=np.load(G+ad+'_govde.npz'); nb=int(g['nb']); im=np.asarray(Govde(ASKER[ad]['govde']).doku().convert('RGB')); fg=g['F'][g['F'].max(1)<nb]; fg=fg[(g['V'][fg][:,:,1].min(1)>.74)&(abs(g['V'][fg][:,:,2]).max(1)<.12)]
    V=np.r_[z['V'],g['V'][:nb]]; F=np.r_[z['F'],fg+len(z['V'])]; c=np.r_[al(z['serit'],z['uv'][z['F']].mean(1)),al(im,g['UV'][fg].mean(1)*[im.shape[1],im.shape[0]])]
    for k,(ax,s,der,y) in enumerate(((2,1,0,1),(0,1,2,1),(2,-1,0,-1))):
        for i in np.argsort(V[F][:,:,der].mean(1)*y): D.polygon([(315+630*k+s*p[ax]*2700,600*r+500-(p[1]-.77)*2700) for p in V[F[i]]],fill=tuple(int(x) for x in c[i]))
T.save(sys.argv[2],quality=90)
