# bitir.py [desen] : uretilen ham sozleri oyuna hazir eder -> C:/oyun/ses/son/tr/<ANAHTAR>.mp3 + son/vizem_tr.bin + son/rapor.json
#  1 bas/son boslugu ve yapay duraklamayi kisaltir (sikilastir.py kurali) 2 konusma hizini kisinin eski hizina yaklastirir (en cok 1,12 kat)
#  3 eski kaydin seviyesine getirir (oyundaki VoiceGain tablosu gecerli kalir; eski kayit cok sapmissa tabloyla birlikte dogru yere) 4 dudak cizelgesi (hizala.py)
import sys,os,re,json,csv,wave,struct,subprocess,numpy as np
sys.path[:0]=["C:/oyun/ses","C:/oyun/ses/kok/tools/agiz","C:/oyun/ses/kok/tools"]
from concurrent.futures import ProcessPoolExecutor
import sikilastir as SK
SK.BIT=96000
DIL=os.environ.get("DIL","tr"); HAM="D:/oyun_gecici/ses_ham"+("" if DIL=="tr" else "_"+DIL)+"/"; SON="C:/oyun/ses/son/"; SR=44100; FF=open("C:/oyun/ses/ffmpeg_yol.txt").read().strip()
_U=None
def U():
    global _U
    if _U is None: import uretim as _U
    return _U
_H=None
def H():
    global _H
    if _H is None: import hizala as _H
    return _H
def aktif(x,r):
    g,top=SK.bosluklar(x,r); m=np.ones(len(x),bool)
    for a,b in g: m[int(a*r):int(b*r)]=False
    return m
def seviye(x,r): m=aktif(x,r); return float(np.sqrt((x[m]**2).mean()+1e-12)) if m.any() else 1e-3, float(m.sum()/r)
def hizla(x,k):
    if abs(k-1)<.015: return x
    p=subprocess.run([FF,"-v","error","-f","f32le","-ar",str(SR),"-ac","1","-i","-","-af",f"atempo={k:.4f}","-f","f32le","-"],input=x.astype("<f4").tobytes(),capture_output=True,check=True).stdout
    return np.frombuffer(p,dtype="<f4").copy()
def harf(t): return len(re.sub(r"\([^)]*\)|\[[^\]]*\]","",t).strip())
def bir(a):
    k,spk,hedef_hiz=a
    try:
        with wave.open(HAM+k+".wav") as w: x=np.frombuffer(w.readframes(w.getnframes()),dtype="<i2").astype(np.float32)/32768
        if len(x)<SR*.08: return k,{"hata":"cok kisa"}
        m=" ".join(q for _,q in U().girdiler(k)); kes,L=SK.plan(x,SR,U().soz(k)); y=x
        if kes: y=SK.uygula(x,SR,[c for c in kes if c[1]<L-1e-3]) if kes[-1][1]<L-1e-3 else SK.uygula(x[:int(kes[-1][0]*SR)],SR,kes[:-1])
        s,sure=seviye(y,SR); n=harf(m); hiz=n/max(sure,.2); tempo=float(np.clip(hedef_hiz/hiz,1.,1.08)) if n>14 and hedef_hiz else 1.03; y=hizla(y,tempo)
        eski=None; f=SK.KOK+DIL+"/"+k+".mp3"
        if os.path.exists(f): e,r,_=SK.oku(f); eski=seviye(e,r)[0]; eL=len(e)/r
        else: eL=0
        g=(eski or .11)/s; g=min(g,1.15/max(float(np.abs(y).max()),1e-4)); y=y*g; tepe=float(np.abs(y).max()); 
        if tepe>.985: # tepeler yumusak sinirlanir, seviye korunur
            y=np.where(np.abs(y)>.8,np.sign(y)*(.8+.185*np.tanh((np.abs(y)-.8)/.185)),y)
        os.makedirs(SON+DIL,exist_ok=True); SK.yaz(SON+DIL+"/"+k+".mp3",y.astype(np.float32),"nhg_tempo=1.1 nhg_v4=1")
        # dudak
        h=H(); q=np.interp(np.arange(0,len(y),SR/16000),np.arange(len(y)),np.convolve(y,np.hanning(5)/np.hanning(5).sum(),"same")).astype(np.float32); ses=[]
        os_=U().okunur(U().soz(k)); P=[p for _,p in U().VG.segments(os_,spk) if re.search(r"\w",p)]; ses=h.en_ses(" . ".join(P)) if DIL=="en" else h.tr_ses(" . ".join(U().VG.tr_rakamsiz(U().VG.tr_caps(p)) for p in P)); _,kar,zarf,tani=h.hizala_satir(q,ses,DIL)
        return k,{"L0":round(eL,2),"L":round(len(y)/SR,2),"tempo":round(tempo,3),"hiz":round(hiz*tempo,1),"kazanc":round(20*np.log10(g),1),"tepe":round(tepe,2),"kar":[(float(a),int(b),int(c)) for a,b,c in kar],"zarf":[int(z) for z in zarf]}
    except Exception as ex: import traceback; return k,{"hata":repr(ex)[:120]+" "+traceback.format_exc()[-260:]}
