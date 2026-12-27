# asker_boya.py <ad> : tablo satirina gore govdeyi yeniden boyar (yuz ve eller asil kalir), donanimi ekler, tek agli kadro .glb'si yazar
#   cikti: D:/oyun_gecici/donem1815/<ad>.glb + <ad>_Color.jpg. Desen 3B: kumas kirisigi, islaklik, camur govdenin yerinden hesaplanir.
import sys; sys.path.insert(0,'C:/oyun/arac/donem1815')
from boya import *; from govde import Govde; from asker_tablo import ASKER; from scipy.spatial import cKDTree
G='D:/oyun_gecici/donem1815/'
MALZEME.update({
 'musamba':      dict(tur='musamba',renk='24262a',koyu='08090b',parlak=.62),
 'kece':         dict(tur='kumas',renk='242326',koyu='070708',iplik=.0016,parlak=.10,kenar=('5a5650',.25)), 'altin_serit': dict(tur='kumas',renk='c99a3a',koyu='4f330e',iplik=.0030,parlak=.45,kenar=('f3d78a',.45)), 'tuy_beyaz': dict(tur='yun',renk='d6d2c6',koyu='7b7466',tuy=1), 'ipek_kirmizi': dict(tur='kumas',renk='96201f',koyu='380a0b',iplik=.0012,parlak=.30),
 'post':         dict(tur='post',renk='5a3a24',koyu='1e110a',renk2='c4b79f'), 'post_kapak': dict(tur='post',renk='62402a',koyu='22130b',renk2='cfc3ab'),
 'yun_battaniye':dict(tur='yun',renk='8b877c',koyu='36332d',serit='3f4c63'), 'yun_lacivert': dict(tur='yun',renk='2a3350',koyu='0c0f1a',serit='8c2b22'), 'yun_kirmizi': dict(tur='yun',renk='9c2a22',koyu='34100d'), 'ponpon': dict(tur='yun',renk='a8281f',koyu='3a0d0a',tuy=1),
})
def yon(P): return P[:,[2,1,0]]      # model (+X on) -> boya eksenleri (x yan, y yukari, z on)
def kivrim(p,kol,g):                 # kumas kirisigi yuksekligi (m): etekte dikey pli, govdede egik gerilme, kolda dirsek/koltuk halkalari
    x,y,z=p.T; a=np.arctan2(x,z-.0); r=np.stack([np.cos(a)*.42,y*.16,np.sin(a)*.42],1); h=smo(1.05,.50,y); et=(sirt(r,.105,2)*.75+sirt(r+5,.052,2)*.35)*(.25+.95*h)
    d=np.stack([x*.8+y*.55,y*.9-abs(x)*.75,z*.9],1); go=(sirt(d*[.55,1.35,.8],.115,2)*.55+sirt(d*[.6,1.5,.8]+3,.05,2)*.28)*smo(.80,1.05,y); go+=.55*np.exp(-((y-1.02)/.075)**2)*sirt(np.stack([x*.5,y*1.7,z*.5],1),.06,2)
    u=abs(x); kl=np.stack([u*1.25+.22*z+.10*(y-1.4),(y-1.4)*.45,z*.45],1); guc=.28+.95*np.exp(-((u-g['dirsek'])/.085)**2)+.55*np.exp(-((u-g['omuz']-.035)/.05)**2)+.45*np.exp(-((u-g['bilek']+.05)/.05)**2); ko=(sirt(kl,.055,2)*.7+sirt(kl+7,.026,2)*.3)*guc
    return (np.where(kol>.5,ko*.0095,et*.0165+go*.0105)).astype(np.float32)
