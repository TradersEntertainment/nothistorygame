# asker_on.py <ad>: kadrodaki asil govdeyi hazirlar (baslik kesilir, bolge bilgisi) -> D:/oyun_gecici/donem1815/<ad>_govde.npz ; Blender adimi (asker_bl.py) bunu okur
import sys; sys.path.insert(0,'C:/oyun/arac/donem1815')
from scipy.spatial import cKDTree
from govde import *; from asker_tablo import ASKER
import os; G=os.environ.get('GCIK','D:/oyun_gecici/donem1815/')
def baslik_kes(g,f):     # fes: kirmizi ya da siyah puskullu kisim. Alttan kenar halkasi bulunur, ustu atilir
    im=np.asarray(g.doku()).astype(float); H,Wd=im.shape[:2]; m=g.UV[g.F].mean(1); c=im[(m[:,1]*H).astype(int).clip(0,H-1),(m[:,0]*Wd).astype(int).clip(0,Wd-1)]; bas=g.agirlik('Head')[g.F].min(1)>.5; o=g.V[g.F].mean(1)
    kir=bas&(c[:,0]>45)&(c[:,1]<c[:,0]*.42)&(c[:,2]<c[:,0]*.48)&(o[:,1]>g.kem['Kapak_L'][1]+.012); P=g.V[np.unique(g.F[kir])]
    # duzlem: her yonde kirmizinin en alt noktasi
    ce=np.array([(P[:,0].min()+P[:,0].max())/2,0,(P[:,2].min()+P[:,2].max())/2]); a=np.arctan2(P[:,2]-ce[2],P[:,0]-ce[0]); alt=[]
    for t in np.linspace(-np.pi,np.pi,16,endpoint=False):
        q=P[abs((a-t+np.pi)%(2*np.pi)-np.pi)<.32]
        if len(q): alt.append(q[q[:,1].argmin()])
    alt=np.array(alt); A=np.c_[alt[:,0],alt[:,2],np.ones(len(alt))]; k=np.ones(len(alt),bool)
    for _ in range(4): s=np.linalg.lstsq(A[k],alt[k,1],rcond=None)[0]; e=alt[:,1]-A@s; k=abs(e)<max(.004,1.5*e[k].std())
    y=lambda q:q[...,0]*s[0]+q[...,2]*s[1]+s[2]; print('kenar duzlemi',np.round(s,4),'halka',len(alt),'uyan',k.sum()); r=alt[k].copy(); r[:,1]=y(r)
    at=bas&((o[:,1]>y(o)+.006)|((g.V[g.F][...,1].max(1)>y(o)+.012)))        # ustu ve sarkan puskul
    # puskul: kesilenlere bagli, kenarin altina sarkan koyu parca
    disk=np.hypot((o[:,0]-ce[0])/(np.ptp(P[:,0])/2),(o[:,2]-ce[2])/(np.ptp(P[:,2])/2))>1.10; at|=bas&disk&(o[:,1]>y(o)-.030)&(c.sum(1)<200)&(o[:,0]<.035); return at,r
