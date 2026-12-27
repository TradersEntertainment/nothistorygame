# sac_ucu.py [--yaz] [--cikti=<jpg>] [--y=.83,.905] [--en=.045] ad… : ensede ucgen ucgen kesilmis (testere) sac kenarini duzler: iki uc arasindaki centik sac renginde ucgenle dolar, sacin icindeki kucuk
# acik halka (kulak arkasi delik) kapanir. Var olan kose, sira, UV ayni; yeni koseler sona eklenir. Yalniz kafanin arkasi (x<0), koyu (sac) ucgenlerin acik kenari. --y: model boyunda aralik (sapka kenari disarida).
import sys,os,glob; import numpy as np; sys.path[:0]=['C:/oyun/arac/kadro','C:/oyun/ot/tools/yuz']; from PIL import Image; import baslik_yumusat as BY
o=dict(x[2:].split('=') for x in sys.argv[1:] if x[:2]=='--' and '=' in x); A=[a for a in sys.argv[1:] if a[:2]!='--']; ya,yu=[float(x) for x in o.get('y','.83,.905').split(',')]; EN=float(o.get('en',.045)); LK=float(o.get('koyu',26)); R=[]
for ad in A:
    b,j,bn,pr,D,I,ek=BY.oku(BY.KD+ad+'.glb'); P=D['POSITION'].astype(float); N=D['NORMAL'].astype(float); W=D['WEIGHTS_0'].astype(float); J=D['JOINTS_0']; uv=D['TEXCOORD_0'].astype(float); n=len(P)
    tex=np.asarray(Image.open(sorted(glob.glob(BY.KD+ad+'_Color*.jpg'))[0]).convert('RGB').resize((1024,1024))); _,g=np.unique(np.round(P,5),axis=0,return_inverse=True); g=g.ravel(); G=g.max()+1
    X=np.zeros((G,3)); X[g]=P; NG=np.zeros((G,3)); np.add.at(NG,g,N); hd=np.zeros(G); np.maximum.at(hd,g,(np.isin(J,[i for i,x in enumerate(ek) if x=='Head'])*W).sum(1)); c=uv[I].mean(1); L=BY.lab(tex[np.clip((c[:,1]*1024).astype(int),0,1023),np.clip((c[:,0]*1024).astype(int),0,1023)]); sac=L[:,0]<LK
    E=np.stack([I[:,[0,1]],I[:,[1,2]],I[:,[2,0]]],1).reshape(-1,2); tr=np.repeat(np.arange(len(I)),3); e=g[E]; s=np.sort(e,1); _,ii,cc=np.unique(s[:,0]*G+s[:,1],return_inverse=True,return_counts=True); m=(cc[ii.ravel()]==1)&(e[:,0]!=e[:,1])&sac[tr]; m&=(hd[e]>.5).all(1)&(X[e][:,:,0]<.0).all(1)&(X[e][:,:,1]>ya).all(1)&(X[e][:,:,1]<yu).all(1)
    son={}; 
    for (a,b_),(va,vb),t in zip(e[m],E[m],tr[m]): son.setdefault(a,[]).append((b_,va,vb,t))
    kn=[(a,x[0],x[1],x[2],x[3]) for a in son for x in son[a]]; T=[]; Vk=[]; el=0
    while True:      # her turda en kisa kopru: a->b, b->c ardisik acik kenar; ucgen (b,a,c)
        bas={}; [bas.setdefault(k[0],[]).append(k) for k in kn]; en=None
        for k in kn:
            for q in bas.get(k[1],[]):
                a,b_,c_=k[0],k[1],q[1]
                if a==c_: continue
                d=np.linalg.norm(X[a]-X[c_]); nn=np.cross(X[a]-X[b_],X[c_]-X[b_]); al=np.linalg.norm(nn)
                if d>EN or al<2e-7 or (nn@(NG[a]+NG[b_]+NG[c_]))/al/max(np.linalg.norm(NG[a]+NG[b_]+NG[c_]),1e-9)<.35: continue
                if en is None or d<en[0]: en=(d,k,q)
        if en is None or el>400: break
        _,k,q=en; el+=1; T.append((k,q)); kn.remove(k); kn.remove(q); ters=[z for z in kn if z[0]==q[1] and z[1]==k[0]]
        if ters: kn.remove(ters[0])      # halka kapandi
        else: kn.append((k[0],q[1],k[2],q[3],k[4]))
    top={x:[D[x]] for x in D}; F=[I]; nn_=n
    for k,q in T:
        v=np.array([k[3],k[2],q[3]]); u0=uv[I[k[4]]].mean(0)
        for x in D: z=D[x][v].copy(); top[x].append(np.repeat(u0[None],3,0).astype(D[x].dtype) if x=='TEXCOORD_0' else z)
        F.append(np.array([[nn_,nn_+1,nn_+2]])); nn_+=3
    al=sum(np.linalg.norm(np.cross(P[k[2]]-P[k[3]],P[q[3]]-P[k[3]]))/2 for k,q in T); print(f'{ad:18s} acik sac kenari {m.sum()} dolan ucgen {len(T)} alan {al*1e4*3.2:.1f} cm2',flush=True)
    if not T: continue
    D2={x:np.concatenate(top[x]) for x in D}; I2=np.concatenate(F)
    if 'cikti' in o:
        r=[]; mer=np.array([0,(ya+yu)/2,0])
        for Z,K in ((D,I),(D2,I2)):
            for yw in (180,140,-140): r.append(BY.ciz(Z['POSITION'].astype(float),None,Z['TEXCOORD_0'].astype(float),K,tex,yw,mer,.1))
        R.append(np.concatenate(r,1))
    if '--yaz' in sys.argv: BY.yaz(ad,b,j,bn,pr,D2,I2)
if R: Image.fromarray(np.concatenate(R,0).astype(np.uint8)).save(o['cikti'],quality=88)
