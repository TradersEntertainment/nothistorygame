# ek3.py — büronun ikinci turu, 3: portmanto ve palto, şemsiyelik, duvar eşyası, takvim, saat, çerçeveler
from ek2 import *
# ---------------------------------------------------------------- palto: askıda boş kumaş
class Palto:
    z0 = 0.102; yt = 1.560; yo = 1.478; ye = 0.550; n = 2.4
    def rx(s,y):
        if y > s.yo: return 0.068+0.136*max(0.,(s.yt-y)/(s.yt-s.yo))**0.80
        t = (s.yo-y)/(s.yo-s.ye); return 0.204-0.034*math.sin(math.pi*min(1,t*1.10))+0.030*t**1.5
    def rz(s,y):
        if y > s.yo: return 0.036+0.010*(s.yt-y)/(s.yt-s.yo)
        t = (s.yo-y)/(s.yo-s.ye); return 0.046+0.004*math.sin(math.pi*min(1,t*2.2))*(t < 0.45)+0.052*t**1.3
    def aci(s,x,y): c = max(-1,min(1,x/s.rx(y))); c = math.copysign(abs(c)**(s.n/2),c); return math.acos(c)
    def P(s,f,y,off=0.):
        rx,rz_ = s.rx(y),s.rz(y); c,q = math.cos(f),math.sin(f); x = math.copysign(abs(c)**(2/s.n),c)*rx; zz = math.copysign(abs(q)**(2/s.n),q)*rz_; nx,nz = c/rx,q/rz_; L = math.hypot(nx,nz); nx/=L; nz/=L
        t = max(0.,(s.yo-y)/(s.yo-s.ye)); a = f+0.10*math.sin(t*2.4+1.)*math.cos(f); w = 8.*a+0.6*math.sin(2.3*a+0.7); k = math.sin(w)+0.30*math.sin(2*w+0.5); A = 0.0010+0.026*t**1.05+0.0085*math.exp(-((t-0.12)/0.12)**2)*abs(c)
        d = A*k+0.004*math.sin(17*a+t*5.)*t+0.0035*noise.noise(Vector((c*3,y*7,q*3)))*min(1,t*5)+off; return Vector((x+nx*d,y,s.z0+zz+nz*d))
    def xr(s,y):      # sağ önün kenarı (üste binen)
        if y > 1.235: return -0.046+0.090*((y-1.235)/0.32)**0.9
        if y > 1.060: return -0.046
        return -0.046+0.088*((1.060-y)/0.51)**1.2
    def xl(s,y):
        if y > 1.235: return -0.012-0.040*((y-1.235)/0.32)
        if y > 1.060: return -0.012
        return -0.012-0.052*((1.060-y)/0.51)**1.2
