# bas_degis.py <govde> <bas> <cikti.glb> [ayar=deger…] : ORTAK PARCA. Kadrodaki bir govdeye baska bir kisinin basini takar (iki .glb ve <ad>_Color.jpg $KADRO icinde).
#   Govdenin iskeleti, klipleri, elleri, giysisi birebir kalir; yuz kemikleri yeni yuzun yerine tasinir; doku = govde (2 kat) + bas seridi.
#   buyut=.92  kayx kayy : basin olcegi ve yeri      fes=1 : yeni fes (govdenin eskisi atilir): fesy gozden kenara yukseklik, fesx ileri, fess olcek, fesb boy, fesa one kalkik aci; sac fesin icine toplanir
#   ten=.7  : govdenin el/boyun teni yuzun rengine bu kadar yaklasir      gobek=.0 : karin bu oranda iner      bogaz=.004 : eski boyun derisi iceri
import sys,os,io,json; sys.path[:0]=['C:/oyun/arac/donem1815','C:/oyun/arac/kadro']
import numpy as np
from PIL import Image
from govde import Govde,kafa_al
ad,bas_,cik=sys.argv[1:4]; a=dict(buyut=.92,kayx=0,kayy=0,fes=0,fesx=-.004,fesy=.043,fess=1,fesb=.072,fesa=7,ten=.7,gobek=0,bogaz=.004,cene=.075,kes=0); a.update({k:float(v) for k,v in (x.split('=') for x in sys.argv[4:])})
YUZ=('Jaw','Agiz_R','Agiz_L','Kas_R','Kas_L','Kapak_R','Kapak_L','DudakUst','DudakAlt'); BASK=('Head','Jaw','Agiz_*','Kas_*','Kapak_*','DudakUst','DudakAlt')
g=Govde(ad); d=Govde(bas_); im=g.doku(); Wd,H=im.size; V=g.V.copy(); bas=g.agirlik(*BASK); px=lambda i,uv,h,w:np.asarray(i).astype(float)[(uv[:,1]*h).astype(int).clip(0,h-1),(uv[:,0]*w).astype(int).clip(0,w-1)]
if d.ek!=g.ek:      # kemik sirasi baskaysa donorun dizinleri cevrilir
    es=np.array([g.ek.index(n) for n in d.ek]); import govde as G; _G=G.Govde
    def cev(x,*k):
        o=_G(x,*k)
        if x==bas_: o.J=es[o.J]; o.ek=list(g.ek)
        return o
    G.Govde=cev; print('kemik sirasi cevrildi')
