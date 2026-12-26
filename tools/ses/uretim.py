# uretim.py uret [paket,...] | durum : butun sozleri sahne sahne yeni sesle okutur. Kaldigi yerden surer (bitmis sahne yeniden odenmez).
# Girdi: sahneler.json (sira), metin/yN.json (etiket + dogallasan soz). Cikti: D:/oyun_gecici/ses_ham/<ANAHTAR>.wav (44,1 kHz ham) + ham.jsonl (kayit)
import sys,os,json,re,glob,time,threading,wave,hashlib; sys.path.insert(0,"C:/oyun/ses")
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from diyalog import *
_E="" if DIL=="tr" else "_"+DIL; HAM=f"D:/oyun_gecici/ses_ham{_E}/"; GUN=f"C:/oyun/ses/ham{_E}.jsonl"; os.makedirs(HAM,exist_ok=True); KIL=threading.Lock()
# Haritadaki yanlis konusmacilar (oyun kodundan dogrulandi)
KIM={**{k:"SPK_EMPEROR" for k in HAR if re.match(r"D12B_K_DONE_(GEDIK|OMUZ|UYARI|NOBET|SON_1)",k)},"D6_URBAN_POWERBANK_T":"SPK_TOLGA","CL_BARK_HALT":"SPK_CITY_GUARD","CL_BARK_CURFEW":"SPK_CITY_GUARD",
 "QUEST_FORMS_DONE":"SPK_NIHAT","QUEST_SEYYAH_DONE":"SPK_NIHAT","QUEST_PERCH_DONE":"SPK_NIHAT","D18_HA_01":"SPK_HASAN","D18_HA_01_NOFEZ":"SPK_HASAN","D18_N_01":"SPK_NIHAT","D18_N_01_CAPTIVE":"SPK_NIHAT",**{k:"SPK_AGENT2" for k in HAR if k.startswith("D8_A_CAUGHT_2") and k!="D8_A_CAUGHT_2_EMPTY"}}
for _k,_s in KIM.items(): HAR[_k]["konusmaci"]=_s
def okunur(m):      # yaziyla sozun farki: %14 -> yuzde on dort, MO -> milattan once
    if DIL=="en": m=re.sub(r"(\d)\s?%",r"\1 percent",m); m=re.sub(r"\b(\d+)/(\d+)\b",r"\1 of \2",m); return m.replace("±0","plus or minus zero")
    m=re.sub(r"%\s?(\d+)",r"yüzde \1",m); m=re.sub(r"\bMÖ\b","milattan önce",m); m=re.sub(r"\bMS\b","milattan sonra",m); m=m.replace("±0 sn","artı eksi sıfır saniye"); return re.sub(r"\bQ2\b","ikinci çeyrek",m)
Y={}
for f in sorted(glob.glob("C:/oyun/ses/metin/y[1-9].json")):
    for d in json.load(open(f,encoding="utf-8")): Y[d["k"]]=d
YE={}      # Ingilizce sozlerin dogallasan hali (metin/ye1-6.json); okunusta y*.json'un "en" alanindan once gelir
if DIL=="en":
    for f in sorted(glob.glob("C:/oyun/ses/metin/ye[1-9].json")):
        for d in json.load(open(f,encoding="utf-8")): YE[d["k"]]=d["en"]
def soz(k): return YE.get(k) or Y.get(k,{}).get(DIL) or HAR[k][DIL]
def harfle(m): return m if DIL=="en" else VG.tr_respell(VG.tr_rakamsiz(VG.tr_caps(m)),"eleven_v3")
SESLI=re.compile(r"\w"); MES={r["anahtar"]:r["mesafe"] for r in csv.DictReader(open("C:/oyun/ses/MESAFE.csv",encoding="utf-8"))}
def ton(k):      # uzaktan seslenen seslenir, fisildayan fisildar (yazarin yonergesi baska olsa da)
    t=Y.get(k,{}).get("t","").strip(); m=MES.get(k)
    if m=="uzak" and not re.search("shout|call|yell|proclaim|announc|scream",t): t="[calling out loudly]"+(" "+t if t and not re.search("quiet|low|soft|whisper|mutter",t) else "")
    if m=="fisilti" and "whisper" not in t: t="[whispers]"
    return t
