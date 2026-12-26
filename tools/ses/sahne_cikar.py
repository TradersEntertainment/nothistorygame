# sahne_cikar.py : betiklerdeki soz anahtarlarini dosya ve islev sirasiyla cikarir -> sahneler.json (ayni islevde art arda gelenler tek sahne)
import re,glob,csv,json,collections
R={r["anahtar"]:r for r in csv.DictReader(open("C:/oyun/ses/VOICE_MAP.csv",encoding="utf-8"))}; T={r[0]:r[1] for r in csv.reader(open("C:/oyun/f2/i18n/strings.csv",encoding="utf-8")) if len(r)>1}
SES={f[:-4] for f in __import__("os").listdir("C:/oyun/f2r/assets/audio/voice/tr") if f.endswith(".mp3")}
gor=set(); S=[]
import os
VERI=("bolum_bilgi","konusmaci","speaker","voice_gain","kadro","_veri","soz_","jest")
def on(f):
    b=os.path.basename(f); return (0 if re.match(r"chapter|interlude|uc_sekme",b) else 1 if "/level/" in f.replace("\\","/") else 3 if "autoload" in f or any(v in b for v in VERI) else 2, f)
for f in sorted(glob.glob("C:/oyun/ot/scripts/**/*.gd",recursive=True),key=on):
    if on(f)[0]==3 or 'yuz_duygu' in f: continue
    isl="";son=-99
    for n,l in enumerate(open(f,encoding="utf-8",errors="replace")):
        m=re.match(r"(?:static )?func (\w+)",l)
        if m: isl=m[1]
        if l.lstrip().startswith("#"): continue
        for k in re.findall(r'"([A-Z][A-Z0-9_]{3,})"',l):
            if k in SES and k in R and k not in gor:
                gor.add(k); ad=f.replace("\\","/").split("/scripts/")[1]
                if not S or S[-1]["dosya"]!=ad or S[-1]["islev"]!=isl or n-son>25: S.append({"dosya":ad,"islev":isl,"satir":n+1,"soz":[]})
                S[-1]["soz"].append(k); son=n
kal=[k for k in R if k in SES and k not in gor]; print("sahne",len(S),"soz",len(gor),"betikte dogrudan gecmeyen",len(kal),collections.Counter(re.sub(r"\d+.*","",k.split('_')[0]) for k in kal).most_common(12)); print("metni olmayan ses",len(SES-set(T)),"haritada olmayan ses",len(SES-set(R)),list(SES-set(R))[:5])
sira={k:i for i,k in enumerate(T)}; kal.sort(key=lambda k:sira.get(k,1e9)); on2=lambda k:k.split("_")[0]
for k in kal:      # betikte parca parca kurulan anahtarlar: metin dosyasindaki komsuluk
    if S and S[-1]["dosya"]=="(veri)" and on2(S[-1]["soz"][-1])==on2(k) and sira[k]-sira[S[-1]["soz"][-1]]<4: S[-1]["soz"].append(k)
    else: S.append({"dosya":"(veri)","islev":on2(k),"satir":0,"soz":[k]})
Y=[]
for s in S:      # Buro salonu: masa masa; uzun islev: en cok 14 soz / 1300 harf
    p=[];h=0;kok=None
    for k in s["soz"]:
        q="_".join(k.split("_")[:4]) if k.startswith("BUR_AMB") else "_".join(k.split("_")[:3]) if k.startswith("BUR_") else None
        if p and (len(p)>=14 or h+len(R[k]["tr"])>1300 or q!=kok): Y.append({**s,"soz":p}); p=[];h=0
        p.append(k);h+=len(R[k]["tr"]);kok=q
    if p: Y.append({**s,"soz":p})
S=Y
u=[len(s["soz"]) for s in S]; print([(s["dosya"],s["islev"],len(s["soz"])) for s in S if len(s["soz"])>40]); print("toplam sahne",len(S),"tek sozluk",sum(x==1 for x in u),"en uzun",max(u)); json.dump(S,open("C:/oyun/ses/sahneler.json","w",encoding="utf-8"),ensure_ascii=False)
fark=[(k,R[k]["tr"][:60],T[k][:60]) for k in SES if k in R and k in T and R[k]["tr"].strip()!=T[k].strip()]; print("harita metni eski",len(fark),fark[:3])

def bol(k): m=re.match(r"D(\d+)",k); return int(m[1]) if m else 90
S.sort(key=lambda s:bol(s["soz"][0])); json.dump(S,open("C:/oyun/ses/sahneler.json","w",encoding="utf-8"),ensure_ascii=False)
MES={r[0]:r[-1] for r in csv.reader(open("C:/oyun/ses/MESAFE.csv",encoding="utf-8"))} if os.path.exists("C:/oyun/ses/MESAFE.csv") else {}
N=9; top=sum(len(T[k]) for s in S for k in s["soz"]); os.makedirs("C:/oyun/ses/metin",exist_ok=True); i=0; h=0; F=[[] for _ in range(N)]
for s in S:
    F[min(int(h/top*N),N-1)].append(s); h+=sum(len(T[k]) for k in s["soz"])
for i,L in enumerate(F):
    with open(f"C:/oyun/ses/metin/p{i+1}.txt","w",encoding="utf-8",newline="\n") as o:
        for j,s in enumerate(L):
            o.write(f"## sahne {i+1}.{j+1} ({s['dosya']} {s['islev']})\n")
            for k in s["soz"]: o.write(f"{k} | {R[k]['konusmaci'][4:]}{' | UZAKTAN' if MES.get(k)=='uzak' else ''} | {T[k]}\n")
    print(i+1,len(L),sum(len(s['soz']) for s in L),sum(len(T[k]) for s in L for k in s['soz']))