bf=bas[g.F].min(1)>.5; c=px(im,g.UV[g.F].mean(1),H,Wd); ten=(c[:,0]>c[:,1]*1.13)&(c[:,0]>c[:,2]*1.25)&(c[:,0]>60)&(c[:,1]>c[:,0]*.42)
at=np.zeros(len(g.F),bool)
bk=g.agirlik('NeckTwist*'); by=(bk[g.F].min(1)>.45)&ten&~bf; kal=(~bf|at); F=g.F[kal]
_el=lambda q:(q['Kapak_L'][1]+q['Kapak_R'][1])/2-q['DudakAlt'][1]; _r=_el(g.kem)/_el(d.kem); _r=_r if .88<_r<1.12 else 1.      # kafa_al kendi olcegini katar: olcek her govdede ayni olsun
k=kafa_al(g,bas_,dict(buyut=a['buyut']/_r,kay=(a['kayx'],a['kayy'],0),cene=a['cene'],tam=1)); KV=k['V'].copy(); KF=k['F']
gz=lambda q:(q['Kapak_L']+q['Kapak_R'])/2; g_=gz(g.kem)+[a['kayx'],a['kayy'],0]; fe=None
if a['fes']:       # fes: donel yuzey (keceden kesik koni, yuvarlak ust kenar, ice donen etek) + puskul. Kenar elipsi basin kendisinden; sac icine toplanir, icinde kalan ucgen atilir
    yy=KV[:,1]-g_[1]; q=(yy>a['fesy']-.006)&(yy<a['fesy']+.012); cx=(np.percentile(KV[q,0],4)+np.percentile(KV[q,0],96))/2+a['fesx']; cz=(np.percentile(KV[q,2],4)+np.percentile(KV[q,2],96))/2
    rx=(np.percentile(KV[q,0],96)-np.percentile(KV[q,0],4))/2*.97*a['fess']; rz=(np.percentile(KV[q,2],96)-np.percentile(KV[q,2],4))/2*.97*a['fess']; e_=np.tan(np.radians(a['fesa'])); u=lambda p:g_[1]+a['fesy']+(p[...,0]-cx)*e_; h_=a['fesb']; print('fes yaricap %.4f %.4f'%(rx,rz))
    y=KV[:,1]-u(KV); r=np.hypot((KV[:,0]-cx)/rx,(KV[:,2]-cz)/rz); s=np.clip((y+.020)/.022,0,1); s=s*s*(3-2*s); ic=.95-np.clip(y/h_,0,1)*.17; o=1+(np.where(r>ic,ic/np.maximum(r,1e-6),1)-1)*s; KV[:,0]=cx+(KV[:,0]-cx)*o; KV[:,2]=cz+(KV[:,2]-cz)*o
    KF=KF[~((KV[:,1]-u(KV))[KF].min(1)>.012)]; ust=y>h_*.80; KV[ust,1]-=(y[ust]-h_*.80)
    n=40; pr_=[(.955,.004,.98),(.985,0.0,.99),(1.0,.0022,1.0)]+[(1-.16*t-.012*np.sin(np.pi*t),.0022+(h_-.0075)*t,1-.0*t) for t in np.linspace(.12,1,7)]+[(.828,h_-.0022,.9),(.80,h_-.0003,.85),(.76,h_,.8),(.40,h_+.0006,.6),(0.02,h_+.0008,.5)]
    FV=[];FU=[];t_=np.linspace(0,2*np.pi,n+1)
    for i,(q_,yk,_) in enumerate(pr_):
        X=cx+rx*q_*np.cos(t_); Z=cz+rz*q_*np.sin(t_); FV+=[np.c_[X-yk*e_*.9,u(np.c_[X,X*0,Z])+yk,Z]]; FU+=[np.c_[t_/(2*np.pi)*1500+20,np.full(n+1,12+yk/h_*150+(1-q_)*60)]]
    m_=n+1; FF_=[]; [FF_.extend([(i*m_+q,(i+1)*m_+q,i*m_+q+1),(i*m_+q+1,(i+1)*m_+q,(i+1)*m_+q+1)]) for i in range(len(pr_)-1) for q in range(n)]; FV=np.concatenate(FV); FU=np.concatenate(FU); FF_=np.array(FF_)
    def boru(yol,yar,uz=8,kir=0.):       # puskul ipi ve sacagi
        global FV,FU,FF_
        yol=np.array(yol,float); b0=len(FV); R_=[]; U_=[]
        for i,p in enumerate(yol):
            t=yol[min(i+1,len(yol)-1)]-yol[max(i-1,0)]; t/=np.linalg.norm(t); w1=np.cross(t,[.31,.2,.93]); w1/=np.linalg.norm(w1); w2=np.cross(t,w1); aa=np.linspace(0,2*np.pi,uz+1); yr=yar[i]*(1+kir*np.cos(aa*uz/2)); R_.append(p+(np.cos(aa)*yr)[:,None]*w1+(np.sin(aa)*yr)[:,None]*w2); U_.append(np.c_[1640+aa/(2*np.pi)*300,np.full(uz+1,10+i/len(yol)*200)])
        m=uz+1; FF_=np.r_[FF_,b0+np.array([x for i in range(len(yol)-1) for q in range(uz) for x in ((i*m+q,i*m+q+1,(i+1)*m+q),(i*m+q+1,(i+1)*m+q+1,(i+1)*m+q))])]; FV=np.r_[FV,np.concatenate(R_)]; FU=np.r_[FU,np.concatenate(U_)]
    top=np.array([cx-h_*e_*.9,0,cz]); top[1]=u(np.array([cx,0,cz]))+h_+.001; yn=np.array([-.62,0,.785])     # arka sol
    kx=lambda q_,yk:np.array([cx+rx*q_*yn[0]-yk*e_*.9,u(np.array([cx+rx*q_*yn[0],0,0]))+yk,cz+rz*q_*yn[2]])
    boru([top-[0,.001,0],top+[0,.0035,0],top+[0,.0042,0]],[.0034,.0030,.0004]); ip=[top+[0,.0018,0],(top+kx(.80,h_+.002))/2+[0,.0012,0],kx(.80,h_+.0018),kx(.872,h_-.004),kx(.905,h_-.016),kx(.935,h_*.60)]; boru(ip,[.0015]*6,6)
    a0=kx(.935,h_*.60); a1=kx(1.03,-.004); boru([a0+[0,.003,0],a0,a0+(a1-a0)*.10,a0+(a1-a0)*.16,a0+(a1-a0)*.5,a1,a1+[0,-.0005,0]],[.0012,.0034,.0036,.0026,.0046,.0056,.0003],16,.16)
    fn=np.cross(FV[FF_[:,1]]-FV[FF_[:,0]],FV[FF_[:,2]]-FV[FF_[:,0]]); tk=np.unique(np.round(FV,6),axis=0,return_inverse=True)[1].ravel(); FN=np.zeros((tk.max()+1,3)); [np.add.at(FN,tk[FF_[:,i]],fn) for i in range(3)]; FN=FN[tk]; FN/=np.linalg.norm(FN,axis=1,keepdims=True)+1e-12
    dis=np.sign(((FV[:n*8]-[cx,g_[1]+a['fesy']+h_/2,cz])*FN[:n*8]).sum(1).sum()); ana=len(pr_)*m_
    if dis<0: FN[:ana]*=-1; z=(FF_<ana).all(1); FF_[z]=FF_[z][:,[0,2,1]]
    fe=dict(V=FV,N=FN,F=FF_,U=FU)
