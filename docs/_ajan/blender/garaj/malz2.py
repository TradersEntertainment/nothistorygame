# malz2.py — garajın ikinci tur malzemeleri (malz.py üstüne). dunya = Blender dünya: x, y = -z(Godot), z = yükseklik
from malz import *
from malz import _bir
import json
B_ = "/root/is/blender/garaj/baski/"; DIL = [""]      # DIL[0] = "_en": İngilizce baskılar
def koyu(c, k): return tuple(x*k for x in c)
def acik(c, k): return tuple(min(1., x*k) for x in c)
def kalas(h, cila=0.6, eski=1.0, budak=1.0, yag=0.5, iz=False):
    """geniş kalas: kıvrımlı damar, budak, yağ lekesi, çentik. loc.x = boy"""
    def f(m):
        c = hx(h); L = m.loc; d = m.ayir(L)
        # budak: boyda seyrek, ende sık hücre; yalnız bir kısmı dolu
        bv = m.olc(L,(1.3,5.2,5.2)); bd = m.vor(bv,1.,'F1'); br = m.ayir(m.vor(bv,1.,'F1',"Color"))[0]; var = m.ara(br,0.62,0.64); yk = m.mat('MULTIPLY', m.ara(bd,0.02,0.42,1.,0.), var)
        egri = m.gur(m.olc(L,(0.55,3.0,3.0)),1.0,3,0.5); faz = m.mat('ADD', m.mat('MULTIPLY', m.mat('ADD', d[1], m.mat('MULTIPLY', d[2], 0.7)), 34.), m.mat('ADD', m.mat('MULTIPLY', egri, 9.), m.mat('MULTIPLY', yk, 2.6*budak)))
        hal = m.mat('PINGPONG', faz, 0.5); hal = m.ara(hal, 0.06, 0.46); lif = m.gur(m.olc(L,(5.,150.,150.)),1.,5,0.68); g = m.gur(L,2.6,6,0.6); g2 = m.gur(m.dunya,1.7,5,0.6)
        a = m.kar(hal, koyu(c,0.76), acik(c,1.05)); a = m.kar(m.mat('MULTIPLY',m.rnd,0.50), a, koyu(c,0.66)); a = m.kar(m.ara(g,0.40,0.75,0.,0.34), a, koyu(c,0.50)); a = m.kar(m.ara(lif,0.55,0.80,0.,0.30), a, koyu(c,0.40))
        kn = m.mat('MULTIPLY', m.ara(bd,0.055,0.13,1.,0.), var); a = m.kar(m.mat('MULTIPLY',kn,0.92*budak), a, koyu(c,0.16)); a = m.kar(m.mat('MULTIPLY', m.mat('MULTIPLY', m.ara(bd,0.02,0.05,1.,0.), var),0.6*budak), a, koyu(c,0.42))
        yl = m.mat('MULTIPLY', m.ara(g2,0.565,0.66), yag); a = m.kar(yl, a, koyu(c,0.13))
        ke = m.mat('MULTIPLY', m.kenar(0.010), m.ara(m.gur(m.dunya,26.,4),0.36,0.62)); a = m.kar(m.mat('MULTIPLY',ke,0.65*eski), a, acik(tuple(x+0.03 for x in c),2.0))
        cn = m.ara(m.vor(m.olc(L,(9.,26.,26.)),1.,'F1'),0.045,0.075,1.,0.); cn = m.mat('MULTIPLY', cn, m.ara(m.gur(L,3.7,3),0.52,0.60)); a = m.kar(m.mat('MULTIPLY',cn,0.8*eski), a, koyu(c,0.18)); a = m.kar(m.mat('MULTIPLY',m.kir(0.09),0.6), a, koyu(c,0.14))
        a0_ = a
        if iz:      # iş izleri, yerleri elle (Godot x, z): bardak halkası, lehim yanığı, matkap deliği, testere kesiği, boya kutusunun izi
            w = m.ayir(m.dunya); gi = m.gur(m.dunya,60.,4,0.6); uz = lambda x,z_: m.mat('SQRT',m.mat('ADD',m.mat('POWER',m.mat('SUBTRACT',w[0],x),2.),m.mat('POWER',m.mat('ADD',w[1],z_),2.)))
            for x,z_,r,k in ((-3.215,0.93,0.036,0.80),(-3.185,0.985,0.036,0.55),(-3.42,-0.93,0.036,0.65),(-3.24,-0.62,0.036,0.75),(-3.45,1.02,0.036,0.5)): a = m.kar(m.mat('MULTIPLY',m.mat('MULTIPLY',m.ara(m.mat('ABSOLUTE',m.mat('SUBTRACT',uz(x,z_),r)),0.0012,0.0042,1.,0.),m.ara(gi,0.34,0.56,0.25,1.)),k), a, koyu(c,0.16))
            for x,z_,r in ((-3.265,0.275,0.013),(-3.225,0.33,0.008),(-3.30,0.505,0.010),(-3.175,0.20,0.006),(-3.235,-0.02,0.009),(-3.36,0.66,0.007)): a = m.kar(m.ara(uz(x,z_),r*2.1,r*2.8,0.45,0.), a, koyu(c,0.34)); a = m.kar(m.ara(uz(x,z_),r*0.75,r*1.35,0.95,0.), a, hx("120b07"))
            a = m.kar(m.mat('MULTIPLY',m.ara(m.mat('ABSOLUTE',m.mat('SUBTRACT',uz(-3.34,1.20),0.068)),0.002,0.006,0.85,0.),m.ara(gi,0.44,0.56)), a, hx("2f6f6a")); a = m.kar(m.mat('MULTIPLY',m.ara(uz(-3.235,1.235),0.010,0.013,1.,0.),0.8), a, hx("2f6f6a")); a = m.kar(m.mat('MULTIPLY',m.ara(uz(-3.262,1.275),0.004,0.006,1.,0.),0.8), a, hx("2f6f6a"))
            for x,z_ in ((-3.16,1.42),(-3.19,1.455),(-3.145,1.49),(-3.23,1.40),(-3.16,-1.32),(-3.20,-1.30),(-3.155,-1.27)): a = m.kar(m.ara(uz(x,z_),0.0030,0.0045,1.,0.), a, hx("0d0805"))
            for x,z_,c_,s_,l in ((-3.10,1.30,0.96,0.28,0.085),(-3.10,1.265,0.99,0.14,0.060),(-3.11,1.335,0.92,-0.39,0.070),(-3.10,-0.80,0.97,0.24,0.075),(-3.12,-0.845,0.99,-0.10,0.050),(-3.33,0.80,0.40,0.92,0.095),(-3.30,0.83,0.55,0.83,0.060)):
                dx,dz_ = m.mat('SUBTRACT',w[0],x),m.mat('SUBTRACT',m.mat('MULTIPLY',w[1],-1.),z_); en = m.mat('ABSOLUTE',m.mat('SUBTRACT',m.mat('MULTIPLY',dx,s_),m.mat('MULTIPLY',dz_,c_))); bo = m.mat('ABSOLUTE',m.mat('ADD',m.mat('MULTIPLY',dx,c_),m.mat('MULTIPLY',dz_,s_))); ks = m.mat('MULTIPLY',m.ara(en,0.0008,0.0021,1.,0.),m.ara(bo,l*0.8,l,1.,0.)); a = m.kar(m.mat('MULTIPLY',ks,0.85), a, koyu(c,0.15))
        if iz: a = m.kar(m.ara(m.ayir(m.dunya)[2],0.8935,0.8955), a0_, a)      # izler yalnız üst yüzde: ön alından ve çekmeceden dik çizgi olarak iniyordu
        hh = m.mat('SUBTRACT', m.mat('ADD', m.mat('MULTIPLY',hal,0.12), m.mat('MULTIPLY',lif,0.40)), m.mat('ADD', m.mat('MULTIPLY',cn,2.2*eski), m.mat('MULTIPLY',kn,0.7)))
        return m.son(a, m.karf(yl, m.karf(m.ara(lif,0.3,0.8), cila-0.08, min(1,cila+0.18)), 0.30), 0., hh, 0.0014, bevel=0.004)
    return _bir("kalas"+h+str(cila)+str(eski)+str(yag)+("iz" if iz else ""), f)