def palto2():
    s = Palto(); KP = kum("b07f42",None,puruz=0.88); KK = kum("6f4f28"); AS = kum("6e2f2a","c9a869",0.030,2,puruz=0.80); DG = q2.dz("3a2416",0.28); nx, ny = 112, 36; ys = [s.yt-(s.yt-s.ye)*((j/ny)*0.72+0.28*(j/ny)**2.2) if j > 6 else s.yt-(s.yt-s.yo)*(j/6)*0.9 for j in range(ny+1)]; ys = sorted(ys,reverse=True)
    def sat(y,n_,ic__):
        fr, fl = s.aci(s.xr(y),y), s.aci(s.xl(y),y); L = fr-fl+TAU; r = []
        for i in range(n_+1): u = i/n_; f = fr-u*L; bin_ = 0.0075*max(0.,1-u/0.085)**0.5 if y > 0.9 else 0.0075*max(0.,1-u/0.085)**0.5*max(0,(y-0.55)/0.35); q = s.P(f,y,bin_-(0.0045 if ic__ else 0.)); q.y += (0.006*math.sin(4*f+0.6) if y <= s.ye+1e-6 else 0.); r.append(q)
        return r
    dis = [sat(y,nx,False) for y in ys]; ic_ = [sat(y,66,True) for y in ys[::1]]; izgara(dis,KP,"palto",ters=True,eksen=1); izgara(ic_,AS,"astar",ters=False,eksen=1)
    for k,tr in ((0,True),(-1,False)): izgara([[r[k] for r in dis],[r[k] for r in ic_]],KP,"kenar",ters=not tr,eksen=1)
    izgara([dis[-1][::2],ic_[-1]],KP,"kenar",ters=True,eksen=1)
    def yama(f,nu,nv,mat,off,kal=0.0028,ad="yama",ters=False):      # f(u,v)->(x,y); paltonun ön yüzüne yatar
        vs = []
        for j in range(nv+1):
            r = []
            for i in range(nu+1): u,v = i/nu,j/nv; x,y = f(u,v); r.append(s.P(s.aci(x,y),y,off(u,v) if callable(off) else off))
            vs.append(r)
        o = izgara(vs,mat,ad,eksen=1); md = o.modifiers.new("s",'SOLIDIFY'); md.thickness = kal; md.offset = 0.; return o
    for q in (-1,1):      # klapalar
        def kl(u,v,q=q): x0 = (0.044*(1-v)-0.040*v) if q > 0 else -(0.050*(1-v)+0.012*v); y0 = 1.520-0.285*v; w_ = 0.094*min(1,(v+0.20)/0.30)*(1-v)**0.70; return (x0+q*w_*u,y0-0.026*u*(1-v)+0.022*u*max(0,1-abs(v-0.13)/0.10))
        yama(kl,10,16,KP,lambda u,v: 0.0125+0.010*math.sin(math.pi*min(1,u*1.05))*(1-v*0.6),0.0035,"klapa")
        yama(lambda u,v,q=q: (q*(0.062+0.118*u),1.030+0.024*u-0.034*v),8,3,KP,lambda u,v: 0.0085+0.003*v,0.0035,"cep")      # cep kapağı
        # apolet
        vs = []
        for i in range(11):
            x = 0.088+0.116*i/10; yy = s.yt-(s.yt-s.yo)*((x-0.068)/0.146)**(1/0.85) if x < 0.214 else s.yo; vs.append([(q*x,yy+0.0065-0.05*abs(w_)**1.6*2.2,s.z0+0.004+w_) for w_ in ((-0.021,-0.012,0,0.012,0.021) if i > 0 else (-0.010,-0.006,0,0.006,0.010))])
        o = izgara(vs,KP,"apolet",eksen=0); md = o.modifiers.new("s",'SOLIDIFY'); md.thickness = 0.003; md.offset = 0.; kure(0.0068,(q*0.105,s.yt-(s.yt-s.yo)*((0.105-0.068)/0.146)**(1/0.85)+0.0095,s.z0+0.004),DG,s=(1,0.45,1),n=14)
    # göğüs kapağı (sağ omuz), arka roba
    yama(lambda u,v: (0.062+0.120*u,1.500-0.150*v*(1-0.55*(2*abs(u-0.45))**2.0)),10,10,KP,lambda u,v: 0.0070+0.004*v,0.0030,"roba")
    for x,y in ((0.052,1.205),(0.056,1.105),(-0.028,1.205),(-0.026,1.105),(0.066,1.300)):
        p = s.P(s.aci(x,y),y,0.0125 if x < 0.06 else 0.016); torna([(0,0),(0.0125,0),(0.0135,0.002),(0.0118,0.0045),(0.0080,0.0036),(0,0.0036)],tuple(p),DG,(84,0,0),n=20)
    # kemer: arkada ilmeklerden geçer, iki ucu yandan sarkar
    fs = [math.radians(22-(224*i/40)) for i in range(41)]; izgara([[s.P(f,1.085+h_-0.010*math.sin(f)*0,0.0105) for f in fs] for h_ in (0.0,-0.021,-0.042)],KK,"kemer",ters=True,eksen=1)
    for a_,L_,q in ((22,0.40,1),(158,0.31,-1)):
        b0 = s.P(math.radians(a_),1.064,0.0125); vs = []
        for i in range(17): t = i/16; c = b0+Vector((q*0.012*math.sin(t*2.6),-L_*t+0.018*math.sin(math.pi*min(1,t*6))*0,0.012*math.sin(min(1,t*5)*1.57)+0.010*math.sin(t*5.+q))); tw = 0.5*math.sin(t*3.+q)+0.25*q; vs.append([c+Vector((math.cos(tw)*w_,0,math.sin(tw)*w_)) for w_ in (-0.021,-0.007,0.007,0.021)])
        o = izgara(vs,KK,"kemer_uc",eksen=1); md = o.modifiers.new("s",'SOLIDIFY'); md.thickness = 0.0035; md.offset = 0.
        if q > 0:
            c = (vs[-1][1]+vs[-1][2])/2; boru([(c.x-0.029,c.y+0.026,c.z+0.004),(c.x+0.029,c.y+0.026,c.z+0.004),(c.x+0.029,c.y-0.026,c.z+0.004),(c.x-0.029,c.y-0.026,c.z+0.004)],0.0042,DG,8,False,1,True); boru([(c.x,c.y+0.026,c.z+0.004),(c.x,c.y-0.024,c.z+0.008)],0.0026,PIR,6,False)
        for w_ in (-1,1): f = math.radians(a_+(-7 if q > 0 else 7)+w_*0); 
        p1, p2 = s.P(math.radians(a_-q*5),1.100,0.0135), s.P(math.radians(a_-q*5),1.028,0.0135); boru([tuple(p1),tuple((p1+p2)/2+Vector((0,0,0.004))),tuple(p2)],0.0042,KP,8)
    # yaka: iç ayak, kıvrım, dışa devrik kanat
    vs = []; pr = [(-0.006,-0.030,0),(-0.003,0.000,0),(0.000,0.026,0),(0.006,0.034,0),(0.013,0.030,0.10),(0.021,0.012,0.40),(0.030,-0.012,0.72),(0.038,-0.034,1.0)]
    for k,(o_,h_,d_) in enumerate(pr):
        r = []
        for i in range(49): u = i/48; f = math.radians(66-(312*u)); on = math.exp(-(min(u,1-u)/0.10)**2); c,q = math.cos(f),math.sin(f); r.append(Vector((c*(0.072+o_)+math.copysign(0.030*d_*on,c),s.yt+h_-0.034*d_*on-0.012*on*(1-d_),s.z0+q*(0.050+o_*0.9)+0.012*on+0.014*d_*on)))
        vs.append(r)
    o = izgara(vs,KP,"yaka",ters=True,eksen=0); md = o.modifiers.new("s",'SOLIDIFY'); md.thickness = 0.0035; md.offset = 0.; duz_gor(0.034,0.016,(0,s.yt-0.018,s.z0-0.041),gor("bos","bos",0.90))
    # kollar: içi boş, yassılmış; dirsekte çapraz kırışık
    for q in (-1,1):
        yol = [Vector((q*a,b,s.z0+c)) for a,b,c in ((0.140,1.482,0.0),(0.180,1.468,0.0),(0.208,1.430,0.002),(0.219,1.365,0.004),(0.222,1.270,0.004),(0.224,1.170,0.006),(0.226,1.070,0.010),(0.227,0.985,0.012),(0.228,0.905,0.012))]; yy = []
        for i in range(len(yol)-1):
            g = lambda k: yol[max(0,min(len(yol)-1,k))]; a,b,c,d = g(i-1),g(i),g(i+1),g(i+2)
            for t in range(5): u = t/5; yy.append(0.5*((2*b)+(-a+c)*u+(2*a-5*b+4*c-d)*u*u+(-a+3*b-3*c+d)*u**3))
        yy.append(yol[-1]); N = len(yy)-1; nn = 26; vs = []; ics = []
        for i,c in enumerate(yy):
            t = i/N; T_ = (yy[min(N,i+1)]-yy[max(0,i-1)]).normalized(); Z_ = Vector((0,0,1)); X_ = T_.cross(Z_).normalized(); Z_ = X_.cross(T_).normalized(); a_ = 0.046-0.026*min(1,t*2.2)+0.002*t; b_ = 0.046+0.021*math.sin(min(1,t*2.6)*1.57)-0.008*max(0,t-0.4); r = []; r2 = []
            for k in range(nn): h = TAU*k/nn; e = math.exp(-((t-0.56)/0.13)**2)+0.5*math.exp(-((t-0.86)/0.06)**2)+0.35*math.exp(-((t-0.24)/0.08)**2); dd = 0.0072*e*math.sin(t*54+2.0*math.cos(h)+q)*(0.5+0.5*math.cos(h*1.0-0.6))+0.0050*math.sin(3*h+t*5+q)*min(1,t*3); r.append(c+X_*(math.cos(h)*(a_+dd))+Z_*(math.sin(h)*(b_+dd))); r2.append(c+X_*(math.cos(h)*(a_+dd-0.004))+Z_*(math.sin(h)*(b_+dd-0.004)))
            vs.append(r); ics.append(r2)
        izgara(vs,KP,"kol",kap=True,ters=True,eksen=1); izgara(ics[-7:],AS,"kolic",kap=True,ters=False,eksen=1); izgara([vs[-1],ics[-1]],KP,"kolagiz",kap=True,ters=True,eksen=1); bm = bmesh.new(); f = [bm.verts.new(v) for v in ics[-7]]; bm.faces.new(f[::-1]); ekle(bm,q2.dz("1a1210",0.9),duz=True,eksen=1,ad="kolic")
        m = N-6; bant = lambda i,o_: [yy[i]+(v-yy[i])*(1+o_/max(0.02,(v-yy[i]).length)) for v in vs[i]]; o = izgara([bant(i,0.0055) for i in (m,m+1,m+2)],KK,"kolbant",kap=True,ters=True,eksen=1); p = max(vs[m+1],key=lambda v: v.z+abs(v.x)*0.4)+Vector((q*0.002,0,0.006)); kutu((0.022,0.028,0.006),tuple(p),DG,(0,q*20,0),pah=0.002)