def rim_y(r): A=np.c_[r[:,0],r[:,2],np.ones(len(r))]; s=np.linalg.lstsq(A,r[:,1],rcond=None)[0]; return lambda q:q[...,0]*s[0]+q[...,2]*s[1]+s[2]
def main(ad):
    t=ASKER[ad]; g=Govde(t['govde']); at,rim=baslik_kes(g,t); F=g.F[~at]; V=g.V.copy(); print(ad,'atilan',at.sum(),'kalan',len(F))
    kol=g.agirlik('Upperarm*','Forearm*','Hand','Avuc','Thumb*','Index*','Middle*','Ring*','Pinky*'); kol=np.where(np.isfinite(kol),kol,0)
    bas=sum(g.agirlik(k) for k in ('Head','Jaw','Agiz_*','Kas_*','Kapak_*','DudakUst','DudakAlt')); birim=float(t.get('birim',(g.kem['Kapak_L'][1])/1.665))      # goz yuksekligi 1,665 m
    UV=g.UV; nb=len(V)
    if t.get('yuz'):       # baska kadro kisisinin basi: asil bas sokulur, yenisi kenar duzleminin altindan takilir (ek yeri yakanin icinde)
        k=kafa_al(g,t['yuz'],t.get('yuz_ayar')); u=rim_y(rim); o=k['V'][k['F']]; k['F']=k['F'][~((o.mean(1)[:,1]>u(o.mean(1))+.006)|(o[...,1].max(1)>u(o[...,:].max(1))+.012))]; bh=bas[F].min(1)>.5
        # govdenin kendi bogazi ve ensesi cene altinda kalir (2 mm iceri cekilir): donorun yakasinin kapattigi yer bos gorunmesin; donorun bu deriden disari tasan parcasi (kendi yakasi) atilir
        im=np.asarray(g.doku().convert('RGB')).astype(float); H_,W_=im.shape[:2]; m=UV[F].mean(1); c=im[(m[:,1]*H_).astype(int).clip(0,H_-1),(m[:,0]*W_).astype(int).clip(0,W_-1)]; ten=(c[:,0]>c[:,1]*1.13)&(c[:,0]>c[:,2]*1.25)&(c[:,0]>60)
        o=V[F].mean(1); cene=g.kem['DudakAlt'][1]-.024; ek=g.kem['NeckTwist02']; ark=lambda p:p[:,0]<ek[0]+.006; ya=t.get('yuz_ayar') or {}; bog=bh&((ten&(o[:,1]<cene+ya.get('bogaz',-.004))&(o[:,0]<g.kem['DudakAlt'][0]-.034))|(ark(o)&(o[:,1]<cene+ya.get('ense_ust',min(.026,max(.020,ya.get('ense',0)+.008))))&(ten|('yan' not in ya)|(o[:,1]<cene+.024)))); yar=lambda p:np.hypot(p[:,0]-ek[0]-(p[:,1]-ek[1])*.25,p[:,2]-ek[2])
        dar=bh&((ten&((o[:,1]<cene)|(ark(o)&(o[:,1]<cene+.030))))|(ark(o)&(o[:,1]<cene+max(.020,ya.get('ense',0)+.008)))); t_=cKDTree(o[dar]); p=k['V'][k['F']].mean(1); d_,i_=t_.query(p,4); tas=yar(p)-yar(o[dar][i_].reshape(-1,3)).reshape(-1,4).mean(1); sr=k['serit'].astype(float); m=k['uv'][k['F']].mean(1); q=sr[m[:,1].astype(int).clip(0,len(sr)-1),m[:,0].astype(int).clip(0,2047)]
        at_=(bool(ya.get('tirasli'))&(p[:,1]<cene+.014)&(p[:,0]>g.kem['DudakAlt'][0]-.034)&((q.mean(1)<52)|(q[:,0]<q[:,1]*1.2)))|((p[:,1]<cene+ya.get('yan',-9.))&(p[:,0]<g.kem['DudakAlt'][0]-.040))|(bool(ya.get('sapka'))&(p[:,1]>cene+.05)&(q[:,1]>q[:,0]*.98)&(q.mean(1)<75))|(p[:,1]<g.kem['DudakAlt'][1]-ya.get('kes',9.))|((p[:,1]<cene+ya.get('ense',-9.))&ark(p)&((((tas>.004)|(q.mean(1)>70))&((q[:,0]<q[:,1]*1.26)|bool(ya.get('sert'))))|((q.mean(1)>130)&(q[:,0]<q[:,1]*1.34))|(q[:,0]>q[:,1]*2.0)))|((p[:,1]<cene+ya.get('yaka',0.))&(p[:,0]<g.kem['DudakAlt'][0]-.03)&(q[:,0]<q[:,1]*1.30)&(q.mean(1)>32))|(p[:,1]<cene+.026-np.where(p[:,0]>g.kem['DudakAlt'][0]-.045,ya.get('cene',.026),.026))&((tas>.0095)|(q[:,0]>q[:,1]*2.0)|(q[:,0]<q[:,1]*1.24)); print('cene %.4f dudak %s'%(cene,g.kem['DudakAlt'].round(4)),'bogaz',bog.sum(),'donor yakasi atilan',at_.sum()); k['F']=k['F'][~at_]
        # govde bogazi donorun yuzunden, donorun boynu govdenin yakasindan disari cikmaz
        pk=k['V'][k['F']]; td=cKDTree(pk.mean(1)); d2,i2=td.query(o,3); disa=yar(o)-yar(pk.mean(1)[i2].reshape(-1,3)).reshape(-1,3).min(1); nb_=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); nb_/=np.maximum(np.linalg.norm(nb_,axis=1,keepdims=True),1e-12); bog&=~((disa>(-.0045 if 'yan' not in ya else .004))&(d2[:,0]<.022)&(o[:,1]>cene-.004)&~ark(o)&(nb_[:,1]>-.42))
        ya_=~bh&(o[:,1]>cene-.07)&(o[:,1]<cene+.03)&(yar(o)<.075); fy=V[F[ya_]]; w3=np.array([[1,0,0],[0,1,0],[0,0,1],[.5,.5,0],[0,.5,.5],[.5,0,.5],[1/3,1/3,1/3],[.7,.15,.15],[.15,.7,.15],[.15,.15,.7]]); sy=np.einsum('kj,fjc->fkc',w3,fy).reshape(-1,3); ty=cKDTree(sy); ry=yar(sy)
        ku=np.unique(k['F']); q3=k['V'][ku]; d3,i3=ty.query(q3,8); ic_r=ry[i3].min(1)-.0032; dis=(d3[:,0]<.024)&(q3[:,1]<cene+.012)&(q3[:,1]<sy[i3][...,1].max(1)+.006)&(q3[:,0]<g.kem['DudakAlt'][0]-.026)&(yar(q3)>ic_r); mk=np.stack([ek[0]+(q3[:,1]-ek[1])*.25,q3[:,1],np.full(len(q3),ek[2])],1); q4=mk+(q3-mk)*(ic_r/np.maximum(yar(q3),1e-6))[:,None]; k['V'][ku[dis]]=q4[dis]; print('at',at_.sum(),'yakanin icine cekilen kose',dis.sum(),'kalan bogaz',bog.sum())
        ic=np.unique(F[bog]); yk=V[ic]-np.array([ek[0],0,ek[2]]); yk[:,1]=0; V[ic]-=yk/np.maximum(np.linalg.norm(yk,axis=1,keepdims=True),1e-6)*np.where(ark(V[ic])&('ense_ust' in ya),.0075,.0028)[:,None]; yk_=bh&~ten&(o[:,1]<cene+.006)&(o[:,0]<g.kem['DudakAlt'][0]-.022)&~bog; print('basa bagli yaka yuzu',yk_.sum()); F=F[(bas[F].min(1)<=.5)|bog|yk_]      # yakanin basa bagli yuzleri de kalir, yoksa yakada delik acilir
        V=np.r_[V,k['V']]; F=np.r_[F,k['F']+nb]; UV=np.r_[UV,np.zeros((len(k['V']),2))]; kol=np.r_[kol,np.zeros(len(k['V']))]; bas=np.r_[bas,k['bas']]; np.savez_compressed(G+ad+'_kafa.npz',**k); print('kafa ucgen',len(k['F']))
    np.savez_compressed(G+ad+'_govde.npz',nb=nb,V=V,F=F,at=at,UV=UV,kol=kol,bas=bas,rim=rim,birim=birim,kemad=np.array(list(g.kem)),kemyer=np.array([g.kem[k] for k in g.kem]),boy=np.array(g.doku().size)); print('birim %.4f'%birim,'rim',rim.min(0).round(3),rim.max(0).round(3))
if __name__=='__main__': main(sys.argv[1])
