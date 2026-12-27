# yazi_degistir.py [--yaz] : metin/y*.json'daki yeni sozleri strings.csv'nin yalniz TR sutununa, INLINE.json ve VOICE_MAP.csv'ye isler (baska satira dokunmaz)
import csv,io,json,glob,re,sys
F="C:/oyun/f2/i18n/strings.csv"; Y={}
for f in sorted(glob.glob("C:/oyun/ses/metin/y[1-9].json")):
    for y in json.load(open(f,encoding="utf-8")):
        if y.get("tr"): Y[y["k"]]=y
ham=open(F,encoding="utf-8",newline="").read(); L=ham.split("\n"); d=0; gor=set(); at=[]
def alan(t): 
    b=io.StringIO(); csv.writer(b,lineterminator="").writerow([t,"x"]); return b.getvalue()[:-2]
for i,l in enumerate(L):
    r=next(csv.reader([l]),None) if l else None
    if not r or r[0] not in Y or len(r)<3: continue
    k=r[0]; gor.add(k); y=Y[k]["tr"].strip()
    if r[1]==y: continue
    eski=re.match(r'[^,]+,("(?:[^"]|"")*"|[^,]*),',l)
    if next(csv.reader([eski[1]]))[0]!=r[1]: at.append(k); continue
    son="\r" if l.endswith("\r") else ""; L[i]=l[:eski.start(1)]+alan(y)+l[eski.end(1):]; q=next(csv.reader([L[i].rstrip("\r")])); assert q[0]==k and q[1]==y and q[2:]==next(csv.reader([l.rstrip("\r")]))[2:],k; d+=1
print("degisen",d,"/",len(Y),"bulunamayan",sorted(set(Y)-gor)[:5],"atlanan",at[:5])
with open("C:/oyun/ses/gec/ek.csv","w",encoding="utf-8",newline="") as f:      # oyuna yazan: arac/yazi_ekle.py gec/ek.csv --degistir
    EN={"D7_N_TRACE_OTAG_PLAIN":("a red tassel thread","a black tassel thread")}; w=csv.writer(f,lineterminator="\n")
    for i,l in enumerate(ham.split("\n")):
        r=next(csv.reader([l]),None) if l else None
        if r and r[0] in Y: a,b=EN.get(r[0],("","")); assert not a or a in r[2] or b in r[2],r; w.writerow([r[0],Y[r[0]]["tr"].strip(),r[2].replace(a,b) if a else ""])

# --- INLINE.json (cumle ici duygu metni) ve VOICE_MAP.csv : --belge <docs/voice klasoru>
if "--belge" in sys.argv:
    sys.path.insert(0,"C:/oyun/ses"); K=sys.argv[sys.argv.index("--belge")+1].rstrip("/")+"/"
    ham=open(K+"INLINE.json",encoding="utf-8",newline="").read(); J=json.loads(ham); n=0
    for k,y in Y.items():
        if isinstance(J.get(k),dict) and J[k].get("tr"):
            yeni=(y.get("t","").strip()+" "+y["tr"].strip()).strip()
            if J[k]["tr"]!=yeni: J[k]["tr"]=yeni; n+=1
    gir=re.search(r"\n( +)\"",ham); cik=json.dumps(J,ensure_ascii=False,indent=len(gir[1]) if gir else None)+("\n" if ham.endswith("\n") else ""); ayni=json.dumps(json.loads(ham),ensure_ascii=False,indent=len(gir[1]) if gir else None)+("\n" if ham.endswith("\n") else "")==ham
    print("INLINE degisen",n,"bicim korunuyor",ayni)
    import uretim as U
    mh=open(K+"VOICE_MAP.csv",encoding="utf-8",newline="").read(); son="\r\n" if "\r\n" in mh else "\n"; R=list(csv.reader(io.StringIO(mh,newline=""))); b=R[0]; ik,it=b.index("konusmaci"),b.index("tr"); a=c=0
    for r in R[1:]:
        if r[0] in Y and r[it]!=Y[r[0]]["tr"].strip(): r[it]=Y[r[0]]["tr"].strip(); a+=1
        if r[0] in U.KIM and r[ik]!=U.KIM[r[0]]: r[ik]=U.KIM[r[0]]; c+=1
    def yazili(R): o=io.StringIO(newline=""); csv.writer(o,lineterminator=son).writerows(R); return o.getvalue()
    print("VOICE_MAP soz",a,"konusmaci",c,"bicim korunuyor",yazili(list(csv.reader(io.StringIO(mh,newline=""))))==mh)
    if "--yaz" in sys.argv: open(K+"INLINE.json","w",encoding="utf-8",newline="").write(cik); open(K+"VOICE_MAP.csv","w",encoding="utf-8",newline="").write(yazili(R))