def sark(objs):
    """paltoyu askıdaki manken duruşundan çıkarır: omuzlar yakadan aşağı düşer, gövde daralır, etekte derin düşey kıvrım; kol omzun yeni yerinden sarkar"""
    IV = (C4@EBEVEYN[-1]).inverted(); GV = C4@EBEVEYN[-1]
    def f(v):
        x,y,z_ = v; a = abs(x); sg = 1 if x > 0 else -1; t = max(0.,min(1.,(1.52-y)/0.97)); u = max(0.,a-0.040)
        dus = (0.98*u-0.41*max(0.,a-0.150))*(1-0.86*t**1.2); dar = 0.70+0.10*t; k = min(1.,t*2.2)
        kv = 0.021*k*(0.30+0.70*t)*(math.sin(x*33.+1.1+0.8*math.sin(y*2.3))+0.22*math.sin(x*61.+y*2.+2.)); on = (z_-0.102)
        yy = y-dus+0.005*k*math.sin(x*17.+0.7); zz = 0.102+on*(0.92-0.10*k)+kv+0.030*t*math.sin(y*2.7+0.5)*(1 if a < 0.2 else 0.6); xx = x*dar+0.010*k*math.sin(y*9.+sg*1.3)+0.012*t*math.sin(y*4.+1.)-0.006*t
        return Vector((xx,yy+0.018,zz))
    for o in objs:
        M_ = IV@o.matrix_world; b = [M_@v.co for v in o.data.vertices]; ko = max(max(q[i] for q in b)-min(q[i] for q in b) for i in range(3)); Mi = M_.inverted()
        if ko < 0.055: c = sum(b,Vector((0,0,0)))/len(b); d = f(c)-c; [setattr(v,"co",Mi@(q+d)) for v,q in zip(o.data.vertices,b)]
        else: [setattr(v,"co",Mi@f(q)) for v,q in zip(o.data.vertices,b)]