def pli(p,N,kol,g,guc=1.):          # yukseklikten egilmis normal ve oyuk golgesi
    e=.0035; h0=kivrim(p,kol,g); t1=np.cross(N,np.array([0,1,.01],np.float32)); t1/=np.linalg.norm(t1,axis=1,keepdims=True)+1e-9; t2=np.cross(N,t1); d1=(kivrim(p+t1*e,kol,g)-h0)/e; d2=(kivrim(p+t2*e,kol,g)-h0)/e
    n=N-guc*(d1[:,None]*t1+d2[:,None]*t2); n/=np.linalg.norm(n,axis=1,keepdims=True); L1=np.array([-.30,.62,.72],np.float32); L1/=np.linalg.norm(L1)
    if (kol>.5).any(): yu=np.stack([-np.sign(p[:,0])*.45,np.full(len(p),.25),np.full(len(p),.80)],1).astype(np.float32); L=np.where((kol>.5)[:,None],yu/np.linalg.norm(yu,axis=1,keepdims=True),L1)
    else: L=L1
    a=.50+.50*(n*L).sum(1); b=.50+.50*(N*L).sum(1); return np.clip((a+.10)/(b+.10),.45,1.55),n,h0
def kumas(p,N,m,kol,g,uzak,yakin,oran,islak=0.,guc=1.):
    c=hx(m['renk']); k=hx(m['koyu']); q,n,h=pli(p,N,kol,g,guc); g1=gur(p,.24,3); lif=gur(p*[1,1.4,1],.0032,2); dok=gur(np.stack([p[:,0]+p[:,2],p[:,1],p[:,2]-p[:,0]],1),.0075,2); L=isikli(N,(-.25,.55,.62),.75)
    R=c[None]*(1+(g1[:,None]-.5)*.26)*(1+(lif[:,None]-.5)*.20)*(1+(dok[:,None]-.5)*.12); a=(.46+.56*L)*q**1.15*(.42+.58*np.clip(uzak,0,1))*(.45+.55*np.clip(yakin,0,1))*np.clip(oran,.72,1.28)**.8; a=np.clip(a,0,1.25)
    R=k*np.clip(1-a,0,1)[:,None]*.60+R*a[:,None]; tuy=smo(1.0,1.5,q)[:,None]*.10; R=R*(1-tuy)+(c*1.25+.05)*tuy
    if islak: w=np.clip(smo(.35,.75,gur(p,.16,3)+.42*smo(.95,.45,p[:,1])+.30*smo(1.36,1.46,p[:,1]))*islak*1.6,0,.75)[:,None]; R=R*(1-w*.38)
    return R
def gomulu_ac(h):          # T duruşunda govdeye degen kayis pikselleri simsiyah pisiyor, kol inince siyah lekeye donusuyordu: komsusunun golgesi yazilir
    from scipy import ndimage as ND
    k=h['yakin']<.10; K=np.zeros((h['boy'],h['en']),np.float32); K[h['on']]=(~ND_genis(h,k))
    for a in ('uzak','yakin'):
        M=np.zeros_like(K); M[h['on']]=h[a]; M*=K; d=np.full(K.shape,.62,np.float32); w=np.zeros_like(K)
        for s in (40,12,4): w2=ND.gaussian_filter(K,s); y=ND.gaussian_filter(M,s)/(w2+1e-5); d=np.where(w2>.04,y,d)
        q=K[h['on']]<.5; h[a]=np.where(q,d[h['on']],h[a])
    print('gomulu piksel %.1f%%'%(100*k.mean())); return h
def ND_genis(h,k):
    from scipy import ndimage as ND
    A=np.zeros((h['boy'],h['en']),bool); A[h['on']]=k; return ND.binary_dilation(A,iterations=5)[h['on']]