def main():
    D=re.compile(sys.argv[1] if len(sys.argv)>1 else "."); K=[f[:-4] for f in sorted(os.listdir(HAM)) if f.endswith(".wav") and D.match(f)]
    O={r[0][:-4]:r for r in json.load(open("C:/oyun/ses/olcum_%s.json"%DIL+""))}; import collections; S=collections.defaultdict(list); HR=U().HAR
    for k,r in O.items():
        if k in HR and r[1]>1.5 and harf(HR[k][DIL])>25: S[HR[k]["konusmaci"]].append(harf(HR[k][DIL])/max(.3,r[1]-r[2]-r[3]-sum(r[4])))
    genel=float(np.median([v for q in S.values() for v in q])); hh=lambda s: (1. if DIL=="tr" else .97)*min(20.5,max(15.5,.96*float(np.median(S[s])))) if len(S.get(s,[]))>=6 else .96*genel
    with ProcessPoolExecutor(int(os.environ.get("IS","6"))) as P: R=dict(P.map(bir,[(k,HR[k]["konusmaci"],hh(HR[k]["konusmaci"])) for k in K],chunksize=8))
    ok={k:v for k,v in R.items() if "hata" not in v}; kot={k:v["hata"] for k,v in R.items() if "hata" in v}
    os.makedirs(SON,exist_ok=True); json.dump({**(json.load(open(SON+"rapor%s.json"%("" if DIL=="tr" else "_"+DIL))) if os.environ.get("DEVAM") else {}),**R},open(SON+"rapor%s.json"%("" if DIL=="tr" else "_"+DIL),"w"));      # DEVAM=1: yalniz verilen desen yenilenir, oburleri onceki kosudan kalir
    
    # vizem: yeni sozlerin satirlari yenilenir, oburleri (varsa kisaltilmis hali) kalir
    tab=SON+"vizem_%s.bin"%DIL if os.environ.get("DEVAM") else "C:/oyun/ses/yeni/vizem_%s.bin"%DIL if os.path.exists("C:/oyun/ses/yeni/vizem_%s.bin"%DIL) else "C:/oyun/ses/viz/%s.bin"%DIL; b=open(tab,"rb").read(); n,zms,il=struct.unpack("<III",b[4:16]); p=16; d0=16+il; Z=[]
    for _ in range(n):
        al,=struct.unpack_from("<H",b,p); an=b[p+2:p+2+al].decode(); ko,kn,zo,zn=struct.unpack_from("<IHIH",b,p+2+al); p+=14+al
        if an not in ok: Z.append((an,[(t/500.,v,g) for t,v,g in (struct.unpack_from("<HBB",b,d0+ko+4*i) for i in range(kn))],b[d0+zo:d0+zo+zn]))
    Z+=[(k,[tuple(q) for q in v["kar"]],bytes(v["zarf"])) for k,v in ok.items()]; Z.sort(key=lambda q:q[0]); H().ikili_yaz(SON+"vizem_%s.bin"%DIL,Z)
    a0=sum(v["L0"] for v in ok.values()); a1=sum(v["L"] for v in ok.values()); print(len(ok),"hazir, hata",len(kot),dict(list(kot.items())[:4]),"sure %.1f -> %.1f dk"%(a0/60,a1/60),"tempo ort %.3f"%np.mean([v["tempo"] for v in ok.values()]),"cizelge",len(Z),"taban",tab)
    sup=[(k,v["L"],v["hiz"]) for k,v in ok.items() if v["hiz"]>27 or (v["hiz"]<8 and v["L"]>1.2)]; print("hizi tuhaf",len(sup),sup[:12])
if __name__=="__main__": main()