def aski():
    grup("mob"); rn = random.Random(5); AG = ahs("6e4226",0.40); KE = q2._bir("kece2",lambda m: m.son(m.kar(m.gur(m.loc,9.,3),q2.hx("453b34"),q2.hx("5c4f45")),0.94,0.,m.gur(m.loc,70.,2),0.0004,bevel=0.))
    with ic((2.45,0,0.45),(0,-50,0)):
        torna([(0,0.10),(0.030,0.10),(0.036,0.14),(0.036,0.30),(0.024,0.34),(0.022,0.60),(0.024,0.90),(0.033,0.935),(0.036,0.955),(0.033,0.975),(0.022,1.00),(0.020,1.60),(0.034,1.64),(0.036,1.68),(0.022,1.715),(0.018,1.75),(0.030,1.775),(0.038,1.805),(0.034,1.835),(0.018,1.856),(0,1.862)],(0,0.0,0),AG,n=32)
        for i in range(4): a = TAU*i/4+0.785; boru([(math.cos(a)*0.030,0.33,math.sin(a)*0.030),(math.cos(a)*0.085,0.315,math.sin(a)*0.085),(math.cos(a)*0.155,0.20,math.sin(a)*0.155),(math.cos(a)*0.215,0.055,math.sin(a)*0.215),(math.cos(a)*0.270,0.0155,math.sin(a)*0.270),(math.cos(a)*0.305,0.035,math.sin(a)*0.305)],0.0145,AG,12); simit(0.175,0.0105,(0,0.215,0),AG,n=56,m=10) if i == 0 else None
        for i,d_ in enumerate(((0,1),(1,0),(-1,0),(0,-1))):
            c = Vector((d_[0],0,d_[1])); y = Vector((0,1,0)); q = [y*1.70+c*0.026,y*1.665+c*0.060,y*1.612+c*0.098,y*1.640+c*0.150,y*1.735+c*0.172,y*1.800+c*0.196,y*1.812+c*0.222]; boru([tuple(v) for v in q],0.0100,AG,12); kure(0.0165,tuple(q[-1]),AG,n=16)
            if d_ != (0,1): al = [y*1.48+c*0.022,y*1.435+c*0.070,y*1.462+c*0.112,y*1.500+c*0.126]; boru([tuple(v) for v in al],0.0088,AG,10); kure(0.0130,tuple(al[-1]),AG,n=14)
        # palto askısız: yakasının ilmeğinden ön kolda; omuzları düşer, kolları boş sarkar
        on_ = len(GRUP["mob"]); palto2(); sark(GRUP["mob"][on_:]); boru([(-0.022,1.560,0.082),(-0.012,1.604,0.092),(0.0,1.629,0.098),(0.012,1.604,0.092),(0.022,1.560,0.082)],0.0042,q2.kum("6a5636"),8)
        with ic((0.222-0.80*0.083,1.812-0.60*0.083,0.0),(0,0,-53)):
            with ic((0,0,0),(0,90,0)): fotr_(KE)
        # atkı: -x kolunda toplanıp iki yandan sarkar
        ak = kum("7c2226","c79a3a",0.034,1); n = 14; vs = []; yo_ = 1.628
        for j in range(57):
            t = j/56; s_ = -0.60+1.14*t; u0 = abs(s_); ku = min(1,u0/0.22); ek_ = 0.030+0.088*ku**0.8; yy = yo_-max(0,u0-0.022)+(-0.018*(u0/0.022)**2 if u0 < 0.022 else -0.018)*0.5; zz = max(-0.019,min(0.019,s_*0.9))+math.copysign(0.020*ku,s_); vs.append([(-0.099+(u/n-0.5)*ek_*(1.0),yy+0.004*math.sin(u*0.9),zz+(0.016*(1-ku)+0.0085*ku)*math.sin(TAU*1.6*u/n+(0.6 if s_ > 0 else 2.)+t*2.)) for u in range(n+1)])
        kumas_ag(vs,ak,0.0055,"atki"); [boru([tuple(vs[j_][u]),(vs[j_][u][0]+rn.uniform(-.003,.003),vs[j_][u][1]-0.050,vs[j_][u][2]+rn.uniform(-.003,.003))],0.0020,ak,5,False) for j_ in (0,-1) for u in range(n+1)]
def semsiye(p,r,L=0.92,h="22304a"):
    KU = kum(h); 
    with ic(p,r):
        boru([(0,0,0),(0,0.09,0)],0.0050,CELK,8,False); nn = 48; vs = []
        for j in range(21): t = j/20; rr = 0.0095+0.030*math.sin(math.pi*min(1,0.08+t*0.80))+0.003*t; vs.append([(math.cos(TAU*k/nn)*rr*(1+0.17*math.sin(8*TAU*k/nn+t*5.5)),0.085+0.545*t,math.sin(TAU*k/nn)*rr*(1+0.17*math.sin(8*TAU*k/nn+t*5.5))) for k in range(nn)])
        izgara(vs,KU,"semsiye",kap=True,ters=True,eksen=1); torna([(0,0.625),(0.030,0.622),(0.014,0.655),(0.008,0.668),(0,0.668)],(0,0,0),KU,n=30); simit(0.0375,0.0042,(0,0.44,0),kum("16202f"),n=32,m=8); boru([(0,0.66,0),(0,L-0.150,0)],0.0055,CELK,10,False); torna([(0.0125,0),(0.0150,0.004),(0.0150,0.014),(0.0125,0.018)],(0,L-0.160,0),PIR,n=22); boru([(0,L-0.155,0),(0,L-0.040,0),(0.010,L-0.004,0),(0.038,L+0.012,0),(0.066,L-0.004,0),(0.072,L-0.044,0)],0.0115,MESE,14)
def semsiyelik():
    grup("mob"); SR = q2.bakir(); BY = PIRE
    with ic((1.93,0,0.215)):
        torna([(0,0.004),(0.098,0.004),(0.104,0.010),(0.104,0.030),(0.096,0.042),(0.093,0.060),(0.100,0.14),(0.106,0.25),(0.104,0.36),(0.100,0.420),(0.106,0.446),(0.116,0.462),(0.118,0.470),(0.112,0.475),(0.104,0.468),(0.095,0.440),(0.094,0.30),(0.092,0.05),(0,0.05)],(0,0,0),SR,n=60)
        for y,r_ in ((0.110,0.0990),(0.385,0.1035)): torna([(r_-0.002,y-0.013),(r_+0.0022,y-0.011),(r_+0.0022,y+0.011),(r_-0.002,y+0.013)],(0,0,0),BY,n=60)
        simit(0.1165,0.0035,(0,0.470,0),PIR,n=60,m=8); simit(0.1045,0.0040,(0,0.020,0),PIR,n=60,m=8)
        semsiye((-0.028,0.052,0.030),(-6.5,25,-9.5)); 
        with ic((0.030,0.052,-0.012),(5,0,10)): boru([(0,0,0),(0,0.80,0),(0.008,0.850,0),(0.036,0.876,0),(0.068,0.860,0),(0.078,0.815,0)],0.0105,MESE,12); torna([(0,-0.002),(0.0125,0),(0.0130,0.030),(0.0110,0.034)],(0,0,0),PIRE,n=18)
        with ic((0.004,0.052,-0.040),(-8.5,0,-2.5)): boru([(0,0,0),(0,0.840,0)],0.0090,CEVK,12,False); torna([(0.0095,0.0),(0.0125,0.004),(0.0110,0.016),(0.0170,0.028),(0.0210,0.042),(0.0170,0.058),(0.0080,0.066),(0,0.067)],(0,0.830,0),PIR,n=26)