def donanim_boya(h,z,B,t):
    P=yon(h['P'])/B; N=yon(h['N']); Gd=yon(h['G']); R=np.zeros((len(P),3),np.float32); tb=dict(MALZEME); tb['ponpon']=dict(tb['ponpon'],renk=t['baslik'].get('ponpon','a8281f'))
    for i,ad in enumerate(z['mallar']):
        s=h['mal']==i
        if not s.any(): continue
        m=tb[str(ad)]; p,n,gd,ke,uz,ya=P[s],N[s],Gd[s],h['kenar'][s],h['uzak'][s],h['yakin'][s]; L=isikli(n,(-.30,.70,.55),.55); c=hx(m['renk']); k=hx(m['koyu']); go=(.35+.65*uz)*(.40+.60*ya)
        if m['tur']=='musamba':
            kr=sirt(p*[1,.45,1],.040,2)*.6+sirt(p*[1,.55,1]+2,.017,2)*.4; g1=gur(p,.07,3); a=(.40+.62*L)*go; r=c*(1+(g1[:,None]-.5)*.5)*(.72+.55*kr[:,None]); r=k*np.clip(1-a,0,1)[:,None]*.6+r*a[:,None]
            H=np.array([-.42,.42,.80],np.float32); H/=np.linalg.norm(H); sp=np.clip(n@H,0,1); f=(sp**9*.55+smo(.70,.93,kr)*sp**2*.42+smo(.75,1,n[:,1])*.26)*m['parlak']*(.4+.9*g1)*go; r=r+(np.array([.62,.68,.76],np.float32)-r)*np.clip(f,0,.7)[:,None]; r=r*(1-.35*smo(.05,.0,ya)[:,None])
        elif m['tur']=='post':
            le=smo(.52,.56,gur(p+np.array([.31,.07,.2]),.26,2)*.90+gur(p*[1,.4,1],.012,2)*.10)[:,None]; kil=gur(p*[1,.16,1]+gur(p,.05,2)[:,None]*.02,.0042,3)[:,None]; c2=hx(m['renk2']); r=(c*(1-le)+c2*le)*(.62+.72*kil)*(1+(gur(p,.05,3)[:,None]-.5)*.35); a=(.48+.60*L)*go; r=k*np.clip(1-a,0,1)[:,None]*.6+r*a[:,None]; w=smo(.50,.85,gur(p,.12,3)+.35*n[:,1])[:,None]*.35; r=r*(1-w)
        elif m['tur']=='yun':
            r=c*(1+(gur(p,.09,3)[:,None]-.5)*.30)*(1+(gur(p,.0035,2)[:,None]-.5)*(.75 if m.get('tuy') else .30))
            if 'serit' in m and str(ad)=='yun_battaniye': u=abs(p[:,0]); st=(smo(.150,.153,u)*smo(.172,.169,u)+smo(.180,.183,u)*smo(.190,.187,u))[:,None]; r=r*(1-st*.85)+hx(m['serit'])*st*.85
            elif 'serit' in m: st=smo(.0035,.0025,abs(np.modf(abs(p[:,0])/.06)[0]-.5)*.06)[:,None]*.0; r=r*(1-st)+hx(m['serit'])*st
            pl=smo(.72,.97,sirt(p*[.35,1.3,1.3],.030,2))[:,None]; r=r*(1-.28*pl); a=(.46+.60*L)*go; r=k*np.clip(1-a,0,1)[:,None]*.6+r*a[:,None]
            if str(ad)=='yun_battaniye': pass
        else: r=boya(p,n,gd,ke,uz,ya,m)
        if str(ad)=='kayis_beyaz': r=camur(r,p,n,m,.10+.30*smo(1.05,.80,p[:,1]),ya,.35)
        if str(ad) in('post','deri_siyah'): r=camur(r,p,n,m,.22*smo(1.2,.85,p[:,1])+.02,ya)
        R[s]=r
    return R
