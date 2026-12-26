# ses_ozet.py <gunluk> : ses_denet.sh gunlugundan GERCEK sonuc: sozun ekranda kaldigi sure ile ses boyu karsilastirilir (dolu makinede AudioAudit saati geri kalir, "cut" yalan olabilir),
# sozler arasi bos bekleme ve ses dosyasi olmayan soz sayilir.
import re,sys,json,statistics as st
R=json.load(open("C:/oyun/ses/son/rapor.json")); L=[l for l in open(sys.argv[1],encoding="utf-8",errors="ignore")]
S=[(float(a),float(b),k) for l in L for a,b,k in re.findall(r"^PACE say t=([\d.]+) len=([\d.]+) key=(\S+)",l)]
D=[(float(b),k) for l in L for b,k in re.findall(r"^PACE dead t=[\d.]+ len=([\d.]+) after=(\S*)",l)]
kes=[]; ara=[]; yok=[]
for (t,h,k),(t2,_,k2) in zip(S,S[1:]):
    v=R.get(k,{}).get("L"); 
    if v is None: yok.append(k); continue
    g=t2-t
    if g<v-.2: kes.append((k,k2,round(g,1),v))
    elif g-v<6: ara.append(g-v)
print("soz",len(S),"| gercek kesilen",len(kes),kes[:8],"| soz arasi ortanca %.2f sn"%(st.median(ara) if ara else -1),"| 1,5 sn'den uzun ara",sum(a>1.5 for a in ara),"| bos bekleme >4 sn",[(round(b),k) for b,k in D if b>4 and k][:8],"| yeni sesi olmayan",yok[:6])
for t in("overlap","silent"): 
    q=[l.strip()[:170] for l in L if l.startswith("AUDIOAUDIT "+t)]; 
    if q: print(t,len(q),q[:5])