def duvar2(ust="b3a78c", alt="2f5358", h=1.22, sag=False):
    """üstü eskimiş krem badana, altı petrol yağlı boya; seyrek dökülme, altında sıva ve az tuğla"""
    def f(m):
        w = m.dunya; d = m.ayir(w); y = d[2]; g = m.gur(w,0.9,6,0.58); g2 = m.gur(w,5.5,7,0.62); ince = m.gur(w,90.,4,0.65); fir = m.gur(m.olc(w,(60.,60.,5.)),1.,3,0.6)
        cu, ca = hx(ust), hx(alt); sn = m.mat('ADD', y, m.mat('MULTIPLY', m.gur(w,38.,2), 0.005)); dal = m.ara(sn,h,h+0.003,1.,0.); bant = m.mat('MULTIPLY', m.ara(sn,h,h+0.003), m.ara(sn,h+0.036,h+0.039,1.,0.))
        u = m.kar(m.ara(g,0.32,0.70), koyu(cu,0.80), acik(cu,1.07)); u = m.kar(m.ara(g2,0.45,0.80,0.,0.30), u, koyu(cu,0.62)); u = m.kar(m.ara(fir,0.45,0.8,0.,0.14), u, koyu(cu,0.55))
        ust_leke = m.mat('MULTIPLY', m.ara(y,2.35,3.2), m.ara(m.gur(m.olc(w,(1.5,1.5,0.8)),1.,6,0.6),0.46,0.66)); u = m.kar(m.mat('MULTIPLY',ust_leke,0.62), u, hx("6d5a3e"))
        ak = m.gur(m.olc(w,(7.,7.,0.28)),1.1,4,0.55); u = m.kar(m.mat('MULTIPLY', m.mat('MULTIPLY', m.ara(ak,0.60,0.78), m.ara(y,1.5,3.1)), 0.42), u, hx("54462f"))
        l = m.kar(m.ara(g,0.3,0.7), koyu(ca,0.82), acik(ca,1.14)); l = m.kar(m.ara(fir,0.4,0.8,0.,0.22), l, acik(ca,1.5)); surt = m.mat('MULTIPLY', m.ara(m.gur(m.olc(w,(1.2,1.2,16.)),1.4,4,0.6),0.62,0.74), m.ara(y,0.55,1.0)); l = m.kar(m.mat('MULTIPLY',surt,0.35), l, acik(ca,2.2))
        a = m.kar(dal,u,l); a = m.kar(bant,a,hx("241d18"))
        dok = m.mat('ADD', m.mat('MULTIPLY',m.gur(m.olc(w,(1.,1.,0.62)),1.35,8,0.60),0.62), m.mat('MULTIPLY',m.gur(w,3.3,8,0.62),0.38)); dok = m.mat('ADD',m.mat('MULTIPLY',m.mat('SUBTRACT',dok,0.5),1.32),0.5); esik = m.karf(m.ara(y,0.0,0.55,1.,0.),0.712,0.625); fark = m.mat('SUBTRACT',dok,esik); boy = m.ara(fark,-0.010,-0.005); siv = m.ara(fark,0.030,0.037); hale = m.mat('SUBTRACT', m.ara(fark,-0.034,-0.010), boy)
        a = m.kar(m.mat('MULTIPLY',m.mat('MAXIMUM',hale,0.),0.4), a, hx("4a3f30")); a = m.kar(boy,a,m.kar(g2,hx("857b69"),hx("a89d88")))
        t = m.n("ShaderNodeTexBrick"); cv = m.n("ShaderNodeCombineXYZ"); m.bag(m.mat('ADD',d[0],d[1]),cv.inputs[0]); m.bag(y,cv.inputs[1]); m.bag(cv.outputs[0],t.inputs["Vector"]); t.inputs["Scale"].default_value = 1.
        t.inputs["Brick Width"].default_value = 0.21; t.inputs["Row Height"].default_value = 0.072; t.inputs["Mortar Size"].default_value = 0.007; m.bag(hx("74382a"),t.inputs["Color1"]); m.bag(hx("8c5038"),t.inputs["Color2"]); m.bag(hx("7c7466"),t.inputs["Mortar"]); a = m.kar(siv,a,m.kar(m.ara(g2,0.4,0.8,0.,0.5),t.outputs[0],hx("3a2018")))
        ct = m.mat('MULTIPLY', m.ara(m.vor(m.kar(0.14,w,m.n_renk(w,2.4)),0.42,'DISTANCE_TO_EDGE'),0.,0.0022,1.,0.), m.ara(m.gur(w,0.55,3),0.54,0.62)); a = m.kar(m.mat('MULTIPLY',ct,0.60), a, hx("332d26"))
        a = m.kar(m.ara(y,0.,0.34,0.60,0.), a, hx("1f1b16")); a = m.kar(m.mat('MULTIPLY',m.kir(0.45),0.42), a, hx("241f1a"))
        p = m.karf(boy, m.karf(dal,0.86,m.karf(m.ara(g2,0.3,0.7),0.26,0.46)), 0.93); hh = m.mat('SUBTRACT', m.mat('ADD', m.mat('MULTIPLY',ince,0.22), m.mat('ADD', m.mat('MULTIPLY',g2,0.5), m.mat('MULTIPLY',fir,0.25))), m.mat('ADD', m.mat('MULTIPLY',boy,0.8), m.mat('ADD', m.mat('MULTIPLY',siv,3.4), m.mat('ADD', m.mat('MULTIPLY',ct,1.0), m.mat('MULTIPLY', m.mat('MULTIPLY',siv,t.outputs[1]),1.8)))))
        return m.son(a,p,0.,hh,0.0024,bevel=0.003)
    return _bir("duvar2"+ust+alt, f)