def serit_boya(R,q,sr,P,N,kol,ek,B):   # sr=dict(yer='manset|yaka|on|etek|pantolon', renk, en (m), nakis 0/1): kumasin ustune biye ya da sirma isleme
    x,y,z=P.T; u=abs(x); e=sr.get('en',.02); yr=sr['yer']
    if yr=='manset': d=np.where(kol>.5,abs(u-(ek['bilek']-.012-e/2)),9.)
    elif yr=='yaka': d=np.where((kol<.3)&(y>sr.get('alt',1.43))&(np.hypot(x,z)<sr.get('cap',.088)),0*u,9.)
    elif yr=='on': d=np.where((kol<.3)&(z>0)&(y>sr.get('alt',.46))&(y<1.45),abs((x if sr.get('tek') else u)-sr.get('x',0.)),9.)
    elif yr=='etek': d=np.where((kol<.3),abs(y-sr.get('y',.47)),9.)
    w=smo(e/2+.0022,e/2-.0008,d)*q
    if not (w>0).any(): return R
    s_=w>0; p=P[s_]; c=hx(sr['renk']); o=np.clip(R[s_].mean(1)/.22,.35,1.7) if not sr.get('duz') else 1.; L=isikli(N[s_],(-.25,.55,.62),.75); r=c*(.50+.62*L)[:,None]*(1+(gur(p,.0035,2)[:,None]-.5)*.35)
    ww=w[s_]
    if sr.get('nakis'):      # mese yapragi sirma: iki yana egik yaprak dizisi, orta dal
        b=p[:,1] if yr=='on' else np.arctan2(p[:,0],p[:,2])*.075 if yr=='yaka' else np.where(kol[s_]>.5,p[:,2]*1.2+p[:,1],np.arctan2(p[:,0],p[:,2])*.22); a=(d[s_] if yr!='yaka' else (p[:,1]-sr.get('alt',1.43)-.030)); t=(b/.021+abs(a)/.013*.55)%1; yp=smo(.10,.24,t)*smo(.98,.80,t)*(.72+.28*np.sin(b/.0035)); ww=ww*np.clip(np.maximum(yp,smo(.0020,.0010,abs(a))),0,1); r=r*(1+.55*(yp-.5))[:,None]
        ww=np.maximum(ww,smo(.0016,.0006,abs(d[s_]-e/2+.002))*(yr!='yaka'))
    R=R.copy(); R[s_]=R[s_]*(1-ww[:,None]*.94)+np.clip(r,0,1)*ww[:,None]*.94; return R