bn=np.unique(g.F[by]); V[bn]-=g.N[bn]*a['bogaz']
if a['gobek']:      # karin: kalca ile gogus arasi one cikan kisim omurgaya dogru
    hy,sy=g.kem['Hip'][1]-.03,g.kem['Spine02'][1]+.02; s=np.clip((V[:,1]-hy)/(sy-hy),0,1); s=np.sin(np.pi*s)**.8; kol=g.agirlik('Upperarm*','Forearm*','Hand','Avuc','Thumb*','Index*','Middle*','Ring*','Pinky*'); x0=np.interp(V[:,1],[g.kem[n][1] for n in ('Hip','Waist','Spine01','Spine02')],[g.kem[n][0] for n in ('Hip','Waist','Spine01','Spine02')])
    q=np.clip((V[:,0]-x0)/.02,0,1)*s*(1-kol.clip(0,1)); V[:,0]-=(V[:,0]-x0)*a['gobek']*q; zz=np.interp(V[:,1],[g.kem[n][1] for n in ('Hip','Spine02')],[g.kem[n][2] for n in ('Hip','Spine02')]); V[:,2]-=(V[:,2]-zz)*a['gobek']*.55*s*(1-kol.clip(0,1))
S=k['serit']; T=np.zeros((2*H+S.shape[0]+(256 if a['fes'] else 0),2048,3),np.uint8); assert Wd==1024 and S.shape[1]==2048
# ten rengi: govdenin elleri yuzun rengine
x=np.asarray(im).astype(float)
if a['ten']:
    kv=k['V']; F3=k['F']; g_=(g.kem['Kapak_L']+g.kem['Kapak_R'])/2; o=kv[F3].mean(1); yan=(abs(o[:,2]-g_[2])<.045)&(abs(o[:,2]-g_[2])>.020)&(o[:,1]<g_[1]-.010)&(o[:,1]>g_[1]-.030)&(o[:,0]>g_[0]-.03); uvp=k['uv'][F3[yan]].mean(1); yt=np.median(S[uvp[:,1].astype(int).clip(0,S.shape[0]-1),uvp[:,0].astype(int).clip(0,2047)].astype(float),0)
    elf=g.agirlik('Hand','Avuc','Thumb*','Index*','Middle*','Ring*','Pinky*')[g.F].min(1)>.5; et=np.median(c[elf&ten],0); oran=1+(yt/et-1)*a['ten']; print('yuz teni',yt.round(),'el teni',et.round(),'carpan',oran.round(3))
    from PIL import ImageDraw,ImageFilter
    M=Image.new('L',(Wd,H),0); dr=ImageDraw.Draw(M); [dr.polygon([tuple(p) for p in g.UV[t]*[Wd,H]],fill=255,outline=255) for t in g.F[(elf|by|(~bf&(g.V[g.F].mean(1)[:,1]>g.kem['Spine02'][1]+.02)))&ten]]; m=np.asarray(M.filter(ImageFilter.GaussianBlur(1.2))).astype(float)[...,None]/255; tp=((x[...,0]>x[...,1]*1.08)&(x[...,0]>50))[...,None]; x=x*(1+(oran-1)*m*tp)
