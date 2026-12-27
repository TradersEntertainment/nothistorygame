import sys,json,numpy as np; sys.path.insert(0,"C:/oyun/ses")
from diyalog import *; import subprocess
def eski(k):
    import wave; return None
def dur(x,esik=34):
    h=int(.01*SR); m=len(x)//h; e=np.sqrt((x[:m*h].reshape(m,h)**2).mean(1)+1e-12); db=20*np.log10(e); on=db>np.percentile(db,95)-esik; i=np.flatnonzero(np.diff(np.r_[0,on.astype(int),0])); 
    for a,b in zip(i[::2],i[1::2]):
        if b-a<4: on[a:b]=False
    return on
def perde(x):
    h=int(.01*SR); w=int(.04*SR); on=dur(x); F=[]
    for j in range(0,len(on)-4,2):
        if not on[j]: continue
        p=x[j*h:j*h+w]; 
        if len(p)<w: break
        p=p-p.mean(); a=np.correlate(p,p,'full')[w-1:]; lo,hi=int(SR/400),int(SR/70); k=lo+int(a[lo:hi].argmax()); 
        if a[k]>.5*a[0]: F.append(SR/k)
    F=np.array(F); return (np.median(F),np.std(12*np.log2(F/np.median(F)))) if len(F)>10 else (0,0)
if __name__=="__main__":
    for ad in("vlad","otag","buro","dron"):
        for v in("B","C"):
            x=np.load(f"C:/oyun/ses/secme/{ad}_{v}.npy"); d=json.load(open(f"C:/oyun/ses/secme/{ad}_{v}.json",encoding="utf-8")); P=bol(x,d["seg"],len(d["satir"])); sat=[]
            on=dur(x); i=np.flatnonzero(np.diff(np.r_[1,on.astype(int),1])); bos=[(b-a)*.01 for a,b in zip(i[::2],i[1::2]) if a>3 and b<len(on)-3]
            sinir=[]; t=0
            for p in P[:-1]:
                t+=len(p)/SR; j=int(t*100); a=j
                while a>0 and not on[a]: a-=1
                b=j
                while b<len(on)-1 and not on[b]: b+=1
                sinir.append(round((b-a)*.01,2))
            harf=sum(len(HAR[k]['tr']) for k,_,_ in d['satir']); print(ad,v,'sn',round(len(x)/SR,1),'harf/konusma sn',round(harf/(on.sum()*.01),1),'cevap arasi',sinir,'ic duraklama>0.35:',[round(q,2) for q in sorted(bos,reverse=True) if q>.35][:8],'perde oynama',[round(perde(p)[1],1) for p in P])