def zemin2():
    """perdahlı beton: 2 m derzler, mala izleri, yağ ve lastik izleri, kapı önünde su birikintisi (metal kanalı yok; pürüz 0,04)"""
    def f(m):
        w = m.dunya; d = m.ayir(w); X, Z = d[0], m.mat('MULTIPLY',d[1],-1.); g = m.gur(w,0.8,6,0.6); g2 = m.gur(w,4.6,7,0.62); ince = m.gur(w,150.,3,0.7); mala = m.gur(m.kar(0.5,w,m.n_renk(w,1.1)),3.,5,0.62,1.8)
        a = m.kar(m.ara(g,0.30,0.70), hx("5b5a57"), hx("8a867d")); a = m.kar(m.ara(mala,0.40,0.70,0.,0.38), a, hx("4a4947")); a = m.kar(m.ara(g2,0.55,0.78,0.,0.32), a, hx("a29c8f")); a = m.kar(m.ara(ince,0.50,0.72,0.,0.34), a, hx("33312e"))
        # agrega: 3–7 mm taneler, yüzeyi aşınmış yerlerde belirir; açık kum noktaları
        ag_ = m.vor(m.kar(0.10,w,m.n_renk(w,40.)),170.); ac_ = m.ayir(m.vor(m.kar(0.10,w,m.n_renk(w,40.)),170.,'F1',"Color")); yer_ = m.ara(m.gur(w,2.3,5,0.6),0.42,0.60,0.25,1.0); a = m.kar(m.mat('MULTIPLY',m.mat('MULTIPLY',m.ara(ac_[0],0.70,0.74),m.ara(ag_,0.42,0.55,1.,0.)),m.mat('MULTIPLY',yer_,0.40)), a, hx("a9a294")); a = m.kar(m.mat('MULTIPLY',m.mat('MULTIPLY',m.ara(ac_[1],0.74,0.78),m.ara(ag_,0.40,0.52,1.,0.)),m.mat('MULTIPLY',yer_,0.55)), a, hx("34322f"))
        # yürüme yolu: ortada aşınıp açılmış
        tir = m.mat('ADD', m.mat('MULTIPLY', m.mat('SUBTRACT', m.gur(w,46.,5,0.68), 0.5), 0.010), m.mat('MULTIPLY', m.ara(m.mat('ADD', m.mat('MULTIPLY',m.gur(w,3.1,3),0.6), m.mat('MULTIPLY',m.gur(w,21.,4,0.62),0.4)),0.535,0.60), -0.013))      # kırık derz kenarı: ince tırtık + seyrek kopuk
        dz = lambda ek, of: m.ara(m.mat('ADD', m.mat('PINGPONG', m.mat('ADD',ek,of), 1.0), tir), 0.0025, 0.0060, 1., 0.); derz = m.mat('MAXIMUM', dz(X,0.), dz(Z,1.)); a = m.kar(m.mat('MULTIPLY',derz,m.karf(m.ara(g2,0.38,0.62),0.62,0.92)), a, m.kar(m.ara(g2,0.40,0.60), hx("3a352d"), hx("1a1917"))); dy = m.ara(m.mat('MINIMUM', m.mat('PINGPONG',X,1.), m.mat('PINGPONG',m.mat('ADD',Z,1.),1.)),0.01,0.10,0.35,0.); a = m.kar(m.mat('MULTIPLY',dy,m.ara(g2,0.35,0.6)), a, hx("33302c"))
        ct = m.mat('MULTIPLY', m.ara(m.vor(m.kar(0.16,w,m.n_renk(w,2.6)),0.50,'DISTANCE_TO_EDGE'),0.,0.0026,1.,0.), m.ara(m.gur(w,0.5,3),0.53,0.60)); a = m.kar(m.mat('MULTIPLY',ct,0.7), a, hx("24221f"))
        # yağ lekeleri (yerleri elle): (x, z, yarıçap)
        kay = m.gur(w,2.6,5,0.6); kay2 = m.mat('ADD',m.mat('MULTIPLY',m.gur(w,17.,4,0.62),0.75),m.mat('MULTIPLY',kay,0.25)); yag = 0.
        for x,z_,r,k in ((1.75,0.95,0.40,.85),(-0.95,1.62,0.15,.45),(2.35,0.10,0.20,.9),(-2.55,1.15,0.24,.7),(0.55,2.15,0.16,.7),(3.15,0.95,0.22,.8),(2.18,-0.62,0.075,.95),(2.30,-0.48,0.040,.95),(2.46,-0.30,0.055,.95),(2.62,-0.20,0.16,.8),(1.98,-0.20,0.035,.9),(1.55,-0.05,0.10,.75),(-2.20,-0.55,0.09,.85),(-1.72,-0.95,0.045,.85),(-1.45,0.35,0.05,.8)):
            u_ = m.mat('SQRT', m.mat('ADD', m.mat('POWER',m.mat('SUBTRACT',X,x),2.), m.mat('POWER',m.mat('SUBTRACT',Z,z_),2.))); u_ = m.mat('ADD', m.mat('DIVIDE',u_,r), m.mat('MULTIPLY',m.mat('SUBTRACT',kay if r > 0.13 else kay2,0.5),1.5 if r > 0.13 else 2.6)); yag = m.mat('MAXIMUM', yag, m.mat('MULTIPLY', m.ara(u_,0.62,1.08,1.,0.), k))
        dam = m.mat('MULTIPLY', m.ara(m.vor(w,7.),0.05,0.10,1.,0.), m.ara(m.gur(w,0.7,3),0.55,0.62)); yag = m.mat('MAXIMUM', yag, m.mat('MULTIPLY',dam,0.8)); a = m.kar(m.mat('MULTIPLY',yag,0.58), a, hx("25211c"))
        # (lastik izleri kalktı: kısa, köşeli koyu şerit ne iz ne gölge okunuyordu)
        # tebeşir karalaması (kepenge bakınca okunur): merkez x 0,30, z 1,42, 2,05 × 1,40 m; ayak ve lastikle yer yer silinmiş
        tb = m.n("ShaderNodeTexImage"); tb.image = bpy.data.images.load(B_+"tebesir.png",check_existing=True); tb.image.colorspace_settings.name = 'Non-Color'; tb.extension = 'CLIP'; tk = m.n("ShaderNodeCombineXYZ"); m.bag(m.mat('DIVIDE',m.mat('SUBTRACT',0.30+1.105,X),2.21),tk.inputs[0]); m.bag(m.mat('DIVIDE',m.mat('SUBTRACT',Z,1.10),1.51),tk.inputs[1]); m.bag(tk.outputs[0],tb.inputs[0])
        a = m.kar(m.mat('MULTIPLY', m.mat('MULTIPLY',m.ayir(tb.outputs[0])[0],m.karf(m.ara(ince,0.35,0.60),0.55,1.)), m.ara(g2,0.30,0.52,0.42,0.92)), a, hx("dedace"))
        # tebeşir tozuna basmış birinin ayak izleri: çizimden makineye doğru, gittikçe silinir
        ay = 0.
        for k_,(x,z_,ac) in enumerate(((0.62,1.02,-8),(0.44,0.52,-14),(0.66,0.02,-6),(0.46,-0.46,-12))):
            c_,s_ = math.cos(math.radians(ac)),math.sin(math.radians(ac)); dx,dy = m.mat('SUBTRACT',X,x),m.mat('SUBTRACT',Z,z_); px = m.mat('ADD',m.mat('MULTIPLY',dx,c_),m.mat('MULTIPLY',dy,s_)); py = m.mat('SUBTRACT',m.mat('MULTIPLY',dy,c_),m.mat('MULTIPLY',dx,s_))
            def elp(oy,a_,b_): return m.ara(m.mat('ADD',m.mat('POWER',m.mat('DIVIDE',px,a_),2.),m.mat('POWER',m.mat('DIVIDE',m.mat('SUBTRACT',py,oy),b_),2.)),0.80,1.05,1.,0.)
            tn = m.mat('MAXIMUM',elp(-0.045,0.046,0.088),elp(0.086,0.034,0.044)); ay = m.mat('MAXIMUM',ay,m.mat('MULTIPLY',tn,0.62-0.13*k_))
        dis_ = m.ara(m.mat('PINGPONG',m.mat('ADD',Z,m.mat('MULTIPLY',X,0.25)),0.0065),0.0018,0.0032)
        # (izler kapalı: uzaktan taranmış ışık ızgarası okunuyordu) a = m.kar(m.mat('MULTIPLY',m.mat('MULTIPLY',ay,dis_),m.mat('MULTIPLY',m.ara(g2,0.34,0.60),m.karf(m.ara(ince,0.40,0.60),0.4,1.))), a, hx("c9c3b4"))
        # sarı uyarı halkası (merkez Godot 0,-1.6)
        rr = m.mat('SQRT', m.mat('ADD', m.mat('POWER',X,2.), m.mat('POWER',m.mat('ADD',Z,1.6),2.))); sr2 = m.mat('MULTIPLY', m.ara(rr,1.600,1.604), m.ara(rr,1.690,1.694,1.,0.)); asi = m.mat('MULTIPLY', m.ara(g2,0.36,0.50), m.ara(ince,0.25,0.45)); sr2 = m.mat('MULTIPLY',sr2,m.karf(asi,0.22,0.95)); a = m.kar(sr2, a, m.kar(g2,hx("a87a18"),hx("cf9c26")))
        # su: kapının sol yanında birikinti + alttan sızan ince dil
        su = 0.; dl = m.gur(w,1.5,4,0.55)
        for x,z_,rx,rz in ((-1.05,2.86,0.60,0.055),(0.75,2.88,0.45,0.040)):
            u_ = m.mat('SQRT', m.mat('ADD', m.mat('POWER',m.mat('DIVIDE',m.mat('SUBTRACT',X,x),rx),2.), m.mat('POWER',m.mat('DIVIDE',m.mat('SUBTRACT',Z,z_),rz),2.))); u_ = m.mat('ADD',u_,m.mat('MULTIPLY',m.mat('SUBTRACT',dl,0.5),0.75)); su = m.mat('MAXIMUM',su,m.ara(u_,0.45,1.00,1.,0.)); isl = m.ara(u_,0.9,1.35,1.,0.) if x == -1.05 else m.mat('MAXIMUM',isl,m.ara(u_,0.9,1.35,1.,0.))
        a = m.kar(m.mat('MULTIPLY',isl,0.42), a, hx("2a2825")); a = m.kar(m.mat('MULTIPLY',su,0.45), a, hx("1c1b1a")); a = m.kar(m.mat('MULTIPLY',m.kir(0.40),0.55), a, hx("171512"))
        p = m.karf(g2,0.40,0.66); p = m.karf(m.ara(mala,0.45,0.7),p,0.72); p = m.karf(m.mat('MULTIPLY',yag,0.9),p,0.34); p = m.karf(isl,p,0.42); p = m.karf(su,p,0.24)      # su birikintisi ayna gibi kepengi yansıtıp keskin turuncu dil bırakıyordu: nemli leke yeter
        hh = m.mat('MULTIPLY', m.mat('SUBTRACT',1.,m.mat('MULTIPLY',su,0.6)), m.mat('SUBTRACT', m.mat('ADD', m.mat('MULTIPLY',mala,0.55), m.mat('MULTIPLY',ince,0.16)), m.mat('MULTIPLY', m.mat('MAXIMUM',m.mat('MULTIPLY',ct,0.35),derz),3.0)))
        return m.son(a,p,0.,hh,0.0018,bevel=0.002)
    return _bir("zemin2", f)