def govde_yuz(gz): nb=int(gz['nb']) if 'nb' in gz else 10**9; return gz['F'][gz['F'].max(1)<nb]
def govde_boya(g,gz,pis,t):
    im=np.asarray(g.doku(),np.float32)/255; H,Wd=im.shape[:2]; B=float(gz['birim']); F=govde_yuz(gz); tid,bar=tara(g.UV,F,Wd,H); on=tid>=0; ix=F[tid[on]]; b=bar[on]; al=lambda A:(A[ix]*b[...,None]).sum(1) if A.ndim>1 else (A[ix]*b).sum(1)
    P=yon(al(g.V)).astype(np.float32)/B; N=yon(al(g.N)).astype(np.float32); N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-9; kol=al(gz['kol'][:len(g.V)]); bas=al(gz['bas'][:len(g.V)]); R0=im[on]; L0=R0@np.array([.30,.59,.11],np.float32)
    from PIL import Image as I_
    pb=np.stack([np.asarray(I_.fromarray(pis[...,c].astype(np.float32)).resize((Wd,H),I_.BILINEAR)) for c in range(3)],-1)[on]; uz,ya=np.maximum(pb[:,1],.15),np.maximum(pb[:,2],.30)
    M=np.zeros((H,Wd),np.float32); M[on]=L0; K=on.astype(np.float32); s=9; Lb=(ND.gaussian_filter(M,s)/(ND.gaussian_filter(K,s)+1e-4))[on]; oran=(L0+.035)/(Lb+.035)
    x,y,zf=P.T; dig=R0.max(1)-R0.min(1); ten=(R0[:,0]>R0[:,1]*1.13)&(R0[:,0]>.26)&(dig>.09); eld=al(g.agirlik('Hand','Avuc','Thumb*','Index*','Middle*','Ring*','Pinky*')); km=g.kem; ek=dict(dirsek=abs(km['L_Forearm'][2])/B,omuz=abs(km['L_Upperarm'][2])/B,bilek=abs(km['L_Hand'][2])/B)
    bol=np.zeros(len(P),np.int8)            # 0 palto 1 pantolon 2 ayakkabi 3 gomlek 4 asil (yuz, sac, el)
    etek=t.get('etek_y',.4345); pac=t.get('paca_y',.088)
    bol[(kol<.3)&(y<etek)]=1; bol[(bol==1)&(y<pac)]=2; bol[(bas>.5)&(y>1.475)&~((y<1.530)&(L0<.22))]=4; bol[(eld>.35)&~((L0>.40)&(dig<.14))]=4; bol[(bol==0)&(L0>.40)&(dig<.16)&((bas>.10)|(eld>.02)|(y>1.44))]=3; bol[(bol==0)&ten&((bas>.3)|(eld>.3))]=4
    R=np.zeros_like(R0); f0=lambda s_:dict(kol=kol[s_],g=ek,uzak=uz[s_],yakin=ya[s_],oran=oran[s_])
    q=bol==0; pt=t['palto']; R[q]=kumas(P[q],N[q],pt,islak=pt.get('islak',0),**f0(q)); ic=q&(N[:,1]<-.2)&(y<.62)&(kol<.3); R[ic]*=.55
    dg=q&(abs(x)<.035)&(zf>0)&(kol<.3)&(L0>.23)&(L0>Lb*1.35); w=smo(.23,.42,L0[dg])[:,None]; R[dg]=R[dg]*(1-w)+hx(t['dugme'])*(.55+1.1*L0[dg][:,None])*w
    for sr in pt.get('serit',[]): R=serit_boya(R,q,sr,P,N,kol,ek,B)
    cg=pt.get('camur',0); R[q]=camur(R[q],P[q],N[q],None,cg*np.clip(smo(.86,.43,y[q])**1.5*.95+.10*smo(.55,.8,gur(P[q],.12,2)),0,1),ya[q]) if cg else R[q]
    q=bol==1; pn=t['pantolon']; r=kumas(P[q],N[q],pn,guc=.8,**f0(q)); R[q]=camur(r,P[q],N[q],None,pn.get('camur',0)*np.clip(.06+.74*smo(.42,.0,y[q])+.62*(gur(P[q]*[1,.40,1],.11,3)-.5),0,1),ya[q])
    q=bol==2; ay=t['ayakkabi']; m=dict(tur='deri',renk=ay['renk'],koyu=ay['koyu'],parlak=.25,kenar=('5c4a38',.2)); r=boya(P[q],N[q],N[q]*0+[0,0,1],np.ones(q.sum(),np.float32),uz[q],ya[q],m)*np.clip(oran[q],.6,1.6)[:,None]; R[q]=camur(r,P[q],N[q],None,ay.get('camur',0)*np.clip(.45+.6*smo(.07,.0,y[q]),0,1),ya[q])
    q=bol==3; gm=t['gomlek']; R[q]=hx(gm['renk'])*(.45+.62*L0[q])[:,None]*(.5+.5*ya[q])[:,None]*(1+(gur(P[q],.02,2)[:,None]-.5)*.2)
    q=bol==4; R[q]=R0[q]*(.52+.48*np.clip(ya[q]*1.12,0,1))[:,None]**1.0 if True else R0[q]; el=q&(eld>.35); R[el]=R0[el]*(.72+.28*ya[el])[:,None]*(1-.16*smo(.55,.75,gur(P[el],.03,3)))[:,None]
    o=np.zeros_like(im); o[on]=np.clip(R,0,1); o=np.clip(tasir(o,on,16),0,1)
    fk=abs(g.UV-g.UV2).max(1)>1e-4
    for u in np.unique(np.round(np.r_[g.UV[fk],g.UV2[fk]]*[Wd,H]).astype(int),axis=0): s_=np.s_[max(0,u[1]-4):u[1]+5,max(0,u[0]-4):u[0]+5]; o[s_]=im[s_]      # agiz icinin renk noktalari asil dokudan
    return o,dict(on=on,bol=bol)
