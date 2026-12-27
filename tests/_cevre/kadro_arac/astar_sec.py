# astar_sec.py <dok2> <dok2a> <ilk> [--yaz] [--cikti=<klasör>] [ad…|hepsi] : g_deri'nin etek astarı (koyu köşeli üçgeni eteğin baskın renginde DÜZ boyar) hangi üçgende yanlış, ölçer; doğrusunu
# kumas/<ad>.json "ge" listesine yazar (g_deri_kumas.gd _geri_al). dok2: oyundaki ağ ve duruşlar (kadro_dok.tscn); dok2a: aynı döküm GDERI_ASTAR0=1 GDERI_AG0=1 --pozsuz=1; ilk: kadro_ilk.tscn.
# Kural (üçgen parçası başına): özgün dokusu kara değilse (ya da çevresi de o renkteyse) özgün dokuya döner. Kara yüz boyalı kalır ama rengi eteğin baskın rengi değil, AĞDA KOMŞU görünen kumaşın rengidir.
import sys,os,json,glob; import numpy as np; sys.path.insert(0,'C:/oyun/arac/kadro'); from scipy.spatial import cKDTree
import kumas_esle as KE, pay_benzet as PB, kumas_boya_duz as KB, copy
KARA=30.; TON=.8; PAY_EN=.14
def ilk(yol,ad): b=open('%s/%s.ilk.bin'%(yol,ad),'rb').read(); n,k=np.frombuffer(b[:8],'<i4'); return np.frombuffer(b[8:8+n*12],'<f4').reshape(-1,3).astype(float),np.frombuffer(b[8+n*12:8+n*20],'<f4').reshape(-1,2).astype(float),np.frombuffer(b[8+n*20:],'<i4').reshape(-1,3)
duz=lambda m:(lambda u:np.abs(u-u[:,:1]).max((1,2))<1e-7)(m.uv[m.ix])
def boyali(m,a,vi):      # doner: boyali ucgen sirasi (iki agda ayni), ozgun UV, GLB kose anahtarlari (m.ix sirasi)
    if len(m.ix)!=len(a.ix): return None
    if len(vi)>len(a.v): return np.zeros(0,int),None,None      # oyunda bu ad baska modeli giyer (halil -> halil2)
    d=duz(m)&~duz(a); t=np.where(d)[0]; n=len(vi)
    if not len(t): return t,None,None
    u=a.uv[a.ix[t]]; s={}
    for k in range(n): s.setdefault(tuple(a.v[k].tolist()),k)
    k=a.ix[t].copy(); bad=k>=n
    for i,j in zip(*np.where(bad)): k[i,j]=s.get(tuple(a.v[k[i,j]].tolist()),-1)
    ok=(k>=0).all(1); return t[ok],u[ok],KE.yv(vi[k[ok]]*1e4)
def nb_bul(m,a,ad,vi,ui,xi):      # kumas json'unun duz boyadigi (nb) ucgenler: doner (sira, ozgun UV, anahtar, nb sirasi)
    f=KE.K+ad+'.json'
    if not os.path.exists(f): return None
    r=KB.coz_json(ad)
    if not len(r['nb']): return None
    D=KB.dugum(vi,r['K']); B={tuple(x[:3]):i for i,x in enumerate(r['nb'].tolist())}; T=D[xi]; ok=(T>=0).all(1); no=np.where(ok)[0]; U=KB.uclu(T[ok]); hd=[(i,B.get(tuple(x),-1)) for i,x in zip(no,U.tolist())]; hd=[h for h in hd if h[1]>=0]
    if not hd: return None
    # dokumde ayni yerdeki duz ucgen: GLB kosesinin son yeri a.v[k] (sira ayni)
    g={}; 
    for t in np.where(duz(a))[0]: g.setdefault(tuple(sorted(tuple(p) for p in a.v[a.ix[t]].tolist())),t)
    kolda=(a.we*np.isin(a.bo,[i for i,x in enumerate(a.kad) if any(y in x for y in ('arm','Arm','Hand','Clavicle','Finger','Thumb','Index','Middle','Ring','Pinky'))])).sum(1)>.2; o=[]
    for i,q in hd:
        t=g.get(tuple(sorted(tuple(p) for p in a.v[xi[i]].tolist())))
        if t is None or kolda[a.ix[t]].any(): continue      # yen ve bilek lekesi boyasi ayri is (kol): dokunulmaz
        p=[tuple(x) for x in a.v[a.ix[t]].tolist()]; w=[tuple(x) for x in a.v[xi[i]].tolist()]; j=[w.index(x) for x in p]; k=xi[i][j]; o.append((t,ui[k],KE.yv(vi[k]*1e4),q))
    return o,len(hd),r