def karton_yer(h="a9824f"):
    """yere serilmiş koli kartonu: oluk izi, yağ ve ayakkabı lekesi, aşınmış kenar. Yerel x = uzun kenar"""
    def f(m):
        w = m.dunya; c = hx(h); d = m.ayir(m.loc); dw = m.ayir(w); ol = m.ara(m.mat('PINGPONG',d[0],0.0065),0.0022,0.0050); g = m.gur(w,3.4,6,0.6); g2 = m.gur(w,16.,5,0.62); ince = m.gur(w,120.,3)
        a = m.kar(m.ara(g,0.34,0.70),koyu(c,0.80),acik(c,1.10)); a = m.kar(m.mat('MULTIPLY',ol,0.10),a,koyu(c,0.55)); a = m.kar(m.ara(g2,0.52,0.76,0.,0.34),a,koyu(c,0.52)); a = m.kar(m.mat('MULTIPLY',m.ara(ince,0.55,0.75),0.22),a,koyu(c,0.45)); yg = 0.
        for x,y_,r in ((-2.02,1.86,0.120),(-1.80,2.08,0.050),(-1.50,1.93,0.040),(-2.24,2.02,0.030),(-1.66,2.16,0.022)):
            u_ = m.mat('SQRT',m.mat('ADD',m.mat('POWER',m.mat('SUBTRACT',dw[0],x),2.),m.mat('POWER',m.mat('ADD',dw[1],y_),2.))); u_ = m.mat('ADD',m.mat('DIVIDE',u_,r),m.mat('MULTIPLY',m.mat('SUBTRACT',g2,0.5),1.3)); yg = m.mat('MAXIMUM',yg,m.ara(u_,0.70,1.05,1.,0.))
        a = m.kar(m.mat('MULTIPLY',yg,0.62),a,hx("3a2a18")); a = m.kar(m.mat('MULTIPLY',m.kenar(0.006),0.45),a,acik(c,1.35))
        return m.son(a,m.karf(yg,0.88,0.55),0.,m.mat('ADD',m.mat('MULTIPLY',ol,0.10),m.mat('MULTIPLY',g,1.0)),0.0010,bevel=0.)
    return _bir("karton_yer"+h, f)
