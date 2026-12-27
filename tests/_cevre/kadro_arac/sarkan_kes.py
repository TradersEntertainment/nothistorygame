# sarkan_kes.py [--yaz] ad… : kulaktan sarkan ince parca (kupe) uretimde YAKAYA KAYNAMIS: bas donunce yaka ile kulak arasinda ip gibi gerilir. Parca verilen yukseklikte kesilir, ucu sivri damla olur, butunu Head kemigine baglanir;
# yakada kalan kucuk delik giysi koseleriyle kapanir (yeni ucgen dizinin SONUNA). Kose sirasi degismez. Eski GLB D:/oyun_gecici/yedek_gece28/KADRO/ altina. Ice alma: bash C:/oyun/arac/ice_hemen.sh
import sys; sys.path[:0]=['C:/oyun/arac/kadro','C:/oyun/ot/tools/yuz']; import numpy as np, baslik_yumusat as BY
# kutu: |x|, |z| araligi (GLB, boy ~1), dip: giysideki kaynak halkasi, orta: cokertilecek halka, uc: yeni uc yuksekligi, ust: kulak
AYAR={'buro_memure':dict(x=.012,z=(.034,.052),dip=.787,orta=(.812,.822),uc=.834,ust=.872)}
def isle(ad,o):
    b,j,bn,pr,D,I,ek=BY.oku(BY.KD+ad+'.glb'); D=dict(D); P=D['POSITION'].astype(float); _,g=np.unique(np.round(P*1e4).astype(int),axis=0,return_inverse=True); g=g.ravel(); y=P[:,1]
    ic=(np.abs(P[:,0])<o['x'])&(np.abs(P[:,2])>o['z'][0])&(np.abs(P[:,2])<o['z'][1]); dip=ic&(np.abs(y-o['dip'])<.004); ort=ic&(y>o['orta'][0])&(y<o['orta'][1]); q=ic[I].all(1); dis=np.zeros(g.max()+1,bool); dis[g[I[~q]].ravel()]=True; ort&=~dis[g]; at=q&dip[I].any(1)&(y[I].max(1)>o['orta'][0]); ek_=[]; N=D['NORMAL'].astype(float); J=D['JOINTS_0'].copy(); W=D['WEIGHTS_0'].astype(np.float32).copy(); kal=I[~at]
    for s in (-1,1):
        h=np.unique(g[I[at&(np.sign(P[I].mean(1)[:,2])==s)]].ravel()); h=[x for x in h if dip[g==x].any()]; kum={}      # halka: giysi ucgenlerinin kullandigi kose
        for t in kal:
            for v in t:
                if g[v] in h: kum.setdefault(int(g[v]),int(v))
        r=list(kum.values()); m=P[r].mean(0); r=[r[i] for i in np.argsort(np.arctan2(P[r][:,2]-m[2],P[r][:,0]-m[0]))]
        for a in range(1,len(r)-1):
            t=[r[0],r[a],r[a+1]]; n=np.cross(P[t[1]]-P[t[0]],P[t[2]]-P[t[0]]); ek_.append(t if n@N[t].mean(0)>0 else t[::-1])
        k=ort&(np.sign(P[:,2])==s); ust=ic&(np.sign(P[:,2])==s)&(y>o['orta'][1])&(y<o['ust']-.02); P[k]=[P[ust,0].mean(),o['uc'],P[ust,2].mean()]; print(ad,'taraf',s,'halka',len(r),'uc kose',k.sum())
    tup=np.unique(I[q&(y[I].min(1)>o['orta'][0])&(y[I].max(1)<o['ust'])].ravel()); J[tup]=0; W[tup]=0; J[tup,0]=ek.index('Head'); W[tup,0]=1; D['POSITION']=P.astype(np.float32); D['JOINTS_0']=J; D['WEIGHTS_0']=W; print('  cikan ucgen',at.sum(),'yama',len(ek_),'basa bagli kose',len(tup)); return b,j,bn,pr,D,np.r_[kal,np.array(ek_,int).reshape(-1,3)]
if __name__=='__main__':
    for ad in [a for a in sys.argv[1:] if a[:2]!='--'] or AYAR:
        x=isle(ad,AYAR[ad])
        if '--yaz' in sys.argv: BY.yaz(ad,*x); print(ad,'yazildi')