def kafa_boya(kf,gz,t,B):          # tasinan basin dokusu: renk ayari (sac, ten) ve basligin altindaki golge
    from asker_on import rim_y
    S=kf['serit'].astype(np.float32)/255; H,Wd=S.shape[:2]; tid,bar=tara(kf['uv']/[Wd,H],kf['F'],Wd,H); on=tid>=0; ix=kf['F'][tid[on]]; P=(kf['V'][ix]*bar[on][...,None]).sum(1); u=rim_y(gz['rim'])(P)-P[:,1]; g=(1-.42*smo(.030*B/.5446,.0,u))[:,None]; a=t.get('yuz_ayar') or {}; R=S[on]
    ust_=(P[:,1]>gz['kemyer'][[str(x) for x in gz['kemad']].index('Kapak_L')][1]+.006)&(R[:,0]>R[:,1]*2.5)&(R[:,0]<.55); R=np.where(ust_[:,None],R.mean(1,keepdims=True)*np.array([.62,.47,.40],np.float32),R)      # asil sapkanin kirmizi artigi sac rengine doner
    lum=R.mean(1,keepdims=True); R=(lum+(R-lum)*a.get('doy',1.))*np.array(a.get('renk',(1,1,1)),np.float32); S[on]=np.clip(R*g,0,1); return S
def biyik_kisalt(g,V,F,k,im):          # ince kivrik biyik uclari ice cekilir (hat eri; fesli efendinin salon biyigi degil)
    if k>=1: return V
    H,Wd=im.shape[:2]; c=im[(g.UV[:,1]*H).astype(int).clip(0,H-1),(g.UV[:,0]*Wd).astype(int).clip(0,Wd-1)].mean(1); d=g.kem['DudakAlt']; on=(g.agirlik('Head')+g.agirlik('DudakUst')+g.agirlik('Agiz_*')>.5)&(abs(V[:,1]-d[1]-.012)<.022)&(V[:,0]>d[0]-.035)&(c<.42); u=abs(V[:,2]); a=.024; s=on&(u>a); V=V.copy(); V[s,2]=np.sign(V[s,2])*(a+(u[s]-a)*k); V[s,1]-=(u[s]-a)*(1-k)*.55; print('biyik kose',on.sum(),'cekilen',s.sum()); return V