def tavan2(h="8d877b"):
    """badanalı beton tavan: 60 cm kalıp ekleri belli belirsiz, rutubet halkası, boya kabarması"""
    def f(m):
        w = m.dunya; d = m.ayir(w); c = hx(h); g = m.gur(w,0.9,6,0.58); g2 = m.gur(w,6.,6,0.62); Y = m.mat('ADD',d[1],m.mat('MULTIPLY',m.gur(w,1.5,2),0.01)); ek = m.ara(m.mat('PINGPONG',Y,0.30),0.0025,0.007,1.,0.); ek2 = m.mat('MULTIPLY', m.ara(m.mat('PINGPONG',m.mat('ADD',d[0],m.mat('MULTIPLY',m.mat('FLOOR',m.mat('DIVIDE',Y,0.60)),0.77)),1.2),0.0025,0.007,1.,0.),0.8); ek = m.mat('MAXIMUM',ek,ek2)
        a = m.kar(m.ara(g,0.3,0.7), koyu(c,0.72), acik(c,1.08)); a = m.kar(m.ara(g2,0.45,0.8,0.,0.35), a, koyu(c,0.55)); hb = m.gur(w,0.75,5,0.55); hl = m.mat('MULTIPLY', m.ara(hb,0.575,0.632), m.ara(hb,0.632,0.72,1.,0.25)); a = m.kar(m.mat('MULTIPLY',hl,0.42), a, hx("6a5233"))
        so = m.ara(m.gur(w,2.1,8,0.62),0.690,0.697); a = m.kar(so, a, hx("7b7468")); a = m.kar(m.mat('MULTIPLY',ek,0.45), a, koyu(c,0.28)); a = m.kar(m.mat('MULTIPLY',m.kir(0.5),0.45), a, hx("2a251e"))
        return m.son(a,0.9,0.,m.mat('SUBTRACT', m.mat('MULTIPLY',g2,0.55), m.mat('ADD', m.mat('MULTIPLY',ek,0.9), m.mat('MULTIPLY',so,0.9))),0.0026,bevel=0.006)
    return _bir("tavan2"+h, f)