INL=json.load(open("C:/oyun/ses/INLINE.json",encoding="utf-8")); ATILAN=re.compile(r"\[(?:short |long )?pause\]|\[[^\]]*(?:radio|telsiz|writing|chewing|squint|smile|shrug|winc|composing|recognition|pointing|looking|nodding)[^\]]*\]\s*")
def girdiler(k):      # bir soz -> [(konusmaci, okunacak metin)] ; cok kisili satir parcalanir
    t=ATILAN.sub("",ton(k)).strip(); C=[]; il=INL.get(k,{}).get(DIL) if isinstance(INL.get(k),dict) else ""
    if il and VG.inline_norm(il)==VG.inline_norm(soz(k)) and len(list(VG.segments(soz(k),HAR[k]["konusmaci"])))==1:      # onemli sahneler: cumle icinde duygu degisen elle yazilmis okunus
        P=re.split(r"(\[[^\]]*\])",ATILAN.sub("",okunur(il))); m="".join(p if p.startswith("[") else (lambda b,o,s: b+harfle(o)+s if o else p)(p[:len(p)-len(p.lstrip())],p.strip(),p[len(p.rstrip()):] if p.strip() else "") for p in P)
        return [(HAR[k]["konusmaci"],re.sub(r"\s+"," ",m).strip())]
    B=[(HAR[k]["konusmaci"],q) for q in soz(k).split(" — ")] if k.startswith("D15_O_T2_1453") else VG.segments(okunur(soz(k)),HAR[k]["konusmaci"])
    if len(B)==2 and k.startswith("D15_O_T2_1453"): B[1]=("SPK_HIKMET",B[1][1])
    for sp,m in B:
        m=VG.clean(m) if hasattr(VG,"clean") else m
        if not SESLI.search(m): continue
        m=harfle(m); C.append((sp if ses_id(sp) else HAR[k]["konusmaci"],((t+" ") if t and not C else "")+m))
    return C
def isler(paket=None):
    S=json.load(open("C:/oyun/ses/sahneler.json",encoding="utf-8")); J=[]
    for s in S:
        p=[];h=0;v=set()
        for k in s["soz"]:
            g=girdiler(k)
            if not g or not all(ses_id(a) for a,_ in g): continue
            hh=sum(len(m) for _,m in g); vv={ses_id(a) for a,_ in g}
            if p and (h+hh>1500 or len(v|vv)>9): J.append(p); p=[];h=0;v=set()
            p.append((k,g)); h+=hh; v|=vv
        if p: J.append(p)
    return J
def kimlik(p): return hashlib.sha1(json.dumps(p,ensure_ascii=False).encode()).hexdigest()[:16]
def kaydet(k,x):
    with wave.open(HAM+k+".wav","wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(x,-1,1)*32767).astype("<i2").tobytes())
def bir(p,stab=.35):
    L=[];S=[]
    for k,g in p:
        for sp,m in g: L.append(k); S.append((k,sp,m))
    try:
        x,seg,n=uret(S,stab=stab); P=bol(x,seg,len(S)); T={}
        for k,q in zip(L,P): T[k]=np.concatenate([T[k],q]) if k in T else q
        for k,q in T.items(): kaydet(k,q)
        r={"id":kimlik(p),"soz":list(T),"harf":n,"sn":round(len(x)/SR,2)}
    except Exception as e: r={"id":kimlik(p),"soz":[k for k,_ in p],"hata":str(e)[:300]}
    with KIL: open(GUN,"a",encoding="utf-8").write(json.dumps(r,ensure_ascii=False)+"\n")
    return r
if __name__=="__main__":
    J=isler(); bit={}
    if os.path.exists(GUN):
        for l in open(GUN,encoding="utf-8"): d=json.loads(l); bit[d["id"]]="hata" not in d
    if len(sys.argv)>2 and sys.argv[2]!="hepsi": A=re.compile(sys.argv[2]); J=[p for p in J if any(A.match(k) for k,_ in p)]
    if os.environ.get("PAKET"):      # PAKET=1,2,3 : yalniz denetimi bitmis metin paketlerinin sozleri
        Q=set(); [Q.update(d["k"] for d in json.load(open(f"C:/oyun/ses/metin/y{n}.json",encoding="utf-8"))) for n in os.environ["PAKET"].split(",")]; J=[p for p in J if all(k in Q for k,_ in p)]
    K=[p for p in J if not bit.get(kimlik(p))]; harf=sum(len(m) for p in K for _,g in p for _,m in g); print("sahne",len(J),"kalan",len(K),"kalan harf",harf,"soz",sum(len(p) for p in J),"yonergeli",len(Y),flush=True)
    if sys.argv[1]=="uret":
        t=time.time(); n=h=0
        with ThreadPoolExecutor(int(os.environ.get("ES","6"))) as P:
            for r in P.map(bir,K):
                n+=1; h+="hata" in r
                if "hata" in r: print("HATA",r["soz"][:3],r["hata"][:200],flush=True)
                if n%50==0: print(n,"/",len(K),"hata",h,round(time.time()-t),"sn",flush=True)
        print("BITTI",n,"hata",h,round(time.time()-t),"sn")
