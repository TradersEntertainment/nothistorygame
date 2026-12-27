# delik_kapat.py [--yaz] [--cikti=<jpg>] [--ust=.6] [--en=.03: en kisa cevre] [--arka: yalniz sirttakiler] [ad…|hepsi] : kumastaki GERCEK yirtigi (agda acik kenar halkasi; arkasi gorunuyor) kapatir. Halka icine ucgen konur; koseler halkanin kendi yerleri ve kemik agirliklariyla SONA eklenir
# (var olan kose, sira, UV ayni kalir), UV'leri halkanin yanindaki kumasin tek duz noktasina baglanir. Agiz, goz, yaka, paca gibi bilerek acik halkalar atlanir (kafa, el, cok genis, kucuk). Adsiz ya da --yaz'siz yalniz listeler.
import sys,os,glob; import numpy as np; sys.path[:0]=['C:/oyun/arac/kadro','C:/oyun/ot/tools/yuz']; from PIL import Image; import baslik_yumusat as BY
def halkalar(D,I):
    P=D['POSITION'].astype(float); _,g=np.unique(np.round(P,5),axis=0,return_inverse=True); g=g.ravel(); G=g.max()+1; X=np.zeros((G,3)); X[g]=P
    E=np.stack([I[:,[0,1]],I[:,[1,2]],I[:,[2,0]]],1).reshape(-1,2); tr=np.repeat(np.arange(len(I)),3); e=g[E]; s=np.sort(e,1); u,ii,c=np.unique(s[:,0]*G+s[:,1],return_inverse=True,return_counts=True); m=(c[ii.ravel()]==1)&(e[:,0]!=e[:,1]); sonra={}
    for (a,b),(va,vb),t in zip(e[m],E[m],tr[m]): sonra.setdefault(a,[]).append((b,va,vb,t))
    R=[]
    while sonra:
        a=next(iter(sonra)); yol=[]; bas=a
        while a in sonra:
            b,va,vb,t=sonra[a].pop(); 
            if not sonra[a]: del sonra[a]
            yol.append((a,b,va,vb,t)); a=b
            if a==bas: R.append((yol,X)); break
    return R
def sec(D,I,ek,tex,ust):
    P=D['POSITION'].astype(float); W=D['WEIGHTS_0'].astype(float); J=D['JOINTS_0']; disi=[i for i,x in enumerate(ek) if x=='Head' or any(q in x for q in BY.YUZ+('Hand','Finger','Thumb','Index','Middle','Ring','Pinky','Toe','Foot'))]; w=(np.isin(J,disi)*W).sum(1); R=[]
    for yol,X in halkalar(D,I):
        k=[y[0] for y in yol]; Q=X[k]; cv=np.linalg.norm(Q-np.roll(Q,-1,0),axis=1).sum(); v=[y[2] for y in yol]
        if len(yol)<3 or not .03<cv<ust or w[v].max()>.3: continue
        a=np.linalg.norm(sum(np.cross(Q[i]-Q[0],Q[(i+1)%len(Q)]-Q[0]) for i in range(1,len(Q))))/2; nm=D['NORMAL'][v].astype(float).mean(0); R.append((yol,Q,cv,a,nm))
    return R
if __name__=='__main__':
    o=dict(x[2:].split('=') for x in sys.argv[1:] if x[:2]=='--' and '=' in x); A=[a for a in sys.argv[1:] if a[:2]!='--']; ust=float(o.get('ust',.6)); R=[]
    if A==['hepsi']: A=sorted(os.path.basename(f)[:-4] for f in glob.glob(BY.KD+'*.glb') if not os.path.basename(f).startswith(('fatih','tolga','nihat','buro_kose')))
    for ad in A:
        try: b,j,bn,pr,D,I,ek=BY.oku(BY.KD+ad+'.glb')
        except Exception as e: print(ad,'okunamadi',repr(e)[:60]); continue
        f=sorted(glob.glob(BY.KD+ad+'_Color*.jpg')); tex=np.asarray(Image.open(f[0]).convert('RGB').resize((1024,1024))) if f else None; H=[h for h in sec(D,I,ek,tex,ust) if h[2]>float(o.get('en',.03)) and ('--arka' not in sys.argv or h[1][:,0].mean()<-.06)]
        if not H: continue
        top={x:[D[x]] for x in D}; F=[I]; n=len(D['POSITION'])
        for yol,Q,cv,a,nm in H:
            v=np.array([y[2] for y in yol]); ic=np.array([I[y[4]] for y in yol]).ravel(); uv=D['TEXCOORD_0'].astype(float); renk=BY.lab(tex[np.clip((uv[ic][:,1]*1024).astype(int),0,1023),np.clip((uv[ic][:,0]*1024).astype(int),0,1023)]); mk=uv[I[[y[4] for y in yol]]].mean(1); rm=BY.lab(tex[np.clip((mk[:,1]*1024).astype(int),0,1023),np.clip((mk[:,0]*1024).astype(int),0,1023)]); u0=mk[np.abs(rm-np.median(rm,0)).sum(1).argmin()]
            print(f'{ad:22s} cevre {cv:.3f} alan {a*1e4:6.1f} cm2 kenar {len(yol):2d} yer {Q.mean(0).round(3)} boy {(Q.max(0)-Q.min(0)).round(3)} normal {nm.round(1)}',flush=True)
            for x in D: q=D[x][v].copy(); q=np.repeat(u0[None],len(v),0).astype(D[x].dtype) if x=='TEXCOORD_0' else q; top[x].append(q)
            m=list(range(len(v))); T=[]      # kulak kesme: hep en kisa kosegen
            while len(m)>3:
                i=min(range(len(m)),key=lambda i:np.linalg.norm(Q[m[i-1]]-Q[m[(i+1)%len(m)]])); T.append((m[i-1],m[(i+1)%len(m)],m[i])); m.pop(i)
            T.append((m[0],m[2],m[1])); T=np.array(T); T=T+n; F.append(T); n+=len(v)
        if '--yaz' in sys.argv or 'cikti' in o:
            D2={x:np.concatenate(top[x]) for x in D}; I2=np.concatenate(F)
            if 'cikti' in o:
                r=[]; Q=H[int(np.argmax([h[3] for h in H]))]; yw=np.degrees(np.arctan2(Q[4][2],Q[4][0]))
                for Z,K in ((D,I),(D2,I2)): r.append(BY.ciz(Z['POSITION'].astype(float),None,Z['TEXCOORD_0'].astype(float),K,tex,yw,Q[1].mean(0),.12))
                R.append(np.concatenate(r,1))
            if '--yaz' in sys.argv: BY.yaz(ad,b,j,bn,pr,D2,I2)
    if R: k=3; R+=[np.zeros_like(R[0])]*(-len(R)%k); Image.fromarray(np.concatenate([np.concatenate(R[i:i+k],1) for i in range(0,len(R),k)],0).astype(np.uint8)).save(o['cikti'],quality=88)