# ---------------------------------------------------------------- duvarlar
def bolge(x,y,w,h,N=1024.): return (x/N,y/N,(x+w)/N,(y+h)/N)
def resimli(w,h,p,ry,mat,k,img,pas=0.0,suslu=False,puruz=0.72,kutu_=None):
    with ic(p,(0,ry,0)): cerceve(w,h,mat,k,suslu); arkalik(w-0.01,h-0.01,pas+0.012,0.0075,q2.dz("e6dcc0",0.85)) if pas else None; duz_gor(w-2*pas,h-2*pas,(0,0,0.0085),gor(img,img,puruz),kutu_=kutu_)
def igne(x,y,z_,h): kure(0.0078,(x,y,z_+0.013),q2.dz(h,0.22,0.03),n=14); boru([(x,y,z_-0.004),(x,y,z_+0.010)],0.0011,CELK,5,False)
def mantar_pano(p,ry):
    with ic(p,(0,ry,0)):
        cerceve(0.90,0.62,MESE,0.036); duz_gor(0.90,0.62,(0,0,0.0105),gor("mantar","mantar",0.93)); N = [("d",bolge(0,0,400,560),-0.315,0.085,0.140,0.196,2.),("f",bolge(740,0,284,400),-0.155,0.165,0.092,0.130,-4.),("s",bolge(400,0,340,340),-0.160,0.010,0.094,0.094,6.),("t",bolge(0,560,400,220),-0.310,-0.165,0.158,0.087,-2.5),("h",bolge(400,340,340,440),0.030,0.095,0.150,0.194,1.5),("k",bolge(740,400,284,380),0.330,0.110,0.118,0.158,-2.5),("b",bolge(0,780,512,244),0.020,-0.165,0.146,0.070,5.),("c",bolge(512,780,512,244),0.215,-0.165,0.150,0.0715,-3.)]
        for i,(ad,b,x,y,w,h,r_) in enumerate(N): duz_gor(w,h,(x,y,0.0125+0.0009*(i%3)),gor("pano","pano",0.90),(0,0,r_),0.0075 if ad in "dhk" else 0.0045,8,kutu_=b)
        kagit_ = duz_gor(0.120,0.170,(0.185,0.075,0.0128),gor("kagit2","kagit2",0.90),(0,0,3.),0.006,8); ig = [(-0.315,0.168,"c02020"),(-0.155,0.215,"1f5fae"),(-0.160,0.046,"d9a01c"),(-0.310,-0.132,"2a8a4a"),(0.030,0.176,"c02020"),(0.330,0.176,"c02020"),(0.020,-0.140,"c02020"),(0.215,-0.140,"d9a01c"),(0.185,0.148,"1f5fae")]; [igne(a,b,0.014,h_) for a,b,h_ in ig]; ip = kum("b01c1c")
        for (a,b),(c,d_) in (((-0.155,0.215),(0.030,0.176)),((0.030,0.176),(0.330,0.176)),((0.030,0.176),(0.020,-0.140)),((0.020,-0.140),(0.330,0.176))): boru([(a,b,0.0225),((a+c)/2,(b+d_)/2-0.007,0.0225),(c,d_,0.0225)],0.0014,ip,6)
def telefon_():
    BK = q2.dz("1e1b1c",0.24,0.05,0.4); pr = [(-0.075,0.0),(0.080,0.0),(0.084,0.008),(0.080,0.018),(0.050,0.054),(0.030,0.078),(0.016,0.086),(-0.044,0.090),(-0.062,0.082),(-0.076,0.020)]
    levha([(-a,b) for a,b in pr][::-1],0.148,(0,0.006,0),BK,(0,90,0),pah=0.010,eksen=0); [torna([(0,0),(0.011,0),(0.012,0.008),(0,0.008)],(a*0.058,0,b),q2.dz("2a2826",0.8),n=14) for a in (-1,1) for b in (-0.055,0.058)]
    with ic((0,0.049,0.064),(-39,0,0)):
        torna([(0,0),(0.050,0),(0.051,0.004),(0.047,0.008),(0.0455,0.006)],(0,0,0),CELK,(90,0,0),n=44); bm = bmesh.new(); c = bm.verts.new((0,0,0.0072)); hl = [bm.verts.new((math.cos(TAU*i/40)*0.0455,math.sin(TAU*i/40)*0.0455,0.0066)) for i in range(40)]; [bm.faces.new((c,hl[i],hl[(i+1)%40])) for i in range(40)]; resuv(ekle(bm,gor("telefon","telefon",0.34),duz=True,eksen=0,ad="kadran"),lambda v: (v[0]/0.0935+0.5,v[1]/0.0935+0.5))
        [simit(0.0072,0.0013,(math.cos(math.radians(60-30*i))*0.0343,math.sin(math.radians(60-30*i))*0.0343,0.0078),BK,(90,0,0),n=20,m=6) for i in range(10)]; torna([(0,0.013),(0.0150,0.012),(0.0175,0.009),(0.0175,0.006)],(0,0,0),CELK,(90,0,0),n=28); duz_gor(0.019,0.019,(0,0,0.0136),gor("telefon_g","telefon_g",0.5)); levha([(0.030,-0.034),(0.050,-0.046),(0.052,-0.041),(0.033,-0.030)],0.002,(0,0,0.0125),CELK,pah=0.0005)
    for s in (-1,1): [levha([(-0.010,0),(0.010,0),(0.012,0.022),(0.006,0.024),(0.0,0.012),(-0.006,0.024),(-0.012,0.022)],0.007,(s*0.044,0.091,q),BK,pah=0.002) for q in (-0.036,-0.006)]
    boru([(-0.082,0.116,-0.021),(-0.050,0.124,-0.021),(0,0.127,-0.021),(0.050,0.124,-0.021),(0.082,0.116,-0.021)],0.0112,BK,14)
    for s in (-1,1): torna([(0,0.018),(0.012,0.016),(0.020,0.006),(0.026,-0.004),(0.026,-0.016),(0.022,-0.020),(0,-0.018)],(s*0.090,0.110,-0.021),BK,(0,0,s*14),n=28)
    halat([(-0.094,0.092,-0.014),(-0.112,0.050,0.010),(-0.104,0.014,0.034),(-0.086,0.010,0.022),(-0.074,0.022,0.004)],0.0068,q2.dz("2a2524",0.5),1,95.,6,10)