# siyah ceket: kol dokusundaki islenmis parlaklik (deri gibi duruyordu) govde kumasinin tonuna indirilir; ayar yen=<ton 0-255>, 0: kapali
if a.get('yen'):
    from PIL import ImageDraw,ImageFilter
    kol=g.agirlik('Clavicle*','Upperarm*','Forearm*','Hand')[g.F].min(1)>.45; My=Image.new('L',(Wd,H),0); dy=ImageDraw.Draw(My); [dy.polygon([tuple(q) for q in g.UV[t]*[Wd,H]],fill=255,outline=255) for t in g.F[kol&~ten]]
    my=np.asarray(My.filter(ImageFilter.MaxFilter(9))).astype(float)/255; x=np.asarray(x).astype(float); x=x[...] ; q=x[:H,:Wd] if x.shape[0]==H else np.asarray(Image.fromarray(x.clip(0,255).astype(np.uint8)).resize((Wd,H),Image.LANCZOS)).astype(float)
    L=q.mean(2); gri=((q.max(2)-q.min(2))<26)&(L>a['yen'])&(L<175); yn=a['yen']+(L-a['yen'])*.12; k_=np.where(gri,yn/np.maximum(L,1),1.); k_=np.asarray(Image.fromarray((k_*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.5))).astype(float)/255
    q=q*(1-my[...,None]*(1-k_[...,None])); x=q; print('yen dokusu',int((gri&(my>.5)).sum()),'nokta')
T[:2*H]=np.asarray(Image.fromarray(x.clip(0,255).astype(np.uint8)).resize((2048,2*H),Image.LANCZOS)); T[2*H:2*H+S.shape[0]]=S; TH=T.shape[0]
if a['fes']:
    from scipy.ndimage import gaussian_filter as gf; rs=np.random.default_rng(7); n1=gf(rs.normal(size=(256,2048)),1.0); n2=gf(rs.normal(size=(256,2048)),(9,14)); kd=1+.10*n1/n1.std()*.5+.06*n2/n2.std(); K_=np.zeros((256,2048,3)); K_[:]=[150,27,30]; K_[:,1620:]=[24,21,22]; iz=1+.22*np.sin(np.arange(2048)*.55)[None]; kd[:,1620:]*=iz.repeat(256,0)[:,1620:]
    gol=np.interp(np.arange(256),[0,12,26,150,175,256],[.62,.70,.94,1.05,1.0,.92]); gl=np.ones((256,2048)); gl[:,:1620]=gol[:,None]; T[2*H+S.shape[0]:]=(K_*(kd*gl)[...,None]).clip(0,255)
