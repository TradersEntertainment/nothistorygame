# tel_sil.py [--bul | --yaz | --cikti=<jpg>] ad… : ORTAK PARCA. Kulaktan ya da gozlukten yakaya inen INCE TEL (kupe zinciri, gozluk ipi) uretimde yakaya kaynamis: ustu basa, alti koprucuge bagli, bas donunce cubuk gibi gerilir.
# --bul: kaynasik agda icinden gecen kalinligi R'den ince olan bagli parcalari yazar (bas-boyun arasi; Head payi ve koprucuk payi ile). Ikisi birden varsa kusurdur; tumu Head ise sac telidir, dokunulmaz (deniz).
# Silinen telin iki ucunda acilan kucuk delik cevresindeki kumasin/tenin rengiyle kapanir (yeni kose ve ucgen SONA). Kose sirasi degismez. Eski GLB D:/oyun_gecici/yedek_gece28/KADRO/ altina. Ice alma: bash C:/oyun/arac/ice_hemen.sh
import sys,glob; sys.path[:0]=['C:/oyun/arac/kadro','C:/oyun/ot/tools/yuz']; import numpy as np, baslik_yumusat as BY
from PIL import Image; from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components as CC
R=.007; H=(.74,.93)
AYAR={'saniye':[(.009,.013,.762,.834)],'buro_hatice':[(.024,.060,.742,.859),(.036,.058,.754,.775)]}      # parca kutusu: x0,x1,y0,y1 (iki yan birden)
def bul(ad,h=H,r=R):
    b,j,bn,pr,D,I,ek=BY.oku(BY.KD+ad+'.glb'); P=D['POSITION'].astype(float); N=D['NORMAL'].astype(float); _,g=np.unique(np.round(P*1e4).astype(int),axis=0,return_inverse=True); g=g.ravel(); T=g[I]; n=g.max()+1
    A,B,C=(P[I[:,k]] for k in range(3)); fn=np.cross(B-A,C-A); fn/=np.maximum(np.linalg.norm(fn,axis=1),1e-12)[:,None]; fn[(fn*N[I].mean(1)).sum(1)<0]*=-1; m=(A+B+C)/3; ix=np.where((m[:,1]>h[0])&(m[:,1]<h[1]))[0]; t=np.full(len(I),9.); e1=B[ix]-A[ix]; e2=C[ix]-A[ix]
    for i in ix:
        d=-fn[i]; p=np.cross(d,e2); det=(e1*p).sum(1); ok=np.abs(det)>1e-14; iv=np.where(ok,1/np.where(ok,det,1),0); s=m[i]-A[ix]; u=(s*p).sum(1)*iv; q=np.cross(s,e1); v=(q@d)*iv; tt=(e2*q).sum(1)*iv; k=ok&(u>=0)&(v>=0)&(u+v<=1)&(tt>1e-4)&(ix!=i)
        if k.any(): t[i]=tt[k].min()
    s=t<r; F=T[s]; e=np.r_[F[:,[0,1]],F[:,[1,2]]]; _,l=CC(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(n,n)),False); lt=np.full(len(I),-1); lt[s]=l[F[:,0]]; return b,j,bn,pr,D,I,ek,g,lt
def liste(ad):
    b,j,bn,pr,D,I,ek,g,lt=bul(ad); P=D['POSITION']; J,W=D['JOINTS_0'],D['WEIGHTS_0']; hd=(np.isin(J,[i for i,x in enumerate(ek) if x in('Head','Jaw')])*W).sum(1); kp=(np.isin(J,[i for i,x in enumerate(ek) if 'Clavicle' in x or x.startswith('Spine')])*W).sum(1); o=[]
    for c,n in zip(*np.unique(lt[lt>=0],return_counts=True)):
        v=np.unique(I[lt==c]); a,z=P[v].min(0),P[v].max(0); d=z-a
        if d[1]>.03 and n>5 and d[2]<.03 and d[1]>2*d[2]: o.append((n,a.round(3).tolist(),z.round(3).tolist(),float(hd[v].max().round(2)),float(kp[v].max().round(2))))
    return o