def ortla(m,uv): O=KB.ornek(m,uv); return np.median(O,1),O.max(2)
def gor(m,duruslar,boy=460):
    s={}
    for i in duruslar: s[i]=KB.gorunen(m,m.T[i],boy=boy,yaw=range(0,360,45),eg=(6,25))
    return s
def sec(ad,m,a,vi,ui,xi,v=False):
    if len(vi)>len(a.v): return None
    b=boyali(m,a,vi)
    if b is None: return 'ucgen sayisi tutmuyor'
    t,u,K=b
    n0=nb_bul(m,a,ad,vi,ui,xi); nbs=np.full(len(t),-1); nr=None
    if n0:
        o,hd,nr=n0; dl={x for x in t.tolist()}; o=[x for x in o if x[0] not in dl]
        if o: t=np.r_[t,[x[0] for x in o]].astype(int); u=np.concatenate([u,[x[1] for x in o]]) if u is not None and len(u) else np.array([x[1] for x in o]); K=np.concatenate([K,[x[2] for x in o]]) if K is not None and len(K) else np.array([x[2] for x in o]); nbs=np.r_[nbs,[x[3] for x in o]].astype(int)
    if not len(t): return None
    med,par=ortla(m,u); kara=(par<KARA).mean(1); kar=kara>.5
    # ag komsulugu (yer): boyali parcanin cevresindeki boyasiz ve kara olmayan yuzlerin rengi
    g=np.unique(np.round(a.v,5),axis=0,return_inverse=True)[1].ravel(); G=g[a.ix]; ko=[[] for _ in range(g.max()+1)]
    for i,x in enumerate(G):
        for j in x: ko[j].append(i)
    bo=np.zeros(len(a.ix),bool); bo[t]=True; A=KB.ornek(m,a.uv[a.ix]); amed=np.median(A,1); aluma=amed.max(1); ki=np.zeros(len(a.ix),bool); ki[t[kar]]=True      # ki: kara ozgun
    kaynak=(aluma>=KARA)&~duz(a)&~ki
    # komsu rengi yalniz etekte gercek yeri olan kumastan alinir: serit, bilek teni, cizme agzi gibi az yer kaplayan renk kaynak olmaz (Kesis'in yirtmaci ten rengi oluyordu)
    from skimage.color import rgb2lab
    P=a.v[a.ix]; al=np.linalg.norm(np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]),axis=1); by=P[:,:,1].mean(1); tb=P[t][:,:,1]; bolge=kaynak&(by<tb.max())&(by>tb.min()-.03)&(np.isin(a.bo,[i for i,x in enumerate(a.kad) if any(y in x for y in ('Foot','Toe','Hand','Forearm'))])*a.we)[a.ix].sum(2).max(1).__lt__(.3)
    lab=rgb2lab(amed[None]/255.)[0]; kal=np.where(bolge)[0]; kal=kal[np.argsort(-al[kal])]; ka=np.zeros(len(a.ix)); top=al[kal].sum()
    for x in kal: q=np.linalg.norm((lab[kal]-lab[x])*[.45,1,1],axis=1)<13; ka[x]=al[kal][q].sum()/max(top,1e-9)
    kaynak=bolge&(ka>PAY_EN)
    # her kara ucgene en yakin saglam komsunun rengi (halka halka)
    yeni_uv=u.copy(); ton=np.zeros(len(t)); sira={x:i for i,x in enumerate(t)}; renkli={}
    on=set(np.where(ki)[0].tolist()); 
    for halka in range(12):
        ek={}
        for x in on:
            c=[y for j in G[x] for y in ko[j] if y!=x and (y in renkli or (kaynak[y] and y not in on))]
            if c: ek[x]=[renkli.get(y,y) for y in c]
        if not ek: break
        for x,c in ek.items():
            R=amed[c]; o=np.median(R,0); q=c[int(np.abs(R-o).sum(1).argmin())]; renkli[x]=q
        on-=set(ek)
    for x,q in renkli.items(): i=sira[x]; yeni_uv[i]=a.uv[a.ix[q]].mean(0); ton[i]=TON
    return dict(t=t,u=yeni_uv,K=K,ton=ton,kar=kar,oz=u,med=med,nb=nbs,nr=nr)
def uygula(m,r):         # secimle yeni ag
    L=[(t,0,uv) for t,uv in zip(r['t'],r['u'])]; q=KB.don(m,L); n=len(m.v); q.cl=q.cl.copy(); q.cl[n:,:3]=np.repeat(np.where(r['ton']>0,r['ton'],1),3)[:,None]; return q
