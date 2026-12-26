# sikilastir.py : bitmis seslendirmenin icindeki yapay duraklamalari kisaltir, bas/son boslugu atar; dudak cizelgesini ayni kesimle kaydirir.
#   python sikilastir.py <dil> <cikti klasoru> [ANAHTAR ...]      (anahtar yoksa hepsi) ; metin ve okunus DEGISMEZ, yalniz sessizlik kisalir
# Kural: 0,24 sn'ye kadar oldugu gibi; ustu yumusak egriyle iner (0,4→0,29  0,7→0,38  1,0→0,44  2,0→0,5). Metindeki "..." kadar en uzun duraklama
#        (espri/tereddut esi) 0,75'e kadar kalir. Sessizligin ORTASINDAN kesilir, 12 ms gecisle: soluk ve sozcuk ucu kesilmez.
import av, numpy as np, csv, os, sys, struct, json
from concurrent.futures import ProcessPoolExecutor
KOK="C:/oyun/f2r/assets/audio/voice/"; HOP=.005
BIT=128000
def yaz(yol,y,yorum):      # surec icinde (PyAV) kodlar: dosya basina ffmpeg sureci acmaktan ~20 kat hizli
    c=av.open(yol,'w',format='mp3'); c.metadata['comment']=yorum; s=c.add_stream('libmp3lame',rate=44100); s.bit_rate=BIT; s.layout='mono'
    p=(np.clip(y,-1,1)*32767).astype(np.int16)[None]; n=1152
    for i in range(0,p.shape[1],n):
        fr=av.AudioFrame.from_ndarray(np.ascontiguousarray(p[:,i:i+n]),format='s16p',layout='mono'); fr.sample_rate=44100; fr.pts=i
        for k in s.encode(fr): c.mux(k)
    for k in s.encode(None): c.mux(k)
    c.close()
BAS,SON=.03,.05
def egri(d,es): 
    if es: return min(d,.24+(d-.24)*.62,.75) if d>.24 else d
    return d if d<=.24 else .24+.28*(1-np.exp(-(d-.24)/.42))
def oku(yol):
    c=av.open(yol); s=c.streams.audio[0]; B=[]
    for fr in c.decode(s):
        a=fr.to_ndarray(); f=a.astype(np.float32)/(32768 if a.dtype.kind=='i' else 1); B.append(f.mean(0) if f.ndim>1 and fr.format.is_planar else f.reshape(-1,len(fr.layout.channels)).mean(1))
    return np.concatenate(B),s.rate,c.metadata.get('comment') or s.metadata.get('comment') or ''
def bosluklar(x,r):
    n=int(r*HOP); k=len(x)//n; e=np.sqrt((x[:k*n].reshape(k,n)**2).mean(1)+1e-12); e=np.convolve(e,np.ones(3)/3,'same'); db=20*np.log10(e+1e-9)
    tav=np.percentile(db,95); tab=np.percentile(db,3); esik=min(max(tav-36,tab+7),tav-24); on=db>esik
    # 25 ms'den kisa tiklama ses sayilmaz
    i=np.flatnonzero(np.diff(np.r_[0,on.astype(int),0])); 
    for a,b in zip(i[::2],i[1::2]):
        if b-a<5: on[a:b]=False
    i=np.flatnonzero(np.diff(np.r_[1,on.astype(int),1])); return [(a*HOP,b*HOP) for a,b in zip(i[::2],i[1::2])],k*HOP
def plan(x,r,metin):
    g,top=bosluklar(x,r); L=len(x)/r; kes=[]; nes=metin.count('...')+metin.count('…'); ic=[]
    for a,b in g:
        if a<=.001: 
            if b-BAS>.01: kes.append((0.,b-BAS))
        elif b>=top-.006:
            if L-(a+SON)>.01: kes.append((a+SON,L))
        elif b-a>.24: ic.append((b-a,a,b))
    ic.sort(reverse=True)
    if metin.rstrip().endswith(('...','…')) and nes: nes-=1
    for j,(d,a,b) in enumerate(ic):
        h=egri(d,j<nes)
        if d-h>.03: m=(a+b)/2+ (0.02 if d>.3 else 0); c0,c1=m-(d-h)/2,m+(d-h)/2; kes.append((max(c0,a+.02),min(c1,b-.02)))
    return sorted(kes),L
def uygula(x,r,kes):
    f=int(.012*r); P=[]; son=0
    for a,b in kes: P.append(x[int(son*r):int(a*r)]); son=b
    P.append(x[int(son*r):]); P=[p for p in P if len(p)]
    y=P[0].copy()
    for p in P[1:]:
        if len(y)>f and len(p)>f: w=np.linspace(0,1,f,dtype=np.float32); y[-f:]=y[-f:]*(1-w)+p[:f]*w; y=np.concatenate([y,p[f:]])
        else: y=np.concatenate([y,p])
    k=int(.006*r); w=np.linspace(0,1,k,dtype=np.float32); y[:k]*=w; y[-k:]*=w[::-1]; return y