def isle(ad,ks):
    b,j,bn,pr,D,I,ek,g,lt=bul(ad); P=D['POSITION'].astype(float); sil=np.zeros(len(I),bool)
    for c in np.unique(lt[lt>=0]):
        q=P[np.unique(I[lt==c])]
        if any(q[:,0].min()>=k[0]-.001 and q[:,0].max()<=k[1]+.001 and q[:,1].min()>=k[2]-.001 and q[:,1].max()<=k[3]+.001 for k in ks): sil|=lt==c
    # yalniz silinenlerle kose paylasan kirintilar (telin ucunda kalan) da gider
    for _ in range(4):
        kal=np.bincount(g[I[~sil]].ravel(),minlength=g.max()+1); e={}
        for t in np.where(~sil)[0]:
            for a in range(3): x=tuple(sorted((g[I[t,a]],g[I[t,(a+1)%3]]))); e.setdefault(x,[]).append(t)
        es=set(g[I[sil]].ravel()); ek_=[t for t in {t for v in e.values() for t in v if len(v)==1} if sum(len(e[tuple(sorted((g[I[t,a]],g[I[t,(a+1)%3]])))])==1 for a in range(3))>=2 and any(x in es for x in g[I[t]])]
        if not ek_: break
        sil[ek_]=True
    K=I[~sil]; eski={}
    for t in I:
        for a in range(3): x=tuple(sorted((g[t[a]],g[t[(a+1)%3]]))); eski[x]=eski.get(x,0)+1
    yeni={}
    for t in K:
        for a in range(3): u,v=t[a],t[(a+1)%3]; yeni.setdefault(tuple(sorted((g[u],g[v]))),[]).append((u,v,t))
    ac={}      # acilan kenarlar: ucgendeki yonu ters cevrilir
    for x,v in yeni.items():
        if len(v)==1 and eski[x]>1 and x[0]!=x[1]: u,w,t=v[0]; ac[g[w]]=(g[u],w,u,t)
    D={k:v.copy() for k,v in D.items()}; no=len(P); ekk={k:[] for k in D}; ekI=[]; say=[]
    while ac:
        b0=next(iter(ac)); h=[]; x=b0
        while x in ac: q=ac.pop(x); h.append(q); x=q[0]
        if len(h)<3: say.append(-len(h)); continue
        al=[np.linalg.norm(np.cross(P[t[1]]-P[t[0]],P[t[2]]-P[t[0]])) for *_,t in h]; z=h[int(np.argmax(al))][3]; r=[q[1] for q in h]; k0=no      # renk: cevredeki en buyuk ucgenin ortasi
        for i in r:
            for k in D: ekk[k].append(D['TEXCOORD_0'][z].mean(0) if k=='TEXCOORD_0' else D[k][i])
            no+=1
        N=D['NORMAL'][r].mean(0)
        for a in range(1,len(r)-1): ekI.append([k0,k0+a,k0+a+1])
        say.append(len(h))
    for k in D: D[k]=np.r_[D[k],np.array(ekk[k],D[k].dtype).reshape(-1,*D[k].shape[1:])] if ekk[k] else D[k]
    print(ad,'silinen ucgen',int(sil.sum()),'kapanan delik (kenar)',say,'yeni kose',no-len(P)); return b,j,bn,pr,D,np.r_[K,np.array(ekI,int).reshape(-1,3)]
if __name__=='__main__':
    ads=[a for a in sys.argv[1:] if a[:2]!='--']; ck=[a[8:] for a in sys.argv if a.startswith('--cikti=')]; Q=[]
    for ad in ads or AYAR:
        if '--bul' in sys.argv:
            for o in liste(ad): print(ad,*o,'<-- KAYNAMIS' if o[3]>.6 and o[4]>.5 else '')
            continue
        x=isle(ad,AYAR[ad])
        if ck:
            D,I=x[4],x[5]; t=np.asarray(Image.open(sorted(glob.glob(BY.KD+ad+'_Color*.jpg'))[0]).convert('RGB').resize((1024,1024))); Q.append(np.concatenate([BY.ciz(D['POSITION'].astype(float),None,D['TEXCOORD_0'].astype(float),I,t,a,np.array([.02,.81,0]),.09) for a in (0,90,-90,40,-40)],1))
        if '--yaz' in sys.argv: BY.yaz(ad,*x); print(ad,'yazildi')
    if Q: Image.fromarray(np.concatenate(Q,0).astype(np.uint8)).save(ck[0],quality=90)