def main(ad):
    t=ASKER[ad]; g=Govde(t['govde']); gz=np.load(G+ad+'_govde.npz'); z=oku(G+ad+'_donanim.npz'); B=float(gz['birim']); h=gomulu_ac(hazirla(z)); D=donanim_boya(h,z,B,t); dz=np.zeros((h['boy'],h['en'],3),np.float32); dz[h['on']]=np.clip(D,0,1); dz=np.clip(tasir(dz,h['on'],16),0,1)
    ust,bb=govde_boya(g,gz,z['pis_govde'].astype(np.float32),t); assert ust.shape[1]==dz.shape[1]; kf=dict(np.load(G+ad+'_kafa.npz')) if t.get('yuz') else None; kd=[] if kf is None else [kafa_boya(kf,gz,t,B)]; T=np.concatenate([ust,dz]+kd); H=len(T); k=len(ust)/H; T8=(T*255+.5).astype(np.uint8); jp=jpg(T8,93); open(G+ad+'_Color.jpg','wb').write(jp)
    if t.get('klip'): from klip import klip_ekle; klip_ekle(g,*t['klip'])
    
    im0=np.asarray(g.doku(),np.float32)/255; F=govde_yuz(gz); V=biyik_kisalt(g,g.V,F,1 if kf is not None else t.get('biyik',1),im0); ku=np.unique(F); es=np.full(len(V),-1); es[ku]=np.arange(len(ku)); uvk=lambda U:np.stack([U[:,0],U[:,1]*k],1)
    # kayis altindaki kumas bastirilir: kol inince palto kayisin icinden cikmasin (yalniz gogus ve koltuk alti; etek koseleri oynamaz)
    kv=z['V'][np.unique(z['F'][z['mal']==[str(x) for x in z['mallar']].index('kayis_beyaz')])] if 'kayis_beyaz' in [str(x) for x in z['mallar']] else np.zeros((0,3))
    if len(kv): V=V.copy(); d,_=cKDTree(kv).query(V); i=(V[:,1]>g.kem['Hip'][1]+.04)&(V[:,1]<g.kem['NeckTwist01'][1]-.03)&(gz['bas'][:len(V)]<.3); V-=g.N*(.0085*(1-smo(.006,.022,d))*i)[:,None]; print('bastirilan kose',int((i&(d<.02)).sum()))
    # donanim agirliklari
    dv=z['V'].astype(float); J=np.zeros((len(dv),4),int); W=np.zeros((len(dv),4)); nb=len(g.ek); YA=np.zeros((len(g.V),nb)); np.add.at(YA,(np.repeat(np.arange(len(g.V)),4),g.J.ravel()),g.W.ravel()); gov=np.intersect1d(ku,np.nonzero((gz['kol'][:len(g.V)]<.75)&(gz['bas'][:len(g.V)]<.3))[0]); ag=cKDTree(g.V[gov]); et=[str(x) for x in z['etiketler']]
    def yazdir(s,w): o=np.argsort(-w,1)[:,:4]; q=np.take_along_axis(w,o,1); q[q<.02]=0; J[s]=np.where(q>0,o,0); W[s]=q/q.sum(1,keepdims=True)
    for p in np.unique(z['vpar']):
        s=np.nonzero(z['vpar']==p)[0]; e=et[p]
        if e.startswith('kemik:'): w=np.zeros((len(s),nb)); w[:,g.ek.index(e[6:])]=1
        elif e.startswith('yer:'):
            c=np.array([float(x) for x in e[4:].split(',')]); i=gov[ag.query_ball_point(c,.045)]; i=i if len(i) else gov[ag.query(c,8)[1]]; w=np.repeat(YA[i].mean(0)[None],len(s),0)
        elif e=='kol':
            kv_=np.intersect1d(ku,np.nonzero(gz['kol'][:len(g.V)]>.5)[0]); d,i=cKDTree(g.V[kv_]).query(dv[s],6); a=1/(d+.003)**2; w=(YA[kv_[i]]*a[...,None]).sum(1)/a.sum(1,keepdims=True)
        else: d,i=ag.query(dv[s],8); a=1/(d+.004)**2; w=(YA[gov[i]]*a[...,None]).sum(1)/a.sum(1,keepdims=True)
        yazdir(s,w)
    n0=len(ku); Vs=np.r_[V[ku],dv]; Ns=np.r_[g.N[ku],z['N']]; du=np.stack([z['UV'][:,0],k+z['UV'][:,1]*len(dz)/H],1); U=np.r_[uvk(g.UV)[ku],du]; U2=np.r_[uvk(g.UV2)[ku],du]; Fs=np.r_[es[F],z['F']+n0]; C=np.r_[g.C[ku],np.ones((len(dv),4))]
    if kf is not None:
        q=kf['F']; u=np.unique(q); e=np.full(len(kf['V']),-1); e[u]=np.arange(len(u))+len(Vs); uk=lambda w:np.stack([w[:,0]/T.shape[1],(w[:,1]+len(ust)+len(dz))/H],1)
        Vs=np.r_[Vs,kf['V'][u]]; Ns=np.r_[Ns,kf['N'][u]]; U=np.r_[U,uk(kf['uv'][u])]; U2=np.r_[U2,uk(kf['uv2'][u])]; Fs=np.r_[Fs,e[q]]; C=np.r_[C,kf['C'][u]]; J=np.r_[J,kf['J'][u]]; W=np.r_[W,kf['W'][u]]
    kb=g.yaz(G+ad+'.glb',ad,Vs,Ns,U,Fs,np.r_[g.J[ku],J],np.r_[g.W[ku],W],C,jp,U2); print(ad,'ucgen',len(Fs),'(govde',len(F),'+ donanim',len(z['F']),') kose',len(Vs),kb,'KB doku',T8.shape)
if __name__=='__main__': main(sys.argv[1])