def beton2(h="8f8a80"):
    """kalıptan çıkmış brüt beton (lento, söve): hava boşlukları, kırık kenar"""
    def f(m):
        w = m.dunya; c = hx(h); g = m.gur(w,2.2,6,0.6); g2 = m.gur(w,11.,6,0.65); bs = m.ara(m.vor(w,34.),0.10,0.16,1.,0.); bs = m.mat('MULTIPLY',bs,m.ara(m.gur(w,3.,3),0.50,0.58)); ke = m.mat('MULTIPLY',m.kenar(0.014),m.ara(m.gur(w,13.,5),0.40,0.60)); ak = m.gur(m.olc(w,(9.,9.,0.5)),1.2,4)
        a = m.kar(m.ara(g,0.3,0.7),koyu(c,0.68),acik(c,1.12)); a = m.kar(m.ara(g2,0.5,0.8,0.,0.4),a,koyu(c,0.5)); a = m.kar(m.mat('MULTIPLY',m.ara(ak,0.55,0.75),0.4),a,hx("3b3226")); a = m.kar(m.mat('MULTIPLY',bs,0.75),a,koyu(c,0.25)); a = m.kar(m.mat('MULTIPLY',ke,0.7),a,hx("b9b2a2")); a = m.kar(m.mat('MULTIPLY',m.kir(0.12),0.55),a,hx("1d1a16"))
        return m.son(a,0.88,0.,m.mat('SUBTRACT',m.mat('MULTIPLY',g2,0.7),m.mat('ADD',m.mat('MULTIPLY',bs,1.6),m.mat('MULTIPLY',ke,1.2))),0.003,bevel=0.008)
    return _bir("beton2"+h, f)
