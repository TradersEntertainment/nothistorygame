import numpy as np, sys, os
from PIL import Image, ImageDraw
D=os.path.dirname(os.path.abspath(__file__))+'/ag/'
def yuk(ad):
    v=np.fromfile(D+ad+'.v','<f4').reshape(-1,3); n=np.fromfile(D+ad+'.n','<f4').reshape(-1,3); i=np.fromfile(D+ad+'.i','<i4').reshape(-1,3)
    c=np.fromfile(D+ad+'.c','<f4').reshape(-1,4); q=np.fromfile(D+ad+'.q','<f4')
    return v,n,i,c,q
def ciz(ad, eks=(0,1,2), px=90, zmin=None, tek=None):
    v,n,i,c,q=yuk(ad); u,w,d=eks
    t=v[i]; g=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]);
    P=t[:,:,[u,w]]; Z=t[:,:,d]; a=P.reshape(-1,2).min(0)-.1; b=P.reshape(-1,2).max(0)+.1
    W,H=((b-a)*px).astype(int); im=np.zeros((H,W,3),np.uint8)+30; zb=np.full((H,W),-1e9)
    ls=np.array([.4,.6,.7]); ls/=np.linalg.norm(ls)
    rng=np.random.RandomState(1); pal=rng.randint(70,256,(256,3))
    for k in range(len(i)):
        p=(P[k]-a)*px; p[:,1]=H-1-p[:,1]
        mn=np.maximum(p.min(0).astype(int),0); mx=np.minimum(p.max(0).astype(int)+1,[W-1,H-1])
        if (mx<mn).any(): continue
        X,Y=np.meshgrid(np.arange(mn[0],mx[0]+1),np.arange(mn[1],mx[1]+1))
        A,B,C=p; den=(B[1]-C[1])*(A[0]-C[0])+(C[0]-B[0])*(A[1]-C[1])
        if abs(den)<1e-9: continue
        l0=((B[1]-C[1])*(X-C[0])+(C[0]-B[0])*(Y-C[1]))/den; l1=((C[1]-A[1])*(X-C[0])+(A[0]-C[0])*(Y-C[1]))/den; l2=1-l0-l1
        m=(l0>=-1e-3)&(l1>=-1e-3)&(l2>=-1e-3)
        if not m.any(): continue
        z=l0*Z[k,0]+l1*Z[k,1]+l2*Z[k,2]; s=zb[Y,X]; m&=z>s
        nn=n[i[k]].mean(0); sh=.35+.65*max(0,float(nn@ls)/max(1e-6,np.linalg.norm(nn)))
        mat=int(round(q[i[k][0]]))%256 if tek is None else 0
        col=(pal[mat]*sh).astype(np.uint8)
        im[Y[m],X[m]]=col; zb[Y[m],X[m]]=z[m]
    I=Image.fromarray(im); dr=ImageDraw.Draw(I)
    for x in range(int(np.ceil(a[0])),int(b[0])+1): X=(x-a[0])*px; dr.line([X,H-12,X,H],fill=(255,255,0)); dr.text((X+2,H-12),str(x),fill=(255,255,0))
    for y in range(0,int(b[1])+1): Y=H-1-(y-a[1])*px; dr.line([0,Y,12,Y],fill=(255,255,0)); dr.text((14,Y-6),str(y),fill=(255,255,0))
    dr.text((30,4),ad,fill=(255,255,255)); return I
if __name__=='__main__':
    L=[ciz(a) for a in sys.argv[2:]]
    W=sum(x.width for x in L)+10*len(L); H=max(x.height for x in L); o=Image.new('RGB',(W,H))
    x=0
    for l in L: o.paste(l,(x,H-l.height)); x+=l.width+10
    o.save(sys.argv[1])
