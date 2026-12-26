# onar.py [anahtar,...] : supheli.json'daki sozleri komsulariyla birlikte yeniden okutur, dinletir, en iyisini koyar (en cok 3 deneme)
import sys,json,os,re,numpy as np; sys.path.insert(0,"C:/oyun/ses")
from concurrent.futures import ThreadPoolExecutor
import uretim as U,dinle as D,kenar as N
J=U.isler(); YER={k:(p,i) for p in J for i,(k,_) in enumerate(p)}
def bir(k):
    if k not in YER: return k,"yer yok"
    p,i=YER[k]; en=(-1.,None,"","?"); hedef=" ".join(q for _,q in U.girdiler(k)); gec="C:/oyun/ses/gec/onar_"+k
    for n in range(3):
        pen=p[max(0,i-(2-n)):i+2-(n>1)]; L=[];S=[]          # her denemede daha dar pencere: sonuncuda soz tek basina
        for a,g in pen:
            for sp,m in g: L.append(a); S.append((a,sp,m if n<2 or a!=k else re.sub(r"\s*…\s*",", ",m).replace("] , ","] ")))
        try: x,seg,_=U.uret(S,stab=(.35,.5,.6)[n],seed=n*7+3)
        except Exception as e: en=(en[0],en[1],en[2],str(e)[:120]); continue
        P=U.bol(x,seg,len(S)); y=np.concatenate([q for a,q in zip(L,P) if a==k]); ESK=U.HAM; U.wave.open  # noqa
        with U.wave.open(gec+".wav","wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(U.SR); w.writeframes((np.clip(y,-1,1)*32767).astype("<i2").tobytes())
        d=D.yazdir(gec+".wav"); o=D.benzer([N.duz(hedef)],[N.duz(d)]); q=N.kusur(o,hedef,d); o2=o-(.3 if q else 0)
        if o2>en[0]: en=(o2,y,d,q)
        if not q: break
    if en[1] is None: return k,"olmadi "+en[3]
    U.kaydet(k,en[1]); 
    with D.KIL: open(D.CIK,"a",encoding="utf-8").write(json.dumps({"k":k,"o":round(en[0]+(.3 if en[3] else 0),3),"duyulan":en[2],"metin":hedef},ensure_ascii=False)+"\n")
    return k,(en[3] or "TAMAM")+" | "+en[2][:90]
if __name__=="__main__":
    K=sys.argv[1].split(",") if len(sys.argv)>1 else [s[0] for s in N.tara()]
    with ThreadPoolExecutor(4) as P:
        for k,r in P.map(bir,K): print(k,r,flush=True)