uv=lambda z:np.c_[z[:,0],z[:,1]*2*H/TH]; kuv=lambda z:np.c_[z[:,0]/2048,(z[:,1]+2*H)/TH]
nb=len(V); VV=np.r_[V,KV]; NN=np.r_[g.N,k['N']]; FF=np.r_[F,KF+nb]; UV=np.r_[uv(g.UV),kuv(k['uv'])]; UV2=np.r_[uv(g.UV2),kuv(k['uv2'])]; J=np.r_[g.J,k['J']]; W=np.r_[g.W,k['W']]; C=np.r_[g.C,k['C']]
if fe:
    m=len(fe['V']); b_=len(VV); fu=np.c_[fe['U'][:,0]/2048,(fe['U'][:,1]+2*H+S.shape[0])/TH]; jj=np.zeros((m,4),int); jj[:,0]=g.ek.index('Head'); ww=np.zeros((m,4)); ww[:,0]=1
    VV=np.r_[VV,fe['V']]; NN=np.r_[NN,fe['N']]; FF=np.r_[FF,fe['F']+b_]; UV=np.r_[UV,fu]; UV2=np.r_[UV2,fu]; J=np.r_[J,jj]; W=np.r_[W,ww]; C=np.r_[C,np.ones((m,C.shape[1]))]
kl=np.unique(FF); ye=np.full(len(VV),-1); ye[kl]=np.arange(len(kl)); FF=ye[FF]
# yuz kemikleri yeni yuze
from kadro_ekle import qv,qc; no=g.j['nodes']; hi=[i for i,n in enumerate(no) if n.get('name')=='Head'][0]; ib=g.j['skins'][0]['inverseBindMatrices']; IB=g.A(ib).astype(float).copy(); A0=g.A
for n in YUZ:
    if n not in g.kem or n not in d.kem: print('kemik yok',n); continue
    p=(d.kem[n]-gz(d.kem))*k['s']+gz(g.kem)+[a['kayx'],a['kayy'],0]; i=[q for q,z in enumerate(no) if z.get('name')==n][0]; assert i in no[hi]['children'],n
    no[i]['translation']=[float(z) for z in qv(qc(g.R[hi]),p-g.P[hi])]; q=g.ek.index(n); B=np.linalg.inv(IB[q].reshape(4,4).T); B[:3,3]=p; IB[q]=np.linalg.inv(B).T.reshape(-1)
g.A=lambda i:IB.astype(np.float32) if i==ib else A0(i)
for z in no:
    if z.get('mesh',0)>0: z.pop('mesh'); z.pop('skin',None)
b=io.BytesIO(); Image.fromarray(T).save(b,'JPEG',quality=92); kb=g.yaz(cik,ad,VV[kl],NN[kl],UV[kl],FF,J[kl],W[kl],C[kl],b.getvalue(),UV2[kl]); open(cik[:-4]+'_Color.jpg','wb').write(b.getvalue()); print(ad,'<-',bas_,'ucgen',len(FF),'kose',len(kl),'fes ucgeni',len(fe['F']) if fe else 0,'doku',T.shape[:2],kb,'KB')
# giysi verisinin kose anahtarlari (yerden tanir) yeni yerlere tasinir
q=os.environ.get('KUMAS','C:/oyun/f2r/assets/models/g/kadro/kumas/')+ad+'.json'
if os.path.exists(q):
    import kumas_esle as E; dk=json.load(open(q,encoding='utf8')); h=E.ac(dk['veri'],dk['boy'])
    def tasi(A_): i=E.bul(g.V,A_); Y=A_.copy(); ok=i>=0; Y[ok]=E.yv(V[i[ok]]*1e4); return Y,int(ok.sum())
    Y,t=tasi(E.anahtarlar(dk,h)); h[:dk['n']*6]=Y.astype('<i2').tobytes(); dk['veri']=E.kap(h); t2=''
    if 'uc' in dk: U=np.frombuffer(bytes(E.ac(dk['uc']['veri'],dk['uc']['n']*12)),'<i2').reshape(-1,6).copy(); UY,t2=tasi(U[:,:3].astype(int)); U[:,:3]=UY; dk['uc']['veri']=E.kap(U.astype('<i2').tobytes())
    open(cik[:-4]+'_kumas.json','wb').write(json.dumps(dk,separators=(',',':'),ensure_ascii=False).encode()); print('kumas anahtari',t,'/',dk['n'],'uc',t2)
json.dump(dict(s=k['s'],donor=[float(z) for z in gz(d.kem)],yer=[float(z) for z in gz(g.kem)+[a['kayx'],a['kayy'],0]]),open(cik[:-4]+'_bas.json','w'))