def sac(h, puruz=0.44, alt_pas=1.0, cita=False):
    """boyalı kepenk sacı: aşağı doğru artan kir ve pas, el izleri, çizik"""
    def f(m):
        w = m.dunya; d = m.ayir(w); c = hx(h); g = m.gur(w,1.3,6,0.6); g1 = m.gur(w,24.,6,0.62); ince = m.gur(w,130.,3); y = d[2]; ak = m.gur(m.olc(w,(16.,16.,0.7)),1.,4,0.6); cz = m.ara(m.gur(m.olc(w,(2.2,2.2,60.)),2.,2,0.4,1.),0.70,0.73)
        a = m.kar(m.ara(g,0.3,0.7),koyu(c,0.84),acik(c,1.10)); a = m.kar(m.mat('MULTIPLY',m.ara(ak,0.50,0.75),0.38),a,hx("4a4438")); kr = m.mat('MULTIPLY',m.kir(0.030),0.8); a = m.kar(kr,a,koyu(c,0.16)); a = m.kar(m.mat('MULTIPLY',cz,0.45),a,acik(c,1.7))
        ob = m.ara(m.gur(m.olc(w,(1.,1.,0.55)),2.1,3,0.5),0.44,0.60,0.12,1.); ps = m.mat('MULTIPLY', m.mat('MULTIPLY',ob,m.ara(m.mat('ADD',g1,m.mat('MULTIPLY',g,0.25)),0.64,0.74)), m.ara(y,0.02,0.55,alt_pas,0.05)); hl = m.mat('MULTIPLY', m.mat('MULTIPLY', m.mat('MULTIPLY',ob,m.ara(m.gur(m.olc(w,(14.,14.,1.1)),1.,4,0.6),0.38,0.62,0.45,1.)), m.ara(m.mat('ADD',g1,m.mat('MULTIPLY',g,0.25)),0.58,0.74)), m.ara(y,0.03,0.70,alt_pas,0.05)); a = m.kar(m.mat('MULTIPLY',hl,0.6),a,hx("7d5230")); a = m.kar(ps,a,m.kar(g1,hx("40200f"),hx("76401f"))); a = m.kar(m.ara(y,0.05,0.55,0.42,0.),a,hx("2b261f"))
        if cita:      # kepenk: her çıtanın tonu ayrı, pas çıta diplerinde toplanır ve alttaki çıtaya akar; ortada sonradan değişmiş astarlı bir çıta
            ph = m.mat('FRACT', m.mat('DIVIDE', m.mat('SUBTRACT',y,0.0775), 0.08625)); dip = m.ara(ph,0.,0.26,1.,0.); ob2 = m.mat('MULTIPLY',m.ara(m.gur(m.olc(w,(1.2,1.2,0.9)),1.5,4,0.55),0.47,0.60),m.ara(m.mat('ADD',m.rnd,m.mat('MULTIPLY',m.gur(m.olc(w,(0.8,0.8,0.8)),1.,2,0.5),0.8)),0.55,1.05))
            a = m.kar(m.mat('MULTIPLY',m.rnd,0.55), a, koyu(c,0.55)); a = m.kar(m.mat('MULTIPLY',m.ara(m.gur(m.olc(w,(0.55,0.55,1.6)),1.,3,0.5),0.46,0.66),0.42), a, hx("7b7f6c")); yeni = m.mat('MULTIPLY', m.ara(y,1.3710,1.3712), m.ara(y,1.4565,1.4567,1.,0.)); a = m.kar(m.mat('MULTIPLY',yeni,0.72), a, m.kar(g1,hx("6d7478"),hx("868b8c")))
            ak2 = m.ara(m.gur(m.olc(w,(24.,24.,0.35)),1.,3,0.55),0.54,0.68); akin = m.mat('MULTIPLY', m.mat('MULTIPLY',ak2,m.ara(ob2,0.,1.,0.22,1.)), m.ara(ph,0.22,1.,0.,0.62)); a = m.kar(akin, a, hx("6b4427"))
            ps2 = m.mat('MULTIPLY', m.ara(m.mat('ADD',g1,m.mat('MULTIPLY',dip,0.20)),0.62,0.72), m.mat('MULTIPLY',m.ara(ob2,0.,1.,0.10,1.),m.ara(dip,0.,0.5))); a = m.kar(m.mat('MULTIPLY',ps2,0.92), a, m.kar(g1,hx("3a1c0e"),hx("8a4c26"))); ps = m.mat('MAXIMUM',ps,ps2)
        return m.son(a,m.karf(ps,m.karf(g1,puruz-0.08,puruz+0.14),0.86),0.,m.mat('ADD',m.mat('MULTIPLY',ince,0.10),m.mat('MULTIPLY',ps,0.6)),0.0006,bevel=0.0025)
    return _bir("sac"+h+str(cita), f)
def dok(ad, dosya, puruz=0.8, kab=0.0002, met=0., eski=0.0):
    """görüntü dokusu: resuv köşe öznitelikli; DIL'e göre İngilizcesi"""
    def f(m):
        i = m.n("ShaderNodeTexImage"); i.name = "BASKI"; i.label = dosya; i.image = bpy.data.images.load(B_+dosya+".png",check_existing=True); i.extension = 'EXTEND'; i.interpolation = 'Cubic'; m.bag(m.attr("resuv").outputs["Vector"], i.inputs[0]); a = i.outputs[0]
        if eski: a = m.kar(m.mat('MULTIPLY',m.kir(0.05),eski), a, (0.05,0.035,0.02))
        return m.son(a,puruz,met,m.gur(m.dunya,70.,3),kab,bevel=0.)
    return _bir("dok"+ad, f)
def bez(h, h2=None, per=0.10, puruz=0.9):
    """pamuklu bez / branda: dokuma, isteğe bağlı çizgi (loc.y boyunca)"""
    def f(m):
        c = hx(h); L = m.loc; d = m.ayir(L); g = m.gur(L,5.,5,0.6); dk = m.mat('MULTIPLY', m.mat('SINE',m.mat('MULTIPLY',d[0],1900.)), m.mat('SINE',m.mat('MULTIPLY',d[1],1900.))); a = c if h2 is None else m.kar(m.ara(m.mat('PINGPONG',d[1],per),per*0.48,per*0.52),c,hx(h2))
        a = m.kar(m.ara(g,0.38,0.75,0.,0.45),a,koyu(c,0.40)); a = m.kar(m.mat('MULTIPLY',m.kir(0.05),0.7),a,koyu(c,0.18)); return m.son(a,puruz,0.,m.mat('ADD',m.mat('MULTIPLY',dk,0.2),m.mat('MULTIPLY',g,0.8)),0.0012,bevel=0.)
    return _bir("bez2"+h+str(h2)+str(per), f)