def zaman(t,kes):      # eski an -> yeni an (gecisler 12 ms yer)
    d=0.
    for a,b in kes:
        if t>=b: d+=b-a+(.012 if a>0.001 else 0)
        elif t>a: return max(a-d,0.)
        else: break
    return max(t-d,0.)
def bir(a):
    dil,ad,metin,cik=a; yol=f"{KOK}{dil}/{ad}.mp3"
    try:
        x,r,yorum=oku(yol); kes,L=plan(x,r,metin)
        if not kes or sum(b-a for a,b in kes)<.05: return ad,L,L,[]
        # son kesim dosya sonuna dek ise gecis yok
        y=uygula(x,r,[k for k in kes if k[1]<L-1e-3]) if kes[-1][1]<L-1e-3 else uygula(x[:int(kes[-1][0]*r)],r,kes[:-1])
        os.makedirs(f"{cik}/{dil}",exist_ok=True)
        yaz(f"{cik}/{dil}/{ad}.mp3",y,yorum or 'nhg_tempo=1.1')
        return ad,L,len(y)/r,[(round(float(a),4),round(float(b),4)) for a,b in kes]
    except Exception as ex: return ad,-1,-1,str(ex)[:120]
def vizem(dil,K,cik):   # K: ad -> kesimler
    b=open(f"C:/oyun/ses/viz/{dil}.bin","rb").read(); n,zms,il=struct.unpack("<III",b[4:16]); p=16; d0=16+il; D=[]; F=bytearray(); Z=bytearray()
    H=[]
    for _ in range(n):
        al,=struct.unpack_from("<H",b,p); an=b[p+2:p+2+al]; ko,kn,zo,zn=struct.unpack_from("<IHIH",b,p+2+al); p+=14+al; H.append((an,ko,kn,zo,zn))
    govde=bytearray()
    for an,ko,kn,zo,zn in H:
        fr=[struct.unpack_from("<HBB",b,d0+ko+4*i) for i in range(kn)]; z=b[d0+zo:d0+zo+zn]; kes=K.get(an.decode())
        if kes:
            t=-1; y=[]
            for tt,v,g in fr:
                t2=int(round(zaman(tt/500.,kes)*500)); 
                if y and t2<=t: 
                    if y[-1][1]==v or t2<t: continue
                    t2=t+1
                y.append((t2,v,g)); t=t2
            fr=y; idx=[]; m=len(z); yL=zaman(m*zms/1000.,kes); ters=np.interp(np.arange(0,yL,zms/1000.),[zaman(i*zms/1000.,kes) for i in range(m)] if m else [0],np.arange(m) if m else [0]); z=bytes(z[int(round(q))] for q in ters) if m else z
        ko2=len(govde); govde+=b"".join(struct.pack("<HBB",*f) for f in fr); zo2=len(govde); govde+=z
        D.append(struct.pack("<H",len(an))+an+struct.pack("<IHIH",ko2,len(fr),zo2,len(z)))
    ind=b"".join(D); assert len(ind)==il; open(f"{cik}/vizem_{dil}.bin","wb").write(b"VZM1"+struct.pack("<III",n,zms,il)+ind+bytes(govde))
if __name__=="__main__":
    dil,cik=sys.argv[1:3]; sut={"tr":1,"en":2}[dil]; T={r[0]:r[sut] for r in csv.reader(open("C:/oyun/f2/i18n/strings.csv",encoding="utf-8")) if len(r)>sut}
    A=sys.argv[3:] or sorted(f[:-4] for f in os.listdir(KOK+dil) if f.endswith(".mp3")); os.makedirs(cik,exist_ok=True)
    with ProcessPoolExecutor(5) as P: R=list(P.map(bir,[(dil,a,T.get(a,""),cik) for a in A],chunksize=20))
    hata=[r for r in R if r[2]<0]; K={r[0]:r[3] for r in R if r[2]>0 and r[3]}; json.dump(R,open(f"{cik}/kesim_{dil}.json","w")); vizem(dil,K,cik)
    e=sum(r[1] for r in R if r[2]>0); y=sum(r[2] for r in R if r[2]>0); print(f"{dil}: {len(R)} soz, degisen {len(K)}, hata {len(hata)} {hata[:3]}, {e/60:.1f} dk -> {y/60:.1f} dk (%{100*(1-y/e):.1f} kisa)")
