# butun Turkce sozleri olcer: sure, bas/son sessizligi, ic duraklama, harf/sn
import av, numpy as np, os, csv, json, sys, glob
from concurrent.futures import ProcessPoolExecutor
DIL=os.environ.get("DIL","tr"); D=f"C:/oyun/f2r/assets/audio/voice/{DIL}/"
def olc(f):
    try:
        c=av.open(D+f); s=c.streams.audio[0]; r=s.rate; B=[]
        for fr in c.decode(s): a=fr.to_ndarray().astype(np.float32); B.append(a.mean(0) if a.ndim>1 and a.shape[0]<=2 else a.ravel())
        x=np.concatenate(B); 
        if np.abs(x).max()>2: x=x/32768
        n=int(r*.01); k=len(x)//n; e=np.sqrt((x[:k*n].reshape(k,n)**2).mean(1)+1e-12); db=20*np.log10(e); tav=np.percentile(db,95); on=db>tav-32
        i=np.flatnonzero(on)
        if len(i)==0: return f,len(x)/r,0,0,[],0,r
        b,s2=i[0]*.01,(k-1-i[-1])*.01; ic=[]; g=np.diff(i); 
        for j in np.flatnonzero(g>1): ic.append(round(float(g[j]*.01),2))
        return f,round(len(x)/r,2),round(float(b),2),round(float(s2),2),sorted([q for q in ic if q>=.25],reverse=True),round(float(tav),1),r
    except Exception as ex: return f,-1,0,0,[],0,str(ex)[:80]
if __name__=="__main__":
    F=[f for f in os.listdir(D) if f.endswith(('.mp3','.ogg','.wav'))]
    with ProcessPoolExecutor(int(os.environ.get("IS","6"))) as P: R=list(P.map(olc,F,chunksize=40))
    json.dump(R,open("C:/oyun/ses/olcum_%s.json"%DIL+"","w"))
    T={}
    for r in csv.reader(open("C:/oyun/f2/i18n/strings.csv",encoding="utf-8")):
        if len(r)>1: T[r[0]]=r
    print("dosya",len(R),"okunamayan",sum(r[1]<0 for r in R)); d=np.array([r[1] for r in R]); print("toplam dk",d.sum()/60,"ort",d.mean())
    for ad,j in (("bas",2),("son",3)): a=np.array([r[j] for r in R]); print(ad,"ort",a.mean().round(3),"p50",np.percentile(a,50),"p90",np.percentile(a,90),"p99",np.percentile(a,99),">0.4:",(a>.4).sum())
    ic=np.array([r[4][0] if r[4] else 0 for r in R]); print("en uzun ic duraklama p50",np.percentile(ic,50),"p90",np.percentile(ic,90),">0.7:",(ic>.7).sum(),">1.0:",(ic>1).sum(),">1.5:",(ic>1.5).sum()); print("ic duraklama toplam dk",sum(sum(r[4]) for r in R)/60)
    h=[(len(T[r[0][:-4]][2]) if len(T[r[0][:-4]])>2 else 0) for r in R if r[0][:-4] in T]; print("metni bulunan",len(h),"harf",sum(h)); print("baslik",next(iter(T.values()))[:4]); print("ornekleme",{r[6] for r in R if r[1]>0})