def klasor(p,ry,h,bol_,w=0.236,d=0.150,t=0.030):
    with ic(p,(0,ry,0)):
        c = q2.dz(h,0.72,0.10); kutu((w,0.0032,d),(0,t-0.0016,0),c,pah=0.001); kutu((w,0.0032,d),(0,0.0016,0),c,pah=0.001); kutu((w,t,0.004),(0,t/2,d/2-0.002),c,pah=0.0014); kutu((w-0.010,t-0.009,d-0.012),(0,t/2,-0.003),q2.dz("ddd0ae",0.9,0.06),pah=0.0008,seg=1); duz_gor(w*0.70,t*0.62,(0,t/2,d/2+0.0004),gor("kunye","kunye",0.85),kutu_=bol_)
def raf(p,ry):
    with ic(p,(0,ry,0)):
        kutu((0.96,0.020,0.172),(0,-0.010,0.086),MESE,pah=0.006,seg=3); kutu((0.92,0.018,0.012),(0,-0.029,0.150),MESE,pah=0.004); kutu((0.96,0.050,0.012),(0,0.025,0.006),MESE,pah=0.004)
        for s in (-1,1):
            pr = [(0,0),(0.140,0),(0.140,-0.014)]+[(0.140*(1-t)**1.25+0.014+0.012*math.sin(t*6.),-0.014-0.072*t) for t in [i/12 for i in range(1,13)]]+[(0,-0.092)]; levha([(-a,b) for a,b in pr][::-1],0.022,(s*0.34,-0.020,0),MESE,(0,90,0),pah=0.003)
        with ic((0.310,0,0.088),(0,-8,0)): telefon_()
        for i,(h,r_) in enumerate((("6f2a2a",2),("35574a",-3),("8a6a34",4),("2f4560",-2))): klasor((-0.010+0.004*(-1)**i,i*0.0305,0.082),r_,h,bolge(0,680+i*86,1024,85))
        with ic((-0.010,0.1225,0.085),(0,20,0)): torna([(0,0),(0.030,0),(0.031,0.004),(0.029,0.010),(0.026,0.016),(0.020,0.024),(0.010,0.029),(0,0.030)],(0,0,0),PIR,n=36); torna([(0,0),(0.0046,0),(0.0050,0.004),(0,0.006)],(0,0.030,0),CELK,n=14)      # masa zili
        # damga askısı: dönen halkada sapları yukarı mühürler
        with ic((-0.330,0,0.086)):
            torna([(0,0),(0.056,0),(0.059,0.006),(0.054,0.012),(0.020,0.018),(0.009,0.026),(0.0065,0.040),(0.0065,0.150),(0.010,0.156),(0.012,0.166),(0.008,0.176),(0,0.178)],(0,0,0),PIRE,n=36); simit(0.0500,0.0030,(0,0.118,0),PIR,n=40,m=8); [boru([(0,0.118,0),(math.cos(a)*0.050,0.118,math.sin(a)*0.050)],0.0024,PIR,6,False) for a in [TAU*i/3 for i in range(3)]]
            for i in range(6):
                a = TAU*i/6+0.35
                with ic((math.cos(a)*0.0535,0.050,math.sin(a)*0.0535),(0,math.degrees(-a),0)): kutu((0.024,0.012,0.030),(0,0.0,0),q2.dz("2b2523",0.6),pah=0.002); torna([(0,0.004),(0.0080,0.006),(0.0060,0.018),(0.0055,0.036),(0.0085,0.052),(0.0105,0.066),(0.0070,0.077),(0,0.079)],(0,0,0),(CEV,MESE,q2.dz("7a2226",0.35))[i%3],n=18)