def cam2(h="b8cfc4", icerik=None, puruz=0.10):
    """kavanoz camı (saydam değil): içindekiler renk olarak görünür, parlak yüzey"""
    def f(m):
        c = hx(h)
        if icerik is None: return m.son(m.kar(m.gur(m.dunya,18.,4),c,koyu(c,0.6)),puruz,0.,bevel=0.)
        i = hx(icerik); L = m.loc; v = m.vor(L,120.); r = m.ayir(m.vor(L,120.,'F1',"Color"))[0]; a = m.kar(r,koyu(i,0.45),acik(i,1.5)); a = m.kar(m.ara(v,0.10,0.55),a,koyu(i,0.10)); a = m.kar(0.16,a,c); return m.son(a,puruz,0.,v,0.0004,bevel=0.)
    return _bir("cam2"+h+str(icerik), f)
def pegboard(h="c08a4c"):
    """delikli sunta (2,5 cm ızgara): takım panosu. loc = (z, y) dünya"""
    def f(m):
        w = m.dunya; d = m.ayir(w); c = hx(h); u, v = m.mat('SUBTRACT',m.mat('PINGPONG',d[1],0.0125),0.0), m.mat('PINGPONG',m.mat('ADD',d[2],0.0),0.0125); r = m.mat('SQRT', m.mat('ADD',m.mat('POWER',u,2.),m.mat('POWER',v,2.))); dl = m.ara(r,0.0024,0.0032,1.,0.); g = m.gur(w,3.,6,0.6); lf = m.gur(w,130.,4,0.7)
        a = m.kar(m.ara(g,0.3,0.7),koyu(c,0.74),acik(c,1.10)); a = m.kar(m.ara(lf,0.5,0.8,0.,0.30),a,koyu(c,0.45)); el_ = m.ara(m.gur(w,2.2,6),0.58,0.72,0.,0.45); a = m.kar(el_,a,koyu(c,0.35)); a = m.kar(m.mat('MULTIPLY',m.kir(0.05),0.5),a,koyu(c,0.2)); a = m.kar(dl,a,koyu(c,0.03)); return m.son(a,0.62,0.,m.mat('SUBTRACT',m.mat('MULTIPLY',lf,0.15),m.mat('MULTIPLY',dl,2.)),0.0012,bevel=0.)
    return _bir("pegboard"+h, f)
def kromlu(): return metal("c4c8cc", 0.16, 0.3, 0.6)

def mantar2():
    """mantar levha: 2–4 mm taneler, düşük karşıtlık, seyrek koyu kabuk"""
    def f(m):
        v = m.vor(m.dunya,300.); r = m.ayir(m.vor(m.dunya,300.,'F1',"Color"))[0]; g = m.gur(m.dunya,1.8,5,0.6); a = m.kar(r, hx("b88a56"), hx("9a6e40")); a = m.kar(m.ara(v,0.35,0.75,0.,0.35), a, hx("6b4626"))
        a = m.kar(m.ara(m.ayir(m.vor(m.dunya,150.,'F1',"Color"))[1],0.93,0.95,0.,0.55), a, hx("4a2f1a")); a = m.kar(m.ara(g,0.45,0.75,0.,0.25), a, hx("6f4c2c")); return m.son(a,0.92,0.,v,0.0006)
    return _bir("mantar2", f)
def halka(h, puruz, met, h2=None):
    """dönen halka: çevresi boyunca ince torna izi, sakin yüz, aşınma ve benek yok. Eksen: yerel z"""
    def f(m):
        c = hx(h); d = m.ayir(m.loc); r = m.mat('SQRT', m.mat('ADD', m.mat('POWER',d[0],2.), m.mat('POWER',d[1],2.))); k = m.n("ShaderNodeCombineXYZ"); m.bag(m.mat('MULTIPLY',r,260.),k.inputs[0]); m.bag(m.mat('MULTIPLY',d[2],260.),k.inputs[2]); m.bag(m.mat('MULTIPLY',d[0],1.5),k.inputs[1])
        iz = m.gur(k.outputs[0],1.,3,0.6); g = m.gur(m.dunya,2.2,3,0.5); k2 = m.n("ShaderNodeCombineXYZ"); m.bag(m.mat('MULTIPLY',r,70.),k2.inputs[0]); m.bag(m.mat('MULTIPLY',d[2],70.),k2.inputs[2]); m.bag(m.mat('MULTIPLY',d[0],0.8),k2.inputs[1]); iz2 = m.gur(k2.outputs[0],1.,3,0.55)      # yakın planda okunan geniş torna izi
        a = m.kar(m.ara(g,0.3,0.7), koyu(c,0.80), acik(c,1.10)); a = m.kar(m.mat('MULTIPLY',m.ara(iz2,0.42,0.66),0.30), a, koyu(c,0.52)); a = m.kar(m.mat('MULTIPLY',iz,0.10), a, koyu(c,0.55)); a = m.kar(m.mat('MULTIPLY',m.kir(0.03),0.30), a, koyu(c,0.30))
        return m.son(a, m.mat('ADD', m.karf(g,puruz-0.03,puruz+0.05), m.mat('MULTIPLY',iz,0.06)), met, iz, 0.00004, bevel=0.0010)      # pah gerçek geometride; aşınma dokusu ince kenarda kırıntı bırakıyordu
    return _bir("halka"+h+str(puruz), f)
