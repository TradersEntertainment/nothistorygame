# donanim.py: ORTAK PARCA (Blender). Asker govdesine giyilen parcalar: baslik, capraz kayis, fiseklik, kilic, sirt cantasi. Govdenin kendi yuzeyine oturur;
# baska govdede de calisir (yerler kemiklere ve yuzeye gore). Model birimi: B = 1 metre. On +X, yukari +Y, sag +Z.
#   G=Giydir(model, npz) ; G.sako_kilif(..) ; G.fiseklik() ; G.kilic() ; G.canta()
# Her parca bir 'etiket' tasir: agirlik kurali ('kemik:Head', 'yuzey', 'yer:x,y,z' = o noktanin govde agirligi, hepsi kati)
from kit import *
import numpy as np
def smo(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
class Giydir:
    def __init__(s,m,z):
        s.m=m; s.z=z; s.V=z['V']; s.kem={str(a):p for a,p in zip(z['kemad'],z['kemyer'])}; s.B=float(z['birim']); F=z['F']; kol=z['kol']; bas=z['bas']
        asil=F.max(1)<(int(z['nb']) if 'nb' in z else 10**9); gf=asil&(kol[F].max(1)<.5)&(bas[F].max(1)<.5); kf=asil&(kol[F].max(1)<.85)&(bas[F].max(1)<.5)
        ag=lambda q:BVHTree.FromPolygons([tuple(map(float,v)) for v in s.V],[tuple(int(i) for i in f) for f in F[q]]); s.govde=ag(gf); s.ust=ag(kf); s.kafa=ag(bas[F].max(1)>.5); s.kolag=ag(kol[F].min(1)>.5); s.kayislar=[]; s.Vg=s.V[np.unique(F[gf])]
    def isin(s,o,d,ag=None,uz=1.):
        q,n,i,_=(ag or s.govde).ray_cast(Vector(o),Vector(bir(d)),uz); return (None,None) if q is None else (np.array(q),np.array(n))
    def disari(s,y,z_,x0,yon):       # govde yuzeyinde (y) duzleminde, icten yon'e dogru en distaki nokta
        o=np.array([x0,y,z_],float); d=bir(yon); q,n=s.isin(o+d*.4,-d); return q,n
    def _ek(s,P):                    # alttaki kayislarin ustune binme payi
        return max([k*(1-min(1,max(0,(np.sqrt(((Q-P)**2).sum(1).min())-e*.42)/(e*.22)))) for Q,e,k in s.kayislar]+[0.])
    def kayis(s,yol,en,kal=.0032,mal='kayis_beyaz',kapali=False,n=72,ag=None,kati=5,**k):
        B=s.B; ek=s._ek if s.kayislar else None; o=s.m.kayis(yol,ag or s.ust,en*B,kal*B,mal,n=n,kapali=kapali,bosluk=.0022*B,ek=ek,etiket='yuzey',kati=kati,**k); s.kayislar.append((s.m.son_kayis[0],en*B,kal*2.1*B)); return s.m.son_kayis
    # ------------------------------------------------ baslik
    def sako_kilif(s,ponpon='ponpon',kab='musamba',bant=None,plaka=None):
        """1810 ornegi sako, siyah musamba kilif icinde; siperlik, pirinc pullu cene kayisi yukari bagli, bolugun ponponu. kab='kece': kilifsiz; bant: ust serit ve yan V'lerin malzemesi; plaka: 'top' capraz namlulu pirinc levha"""
        m,B=s.m,s.B; et='kemik:Head'; g=s.z['rim']; o=g.mean(0); w,e=np.linalg.eigh((g-o).T@(g-o)); up=e[:,0]*np.sign(e[1,0]); on=bir(np.array([1,0,0])-up*up[0]); sag=np.cross(on,up)
        u=s.V[np.unique(s.z['F'][s.z['bas'][s.z['F']].min(1)>.5])]; h=(u-o)@up; u=u[(h>-.004*B)&(h<.05*B)]; cx=np.r_[(g-o)@on,(u-o)@on]; cz=np.r_[(g-o)@sag,(u-o)@sag]; mx,mz=(cx.max()+cx.min())/2,(cz.max()+cz.min())/2; rx,rz=(cx.max()-cx.min())/2,(cz.max()-cz.min())/2
        tas=np.sqrt(((cx-mx)/rx)**2+((cz-mz)/rz)**2).max(); o=o+on*mx+sag*mz-up*.004*B; rx=rx*min(tas,1.10)+.0045*B; rz=rz*min(tas,1.10)+.0045*B; dik=bir(np.array([.045,1.,0.])); BOY=.172      # sako kafaya egik oturur, govdesi dik yukselir
        n=30; a=np.linspace(0,2*np.pi,n,endpoint=False); rg=np.random.default_rng(7); fz=rg.random(6)*6.28
        def halka(t,ek,kirik=0.,ust=0.):          # t: yukseklik (m), ek: yaricap eki (m)
            f=max(0,t)/BOY; e2=bir(up*(1-smo(0,.55,f))+dik*smo(0,.55,f)); o2=bir(on-e2*(on@e2)); T_=np.linspace(0,max(t,0),7); eks=sum(bir(up*(1-smo(0,.55,q/BOY))+dik*smo(0,.55,q/BOY)) for q in T_[1:])*(max(t,0)/6)*B if t>0 else up*t*B; r=np.stack([(rx+(ek+.0215*f**1.25)*B)*np.ones(n),(rz+(ek+.0285*f**1.25)*B)*np.ones(n)],1); d=kirik*B*(np.sin(5*a+fz[0])*.5+np.sin(9*a+fz[1]+f*3)*.35+np.sin(14*a+fz[2]-f*4)*.25); d2=ust*B*(np.sin(2*a+fz[3])*.6+np.sin(3*a+fz[4])*.4)
            return o+eks+o2*((r[:,0]+d)*np.cos(a))[:,None]+sag*((r[:,1]+d)*np.sin(a))[:,None]+e2*(d2*np.ones(n))[:,None]
        m.loft([halka(-.004,-.0095),halka(-.004,.0005),halka(.000,.0018),halka(.030,.0018)],'deri_siyah',uc=(False,False),etiket=et,aci=40)                      # deri cember
        K=[halka(.0165,.0018),halka(.0150,.0045,.0004),halka(.0200,.0062,.0008),halka(.0250,.0048,.0012),halka(.050,.0044,.0017),halka(.080,.0042,.0016),halka(.112,.0044,.0014),halka(.142,.0046,.0012),halka(.160,.0050,.0008),halka(.1685,.0034,.0008,.0006),halka(.1725,-.0010,.0010,.0010)]
        for q,h in ((.80,.1712),(.45,.1680),(.16,.1668)): r=halka(h,-.0010,.0006,.0012); c=r.mean(0); K.append(c+(r-c)*q)
        m.loft(K,kab,uc=(False,True),etiket=et,aci=62,yog=1.15)
        def yuz(aci,t,ek): h=halka(t,ek); i=(math.radians(aci)/(2*np.pi)*n)%n; j=int(i); return h[j]*(1-(i-j))+h[(j+1)%n]*(i-j)
        m.boru([yuz(180,t,e) for t,e in ((.018,.0075),(.05,.0062),(.10,.0060),(.14,.0064),(.163,.0062))],(.0085*B,.0022*B),kab,n=8,us=4,ust=-on,etiket=et)     # arka dikis
        if kab=='musamba':
          for s_ in (-1,1): m.boru(egri([yuz(180+s_*4,.034,.0085),yuz(180+s_*14,.036,.0105),yuz(180+s_*20,.022,.0085),yuz(180+s_*19,.004,.0070)],8),(.0045*B,.0010*B),'musamba',n=6,us=4,ust=-on,etiket=et)                              # baglama seridi
        if bant:
            m.loft([halka(.146,.0040,.0010),halka(.146,.0066,.0010),halka(.1690,.0068,.0008,.0006),halka(.1700,.0030,.0008,.0006)],bant,uc=(False,False),etiket=et,aci=50)
            for s_ in (-1,1):      # yanlarda V seritler
                Y=[yuz(s_*(90+w*27),.060+.080*abs(w),.0064) for w in np.linspace(-1,1,13)]; m.boru(Y,(.0085*B,.0012*B),bant,n=6,us=5,ust=[bir(p-o-up*((p-o)@up)) for p in Y],etiket=et,aci=45)
        if plaka:
            nt,na=9,11; V=[];F=[]                       # kalkan bicimli kabarik levha, sakonun yuzune yatar
            for i,t in enumerate(np.linspace(.040,.122,nt)):
                q=i/(nt-1); w=24*(min(1,(q*2.4+.10))**.6)*(1-.55*smo(.72,1,q)); V+=[yuz(w*u,t,.0072+.0020*(1-u*u)) for u in np.linspace(-1,1,na)]
            F=[(i*na+j,i*na+j+1,(i+1)*na+j+1,(i+1)*na+j) for i in range(nt-1) for j in range(na-1)]; n_=len(V); V=np.array(V); V=np.r_[V,V-on*.0045*B]; cev=[j for j in range(na)]+[i*na+na-1 for i in range(1,nt)]+[(nt-1)*na+j for j in range(na-2,-1,-1)]+[i*na for i in range(nt-2,0,-1)]
            F+=[(a,b,n_+b,n_+a) for a,b in zip(cev,cev[1:]+cev[:1])]; m.ekle(V,F,'pirinc',etiket=et,aci=40)
            if plaka=='top':
                for s_ in (-1,1): m.boru([yuz(s_*-15,.060,.0100),yuz(0,.079,.0118),yuz(s_*15,.098,.0100)],[.0050*B,.0042*B,.0036*B],'pirinc',n=8,etiket=et)
                m.halka(yuz(0,.060,.0102),on,.0062*B,.0020*B,'pirinc',n=10,m=5,etiket=et)
        # siperlik: yarim ay, hafif asagi
        U=[];A2=[]; ax=np.linspace(-64,64,17)
        for u in np.linspace(0,1,6):
            sat=[]
            for d in ax:
                p=yuz(d,.0015,.0010); w=math.cos(math.radians(d)*90/64*.985)**.62; yon=bir(on*1.0+sag*math.sin(math.radians(d))*.32); L=.047*B*w*u; sat.append(p+yon*L-up*(L*.34+.10*L*L/(.047*B)))
            U.append(np.array(sat))
        V=[];F=[]; k=len(ax); q=len(U); al=[r-up*.0022*B for r in U]; V=np.concatenate(U+al)
        for lay,ters in ((0,0),(q*k,1)):
            for i in range(q-1):
                for j in range(k-1): f=(lay+i*k+j,lay+i*k+j+1,lay+(i+1)*k+j+1,lay+(i+1)*k+j); F.append(f if not ters else f[::-1])
        cev=[(0,j) for j in range(k)]+[(i,k-1) for i in range(1,q)]+[(q-1,j) for j in range(k-2,-1,-1)]+[(i,0) for i in range(q-2,0,-1)]
        for x,y in zip(cev,cev[1:]+cev[:1]): i0=x[0]*k+x[1]; i1=y[0]*k+y[1]; F.append((i0,i1,q*k+i1,q*k+i0))
        m.ekle(V,F,'deri_siyah',etiket=et,aci=35)
        # pullu cene kayisi: iki rozet, siperligin ustunden gecen serit
        np_=26; ad_=164/np_; D=[-82+(i//2)*ad_+(i%2)*ad_*.90 for i in range(2*np_)]; Y=[yuz(d,.0125+.004*math.cos(math.radians(d)),.0068) for d in D]; r=[((.0050,.0013),(.0062,.0030))[i%2] for i in range(2*np_)]; m.boru(Y,[(p*B,q*B) for p,q in r],'pirinc',n=8,us=3,ust=[bir(p-o-up*((p-o)@up)) for p in Y],etiket=et,aci=24)
        for d in (-86,86): p=yuz(d,.020,.0060); nn=bir(p-o-up*((p-o)@up)); m.torna([(-.002*B,.0125*B),(.0015*B,.0125*B),(.0032*B,.0100*B),(.0036*B,.0062*B),(.0062*B,.0040*B),(.0068*B,0)],'pirinc',merkez=p,eksen=nn,n=12,etiket=et,aci=30)
        # ponpon: basik yun topu
        p=yuz(0,.166,.0030)+dik*.016*B; V=[];F=[]; nu,nv=14,9
        for i in range(nv):
            t=np.pi*i/(nv-1)
            for j in range(nu): f=2*np.pi*j/nu; r=1+.10*math.sin(5*f+3*t)*math.sin(t)+.07*math.sin(9*f-5*t)*math.sin(t); V.append(p+up*(math.cos(t)*.0300*B)+(sag*math.sin(f)*.0255*B+on*math.cos(f)*.0180*B)*math.sin(t)*r)
        for i in range(nv-1):
            for j in range(nu): F.append((i*nu+j,i*nu+(j+1)%nu,(i+1)*nu+(j+1)%nu,(i+1)*nu+j))
        m.ekle(V,F,ponpon,etiket=et,aci=180)
    def iki_kose(s,serit='altin_serit',tuy=True,L=.232,h0=.150):
        """iki koseli subay sapkasi, uclari one ve arkaya (en colonne): kivrik iki kanat, sirma serit, kokart; tuy: maresalin beyaz tuy kenari"""
        m,B=s.m,s.B; et='kemik:Head'; g=s.z['rim']; o=g.mean(0); w,e=np.linalg.eigh((g-o).T@(g-o)); up=e[:,0]*np.sign(e[1,0]); up=bir(up*.6+np.array([.02,1,0])*.4); on=bir(np.array([1,0,0])-up*up[0]); sag=np.cross(on,up)
        u=s.V[np.unique(s.z['F'][s.z['bas'][s.z['F']].min(1)>.5])]; h=(u-o)@up; u=u[(h>-.004*B)&(h<.05*B)]; cx=np.r_[(g-o)@on,(u-o)@on]; cz=np.r_[(g-o)@sag,(u-o)@sag]; o=o+on*(cx.max()+cx.min())/2+sag*(cz.max()+cz.min())/2-up*.010*B; rx,rz=(cx.max()-cx.min())/2/B+.004,(cz.max()-cz.min())/2/B+.005
        X=np.linspace(-1,1,25); rg=np.random.default_rng(3); fz=rg.random(4)*6.28
        def kes(q):       # q: -1 arka uc, +1 on uc -> (yarim en, yukseklik, taban)
            a=abs(q); ic=np.sqrt(max(0,1-(q*L/(rx*1.30))**2)); w_=.007+(rz-.004)*ic**.85; return w_,h0*(1-.80*a**1.8)*(1+.03*math.sin(q*4+fz[0])),-.022*a**2.2+.010*a**6
        nok=lambda q,yan,y: o+(on*(q*L)+sag*yan+up*y)*B
        K=[]; UST={1:[],-1:[]}; IC=[]
        for q in X:
            w_,h,y0=kes(q); pr=[(-w_*.98,y0),(-w_*1.10-.004,y0+h*.22),(-w_*1.06-.005,y0+h*.58),(-w_*.86-.005,y0+h),(-w_*.86+.001,y0+h*1.005),(-w_*.80,y0+h*.80),(-w_*.42,y0+h*.70),(0,y0+h*.73)]
            pr=pr+[(-a,b) for a,b in pr[:-1][::-1]]; K.append(np.array([nok(q,a,b) for a,b in pr]))
            for yan in (1,-1): UST[yan].append((nok(q,yan*(w_*.86+.0062),y0+h-.013),nok(q,yan*(w_*.86-.004),y0+h*.985)))
        m.loft(K,'kece',etiket=et,aci=50)
        for yan in (1,-1):
            Y=[p for p,_ in UST[yan]]; m.boru(Y,(.0125*B,.0014*B),serit,n=6,us=5,ust=[bir(sag*yan+up*.18)]*len(Y),etiket=et,aci=45)
            if tuy:
                Y=np.array([p for _,p in UST[yan]]); r=[(.0062+.0012*math.sin(i*2.1+fz[1])+.0007*math.sin(i*5.3))*B*(1-.50*abs(q)) for i,q in enumerate(np.linspace(-1,1,57))]; m.boru(egri(Y,57),r,'tuy_beyaz',n=6,etiket=et,aci=180)
        # kokart ve ilik (sag yan, one yakin)
        q=.20; w_,h,y0=kes(q); ne=lambda y,ek:nok(q,-(w_*(1.06 if y<.6 else 1.06-.20*(y-.6)/.4)+.006+ek),y0+h*y); nn=bir(-sag+up*.10)
        for r,mal,ek in ((.030,'kumas_kirmizi',.0),(.021,'kumas_beyaz',.0016),(.012,'kumas_mavi',.0032)): m.torna([(-.003*B,r*B),(.0016*B,r*B),(.0020*B,r*.90*B),(.0020*B,0)],mal,merkez=ne(.62,ek),eksen=nn,n=16,etiket=et,aci=40)
        m.boru([ne(.70,.0060),ne(.45,.0056),ne(.20,.0030)],(.0070*B,.0014*B),serit,n=6,us=5,ust=nn,etiket=et,aci=45); m.torna([(0,.0075*B),(.003*B,.0068*B),(.0055*B,0)],'altin',merkez=ne(.20,.004),eksen=nn,n=10,etiket=et)
    # ------------------------------------------------ omuz ve kol isaretleri
    def apolet(s,mal='yun_kirmizi',pusku=None,uzun=.046):
        """iki omuzda apolet: omuz seridi, hilal yastik, sarkan puskul (topcu kirmizi yun, subay sirma)"""
        m,B=s.m,s.B; k=s.kem; pusku=pusku or mal
        for yan,ad in ((1,'R_Upperarm'),(-1,'L_Upperarm')):
            om=k[ad]; zz=om[2]; yan=np.sign(zz); tum=s.kolag
            def ust(f,dx=0.):       # omuz ustundeki nokta
                a=[q for q in (s.isin((om[0]+dx,om[1]+.35,zz*f),(0,-1,0),ag,1.)[0] for ag in (s.ust,s.kolag,s.govde)) if q is not None]; return max(a,key=lambda q:q[1])
            c=ust(.98); ic=ust(.52); et='yer:%.4f,%.4f,%.4f'%tuple(ust(.80)); dz=bir(c-ic); up=bir(np.array([0,1.,0])-dz*dz[1]); on=np.cross(up,dz)*1.; on*=np.sign(on[0]); c=c+up*.003*B; dz=bir(dz-up*.34); up=bir(np.cross(dz,on)); up*=np.sign(up[1])      # yastik omuzun egimine yatar
            Y=[ust(f)+up*(.0050+(.0060 if len(s.kayislar) else 0))*B for f in (.60,.68,.76,.84,.92)]+[c+up*.004*B]; m.boru(egri(Y,9),(.0235*B,.0024*B),mal,n=6,us=5,ust=up,etiket=et,aci=45)
            b=ust(.63)+up*(.0082+(.0060 if len(s.kayislar) else 0))*B; m.torna([(-.002*B,.0085*B),(.002*B,.0080*B),(.0045*B,.0045*B),(.005*B,0)],'pirinc' if mal!='altin_serit' else 'altin',merkez=b,eksen=up,n=10,etiket=et)
            n=22; a=np.linspace(0,2*np.pi,n,endpoint=False); hal=lambda r,y,ek=0.:c+dz*.010*B+up*y*B+(dz*(np.cos(a)*(r+ek))[:,None]+on*(np.sin(a)*(r*1.16+ek))[:,None])*B
            m.loft([hal(.036,-.004),hal(.043,-.003),hal(.0470,.0020),hal(.0455,.0072),hal(.0400,.0092),hal(.034,.0072),hal(.020,.0062)],mal,uc=(True,True),etiket=et,aci=70)
            # puskul: disa bakan yarida oluklu perde
            nf=34; f=np.linspace(-118,118,nf)*np.pi/180; tel=np.where(np.arange(nf)%2==0,.0016,-.0014); K=[]
            for y,r0 in ((.003,.0455),(-.010,.0490),(-uzun*.55,.0500),(-uzun,.0490)):
                r=r0+tel*(1 if y<0 else .3); K.append(c+dz*.010*B+up*y*B+(dz*(np.cos(f)*r)[:,None]+on*(np.sin(f)*r*1.14)[:,None])*B)
            ic_=[c+dz*.010*B+(q-(c+dz*.010*B)-up*((q-(c+dz*.010*B))@up)[:,None])*.90+up*((q-(c+dz*.010*B))@up)[:,None] for q in K]
            m.loft([np.r_[d,i[::-1]] for d,i in zip(K,ic_)],pusku,etiket=et,aci=28)
    def kol_serit(s,n=1,mal='altin_serit',alt='yun_kirmizi',en=.022,yer=.115):
        """iki on kolda mansetin ustunde egik rutbe seridi (cavus: 1), kirmizi zemin uzerine sirma"""
        m,B=s.m,s.B; k=s.kem
        for ta in 'LR':
            b,d=k[ta+'_Hand'],k[ta+'_Forearm']; ek=bir(d-b); up=np.array([0,1.,0]); on=np.array([1.,0,0])
            for i in range(n):
                for gen,mal_,yk in ((en+.010,alt,.0016),(en,mal,.0036)):
                    Y=[];U=[]
                    for f in np.linspace(-150,60,15):       # on kolun on ve ust yuzu: disaridan gorunen yan
                        a=math.radians(f); yon=bir(on*math.cos(a)+up*math.sin(a)); p=b+ek*(yer+i*.034+.00042*(f+45))*B; q,nr=s.isin(p+yon*.12,-yon,s.kolag,.2)
                        if q is None: continue
                        Y.append(q+yon*yk*B); U.append(yon)
                    m.boru(Y,(gen/2*B,.0012*B),mal_,n=6,us=5,ust=U,etiket='kol',aci=45)
    def kusak(s,mal='altin_serit',en=.062):
        """bele dolanan subay kusagi, solda iki puskulu sarkar"""
        y=s.kem['Hip'][1]+.060; Y=[s._govdeye(y+.004*math.sin(a*.0349),a)[0] for a in np.arange(0,360,30)]; s.kayis([np.array(p,float) for p in Y],en,.0040,mal=mal,kapali=True,n=72,ag=s.govde)
    def kordon(s,mal='ipek_kirmizi'):
        """sag omuzdan sol kalcaya genis nisan kordonu"""
        s._capraz(-1,.088,mal=mal)
    # ------------------------------------------------ capraz kayis + tasidigi esya
    def _capraz(s,yan,en=.066,alt=.47,mal='kayis_beyaz'):      # yan=+1: sol omuzdan sag kalcaya; -1: tersi. kapali halka
        k=s.kem; om=k['L_Upperarm' if yan>0 else 'R_Upperarm']; z0=om[2]*.60; ys=k['NeckTwist01'][1]; hy=k['Hip'][1]+(alt-.5137)*0
        pt=lambda y,z_,d:s.disari(y,z_,0,d)[0]; zy=.092*yan
        Y=[(0,ys+.055,z0),(.055,ys+.012,z0*.92),(.095,.5*(ys+hy)+.05,-.10*z0),(.092,hy+.055,zy*.62),(.045,hy-.012,zy*1.20),(-.035,hy-.035,zy*1.28),(-.090,hy+.045,zy*.66),(-.105,.5*(ys+hy)+.05,-.06*z0),(-.080,ys+.012,z0*.90)]
        return s.kayis([np.array(p,float) for p in Y],en,kapali=True,n=84,mal=mal)
    def _govdeye(s,y,aci,ic=0.):     # govde cevresinde nokta: aci 0 on, 90 sag, 180 arka. -> yer, disa yon, yukari
        c=np.array([.005,y,0.]); d=np.array([math.cos(math.radians(aci)),0,math.sin(math.radians(aci))]); q,n=s.isin(c+d*.4,-d); n=bir(n*np.array([1,.25,1])+d*.4); up=bir(np.array([0,1.,0])-n*n[1]); return q+n*ic*s.B,n,up
    def _oturt(s,P,yer,dis,up):      # yerel (sag, yukari, disa) metre -> model
        sg=np.cross(up,dis); P=np.asarray(P,float)*s.B; return np.asarray(yer)+P[:,:1]*sg+P[:,1:2]*up+P[:,2:3]*dis
    def kutucuk(s,boy,mal,yer,dis,up,mer=(0,0,0),pah=.006,sis=.0,etiket='',seg=2,**k):      # sisirilmis yumusak kutu
        n=7; V=[];F=[]; b=np.array(boy)/2; c=superkesit(20,k.pop('us',7),math.pi/20); K=[]
        for t in (-1,-.94,-.7,-.25,.25,.7,.94,1): d=(1-.05*(abs(t)>.99)); K.append(s._oturt(np.stack([c[:,0]*b[0]*d*(1+sis*(1-t*t)),np.full(20,t*b[1]),c[:,1]*b[2]*d*(1+3*sis*(1-t*t))],1)+np.array(mer),yer,dis,up))
        return s.m.loft(K,mal,etiket=etiket,aci=50,**k)
    def kapak(s,en,boy,der,mal,yer,dis,up,mer,kal=.0045,alt_yuv=.25,etiket='',dal=0.,**k):
        """kutunun ustunden one sarkan kapak: arkadan ust kenari dolanir, onde boy kadar iner; alt koseler yuvarlak"""
        m=s.m; nu,nv=11,12; U=[]; r=.010
        yol=egri([(0,-der*.95),(.004,-der*.5),(.0045,-.012),(0,.002),(-.012,.0055),(-boy*.35,.007),(-boy*.7,.0065),(-boy,.003)],nv)
        for i,(h,d) in enumerate(yol):
            f=np.clip((-h)/boy,0,1); w=en/2*(1-alt_yuv*max(0,(f-.72)/.28)**2.2); sat=[]
            for u in np.linspace(-1,1,nu): e=dal*math.sin(u*5+f*3)*f; sat.append((u*w,h+ (0 if f<.9 else .0)*u, d-abs(u)**6*.006+e))
            U.append(sat)
        U=np.array(U); du=np.gradient(U,axis=1); dv=np.gradient(U,axis=0); N=bir(np.cross(du,dv)); N*=np.sign(N[nv//2+2,nu//2,2]); ust=U+N*kal; V=np.concatenate([U.reshape(-1,3),ust.reshape(-1,3)]); k_=nu*nv; F=[]
        for i in range(nv-1):
            for j in range(nu-1): f=(i*nu+j,i*nu+j+1,(i+1)*nu+j+1,(i+1)*nu+j); F+=[f[::-1],tuple(k_+x for x in f)]
        cev=[j for j in range(nu)]+[i*nu+nu-1 for i in range(1,nv)]+[(nv-1)*nu+j for j in range(nu-2,-1,-1)]+[i*nu for i in range(nv-2,0,-1)]
        F+=[(a,b,k_+b,k_+a) for a,b in zip(cev,cev[1:]+cev[:1])]
        return m.ekle(s._oturt(V+np.array(mer),yer,dis,up),F,mal,etiket=etiket,aci=50,**k)
    def yassi(s,yol,en,kal,mal,yer,dis,up,etiket='',ust=(0,0,1),n=None,**k):
        P=np.asarray(yol,float); P=egri(P,n) if n else P; Y=s._oturt(P,yer,dis,up); sg=np.cross(up,dis); U=np.asarray(ust,float); u=U[0]*sg+U[1]*up+U[2]*dis; return s.m.boru(Y,(en*s.B/2,kal*s.B/2),mal,n=8,us=5,ust=u,etiket=etiket,aci=45,**k)
    def toka(s,yer,dis,up,mer,etiket,en=.030,boy=.022,mal='pirinc'):
        c=np.array([(-en/2,-boy/2),(en/2,-boy/2),(en/2,boy/2),(-en/2,boy/2)]); P=np.c_[c,np.zeros(4)]+np.array(mer); P=np.repeat(P,1,0); Y=s._oturt(P,yer,dis,up); s.m.boru(egri(Y,16,True) if False else np.concatenate([np.linspace(Y[i],Y[(i+1)%4],4,endpoint=False) for i in range(4)]),.0022*s.B,mal,n=5,ust=dis,kapali=True,etiket=etiket)
        s.m.boru(s._oturt(np.array([(0,-boy/2,.001),(0,boy/2,.002)])+np.array(mer),yer,dis,up),.0014*s.B,mal,n=5,ust=dis,etiket=etiket)
    def fiseklik(s):
        """sol omuzdan gecen genis beyaz kayis, sag kalca arkasinda siyah deri fiseklik, altinda rulo bone"""
        s._capraz(+1,.068); y=s.kem['Hip'][1]-.030; yer,d,up=s._govdeye(y,128,.040); et='yer:%.4f,%.4f,%.4f'%tuple(yer); s.kutucuk((.205,.120,.066),'deri_siyah',yer,d,up,etiket=et)
        s.kapak(.222,.150,.060,'deri_siyah',yer,d,up,(0,.062,.034),alt_yuv=.30,etiket=et,dal=.0012); P=s._oturt([(0,-.018,.047)],yer,d,up)[0]; s.m.torna([(-.002*s.B,.020*s.B),(.0015*s.B,.020*s.B),(.003*s.B,.0165*s.B),(.0045*s.B,.010*s.B),(.0050*s.B,0)],'pirinc',merkez=P,eksen=d,n=14,etiket=et,aci=30)
        Y=egri([(-.105,-.088,.000),(-.05,-.093,.004),(.05,-.093,.004),(.105,-.088,.000)],9); s.m.boru(s._oturt(Y,yer,d,up),[r*s.B for r in (.017,.0235,.026,.0265,.0265,.0265,.026,.0235,.017)],'yun_lacivert',n=12,ust=up,etiket=et)
        for x in (-.062,.062): s.yassi([(x,-.055,.030),(x,-.072,.035),(x,-.094,.033),(x,-.1215,.004),(x,-.094,-.024)],.018,.003,'kayis_beyaz',yer,d,up,etiket=et,n=10)
    def kilic(s,kayis=True):
        """sag omuzdan gecen kayis; sol kalcada kisa kilic (briquet) ve bos sungu kini"""
        if kayis: s._capraz(-1,.066)
        y=s.kem['Hip'][1]-.012; yer,d,up=s._govdeye(y,-104,.013); et='yer:%.4f,%.4f,%.4f'%tuple(yer); sg=np.cross(up,d); eg=math.radians(13); up2=bir(up*math.cos(eg)+sg*math.sin(eg)); m,B=s.m,s.B
        s.yassi([(-.034,.060,-.004),(-.034,.015,.006),(-.034,-.050,.007),(-.034,-.080,.004)],.052,.005,'kayis_beyaz',yer,d,up2,etiket=et,n=8); s.yassi([(.026,.060,-.004),(.026,.015,.006),(.026,-.045,.007),(.026,-.066,.004)],.044,.005,'kayis_beyaz',yer,d,up2,etiket=et,n=8)
        kin=lambda P,r,mal,**k: m.boru(s._oturt(P,yer,d,up2),[(a*B,b*B) for a,b in r],mal,n=10,us=2.4,ust=sg,etiket=et,**k)
        yo=egri([(-.034,.045,.012),(-.034,-.15,.013),(-.036,-.33,.014),(-.044,-.515,.015)],9); kin(yo,[(.0085,.0205),(.0085,.0205),(.0083,.0200),(.0080,.0195),(.0078,.0190),(.0075,.0180),(.0072,.0170),(.0066,.0150),(.0058,.0125)],'deri_siyah')
        kin([(-.034,.050,.012),(-.034,.018,.012)],[(.0098,.0220),(.0096,.0218)],'pirinc'); kin([(-.0425,-.480,.0148),(-.0445,-.525,.0151),(-.0455,-.548,.0152),(-.0460,-.556,.0152)],[(.0076,.0158),(.0068,.0138),(.0045,.0080),(.0015,.0025)],'pirinc')
        kin(egri([(-.034,.052,.012),(-.033,.095,.012),(-.030,.135,.012),(-.034,.158,.012)],7),[(.0110,.0125),(.0118,.0135),(.0122,.0140),(.0120,.0140),(.0118,.0135),(.0125,.0150),(.0085,.0095)],'pirinc'); 
        kin(egri([(-.034,.056,.012),(-.066,.058,.012),(-.080,.080,.012),(-.076,.118,.012),(-.058,.146,.012),(-.036,.152,.012)],12),[(.0055,.0050)]*12,'pirinc'); kin([(-.052,.053,.012),(-.034,.054,.012),(-.006,.054,.012),(.002,.050,.012)],[(.0085,.0045),(.0095,.0050),(.0075,.0045),(.0060,.0055)],'pirinc')
        kin(egri([(-.074,.100,.013),(-.076,.060,.018),(-.070,.020,.022),(-.072,-.012,.022)],7),[(.0045,.0060)]*4+[(.0060,.0075),(.0105,.0120),(.0060,.0070)],'yun_kirmizi')                               # kilic pusku lu
        yo=[(.026,.040,.012),(.025,-.14,.013),(.020,-.330,.014)]; kin(egri(yo,6),[(.0085,.0125),(.0082,.0118),(.0076,.0105),(.0068,.0092),(.0060,.0078),(.0052,.0066)],'deri_siyah'); kin([(.0205,-.310,.0140),(.0190,-.352,.0143),(.0188,-.360,.0143),(.0187,-.366,.0143)],[(.0066,.0080),(.0050,.0060),(.0062,.0070),(.0020,.0022)],'pirinc'); kin([(.026,.044,.012),(.026,.022,.012)],[(.0098,.0140),(.0096,.0136)],'pirinc')
    # ------------------------------------------------ sirt cantasi
    def canta(s,rulo='yun_battaniye'):
        """1801/1812 ornegi buzagi postu sirt cantasi; ustunde uc kayisla bagli battaniye rulosu, omuzdan koltuk altina iki beyaz kayis"""
        m,B=s.m,s.B; k=s.kem; yt=k['NeckTwist01'][1]+.002; en,boy,der=.345,.300,.098; arka=min(s.disari(y,z_,0,(-1,0,0))[0][0] for y in (yt-.03,yt-.08,yt-.13) for z_ in (-.03,.03)); d=np.array([-1.,0,0]); 
        q1=s.disari(yt-.030,.03,0,(-1,0,0))[0]; q2=s.disari(yt-.140,.03,0,(-1,0,0))[0]; eg=math.atan2(q2[0]-q1[0],q1[1]-q2[1])*.5; up=bir(np.array([math.sin(eg),math.cos(eg),0])); d=bir(np.array([-math.cos(eg),math.sin(eg),0])); et='kemik:Spine02'
        yer=np.array([arka,yt,0])+d*(der/2+.004)*B-up*(boy/2)*B; s.canta_yer=(yer,d,up)
        s.kutucuk((en,boy,der),'post',yer,d,up,sis=.018,etiket=et,us=6); s.kapak(en+.014,boy*.86,der,'post_kapak',yer,d,up,(0,boy/2+.004,der/2+.0055),kal=.006,alt_yuv=.10,etiket=et,dal=.0016)
        for x in (-.110,0,.110):
            s.yassi([(x,boy/2+.012,.0),(x,boy/2+.016,der/2-.006),(x,boy/2-.004,der/2+.0165),(x,.02,der/2+.0205),(x,-boy*.30,der/2+.0205),(x,-boy*.42,der/2+.0125),(x,-boy*.47,der/2+.006)],.020,.0032,'kayis_beyaz',yer,d,up,etiket=et,n=14); s.toka(yer,d,up,(x,-boy*.24,der/2+.0245),et)
        # battaniye rulosu
        R=.060; n=21; X=np.linspace(-.215,.215,n); c=np.array([0,boy/2+R*.86+.010,.004]); bog=lambda x:sum(math.exp(-((x-b)/.013)**2) for b in (-.115,0,.115)); K=[]
        a=np.linspace(0,2*np.pi,18,endpoint=False); 
        for i,x in enumerate(X):
            r=R*(1-.11*bog(x)-.10*max(0,(abs(x)-.205)/.01)); sark=-.018*(abs(x)/.215)**2.2; f=1+.035*np.sin(3*a+i*.35)+.02*np.sin(7*a-i*.6); P=np.stack([np.full(18,x),c[1]+sark+np.cos(a)*r*f*.94,c[2]+np.sin(a)*r*f*1.02],1); K.append(s._oturt(P,yer,d,up))
        for q,dx in ((.72,-.006),(.42,-.003)):
            for son in (0,-1): r=K[son]; ce=r.mean(0); yeni=ce+(r-ce)*q+(ce-K[1 if son==0 else -2].mean(0))*dx*8; (K.insert(0,yeni) if son==0 else K.append(yeni))
        m.loft(K,rulo,etiket=et,aci=70)
        for x in (-.115,0,.115):
            a2=np.linspace(0,2*np.pi,20,endpoint=False); r=R*.905; P=np.stack([np.full(20,x),c[1]-.018*(abs(x)/.215)**2.2+np.cos(a2)*r*.95,c[2]+np.sin(a2)*r*1.03],1); Y=s._oturt(P,yer,d,up); ce=Y.mean(0); m.boru(Y,(.010*B,.0022*B),'kayis_beyaz',n=8,us=5,ust=[bir(y-ce) for y in Y],kapali=True,etiket=et,aci=45); s.toka(yer,d,up,(x,c[1]-.018*(abs(x)/.215)**2.2+.012,c[2]+R+.0055),et,en=.026,boy=.018)
        # omuz kayislari: cantanin ustunden omuza, gogusten koltuk altina, cantanin altina
        for yan in (-1,1):
            om=k['L_Upperarm' if yan<0 else 'R_Upperarm']; zo=om[2]*.70; bas=s._oturt([(.075*-yan if False else 0,0,0)],yer,d,up)[0]; sgz=np.cross(up,d)[2]; lx=lambda z_:z_/B/sgz
            P0=s._oturt([(lx(yan*.052),boy/2-.030,-der/2+.012)],yer,d,up)[0]; P9=s._oturt([(lx(yan*.058),-boy/2+.045,-der/2+.016)],yer,d,up)[0]; ys=k['NeckTwist01'][1]
            yz=lambda y,ac,ic=.004: s._govdeye(y,yan*ac,ic)[0]
            Y=[P0,(-.060,ys+.010,zo*.86),(-.010,ys+.045,zo*.90),(.045,ys+.012,zo*.98),yz(ys-.045,47),yz(ys-.085,60),yz(ys-.112,80),yz(ys-.122,104),yz(ys-.128,128),P9]; s.kayis([np.array(p,float) for p in Y],.046,.0032,n=60,ag=s.govde)