def cep_raf(p,ry):
    """duvara asılı üç gözlü evrak cebi: DÜN / BUGÜN / YARIN"""
    rn = random.Random(17)
    with ic(p,(0,ry,0)):
        ust = [(-0.185,-0.36),(0.185,-0.36),(0.185,0.32),(0.150,0.335),(0.120,0.365),(0.060,0.378),(0,0.400),(-0.060,0.378),(-0.120,0.365),(-0.150,0.335),(-0.185,0.32)]; levha(ust,0.014,(0,0,0.007),MESE,pah=0.004,eksen=1)
        torna([(0,0),(0.010,0),(0.011,0.004),(0,0.007)],(0,0.352,0.014),PIR,(90,0,0),n=18)
        for i,(y,et) in enumerate(((0.10,"p_evrak1"),(-0.12,"p_evrak2"),(-0.34,"p_evrak3"))):
            kutu((0.352,0.012,0.074),(0,y,0.050),MESE,pah=0.003); [levha([(0,0),(0.078,0),(0.100,0.120),(0.092,0.128),(0,0.128)][::1],0.012,(s*0.172,y,0.012),MESE,(0,-90,0),pah=0.003) for s in (-1,1)]
            with ic((0,y+0.060,0.094),(10.4,0,0)): kutu((0.336,0.118,0.010),(0,0,0),MESE,pah=0.003,eksen=0); kutu((0.300,0.082,0.006),(0,0,0.004),MESE,pah=0.004,eksen=0); kutu((0.104,0.040,0.004),(0,0.004,0.008),PIR,pah=0.0016); duz_gor(0.092,0.031,(0,0.004,0.0104),gor(et,et,0.7))
            for k in range(3+i): h_ = rn.choice(("c9a45a","b8785a","9fae8a","e2d6b8","d0ae68","8fa4a8")); b_ = rn.uniform(0.175,0.205); kutu((rn.uniform(0.24,0.29),b_,0.004),(rn.uniform(-.018,.018),y+0.006+b_/2,0.026+k*0.0125),q2.dz(h_,0.88,0.06),(rn.uniform(2,7),0,rn.uniform(-2.2,2.2)),pah=0.0012,seg=1)