def ciz(m,T,yaw,eg,mer,ol,B):
    P,N=PB.poz(m,T); b=PB.bakis(yaw,eg); Q=P@b.T; g=PB.pay(m.a,P,N,b); im,t,_=PB.ciz(m,P,b,g,(np.median(Q[:,0]),mer),ol,B); im=im.astype(float); s=t>=0; c=m.cl[m.ix[t[s]],:3].mean(1); c[(c.min(1)>.6)]=np.minimum(c[(c.min(1)>.6)]*1,1); im[s]*=c; 
    # duz isik: normale gore hafif golge
    nm=np.cross(P[m.ix[:,1]]-P[m.ix[:,0]],P[m.ix[:,2]]-P[m.ix[:,0]]); nm/=np.linalg.norm(nm,axis=1,keepdims=True)+1e-12; im[s]*=(.72+.33*np.abs(nm[t[s]]@(b[2]*.7+b[1]*.5+b[0]*.4)))[:,None]; return im.clip(0,255).astype(np.uint8)
def yaz(ad,r):
    f=KE.K+ad+'.json'; n=len(r['t']); h=bytearray()
    uv=np.mod(r['u'],1.0); 
    for i in range(n):
        o=[2,1,0]                      # m.ix ters cevrilmisti: oyunun yonu
        h+=np.array([r['K'][i][j] for j in o],'<i2').tobytes()+np.round(np.array([uv[i][j] for j in o])*65535).astype('<u2').tobytes()+np.array([int(round(r['ton'][i]*1000))],'<u2').tobytes()
    assert len(h)==32*n
    if os.path.exists(f): KB.yedekle(ad); d=json.load(open(f,encoding='utf8'))
    else: d=dict(surum=5,n=0,boy=1,nw=0,nd=0,ng=0,na=0,nb=0,kemik=[],renk=[],veri=KE.kap(b'\0')); kt=KE.K+'kumas_katalog.json'; KB.yedek_kat(); k=json.load(open(kt)); k.setdefault(ad,'K'); KE.koy(kt,json.dumps(k,indent=0,sort_keys=True).encode())
    if r['nr'] is not None and (r['nb']>=0).any():      # listeye giren duz boya artik gerekmez
        x=r['nr']; at=set(r['nb'].tolist()); nb=np.array([q for i,q in enumerate(x['nb'].tolist()) if i not in at],'<u2').reshape(-1,4); hh=bytes(x['h'][:x['b0']])+nb.tobytes()+bytes(x['h'][x['son']:]); d['nb']=len(nb); d['boy']=len(hh); d['veri']=KE.kap(hh)
    d['ge']=dict(n=n,veri=KE.kap(h)); KE.yaz(ad,d)
if __name__=='__main__':
    A=[a for a in sys.argv[1:] if a[:2]!='--']; dk,da,il=A[:3]; L=A[3:]; yazd='--yaz' in sys.argv; cik=next((a[8:] for a in sys.argv if a.startswith('--cikti=')),None)
    if L in([],['hepsi']): L=sorted(os.path.basename(f)[:-9] for f in glob.glob(dk+'/*.poz.json'))
    from PIL import Image,ImageDraw
    for ad in L:
        if ad.startswith(('tolga','fatih','nihat','hitler')) or ad=='buro_kose' or not os.path.exists(da+'/'+ad+'.v.bin'): print(ad,'atlandi'); continue
        m=PB.yukle(dk,ad); a=PB.yukle(da,ad); vi,ui,xi=ilk(il,ad); r=sec(ad,m,a,vi,ui,xi)
        if r is None: continue
        if isinstance(r,str): print(ad,r,len(m.ix),len(a.ix)); continue
        i0=m.tad.index('dur1'); iy=m.tad.index('yuru2'); io=m.tad.index('otur0'); s=KB.gorunen(m,m.T[i0],boy=420,yaw=range(0,360,45),eg=(6,)); print('%-20s boyali %4d (dururken gorunen %3d, %6d px)  ozgune donen %4d  kara kalan %4d'%(ad,len(r['t']),(s[r['t']]>5).sum(),s[r['t']].sum(),(~r['kar']).sum(),r['kar'].sum())+'  nb %d/%d'%((r['nb']>=0).sum(),len(r['nr']['nb']) if r['nr'] else 0),flush=True)
        if cik:
            q=uygula(m,r); os.makedirs(cik,exist_ok=True)
            im=Image.fromarray(np.concatenate([np.concatenate([ciz(x,x.T[i],y,e,mr,ol,300) for i,y,e,mr,ol in ((i0,15,8,.45,.48),(i0,-70,8,.45,.48),(i0,170,8,.45,.48),(iy,30,8,.45,.48),(iy,-150,8,.45,.48),(io,20,25,.6,.55))],1) for x in (m,q)],0)); ImageDraw.Draw(im).text((5,5),ad,fill=(255,255,0)); im.save('%s/%s.jpg'%(cik,ad),quality=85)
        if yazd: yaz(ad,r)