def anahtarlik(p,ry):
    rn = random.Random(9)
    with ic(p,(0,ry,0)):
        levha([(-0.29,-0.150),(0.29,-0.150),(0.29,0.110),(0.250,0.128),(0.170,0.134),(0.090,0.160),(0,0.176),(-0.090,0.160),(-0.170,0.134),(-0.250,0.128),(-0.29,0.110)],0.016,(0,0,0.008),MESE,pah=0.005,eksen=0); kutu((0.170,0.036,0.004),(0,0.118,0.018),PIR,pah=0.0015); duz_gor(0.160,0.0275,(0,0.118,0.0205),gor("p_anahtar","p_anahtar",0.5))
        for i in range(8):
            x = -0.213+(i%4)*0.142; y = 0.062 if i < 4 else -0.050
            torna([(0,0),(0.0090,0),(0.0096,0.003),(0.0040,0.006),(0,0.006)],(x,y,0.016),PIR,(90,0,0),n=18); boru([(x,y,0.020),(x,y-0.002,0.032),(x,y+0.008,0.036)],0.0024,PIR,8); eg = rn.uniform(-7,7)
            with ic((x,y+0.001,0.0275),(4,0,eg)):
                simit(0.0105,0.0013,(0,-0.0095,0),CELK,(90,0,0),n=22,m=6); AN = (PIR,CELK,PIRE)[i%3]
                with ic((-0.011,-0.017,0.0015),(0,0,-15)): simit(0.0092,0.0024,(0,-0.010,0),AN,(90,0,0),n=22,m=8); boru([(0,-0.020,0),(0,-0.062,0)],0.0024,AN,8,False); [kutu((0.0085,0.0045,0.0028),(0.0052,q,0),AN,pah=0.0006) for q in (-0.050,-0.058)]
                with ic((0.017,-0.034,0.0035),(0,0,10)): kutu((0.047,0.0330,0.0016),(0,0,0),q2.dz("d9cba6",0.85),pah=0.0004); duz_gor(0.047,0.0330,(0,0,0.0010),gor("kunye","kunye",0.85),kutu_=bolge((i%4)*256,(i//4)*170,256,170))
def duvarlar():
    from ek4 import bati_onu; bati_onu()
    grup("duvar"); xb = -W/2+0.001
    mantar_pano((xb,1.680,3.815),90); raf((xb,1.176,3.815),90); cep_raf((xb,1.560,1.880),90); resimli(1.26,0.835,(xb,1.670,1.0),90,CEV,0.034,"sema")
    resimli(0.40,0.295,(xb,1.930,5.300),90,CEV,0.028,"belge",0.0); resimli(0.44,0.313,(1.47,2.060,0.001),0,CEV,0.030,"foto",0.012); anahtarlik((1.47,1.600,0.001),0)
    resimli(0.27,0.36,(W/2-0.001,1.930,5.420),-90,CEV,0.028,"pano",0.030,kutu_=bolge(740,0,284,400)); resimli(0.62,0.43,(1.55,1.950,D-0.001),180,CEV,0.034,"gravur",0.012)
def saat_():
    grup("esya")
    with ic((-W/2,2.2,3.0),(0,90,0)):
        torna([(0,0),(0.312,0),(0.328,0.010),(0.334,0.024),(0.333,0.040),(0.322,0.054),(0.306,0.061),(0.296,0.058),(0.291,0.048),(0.288,0.030),(0,0.030)],(0,0,0),CEV,(90,0,0),n=88); torna([(0.281,0.0315),(0.290,0.050),(0.2865,0.0545),(0.2790,0.047),(0.2750,0.0315)],(0,0,0),PIR,(90,0,0),n=88,kapali=True); n = 72; bm = bmesh.new(); c = bm.verts.new((0,0,0.0316)); hl = [bm.verts.new((math.cos(TAU*i/n)*0.2775,math.sin(TAU*i/n)*0.2775,0.0316)) for i in range(n)]; [bm.faces.new((c,hl[i],hl[(i+1)%n])) for i in range(n)]; resuv(ekle(bm,gor("saat_kadran","saat_kadran",0.55),duz=True,eksen=0,ad="kadran"),lambda v: (v[0]/0.60+0.5,v[1]/0.60+0.5))
        torna([(0,0.032),(0.0125,0.032),(0.0130,0.036),(0.0085,0.040),(0.0060,0.046),(0,0.047)],(0,0,0),PIR,(90,0,0),n=30)
        # sökülmüş akrep ve yelkovan: milde kalan iki kırık pirinç uç (kadranda solmamış izleri sürer; desen2.py)
        for ac_,bo_,en_ in ((-58,0.038,0.0052),(62,0.052,0.0042)):
            with ic((0,0,0.0375),(0,0,-ac_)): levha([(-en_,-0.022),(en_,-0.022),(en_*0.85,bo_*0.86),(en_*0.25,bo_*0.93),(-en_*0.10,bo_*0.84),(-en_*0.80,bo_)],0.0022,(0,0,0),PIR,pah=0.0005,eksen=1)
        with ic((0,-0.48,0)): torna([(0,0),(0.045,0),(0.047,0.006),(0.030,0.012),(0.014,0.018),(0.014,0.040),(0.030,0.044),(0.036,0.052),(0.036,0.070),(0.028,0.078),(0,0.080)],(0,0,0),PIR,(90,0,0),n=40); [kutu((0.004,0.010,0.018),(math.cos(q)*0.036,math.sin(q)*0.036,0.061),PIR,(0,0,math.degrees(q)-90),pah=0.001) for q in [TAU*i/20 for i in range(20)]]
def halka_():
    """dönen rakam halkası: yerel z öne; tek düz yüz + ince pirinç kenarlar"""
    grup("saathalka"); n = 88; izgara([[(math.cos(TAU*i/n)*r,math.sin(TAU*i/n)*r,0.0036) for i in range(n+1)] for r in (0.1500,0.2500)],gor("saat_halka","saat_halka",0.50),"halka",ters=True,eksen=0); o = GRUP["saathalka"][-1]; resuv(o,lambda v: (v[0]/0.52+0.5,v[1]/0.52+0.5))
    for r,e in ((0.2500,1),(0.1500,-1)): torna([(r,-0.0015),(r+e*0.0024,-0.0010),(r+e*0.0024,0.0036),(r,0.0046),(r-e*0.0020,0.0042),(r-e*0.0020,0.0030)],(0,0,0),PIR,(90,0,0),n=88,kapali=True)
def takvim_():
    grup("takvim")      # yerel: z öne
    kutu((0.30,0.44,0.014),(0,0,0),CEV,pah=0.006,seg=3); levha([(-0.15,0.22),(0.15,0.22),(0.12,0.255),(0.05,0.268),(0,0.290),(-0.05,0.268),(-0.12,0.255)][::-1],0.014,(0,0,0),CEV,pah=0.004,eksen=0); [kutu((0.262-0.0006*i,0.302-0.0008*(i%3),0.0027),(0.0006*math.sin(i*2.),-0.030,0.0085+i*0.0028),q2.dz(("e2d6b8","ece2c8")[i%2],0.9,0.04,0.7),pah=0,seg=1) for i in range(9)]
    duz_gor(0.262,0.302,(0,-0.030,0.0334),gor("takvim","takvim",0.90),(0,0,0.0),0.0,6); kutu((0.272,0.052,0.040),(0,0.148,0.022),q2.emaye("9a1f26",0.34,0.4),pah=0.007,seg=3); boru([(-0.120,0.120,0.040),(0.120,0.120,0.040)],0.0035,PIR,8,False); [torna([(0,0),(0.0085,0),(0.0095,0.003),(0,0.006)],(s*0.10,0.150,0.0415),PIR,(90,0,0),n=18) for s in (-1,1)]
def kurucu_():
    """boş çerçeve: solmuş kumaş, ortasında daha az solmuş dikdörtgen; iki yanda bağlanmış kadife perde, üstte pirinç çubuk"""
    grup("kurucu"); cerceve(0.66,0.84,PIR,0.055,True); duz_gor(0.575,0.755,(0,0,0.0085),gor("kurucu","kurucu",0.93)); kutu((0.32,0.070,0.006),(0,-0.392,0.0560),q2.dz("a8864a",0.40,0.06),pah=0.002); [vida((s*0.149,-0.392,0.0590),PIRE,0.0030,(90,0,0)) for s in (-1,1)]
    KD = q2.kum("35806e",par=0.60); IPL = q2.kum("c79a44"); silindir(0.0062,0.600,(0,0.352,0.034),PIR,(0,0,90),14); [kure(0.0105,(s*0.300,0.352,0.034),PIR,n=14) for s in (-1,1)]
    for s in (-1,1):
        pr = []; nu,nv = 30,26
        for j in range(nv+1):
            v = j/nv; y = 0.350-0.712*v; bag = math.exp(-((v-0.60)/0.13)**2); en = 0.150*(1-v)**0.5*0.55+0.098-0.052*bag+0.030*max(0.,v-0.60)
            pr.append([(s*(0.284-en*(1-i/nu)),y,0.022+(0.0105-0.0060*bag)*math.sin(i/nu*math.pi*7+0.6*s)+0.004*bag) for i in range(nu+1)])
        izgara(pr,KD,"kperde",ters=s > 0); boru([(s*0.286,-0.062,0.024),(s*0.262,-0.076,0.036),(s*0.232,-0.080,0.034),(s*0.222,-0.078,0.020)],0.0050,IPL,10); torna([(0,0.012),(0.006,0.010),(0.008,0.002),(0.0095,-0.030),(0,-0.031)],(s*0.250,-0.092,0.040),IPL,n=16)
